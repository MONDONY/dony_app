import 'package:dony/features/company_stores/bloc/store_hours_draft.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _monday = 'monday';
const _tuesday = 'tuesday';
const _sunday = 'sunday';

void main() {
  group('initial', () {
    test('lundi au samedi, 8h à 18h, mêmes horaires', () {
      final draft = StoreHoursDraft.initial();
      expect(draft.sameEveryDay, isTrue);
      expect(draft.openDays, {
        'monday',
        'tuesday',
        'wednesday',
        'thursday',
        'friday',
        'saturday',
      });
      expect(draft.rangesFor(_monday), const [HoursRange(480, 1080)]);
      expect(draft.validate(), isEmpty);
    });
  });

  group('toModel', () {
    test('sept jours, jour fermé vide, minuit écrit 00:00', () {
      final draft = StoreHoursDraft.initial()
          .withRange(index: 0, open: 600, close: 1440)
          .toggleDay(_tuesday);
      final json = draft.toModel().toJson();
      expect(json.keys, StoreHoursModel.dayKeys);
      expect(json['monday'], [
        {'open': '10:00', 'close': '00:00'},
      ]);
      expect(json['tuesday'], isEmpty);
      expect(json['sunday'], isEmpty);
    });

    test('plages triées par heure d’ouverture', () {
      final draft = StoreHoursDraft.initial()
          .withRange(index: 0, open: 840, close: 1080)
          .addRange()
          .withRange(index: 1, open: 480, close: 720);
      expect(draft.toModel().rangesFor(_monday), const [
        StoreHoursRange(open: '08:00', close: '12:00'),
        StoreHoursRange(open: '14:00', close: '18:00'),
      ]);
    });
  });

  group('fromModel', () {
    test(
      'mêmes plages sur tous les jours ouverts : mode « mêmes horaires »',
      () {
        final model = StoreHoursModel.fromJson({
          'monday': [
            {'open': '09:00', 'close': '12:30'},
            {'open': '14:00', 'close': '00:00'},
          ],
          'friday': [
            {'open': '09:00', 'close': '12:30'},
            {'open': '14:00', 'close': '24:00'},
          ],
        });
        final draft = StoreHoursDraft.fromModel(model);
        expect(draft.sameEveryDay, isTrue);
        expect(draft.openDays, {'monday', 'friday'});
        expect(draft.common, const [
          HoursRange(540, 750),
          HoursRange(840, 1440),
        ]);
        expect(draft.toModel(), StoreHoursDraft.fromModel(model).toModel());
      },
    );

    test('plages différentes : mode jour par jour, rien de perdu', () {
      final model = StoreHoursModel.fromJson({
        'monday': [
          {'open': '08:00', 'close': '18:00'},
        ],
        'sunday': [
          {'open': '10:00', 'close': '13:00'},
        ],
      });
      final draft = StoreHoursDraft.fromModel(model);
      expect(draft.sameEveryDay, isFalse);
      expect(draft.rangesFor(_sunday), const [HoursRange(600, 780)]);
      expect(draft.toModel(), model);
    });

    test('tout fermé : aucun jour ouvert, horaires par défaut proposés', () {
      final draft = StoreHoursDraft.fromModel(const StoreHoursModel());
      expect(draft.openDays, isEmpty);
      expect(draft.common, const [HoursRange(480, 1080)]);
    });
  });

  group('jour par jour', () {
    test('passer en jour par jour copie les horaires communs', () {
      final draft = StoreHoursDraft.initial().withSameEveryDay(false);
      expect(draft.rangesFor(_tuesday), const [HoursRange(480, 1080)]);
      final edited = draft.withRange(day: _tuesday, index: 0, close: 1200);
      expect(edited.rangesFor(_tuesday), const [HoursRange(480, 1200)]);
      expect(edited.rangesFor(_monday), const [HoursRange(480, 1080)]);
    });

    test('revenir aux mêmes horaires reprend ceux du premier jour ouvert', () {
      final draft = StoreHoursDraft.initial()
          .withSameEveryDay(false)
          .withRange(day: _monday, index: 0, open: 420)
          .withSameEveryDay(true);
      expect(draft.rangesFor(_sunday), const [HoursRange(420, 1080)]);
    });
  });

  group('plages', () {
    test('ajouter : la journée est coupée pour la pause de midi', () {
      final draft = StoreHoursDraft.initial().addRange();
      expect(draft.rangesFor(_monday), const [
        HoursRange(480, 720),
        HoursRange(840, 1080),
      ]);
      expect(draft.validate(), isEmpty);
    });

    test(
      'ajouter sans pause de midi possible : une plage après la dernière',
      () {
        final draft = StoreHoursDraft.initial()
            .withRange(index: 0, open: 840, close: 1080)
            .addRange();
        expect(draft.rangesFor(_monday), const [
          HoursRange(840, 1080),
          HoursRange(1140, 1320),
        ]);
      },
    );

    test('trois plages au plus : la quatrième n’est pas ajoutée', () {
      var draft = StoreHoursDraft.initial();
      draft = draft.addRange().addRange();
      expect(draft.rangesFor(_monday), hasLength(3));
      expect(draft.canAddRange(), isFalse);
      expect(draft.addRange().rangesFor(_monday), hasLength(3));
    });

    test('retirer une plage, jamais la dernière', () {
      final draft = StoreHoursDraft.initial().addRange();
      expect(draft.removeRange(index: 1).rangesFor(_monday), hasLength(1));
      expect(
        draft.removeRange(index: 1).removeRange(index: 0).rangesFor(_monday),
        hasLength(1),
      );
    });
  });

  group('create_validates_hours_before_sending : validate', () {
    test('ouverture après la fermeture', () {
      final draft = StoreHoursDraft.initial().withRange(
        index: 0,
        open: 1080,
        close: 480,
      );
      expect(draft.validate(), const [
        HoursIssue(HoursIssueKind.openNotBeforeClose),
      ]);
    });

    test('ouverture égale à la fermeture', () {
      final draft = StoreHoursDraft.initial().withRange(
        index: 0,
        open: 600,
        close: 600,
      );
      expect(draft.validate(), const [
        HoursIssue(HoursIssueKind.openNotBeforeClose),
      ]);
    });

    test('chevauchement refusé, plages qui se touchent acceptées', () {
      final overlap = StoreHoursDraft.initial()
          .withRange(index: 0, open: 480, close: 780)
          .addRange()
          .withRange(index: 1, open: 720, close: 1080);
      expect(overlap.validate(), const [HoursIssue(HoursIssueKind.overlap)]);

      final touching = overlap.withRange(index: 1, open: 780);
      expect(touching.validate(), isEmpty);
    });

    test('plus de 3 plages venues d’ailleurs : refusé', () {
      const ranges = [
        HoursRange(0, 60),
        HoursRange(60, 120),
        HoursRange(120, 180),
        HoursRange(180, 240),
      ];
      const draft = StoreHoursDraft(
        openDays: {_monday},
        sameEveryDay: false,
        common: [HoursRange(480, 1080)],
        perDay: {_monday: ranges},
      );
      expect(draft.validate(), const [
        HoursIssue(HoursIssueKind.tooManyRanges, _monday),
      ]);
    });

    test('jour par jour : le problème nomme le jour', () {
      final draft = StoreHoursDraft.initial()
          .withSameEveryDay(false)
          .withRange(day: _tuesday, index: 0, open: 1200, close: 600);
      expect(draft.validate(), const [
        HoursIssue(HoursIssueKind.openNotBeforeClose, _tuesday),
      ]);
    });

    test('aucun jour ouvert', () {
      var draft = StoreHoursDraft.initial();
      for (final day in draft.openDays.toList()) {
        draft = draft.toggleDay(day);
      }
      expect(draft.validate(), const [HoursIssue(HoursIssueKind.noOpenDay)]);
    });
  });

  group('heures', () {
    test('parse et format, minuit de fin', () {
      expect(parseHoursTime('08:30'), 510);
      expect(parseHoursTime('00:00', isClose: true), 1440);
      expect(parseHoursTime('24:00', isClose: true), 1440);
      expect(parseHoursTime('00:00'), 0);
      expect(parseHoursTime('bad'), isNull);
      expect(formatHoursTime(510), '08:30');
      expect(formatHoursTime(1440), '00:00');
    });
  });
}
