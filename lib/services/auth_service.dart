import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'arcgis_service.dart';
import '../state/app_state.dart';
import 'smartmap_api.dart';

/// The SmartMap the phone app signs in to. Build with
/// `--dart-define=SMARTMAP_URL=...` to choose another. The debug default is
/// how the Android emulator reaches SmartMap running on this computer.
const String kSmartMapUrl = String.fromEnvironment(
  'SMARTMAP_URL',
  defaultValue: kDebugMode
      ? 'http://10.0.2.2:8000'
      : 'https://smartmap.risda.gov.my',
);

/// The officer currently signed in.
class AuthUser {
  final String username;

  /// Name shown in the app and filled in as "Nama pegawai" when editing.
  final String displayName;

  /// Job title, shown in the profile panel.
  final String jawatan;

  /// Office the officer belongs to, e.g. "RISDA Daerah Kuala Pilah".
  final String pejabat;

  final String negeri;

  final String emel;

  /// When this session started.
  final DateTime loginAt;

  /// Whether the officer may change lots: the Edit tick on the PPSKG row in
  /// Urus Peranan.
  final bool canEdit;

  const AuthUser({
    required this.username,
    required this.displayName,
    required this.jawatan,
    required this.pejabat,
    required this.negeri,
    required this.emel,
    required this.loginAt,
    this.canEdit = true,
  });

  /// Up to two initials for the avatar, e.g. "Nur Aisyah" -> "NA".
  String get initials {
    final words = displayName.trim().split(RegExp(r'\s+'));
    return words.take(2).map((w) => w.isEmpty ? '' : w[0]).join().toUpperCase();
  }
}

/// Thrown by [AuthService.login] with a message to show on the login form.
class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Signs officers in and out with their Pengurusan Pengguna account. The app
/// shows the login screen whenever [user] is null.
///
/// The phone keeps the token SmartMap gives it, so an officer stays signed in
/// between uses. Each time the app opens it asks SmartMap again, so a removed
/// PPSKG tick or a Tidak Aktif account ends the session then. With no signal
/// the officer stays signed in, because drafts must still work in the field.
class AuthService {
  AuthService._();

  static const _tokenKey = 'ppskg_token';
  static const _profileKey = 'ppskg_profil';
  static const _timeout = Duration(seconds: 20);
  static const _noServer =
      'Tiada sambungan internet. Sila semak sambungan anda dan cuba lagi.';

  @visibleForTesting
  static http.Client client = http.Client();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static final user = ValueNotifier<AuthUser?>(null);

  static String? _token;
  static String? _notice;

  /// Why the officer was signed out, for the login screen to show once.
  static String? takeNotice() {
    final notice = _notice;
    _notice = null;
    return notice;
  }

  static Uri _url(String path) =>
      Uri.parse('$kSmartMapUrl/api/v1/ppskg/auth/$path');

  /// The headers a signed-in request to SmartMap's /api/v1 needs (Lot
  /// berganda reads and sends through SmartMap, see BergandaService).
  static Map<String, String> get apiHeaders => _headers;

