import 'package:app_services/app_services.dart' show DeepLinkTarget, deepLinkTarget;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('deepLinkTarget', () {
    test('e-mail verification link opens the confirmation screen', () {
      expect(
        deepLinkTarget('https://app.acits.ru/api/v1/users/verify-email/?token=abc'),
        DeepLinkTarget.emailConfirmation,
      );
    });

    test('password reset link opens the reset screen', () {
      expect(
        deepLinkTarget('https://app.acits.ru/api/v1/users/reset-password/confirm/MTIz/abc-def/'),
        DeepLinkTarget.passwordReset,
      );
    });

    test('the API path in the query string is not a match', () {
      expect(deepLinkTarget('https://evil.test/?x=api/v1/users/verify-email'), isNull);
      expect(deepLinkTarget('https://evil.test/?next=/api/v1/users/reset-password/confirm/a/b/'), isNull);
    });

    test('the API path in the fragment is not a match', () {
      expect(deepLinkTarget('https://evil.test/#/api/v1/users/verify-email/'), isNull);
    });

    test('a link without a host is ignored', () {
      expect(deepLinkTarget('/api/v1/users/verify-email/?token=abc'), isNull);
      expect(deepLinkTarget('acits:/api/v1/users/reset-password/confirm/a/b/'), isNull);
    });

    test('the reset request path without /confirm/ is not a reset link', () {
      expect(deepLinkTarget('https://app.acits.ru/api/v1/users/reset-password/'), isNull);
    });

    test('unrelated and malformed links are ignored', () {
      expect(deepLinkTarget('https://app.acits.ru/animals/42'), isNull);
      expect(deepLinkTarget('not a link'), isNull);
      expect(deepLinkTarget(''), isNull);
    });
  });
}
