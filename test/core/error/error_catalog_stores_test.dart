import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

const _storeCodes = [
  'company-required',
  'store-limit-reached',
  'store-in-use',
  'store-hours-invalid',
  'store-phone-invalid',
  'store-timezone-invalid',
  'store-not-active',
  'store-required-for-storekeeper',
  'store-not-allowed-for-traveler',
  'company-member-exists',
  'invite-link-invalid',
  'invite-link-limit-reached',
  'invite-self',
  'kyc-required',
  'storekeeper-kyc-required',
  'wrong-store',
  'recipient-not-notifiable',
  'store-selection-conflict',
  'departure-store-locked',
  'arrival-store-locked',
  'stores-company-only',
  'no-arrival-store',
  'parcel-issue-forbidden',
  'parcel-issue-not-available',
  'parcel-issue-reason-invalid',
];

void main() {
  test('textes corrigés : destinataire, magasin utilisé, verrou d\'arrivée', () {
    NetworkException e(String c) => NetworkException('x', code: c);
    final fr = lookupAppLocalizations(AppL10n.fr);
    final en = lookupAppLocalizations(AppL10n.en);
    expect(
      ErrorCatalog.lookup(e('recipient-not-notifiable'), l10n: fr).message,
      'Ce destinataire ne peut pas être prévenu par WhatsApp depuis le magasin.',
    );
    expect(
      ErrorCatalog.lookup(e('store-in-use'), l10n: fr).message,
      contains('Archivez-le une fois ce trajet terminé'),
    );
    expect(
      ErrorCatalog.lookup(e('arrival-store-locked'), l10n: fr).message,
      'Un colis est déjà arrivé à ce magasin, vous ne pouvez plus le changer.',
    );
    expect(
      ErrorCatalog.lookup(e('arrival-store-locked'), l10n: en).message,
      contains('already arrived'),
    );
    expect(
      ErrorCatalog.lookup(e('recipient-not-notifiable'), l10n: en).message,
      contains('WhatsApp'),
    );
    expect(
      ErrorCatalog.lookup(e('store-in-use'), l10n: en).message,
      contains('ongoing trip'),
    );
  });

  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  test('error_catalog_has_all_store_codes_in_fr_and_en', () {
    for (final code in _storeCodes) {
      final error = NetworkException('technique', code: code);
      expect(ErrorCatalog.isKnown(error), isTrue, reason: code);
      final pFr = ErrorCatalog.lookup(error, l10n: fr);
      final pEn = ErrorCatalog.lookup(error, l10n: en);
      for (final p in [pFr, pEn]) {
        expect(p.title.trim(), isNotEmpty, reason: code);
        expect(p.message.trim(), isNotEmpty, reason: code);
        // Pas de code technique ni de tiret cadratin.
        expect(p.message, isNot(contains(code)), reason: code);
        expect('${p.title}${p.message}', isNot(contains('—')));
        expect('${p.title}${p.message}', isNot(contains('technique')));
      }
      expect(
        pFr.title != pEn.title || pFr.message != pEn.message,
        isTrue,
        reason: code,
      );
    }
  });

  test('error_catalog_has_team_codes_in_fr_and_en', () {
    for (final code in const [
      'company-member-self',
      'company-invitation-cooldown',
      'company-invitation-limit',
      'company-member-state',
      'company-member-not-found',
    ]) {
      final error = ConflictException('technique {0}', code: code);
      expect(ErrorCatalog.isKnown(error), isTrue, reason: code);
      final pFr = ErrorCatalog.lookup(error, l10n: fr);
      final pEn = ErrorCatalog.lookup(error, l10n: en);
      for (final p in [pFr, pEn]) {
        expect(p.title.trim(), isNotEmpty, reason: code);
        expect(p.message.trim(), isNotEmpty, reason: code);
        expect(p.message, isNot(contains(code)), reason: code);
        // Jamais le paramètre brut du back ({0}), ni tiret cadratin.
        expect('${p.title}${p.message}', isNot(contains('{')), reason: code);
        expect('${p.title}${p.message}', isNot(contains('—')));
        expect('${p.title}${p.message}', isNot(contains('technique')));
      }
      expect(pFr.message, isNot(pEn.message), reason: code);
    }
    expect(
      ErrorCatalog.lookup(
        const ConflictException('x', code: 'company-invitation-limit'),
        l10n: fr,
      ).message,
      contains('Attendez'),
    );
  });

  test('wrong_store_names_the_expected_store_when_known', () {
    const withName = ForbiddenException('x', 'wrong-store', {
      'expectedStoreName': 'Épicerie Awa',
    });
    expect(
      ErrorCatalog.lookup(withName, l10n: fr).message,
      contains('Épicerie Awa'),
    );
    expect(
      ErrorCatalog.lookup(withName, l10n: en).message,
      contains('Épicerie Awa'),
    );
    const without = ForbiddenException('x', 'wrong-store');
    expect(
      ErrorCatalog.lookup(without, l10n: fr).message,
      isNot(contains('null')),
    );
    const blank = ForbiddenException('x', 'wrong-store', {
      'expectedStoreName': '  ',
    });
    expect(
      ErrorCatalog.lookup(blank, l10n: fr).message,
      ErrorCatalog.lookup(without, l10n: fr).message,
    );
  });

  test('forbidden_exception_extensions_do_not_change_equality', () {
    expect(
      const ForbiddenException('x', 'wrong-store', {'a': 1}),
      const ForbiddenException('x', 'wrong-store'),
    );
  });
}