  static Map<String, String> get _headers => {
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  static Future<void> login(String username, String password) async {
    final id = username.trim();
    if (id.isEmpty) {
      throw const AuthException('Masukkan No. Kad Pengenalan / No. Pekerja');
    }
    if (password.isEmpty) throw const AuthException('Masukkan kata laluan');

    final Map<String, dynamic> body;
    final int status;
    try {
      final res = await client
          .post(
            _url('login'),
            headers: {..._headers, 'Content-Type': 'application/json'},
            body: jsonEncode({'no_pekerja': id, 'katalaluan': password}),
          )
          .timeout(_timeout);
      status = res.statusCode;
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      // No connection, or an answer that isn't SmartMap's (e.g. a proxy page).
      throw const AuthException(_noServer);
    }
    if (status != 200) throw AuthException(_message(body));

    _token = body['token'] as String;
    _accept(body['data'] as Map<String, dynamic>, DateTime.now());
    await _save();
  }

  /// At app start: signs back in from this phone's saved token, then checks
  /// with SmartMap in the background so opening the app never waits on signal.
  static Future<void> restoreSession() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      final saved = await _storage.read(key: _profileKey);
      if (token == null || saved == null) return;
      final profile = jsonDecode(saved) as Map<String, dynamic>;
      _token = token;
      _accept(profile, DateTime.parse(profile['login_at'] as String));
    } catch (_) {
      // Unreadable storage only means signing in again.
      return;
    }
    unawaited(refresh());
  }

  /// Asks SmartMap whether this officer may still use PPSKG.
  static Future<void> refresh() async {
    final token = _token;
    if (token == null) return;
    final http.Response res;
    final Map<String, dynamic> body;
    try {
      res = await client.get(_url('saya'), headers: _headers).timeout(_timeout);
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    if (_token != token) return; // Signed out while this was on its way.
    if (res.statusCode == 401) {
      _notice = 'Sesi anda telah tamat. Sila log masuk semula.';
      await _clear();
    } else if (res.statusCode == 403) {
      _notice = _message(body);
      await _clear();
    } else if (res.statusCode == 200) {
      _accept(body['data'] as Map<String, dynamic>, user.value!.loginAt);
      await _save();
    }
  }

  /// Inside SmartMap: the officer of the current SmartMap session, and whether
  /// edits are switched on. Throws when there is no session or no access.
  static Future<void> loadFromSmartMap() async {
    final me = await SmartMapApi.get('saya');
    SmartMapApi.csrf = me['csrf'] as String?;
    _accept(me, DateTime.now());
  }

  /// Inside the combined SmartMap app (hos_smartmap.dart): that app signed in
  /// once for every module and hands PPSKG its token and the profile PPSKG's own
  /// login would have answered.
  static Future<void> pasangSesi(String token, Map<String, dynamic> profil) async {
    _token = token;
    _accept(profil, DateTime.now());
    await _save();
  }

  /// Inside the combined SmartMap app: it signed out (and revoked the token)
  /// itself, so only forget the session on this phone.
  static Future<void> lupakanSesi() => _clear();

  static Future<void> logout() async {
    final headers = _headers;
    final hadToken = _token != null;
    await _clear();
    if (!hadToken) return;
    try {
      await client.post(_url('logout'), headers: headers).timeout(_timeout);
    } catch (_) {
      // The token stays valid on the server until it expires; this phone has
      // already forgotten it.
    }
  }

  static Map<String, dynamic> _profile = const {};

  static void _accept(Map<String, dynamic> me, DateTime loginAt) {
    String text(String key) => me[key] as String? ?? '-';
    _profile = me;
    ArcGisService.editsEnabled = me['edit_aktif'] == true;
    user.value = AuthUser(
      username: '${me['id']}',
      displayName: text('nama'),
      jawatan: text('jawatan'),
      pejabat: text('pejabat'),
      negeri: text('negeri'),
      emel: text('emel'),
      loginAt: loginAt,
      canEdit: me['boleh_edit'] == true,
    );
  }

  static Future<void> _save() async {
    try {
      await _storage.write(key: _tokenKey, value: _token);
      await _storage.write(
        key: _profileKey,
        value: jsonEncode({
          ..._profile,
          'login_at': user.value!.loginAt.toIso8601String(),
        }),
      );
    } catch (_) {
      // Still signed in for now; the officer just signs in again next time.
    }
  }

  static Future<void> _clear() async {
    _token = null;
    _profile = const {};
    ArcGisService.editsEnabled = false;
    // The next officer to sign in starts at the app list.
    AppState.app.value = null;
    user.value = null;
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _profileKey);
    } catch (_) {
      // Nothing more to do; a stale token is refused by SmartMap anyway.
    }
  }

  static String _message(Map<String, dynamic> body) {
    final ralat = body['ralat'];
    final mesej = ralat is Map ? ralat['mesej'] : null;
    return mesej as String? ?? 'Log masuk ditolak oleh SmartMap.';
  }
}
