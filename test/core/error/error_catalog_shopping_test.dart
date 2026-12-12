// Codes d'erreur du colis achat en ligne (yadony-back, lot 1) : chacun a un
// message dédié, en français et en anglais, jamais le texte générique.
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _fr = lookupAppLocalizations(AppL10n.fr);
final _en = lookupAppLocalizations(AppL10n.en);

const _shoppingCodes = [
  'shopping-air-only',
  'shopping-store-trip-not-supported',
  'shopping-card-only',
  'shopping-value-required',
  'shopping-delivery-in-past',
  'shopping-delivery-too-late',
  'shopping-reception-consent-required',
  'shopping-consent-locked',
  'shopping-reception-address-required',
  'shopping-pickup-address-not-found',
  'shopping-cart-proof-required',
  'shopping-invalid-cart-url',
  'invalid-photo-key',
  'shopping-orders-locked',
  'shopping-too-many-orders',
  'shopping-invalid-tracking-url',
  'shopping-invalid-currency',
  'shopping-already-received',
  'shopping-reception-not-allowed',
  'shopping-problem-reason-required',
  'shopping-stray-not-allowed',
  'shopping-stray-already-declared',
  'shopping-handover-by-reception-only',
  'shopping-noshow-not-applicable',
  'shopping-cancel-after-reception',
  'shopping-refusal-requires-problem',
  'feature-disabled',
];

void main() {
  final generic = ErrorCatalog.lookup(
    const ValidationException('x', code: 'code-inconnu-du-test'),
    l10n: _fr,
  );
  final genericEn = ErrorCatalog.lookup(
    const ValidationException('x', code: 'code-inconnu-du-test'),
    l10n: _en,
  );

  for (final code in _shoppingCodes) {
    test('$code : message dédié en français et en anglais', () {
      expect(ErrorCatalog.debugCodes, contains(code));
      const error = ValidationException('brut', code: 'placeholder');
      final withCode = ValidationException(error.message, code: code);

      final fr = ErrorCatalog.lookup(withCode, l10n: _fr);
      final en = ErrorCatalog.lookup(withCode, l10n: _en);

      expect(fr.title, isNotEmpty);
      expect(fr.message, isNotEmpty);
      expect(fr.message, isNot(generic.message));
      expect(en.message, isNot(genericEn.message));
      expect(en.message, isNot(fr.message));
      expect(en.title, isNot(fr.title));
      expect(fr.message, isNot(contains('—')));
      expect(en.message, isNot(contains('—')));
    });
  }

  test('shopping-already-received : 409 résolu avec son message', () {
    const error = ConflictException(
      'déjà reçu',
      code: 'shopping-already-received',
    );

    expect(
      ErrorCatalog.lookup(error, l10n: _fr).title,
      'Colis déjà réceptionné',
    );
    expect(
      ErrorCatalog.lookup(error, l10n: _en).title,
      'Parcel already received',
    );
  });

  test('shopping-pickup-address-not-found : 404 résolu avec son message', () {
    const error = NotFoundException(
      apiCode: 'shopping-pickup-address-not-found',
    );

    expect(ErrorCatalog.lookup(error, l10n: _fr).title, 'Adresse introuvable');
  });

  test('feature-disabled : toujours « Fonction indisponible »', () {
    const error = NotFoundException(apiCode: 'feature-disabled');

    expect(
      ErrorCatalog.lookup(error, l10n: _fr).title,
      'Fonction indisponible',
    );
  });
}
