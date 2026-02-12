import 'package:moodvoice_server/src/endpoints/check_in_endpoint.dart';
import 'package:test/test.dart';

void main() {
  group('CheckInEndpoint', () {
    test('endpoint requires login', () {
      final endpoint = CheckInEndpoint();
      expect(endpoint.requireLogin, isTrue);
    });

    test('endpoint is instantiable', () {
      final endpoint = CheckInEndpoint();
      expect(endpoint, isA<CheckInEndpoint>());
    });
  });
}
