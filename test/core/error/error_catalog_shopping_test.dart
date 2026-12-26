// Codes d'erreur du colis achat en ligne (yadony-back, lot 1) : chacun a un
// message dédié, en français et en anglais, jamais le texte générique.
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _fr = lookupAppLocalizations(AppL10n.fr);
final _en = lookupAppLocalizations(AppL10n.en);

/// Code du back, titre français attendu, titre anglais attendu.
const _expectedTitles = <(String, String, String)>[
  ('shopping-air-only', 'Trajet en avion uniquement', 'Flight trips only'),
  (
    'shopping-store-trip-not-supported',
    'Trajet non compatible',
    'Trip not compatible',
  ),
  ('shopping-too-heavy', 'Commande trop lourde', 'Order too heavy'),
  ('shopping-option-locked', 'Réglage impossible', 'Setting unavailable'),
  (
    'shopping-value-required',
    'Valeur des achats requise',
    'Purchase value required',
  ),
  (
    'shopping-delivery-in-past',
    'Date de livraison passée',
    'Delivery date has passed',
  ),
  ('shopping-delivery-too-late', 'Livraison trop tardive', 'Delivery too late'),
  (
    'shopping-reception-consent-required',
    'Accord de réception requis',
    'Reception agreement required',
  ),
  ('shopping-consent-locked', 'Accord verrouillé', 'Agreement locked'),
  (
    'shopping-reception-address-required',
    'Adresse de réception requise',
    'Reception address required',
  ),
  (
    'shopping-pickup-address-not-found',
    'Adresse introuvable',
    'Address not found',
  ),
  ('shopping-invalid-phone', 'Numéro incomplet', 'Incomplete number'),
  ('shopping-cart-proof-required', 'Panier à joindre', 'Cart required'),
  ('shopping-invalid-cart-url', 'Lien du panier invalide', 'Invalid cart link'),
  ('invalid-photo-key', 'Photo non reconnue', 'Photo not recognized'),
  ('shopping-orders-locked', 'Commandes verrouillées', 'Orders locked'),
  ('shopping-too-many-orders', 'Trop de commandes', 'Too many orders'),
  (
    'shopping-invalid-tracking-url',
    'Lien de suivi invalide',
    'Invalid tracking link',
  ),
  (
    'shopping-invalid-currency',
    'Devise non reconnue',
    'Currency not recognized',
  ),
  (
    'shopping-already-received',
    'Colis déjà réceptionné',
    'Parcel already received',
  ),
  (
    'shopping-reception-not-allowed',
    'Réception impossible',
    'Reception not possible',
  ),
  (
    'shopping-problem-reason-required',
    'Motif du problème requis',
    'Reason required',
  ),
  (
    'shopping-stray-not-allowed',
    'Déclaration impossible',
    'Cannot declare this',
  ),
  ('shopping-stray-already-declared', 'Déjà déclaré', 'Already declared'),
  (
    'shopping-handover-by-reception-only',
    'Remise par la réception',
    'Handover by reception',
  ),
  (
    'shopping-noshow-not-applicable',
    'Absence non applicable',
    'No-show not applicable',
  ),
  (
    'shopping-cancel-after-reception',
    'Annulation impossible',
    'Cancellation not possible',
  ),
  (
    'shopping-refusal-requires-problem',
    'Problème à signaler d\'abord',
    'Report the problem first',
  ),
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

  test('shopping-card-only n\'existe plus dans le catalogue', () {
    expect(ErrorCatalog.debugCodes, isNot(contains('shopping-card-only')));
  });

  test('shopping-negotiation-only n\'a jamais été ajouté', () {
    expect(
      ErrorCatalog.debugCodes,
      isNot(contains('shopping-negotiation-only')),
    );
  });

  for (final (code, titleFr, titleEn) in _expectedTitles) {
    test('$code : titre exact et message dédié en FR et EN', () {
      expect(ErrorCatalog.debugCodes, contains(code));
      // Ces deux-là relaient le detail du back : testés à part, ici le message
      // est vide pour lire le texte fixe.
      final error = ValidationException(
        const {
              'shopping-delivery-too-late',
              'shopping-too-heavy',
            }.contains(code)
            ? ''
            : 'brut',
        code: code,
      );

      final fr = ErrorCatalog.lookup(error, l10n: _fr);
      final en = ErrorCatalog.lookup(error, l10n: _en);

      expect(fr.title, titleFr);
      expect(en.title, titleEn);
      expect(fr.title, isNot(generic.title));
      expect(fr.message, isNotEmpty);
      expect(fr.message, isNot(generic.message));
      expect(en.message, isNot(genericEn.message));
      expect(en.message, isNot(fr.message));
      expect(fr.message, isNot(contains('\u2014')));
      expect(en.message, isNot(contains('\u2014')));
      // Le texte du catalogue est fixe : le `detail` brut n'est pas relayé.
      expect(fr.message, isNot('brut'));
    });
  }

  group('shopping-delivery-too-late', () {
    test('relaie le detail du back, avec le nombre de jours', () {
      const error = ValidationException(
        'Avancez la date de livraison d\'au moins 3 jours.',
        code: 'shopping-delivery-too-late',
      );

      final fr = ErrorCatalog.lookup(error, l10n: _fr);

      expect(fr.title, 'Livraison trop tardive');
      expect(fr.message, 'Avancez la date de livraison d\'au moins 3 jours.');
      expect(fr.message, contains('3 jours'));
    });

    test('relaie aussi le detail anglais du back', () {
      const error = ValidationException(
        'Move the delivery date forward by at least 3 days.',
        code: 'shopping-delivery-too-late',
      );

      expect(ErrorCatalog.lookup(error, l10n: _en).message, contains('3 days'));
    });

    test('sans detail : texte fixe du catalogue', () {
      const error = ValidationException('', code: 'shopping-delivery-too-late');

      final fr = ErrorCatalog.lookup(error, l10n: _fr);
      final en = ErrorCatalog.lookup(error, l10n: _en);

      expect(fr.message, _fr.errorShoppingDeliveryTooLateMessage);
      expect(en.message, _en.errorShoppingDeliveryTooLateMessage);
    });

    test('detail technique : texte fixe du catalogue', () {
      const error = ValidationException(
        'DioException [bad response]',
        code: 'shopping-delivery-too-late',
      );

      expect(
        ErrorCatalog.lookup(error, l10n: _fr).message,
        _fr.errorShoppingDeliveryTooLateMessage,
      );
    });
  });

  test('shopping-consent-locked : texte neutre', () {
    const error = ConflictException('x', code: 'shopping-consent-locked');

    expect(
      ErrorCatalog.lookup(error, l10n: _fr).message,
      "L'accord ne peut plus être modifié à ce stade.",
    );
    expect(
      ErrorCatalog.lookup(error, l10n: _en).message,
      'The agreement can no longer be changed at this stage.',
    );
  });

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

  group('messaging-muted : messagerie coupée par l équipe', () {
    test('sans détail : envoyer le prix sans message, en FR et en EN', () {
      const error = ForbiddenException('', 'messaging-muted');
      final fr = ErrorCatalog.lookup(error, l10n: _fr);
      expect(fr.title, 'Messagerie suspendue');
      expect(
        fr.message,
        'Votre messagerie est temporairement suspendue. Envoyez votre prix '
        'sans message.',
      );
      final en = ErrorCatalog.lookup(error, l10n: _en);
      expect(en.title, 'Messages suspended');
      expect(en.message, contains('without a message'));
    });

    test('même code pour un appel ou une question : le détail du serveur dit '
        'lequel, jamais « votre prix »', () {
      const error = ForbiddenException(
        'Votre messagerie est temporairement suspendue : vous ne pouvez pas '
            'appeler.',
        'messaging-muted',
      );
      expect(
        ErrorCatalog.lookup(error, l10n: _fr).message,
        endsWith('vous ne pouvez pas appeler.'),
      );
    });
  });

  test('feature-disabled : toujours « Fonction indisponible »', () {
    const error = NotFoundException(apiCode: 'feature-disabled');

    expect(
      ErrorCatalog.lookup(error, l10n: _fr).title,
      'Fonction indisponible',
    );
    expect(ErrorCatalog.lookup(error, l10n: _en).title, 'Feature unavailable');
  });
}
