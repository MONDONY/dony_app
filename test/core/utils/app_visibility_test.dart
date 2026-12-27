import 'package:dony/core/utils/app_visibility.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('visible : au premier plan, recouverte un instant ou état inconnu', () {
    expect(isAppVisible(null), isTrue);
    expect(isAppVisible(AppLifecycleState.resumed), isTrue);
    expect(isAppVisible(AppLifecycleState.inactive), isTrue);
    expect(isAppVisible(AppLifecycleState.hidden), isFalse);
    expect(isAppVisible(AppLifecycleState.paused), isFalse);
    expect(isAppVisible(AppLifecycleState.detached), isFalse);
  });
}
