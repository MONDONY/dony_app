// Codes du « Voyageur du trajet » : textes du catalogue, et repli neutre du
// plafond de la semaine, qui sert aussi au voyageur ordinaire (round 1).
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _fr = lookupAppLocalizations(AppL10n.fr);
final _en = lookupAppLocalizations(AppL10n.en);

void main() {
  test('weekly-limit-reached sans texte du serveur : repli neutre', () {
    const error = ForbiddenException('', 'weekly-limit-reached');
    expect(
      ErrorCatalog.lookup(error, l10n: _fr).message,
      'Limite de trajets de la semaine atteinte.',
    );
    expect(
      ErrorCatalog.lookup(error, l10n: _en).message,
      'Weekly trip limit reached.',
    );
  });

  test('weekly-limit-reached avec le texte traduit du serveur : il prime', () {
    const error = ForbiddenException(
      'Ce voyageur a déjà 3 trajets cette semaine.',
      'weekly-limit-reached',
    );
    expect(
      ErrorCatalog.lookup(error, l10n: _fr).message,
      'Ce voyageur a déjà 3 trajets cette semaine.',
    );
  });

  test('codes du voyageur du trajet : chacun son texte', () {
    for (final code in [
      'trip-already-started',
      'carrier-locked-parcel-remitted',
      'carrier-not-member',
      'carrier-kyc-required',
      'not-a-company',
    ]) {
      expect(
        ErrorCatalog.isKnown(ConflictException('x', code: code)),
        isTrue,
        reason: code,
      );
    }
  });
}
