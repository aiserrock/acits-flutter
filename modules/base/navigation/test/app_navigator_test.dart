import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

void main() {
  group('DeferredAppNavigator', () {
    test('forwards go and push to the attached router actions', () {
      final went = <String>[];
      final pushed = <String>[];
      final navigator = DeferredAppNavigator()..attach(go: went.add, push: pushed.add);

      navigator
        ..go('/login')
        ..push('/reset-password?link=x');

      expect(went, ['/login']);
      expect(pushed, ['/reset-password?link=x']);
    });

    test('navigating before the router is attached is a clear error', () {
      final navigator = DeferredAppNavigator();

      expect(() => navigator.go('/login'), throwsStateError);
      expect(() => navigator.push('/login'), throwsStateError);
    });

    test('attaching again replaces the previous router', () {
      final first = <String>[];
      final second = <String>[];
      final navigator = DeferredAppNavigator()
        ..attach(go: first.add, push: first.add)
        ..attach(go: second.add, push: second.add);

      navigator.go('/login');

      expect(first, isEmpty);
      expect(second, ['/login']);
    });
  });
}
