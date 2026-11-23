import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:ppskg_app/services/smartmap_api.dart';

http.Response _res(String body, int status, String type) =>
    http.Response(body, status, headers: {'content-type': type});

void main() {
  test('a successful answer is returned', () {
    expect(
      SmartMapApi.decode(_res('{"data":[1]}', 200, 'application/json')),
      {
        'data': [1],
      },
    );
  });

  test('the login page coming back means the session ended', () {
    expect(
      () => SmartMapApi.decode(_res('<html>', 200, 'text/html')),
      throwsA(isA<SessionEndedException>()),
    );
    expect(
      () => SmartMapApi.decode(_res('{}', 419, 'application/json')),
      throwsA(isA<SessionEndedException>()),
    );
  });

  test("SmartMap's own message is shown when it refuses", () {
    expect(
      () => SmartMapApi.decode(
        _res('{"message":"Tiada akses"}', 403, 'application/json'),
      ),
      throwsA(predicate((e) => '$e'.contains('Tiada akses'))),
    );
  });

  test('a server error page is not read as a signed-out session', () {
    expect(
      () => SmartMapApi.decode(_res('<html>', 500, 'text/html')),
      throwsA(isNot(isA<SessionEndedException>())),
    );
  });

  test('empty values are left out of the address', () {
    final uri = SmartMapApi.url('extent', {'negeri': 'KEDAH', 'daerah': null, 'mukim': ''});
    expect(uri.path, endsWith('/ppskg/api/extent'));
    expect(uri.queryParameters, {'negeri': 'KEDAH'});
  });
}
