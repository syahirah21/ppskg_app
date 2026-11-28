import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ppskg_app/services/auth_service.dart';

http.Response _json(Map<String, Object?> body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

const _profile = {
  'id': 9,
  'nama': 'ABDUL HADI',
  'jawatan': 'Pegawai',
  'pejabat': 'RISDA',
  'negeri': 'Pahang',
  'emel': 'hadi@risda.gov.my',
  'boleh_edit': false,
  'edit_aktif': false,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    AuthService.client = MockClient((_) async => http.Response('', 204));
    await AuthService.logout();
    AuthService.takeNotice();
  });

  Future<void> signIn() async {
    AuthService.client = MockClient(
      (_) async => _json({'token': 'abc', 'data': _profile}, 200),
    );
    await AuthService.login('900101015555', 'rahsia');
  }

  test('a correct login shows the officer from SmartMap', () async {
    await signIn();

    expect(AuthService.user.value?.displayName, 'ABDUL HADI');
    expect(AuthService.user.value?.canEdit, isFalse);
  });

  test('a refused login shows SmartMap\'s own message', () async {
    AuthService.client = MockClient(
      (_) async => _json({
        'ralat': {'kod': 'KELAYAKAN_SALAH', 'mesej': 'Tidak sah.'},
      }, 401),
    );

    await expectLater(
      AuthService.login('900101015555', 'salah'),
      throwsA(
        isA<AuthException>().having((e) => e.message, 'message', 'Tidak sah.'),
      ),
    );
    expect(AuthService.user.value, isNull);
  });

  test('no connection is not reported as a wrong password', () async {
    AuthService.client = MockClient((_) async => throw Exception('no signal'));

    await expectLater(
      AuthService.login('900101015555', 'rahsia'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          contains('Tiada sambungan internet'),
        ),
      ),
    );
  });

  test('the token sent for logout is the signed-in one', () async {
    await signIn();
    String? sent;
    AuthService.client = MockClient((req) async {
      sent = req.headers['Authorization'];
      return http.Response('', 204);
    });

    await AuthService.logout();

    expect(sent, 'Bearer abc');
    expect(AuthService.user.value, isNull);
  });

  test('a removed PPSKG tick signs the officer out with the reason', () async {
    await signIn();
    AuthService.client = MockClient(
      (_) async => _json({
        'ralat': {'kod': 'TIADA_AKSES_PPSKG', 'mesej': 'Tiada akses.'},
      }, 403),
    );

    await AuthService.refresh();

    expect(AuthService.user.value, isNull);
    expect(AuthService.takeNotice(), 'Tiada akses.');
  });

  test('no signal keeps the officer signed in', () async {
    await signIn();
    AuthService.client = MockClient((_) async => throw Exception('no signal'));

    await AuthService.refresh();

    expect(AuthService.user.value?.displayName, 'ABDUL HADI');
  });

  test('opening the app again signs back in from the saved token', () async {
    await signIn();
    AuthService.client = MockClient(
      (_) async => _json({'data': _profile}, 200),
    );
    AuthService.user.value = null;

    await AuthService.restoreSession();

    expect(AuthService.user.value?.displayName, 'ABDUL HADI');
  });
}
