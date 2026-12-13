// Limite de créations de compte par IP : 429 `too-many-registrations`.
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _fr = lookupAppLocalizations(AppL10n.fr);
final _en = lookupAppLocalizations(AppL10n.en);

void main() {
  test('durée arrondie à la minute supérieure, en français', () {
    const error = RateLimitException('x', 'too-many-registrations', 1800);

    final p = ErrorCatalog.lookup(error, l10n: _fr);

    expect(p.title, 'Trop de créations de compte');
    expect(
      p.message,
      'Trop de créations de compte depuis ce réseau. Réessayez dans 30 '
      'minutes, ou connectez-vous si vous avez déjà un compte.',
    );
    expect(p.severity, ErrorSeverity.warning);
  });

  test('durée en anglais, 61 s arrondi à 2 minutes', () {
    const error = RateLimitException('x', 'too-many-registrations', 61);

    final p = ErrorCatalog.lookup(error, l10n: _en);

    expect(p.title, 'Too many sign-ups');
    expect(p.message, contains('Try again in 2 minutes'));
    expect(p.message, contains('sign in if you already have an account'));
  });

  test('une minute au singulier', () {
    const error = RateLimitException('x', 'too-many-registrations', 20);

    expect(
      ErrorCatalog.lookup(error, l10n: _fr).message,
      contains('dans 1 minute,'),
    );
    expect(
      ErrorCatalog.lookup(error, l10n: _en).message,
      contains('1 minute,'),
    );
  });

  test('sans durée ou durée nulle : message sans durée', () {
    for (final error in const [
      RateLimitException('x', 'too-many-registrations'),
      RateLimitException('x', 'too-many-registrations', 0),
    ]) {
      final fr = ErrorCatalog.lookup(error, l10n: _fr).message;
      final en = ErrorCatalog.lookup(error, l10n: _en).message;
      expect(fr, contains('Réessayez un peu plus tard'));
      expect(fr, isNot(contains('minute')));
      expect(en, contains('try again a little later'));
    }
  });

  test('un autre 429 garde le message générique', () {
    final p = ErrorCatalog.lookup(
      const RateLimitException('x', null, 600),
      l10n: _fr,
    );
    expect(p.title, 'Trop de requêtes');
  });
}
