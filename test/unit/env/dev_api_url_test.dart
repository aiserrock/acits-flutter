import 'package:app_services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../dev/env/env_register.dart';

void main() {
  group('devApiUrl', () {
    test('without an override the dev build talks to dev-0', () {
      expect(devApiUrl(''), AcitsEnvUrls.dev(0));
      expect(devApiUrl('   '), AcitsEnvUrls.dev(0));
    });

    test('an override replaces the default', () {
      expect(devApiUrl('http://10.0.2.2:3000'), 'http://10.0.2.2:3000');
    });

    test('trailing slashes and surrounding spaces are dropped', () {
      expect(devApiUrl(' http://localhost:3000// '), 'http://localhost:3000');
    });
  });
}
