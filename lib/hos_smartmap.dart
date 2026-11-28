import 'package:flutter/widgets.dart';

import 'hadapan_smartmap.dart';
import 'main.dart' show PpskgApp;
import 'services/auth_service.dart';
import 'services/draft_service.dart';
import 'state/app_state.dart';

/// PPSKG inside the combined SmartMap phone app (mobile-smartmap/), which
/// depends on this package and builds with `--dart-define=SMARTMAP_GABUNG=true`.
/// The standalone PPSKG app never sets it, so everything here is then inert.
const bool kDalamSmartMap = bool.fromEnvironment('SMARTMAP_GABUNG');

/// An asset path as this package's own. Inside the combined app this package is
/// a dependency, so its assets live under `packages/ppskg_app/`.
String aset(String laluan) => kDalamSmartMap ? 'packages/ppskg_app/$laluan' : laluan;

/// The bundled Nunito font, named as this package's own inside the combined app.
const String kNunito = kDalamSmartMap ? 'packages/ppskg_app/Nunito' : 'Nunito';

/// What the combined app gives the module. Null in the standalone app.
class HosSmartMap {
  HosSmartMap._();

  /// Back to the module picker.
  static VoidCallback? tukarModul;

  /// The PPSKG session ended (Log keluar, or SmartMap refused the token): back
  /// to the combined app's own login, which signs out of every module.
  static VoidCallback? keluar;

  static bool get aktif => tukarModul != null;

  // The front screens (25-Nov-2026): PPSKG's Pengenalan, Log masuk and Pilih
  // Modul are the combined app's front door (hadapan_smartmap.dart).

  /// Signs in to the combined app (every module at once). Throws
  /// [AuthException] with a message for the form.
  static Future<void> Function(String id, String kataLaluan)? logMasuk;

  /// Opens a module from Pilih Modul.
  static void Function(String kunci)? bukaModul;

  /// The signed-in officer, for the greeting and the profile panel on Pilih
  /// Modul, whether or not they may open PPSKG.
  static final pengguna = ValueNotifier<AuthUser?>(null);

  /// The modules this officer may open (Pengurusan Pengguna, checked by the
  /// server); the rest are locked on Pilih Modul.
  static final modulDibenarkan = ValueNotifier<Set<String>>(const {});

  /// Why the officer was signed out, shown once on Log masuk.
  static String? notis;

  /// No connection when the module list was last checked: Pilih Modul shows
  /// the list saved at the last sign-in, and says so.
  static final luarTalian = ValueNotifier<bool>(false);

  /// The officer to show: the combined app's, or PPSKG's own when standalone.
  static ValueNotifier<AuthUser?> get penggunaPaparan => aktif ? pengguna : AuthService.user;

  /// Whether Pilih Modul lets this module open.
  static bool boleh(String kunci) => modulDibenarkan.value.contains(kunci);
}

/// The combined app's handle on PPSKG.
class ModulPpskg {
  ModulPpskg._();

  static bool _sedia = false;

  /// What PPSKG's main() does before runApp (phone build). The drafts and the
  /// lifecycle listener once per process; the session every time the module
  /// opens, so a session the combined app just installed is picked up.
  static Future<void> sediakan() async {
    if (!_sedia) {
      _sedia = true;
      await DraftService.init();
      AppLifecycleListener(
        onResume: () {
          AuthService.refresh();
          if (DraftService.queuedCount > 0) DraftService.sync();
        },
      );
    }
    await AuthService.restoreSession();
    // Inside a module: the profile panel offers "Tukar aplikasi".
    AppState.app.value = 'ppskg';
  }

  static Widget app() => const PpskgApp();

  /// The combined app's front door: Pengenalan (first time), Log masuk, then
  /// Pilih Modul once [masuk] (signed in).
  static Widget hadapan({required bool masuk}) => HadapanSmartMap(masuk: masuk);

  /// The combined app's session changed: who is signed in (its `data`) and
  /// which modules they may open. Null [pengguna] when signed out.
  static void kongsiSesi(Map<String, dynamic>? pengguna, Set<String> modul) {
    HosSmartMap.pengguna.value = pengguna == null
        ? null
        : AuthUser(
            username: '${pengguna['no_pekerja'] ?? pengguna['username'] ?? ''}',
            displayName: '${pengguna['nama'] ?? ''}',
            jawatan: '${pengguna['jawatan'] ?? ''}',
            pejabat: '${pengguna['pejabat'] ?? ''}',
            negeri: '${pengguna['negeri'] ?? ''}',
            emel: '${pengguna['emel'] ?? ''}',
            loginAt: HosSmartMap.pengguna.value?.loginAt ?? DateTime.now(),
          );
    HosSmartMap.modulDibenarkan.value = modul;
  }

  /// The combined app signed in: keep its token and this module's profile (the
  /// `data` PPSKG's own login would have answered) as PPSKG's session.
  static Future<void> pasangSesi(String token, Map<String, dynamic> profil) =>
      AuthService.pasangSesi(token, profil);

  /// Signed out of the combined app: forget PPSKG's session on this phone.
  /// Drafts and queued edits are kept, as with PPSKG's own Log keluar.
  static Future<void> lupakanSesi() => AuthService.lupakanSesi();
}
