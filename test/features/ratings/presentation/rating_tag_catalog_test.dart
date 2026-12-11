import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/rating_tag_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  // Source de vérité : RatingTag.java du back (yadony-back #833).
  const expected = <RaterRole, ({List<String> good, List<String> bad})>{
    RaterRole.traveler: (
      good: [
        'ON_TIME',
        'PARCEL_AS_DESCRIBED',
        'WELL_PACKED',
        'REACHABLE',
        'PLEASANT',
      ],
      bad: [
        'NO_SHOW',
        'PARCEL_NOT_AS_DESCRIBED',
        'BADLY_PACKED',
        'UNREACHABLE',
        'VERY_LATE',
        'BEHAVIOUR',
      ],
    ),
    RaterRole.sender: (
      good: [
        'ON_TIME',
        'GOOD_CONDITION',
        'REACHABLE',
        'KEPT_INFORMED',
        'PLEASANT',
      ],
      bad: [
        'PARCEL_DAMAGED',
        'NOT_DELIVERED',
        'VERY_LATE',
        'UNREACHABLE',
        'NO_NEWS',
        'BEHAVIOUR',
      ],
    ),
  };

  group('ratingTagOptions', () {
    test('les listes rendues ne sont pas modifiables', () {
      for (final role in RaterRole.values) {
        for (final negative in [true, false]) {
          expect(
            () => ratingTagOptions(role, negative: negative).clear(),
            throwsUnsupportedError,
          );
        }
      }
    });

    for (final role in RaterRole.values) {
      test('${role.name} : codes positifs du back, dans l\'ordre', () {
        final codes = ratingTagOptions(
          role,
          negative: false,
        ).map((o) => o.code).toList();
        expect(codes, expected[role]!.good);
      });

      test('${role.name} : codes négatifs du back, dans l\'ordre', () {
        final codes = ratingTagOptions(
          role,
          negative: true,
        ).map((o) => o.code).toList();
        expect(codes, expected[role]!.bad);
      });

      test('${role.name} : chaque case a un libellé FR et EN sans tiret', () {
        final all = [
          ...ratingTagOptions(role, negative: false),
          ...ratingTagOptions(role, negative: true),
        ];
        for (final l in [fr, en]) {
          final labels = all.map((o) => o.label(l)).toList();
          for (final label in labels) {
            expect(label.trim(), isNotEmpty);
            expect(label, isNot(contains('—')));
          }
          expect(
            labels.toSet().length,
            labels.length,
            reason: 'libellés uniques',
          );
        }
      });

      test('${role.name} : le drapeau negative suit la liste demandée', () {
        expect(
          ratingTagOptions(role, negative: false).every((o) => !o.negative),
          isTrue,
        );
        expect(
          ratingTagOptions(role, negative: true).every((o) => o.negative),
          isTrue,
        );
      });
    }

    test('libellés FR voyageur vers expéditeur', () {
      expect(
        ratingTagOptions(
          RaterRole.traveler,
          negative: false,
        ).map((o) => o.label(fr)).toList(),
        ['ponctuel', 'colis conforme', 'bien emballé', 'joignable', 'agréable'],
      );
      expect(
        ratingTagOptions(
          RaterRole.traveler,
          negative: true,
        ).map((o) => o.label(fr)).toList(),
        [
          'absent au rendez-vous',
          'colis non conforme',
          'mal emballé',
          'injoignable',
          'gros retard',
          'comportement',
        ],
      );
    });

    test('libellés FR expéditeur vers voyageur', () {
      expect(
        ratingTagOptions(
          RaterRole.sender,
          negative: false,
        ).map((o) => o.label(fr)).toList(),
        [
          'à l\'heure',
          'colis en bon état',
          'joignable',
          'm\'a tenu au courant',
          'agréable',
        ],
      );
      expect(
        ratingTagOptions(
          RaterRole.sender,
          negative: true,
        ).map((o) => o.label(fr)).toList(),
        [
          'colis abîmé',
          'colis pas livré',
          'gros retard',
          'injoignable',
          'pas de nouvelles',
          'comportement',
        ],
      );
    });
  });
}
