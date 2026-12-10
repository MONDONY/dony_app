// Création d'un colis hors Yadony : refus du trajet (non éligible, limite) et
// fonction éteinte, en français et en anglais.
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _fr = lookupAppLocalizations(AppL10n.fr);
final _en = lookupAppLocalizations(AppL10n.en);

void main() {
  test(
    'external-parcel-trip-not-eligible : trajet qui ne peut pas en recevoir',
    () {
      const error = ValidationException(
        'x',
        code: 'external-parcel-trip-not-eligible',
      );

      final fr = ErrorCatalog.lookup(error, l10n: _fr);
      final en = ErrorCatalog.lookup(error, l10n: _en);

      expect(fr.title, 'Trajet non éligible');
      expect(fr.message, contains('ne peut pas recevoir de colis hors Yadony'));
      expect(fr.severity, ErrorSeverity.warning);
      expect(en.title, 'Trip not eligible');
      expect(en.message, contains('cannot take parcels outside Yadony'));
    },
  );

  test('external-parcel-trip-limit : plafond de colis par trajet', () {
    const error = ValidationException('x', code: 'external-parcel-trip-limit');

    expect(
      ErrorCatalog.lookup(error, l10n: _fr).title,
      'Trop de colis sur ce trajet',
    );
    expect(
      ErrorCatalog.lookup(error, l10n: _en).title,
      'Too many parcels on this trip',
    );
  });

  test('feature-disabled : fonction indisponible, jamais « introuvable »', () {
    const error = NotFoundException(apiCode: 'feature-disabled');

    final fr = ErrorCatalog.lookup(error, l10n: _fr);
    final en = ErrorCatalog.lookup(error, l10n: _en);

    expect(fr.title, 'Fonction indisponible');
    expect(fr.message, contains('pas disponible'));
    expect(fr.severity, ErrorSeverity.info);
    expect(en.title, 'Feature unavailable');
  });
}
