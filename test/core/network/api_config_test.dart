import 'package:flutter_test/flutter_test.dart';
import 'package:gemworld/core/network/api_config.dart';

void main() {
  test('production sockets use the API host over TLS', () {
    expect(ApiConfig.baseUrl, 'https://api.gemworld.in/api/v1');
    expect(ApiConfig.socketBaseUrl, 'https://api.gemworld.in');
  });
}
