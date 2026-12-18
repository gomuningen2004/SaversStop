import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('uses the deployed backend by default', () async {
    Uri? requestedUri;
    final api = ApiClient(
      httpClient: MockClient((request) async {
        requestedUri = request.url;
        return http.Response('{"username":"saver"}', 200);
      }),
    );
    addTearDown(api.close);

    await api.getJson('/api/auth/me');

    expect(
      requestedUri,
      Uri.parse('https://saversstop.onrender.com/api/auth/me'),
    );
  });
  test('reports a helpful message when the backend cannot be reached',
      () async {
    final api = ApiClient(
      httpClient: MockClient(
        (_) => throw http.ClientException('Connection failed'),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      api.getJson('/api/auth/me'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Cannot connect to the SaversStop server'),
        ),
      ),
    );
  });
}
