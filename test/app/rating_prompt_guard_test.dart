import 'package:dony/app/rating_prompt_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool allowed({
    bool frontmost = true,
    bool modalPresenting = false,
    bool callLive = false,
    String topLocation = '/home',
    bool gateVisible = false,
  }) => ratingSheetAllowed(
    frontmost: frontmost,
    modalPresenting: modalPresenting,
    callLive: callLive,
    topLocation: topLocation,
    gateVisible: gateVisible,
  );

  test('accueil, rien d\'autre : la feuille peut s\'ouvrir', () {
    expect(allowed(), isTrue);
  });

  test('fenêtre des confirmations visible : non', () {
    expect(allowed(gateVisible: true), isFalse);
  });

  test(
    'écran-porte (verrou PIN, connexion, onboarding, mise à jour) : non',
    () {
      expect(allowed(topLocation: '/auth/local'), isFalse);
      expect(allowed(topLocation: '/onboarding'), isFalse);
      expect(allowed(topLocation: '/force-update'), isFalse);
    },
  );

  test('appel en cours : non', () {
    expect(allowed(callLive: true), isFalse);
    expect(allowed(topLocation: '/calls/active'), isFalse);
  });

  test('autre feuille ou écran par-dessus le shell : non', () {
    expect(allowed(frontmost: false), isFalse);
    expect(allowed(modalPresenting: true), isFalse);
  });
}
