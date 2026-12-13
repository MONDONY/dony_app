import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/publish_gate/bloc/publish_gate_cubit.dart';
import 'package:dony/features/publish_gate/bloc/publish_gate_state.dart';
import 'package:dony/features/publish_gate/data/models/publish_commitments.dart';
import 'package:dony/features/publish_gate/data/models/publish_draft_entry.dart';
import 'package:dony/features/publish_gate/data/repositories/publish_commitment_repository.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/form_draft_test_doubles.dart';
import 'publish_gate_fixtures.dart';

class _MockCommitments extends Mock implements PublishCommitmentRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockRequests extends Mock implements PackageRequestRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockTemplates extends Mock implements TripTemplateRepository {}

void main() {
  setUpAll(() => registerFallbackValue(PublishCommitmentRole.traveler));

  late _MockCommitments commitmentRepo;
  late _MockAnnouncements announcements;
  late _MockRequests requests;
  late _MockAnalytics analytics;
  late _MockTemplates templates;
  late FormDraftStore store;

  setUp(() {
    commitmentRepo = _MockCommitments();
    announcements = _MockAnnouncements();
    requests = _MockRequests();
    analytics = _MockAnalytics();
    templates = _MockTemplates();
    when(() => templates.getAll()).thenAnswer((_) async => const []);
    store = testFormDraftStore();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async =>
          (announcements: [tripFixture(status: 'ACTIVE')], totalElements: 1),
    );
    when(() => requests.findMine(size: any(named: 'size'))).thenAnswer(
      (_) async => PackageRequestPage(
        content: [requestFixture(status: PackageRequestStatus.open)],
        totalElements: 1,
        page: 0,
        size: 50,
      ),
    );
    when(() => commitmentRepo.accept(any(), any())).thenAnswer((_) async {});
  });

  PublishGateCubit build(PublishCommitmentRole role) => PublishGateCubit(
    role: role,
    commitments: commitmentRepo,
    drafts: store,
    announcements: announcements,
    packageRequests: requests,
    templates: templates,
    analytics: analytics,
  );

  group('identité non vérifiée : plus aucun blocage', () {
    // L'identité se vérifie au clic sur « Publier » (PublishKycGateCubit) :
    // l'aiguillage ne la lit plus du tout.
    test('engagements déjà acceptés : brouillons puis formulaire, sans écran '
        'des engagements', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(travelerRequired: false));
      final cubit = build(PublishCommitmentRole.traveler);
      final statuses = <PublishGateStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));
      await cubit.start();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(statuses, [
        PublishGateStatus.loading,
        PublishGateStatus.loading,
        PublishGateStatus.checkingDrafts,
        PublishGateStatus.ready,
      ]);
      expect(cubit.state.introShown, isFalse);
      await cubit.close();
    });

    test('engagements à accepter : écran des engagements, puis formulaire '
        'après acceptation, sans étape d\'identité', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      final cubit = build(PublishCommitmentRole.sender);
      await cubit.start();
      expect(cubit.state.status, PublishGateStatus.intro);
      cubit.setChecked(true);
      await cubit.accept();
      expect(cubit.state.status, PublishGateStatus.ready);
      await cubit.close();
    });
  });

  group('limite mensuelle de trajets (voyageur)', () {
    // Enregistrer un brouillon n'est jamais bloqué : le gate ne lit plus le
    // droit de publier, seul le clic sur « Publier » est refusé (403).
    test('start() ne bloque jamais : engagements puis formulaire, même à la '
        'limite', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      final cubit = build(PublishCommitmentRole.traveler);
      final statuses = <PublishGateStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));

      await cubit.start();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(cubit.state.status, PublishGateStatus.intro);
      expect(cubit.state.commitmentRequired, isTrue);
      expect(
        PublishGateStatus.values.map((s) => s.name),
        isNot(contains('blocked')),
      );
      verify(() => commitmentRepo.fetch()).called(1);
    });

    test('engagements déjà acceptés : prêt pour le formulaire', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(travelerRequired: false));
      final cubit = build(PublishCommitmentRole.traveler);

      await cubit.start();

      expect(cubit.state.status, PublishGateStatus.ready);
    });
  });

  group('start', () {
    test('déjà accepté et vérifié : écran sauté, aucun brouillon', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(travelerRequired: false));
      final cubit = build(PublishCommitmentRole.traveler);

      await cubit.start();

      expect(cubit.state.status, PublishGateStatus.ready);
      expect(cubit.state.introShown, isFalse);
      expect(cubit.state.drafts, isEmpty);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.publishDraftsSheetShown,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('à accepter : écran des engagements', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      final cubit = build(PublishCommitmentRole.sender);

      await cubit.start();

      expect(cubit.state.status, PublishGateStatus.intro);
      expect(cubit.state.commitmentRequired, isTrue);
      expect(cubit.state.version, '2026-10');
      expect(cubit.state.introShown, isTrue);
    });

    test('accepté, identité non vérifiée : écran sauté, formulaire', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(travelerRequired: false));
      final cubit = build(PublishCommitmentRole.traveler);

      await cubit.start();

      expect(cubit.state.status, PublishGateStatus.ready);
      expect(cubit.state.commitmentRequired, isFalse);
      expect(cubit.state.introShown, isFalse);
    });

    test(
      'engagements illisibles (hors ligne) : écran, accord requis',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenThrow(const NetworkException('x'));
        final cubit = build(PublishCommitmentRole.traveler);

        await cubit.start();

        expect(cubit.state.status, PublishGateStatus.intro);
        expect(cubit.state.commitmentRequired, isTrue);
        expect(cubit.state.version, isNull);
      },
    );
  });

  group('accept', () {
    test('case non cochée : rien n\'est envoyé', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      final cubit = build(PublishCommitmentRole.traveler);
      await cubit.start();

      await cubit.accept();

      verifyNever(() => commitmentRepo.accept(any(), any()));
      expect(cubit.state.status, PublishGateStatus.intro);
    });

    test('cochée : acceptation envoyée, tracée, puis brouillons', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      final cubit = build(PublishCommitmentRole.traveler);
      await cubit.start();

      cubit.setChecked(true);
      await cubit.accept();

      verify(
        () => commitmentRepo.accept(PublishCommitmentRole.traveler, '2026-10'),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishCommitmentAccepted,
          properties: {'role': 'traveler'},
        ),
      ).called(1);
      expect(cubit.state.status, PublishGateStatus.ready);
      expect(cubit.state.commitmentRequired, isFalse);
      expect(cubit.state.introShown, isTrue);
    });

    test('version inconnue (lecture ratée) : relue avant l\'envoi', () async {
      var calls = 0;
      when(() => commitmentRepo.fetch()).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const NetworkException('x');
        return commitments(version: '2026-11');
      });
      final cubit = build(PublishCommitmentRole.sender);
      await cubit.start();

      cubit.setChecked(true);
      await cubit.accept();

      verify(
        () => commitmentRepo.accept(PublishCommitmentRole.sender, '2026-11'),
      ).called(1);
    });

    test(
      'version périmée (409) : case décochée, nouvelle version, erreur',
      () async {
        var calls = 0;
        when(() => commitmentRepo.fetch()).thenAnswer((_) async {
          calls++;
          return commitments(version: calls == 1 ? '2026-10' : '2026-12');
        });
        when(() => commitmentRepo.accept(any(), '2026-10')).thenThrow(
          const ConflictException('x', code: 'publish-commitment-outdated'),
        );
        final cubit = build(PublishCommitmentRole.traveler);
        await cubit.start();

        cubit.setChecked(true);
        await cubit.accept();

        expect(cubit.state.status, PublishGateStatus.intro);
        expect(cubit.state.checked, isFalse);
        expect(cubit.state.version, '2026-12');
        expect(cubit.state.error, PublishGateError.outdated);
        expect(cubit.state.errorSeq, 1);
      },
    );

    test('409 puis relecture impossible : version vidée', () async {
      var calls = 0;
      when(() => commitmentRepo.fetch()).thenAnswer((_) async {
        calls++;
        if (calls > 1) throw const NetworkException('x');
        return commitments();
      });
      when(() => commitmentRepo.accept(any(), any())).thenThrow(
        const ConflictException('x', code: 'publish-commitment-outdated'),
      );
      final cubit = build(PublishCommitmentRole.traveler);
      await cubit.start();
      cubit.setChecked(true);

      await cubit.accept();

      expect(cubit.state.version, isNull);
      expect(cubit.state.error, PublishGateError.outdated);
    });

    test('autre erreur serveur : écran conservé, erreur', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      when(
        () => commitmentRepo.accept(any(), any()),
      ).thenThrow(const ServerException('boom'));
      final cubit = build(PublishCommitmentRole.traveler);
      await cubit.start();
      cubit.setChecked(true);

      await cubit.accept();

      expect(cubit.state.status, PublishGateStatus.intro);
      expect(cubit.state.checked, isTrue);
      expect(cubit.state.error, PublishGateError.acceptFailed);
    });

    test('back antérieur (404) : on laisse publier, rien de tracé', () async {
      when(() => commitmentRepo.fetch()).thenThrow(const NotFoundException());
      final cubit = build(PublishCommitmentRole.traveler);
      await cubit.start();
      cubit.setChecked(true);

      await cubit.accept();

      expect(cubit.state.status, PublishGateStatus.ready);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.publishCommitmentAccepted,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('erreur non typée : écran conservé, erreur', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      when(
        () => commitmentRepo.accept(any(), any()),
      ).thenThrow(StateError('x'));
      final cubit = build(PublishCommitmentRole.traveler);
      await cubit.start();
      cubit.setChecked(true);

      await cubit.accept();

      expect(cubit.state.error, PublishGateError.acceptFailed);
    });

    test(
      'déjà accepté : « Continuer » mène aux brouillons sans rien envoyer',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenAnswer((_) async => commitments(travelerRequired: false));
        final cubit = build(PublishCommitmentRole.traveler);
        await cubit.start();

        await cubit.accept();

        verifyNever(() => commitmentRepo.accept(any(), any()));
        expect(cubit.state.status, PublishGateStatus.ready);
      },
    );
  });

  group('liste des engagements lue jusqu\'en bas', () {
    test(
      'markListRead débloque la case, une seule fois, et mesure le rôle',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenAnswer((_) async => commitments());
        final cubit = build(PublishCommitmentRole.traveler);
        await cubit.start();
        expect(cubit.state.listRead, isFalse);

        cubit.markListRead();
        cubit.markListRead();

        expect(cubit.state.listRead, isTrue);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.publishCommitmentsListRead,
            properties: {'role': 'traveler'},
          ),
        ).called(1);
        await cubit.close();
      },
    );

    test('expéditeur : le rôle mesuré est sender', () async {
      when(() => commitmentRepo.fetch()).thenAnswer((_) async => commitments());
      final cubit = build(PublishCommitmentRole.sender);
      await cubit.start();

      cubit.markListRead();

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishCommitmentsListRead,
          properties: {'role': 'sender'},
        ),
      ).called(1);
      await cubit.close();
    });

    test(
      'avant l\'écran des engagements : rien (engagements déjà acceptés)',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenAnswer((_) async => commitments(travelerRequired: false));
        final cubit = build(PublishCommitmentRole.traveler);
        await cubit.start();

        cubit.markListRead();

        expect(cubit.state.listRead, isFalse);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.publishCommitmentsListRead,
            properties: any(named: 'properties'),
          ),
        );
        await cubit.close();
      },
    );
  });

  group('brouillons', () {
    test(
      'voyageur : brouillon local d\'abord, puis DRAFT serveur récents',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenAnswer((_) async => commitments(travelerRequired: false));
        await store.save(FormDraftKind.trip, {
          'step': 1,
          'departureCity': 'Marseille',
          'arrivalCity': 'Douala',
        });
        when(() => announcements.getMyAnnouncements()).thenAnswer(
          (_) async => (
            announcements: [
              tripFixture(id: 'old', updatedAt: DateTime.utc(2026, 9)),
              tripFixture(id: 'actif', status: 'ACTIVE'),
              for (var i = 0; i < 6; i++)
                tripFixture(
                  id: 'd$i',
                  updatedAt: DateTime.utc(2026, 10, 2 + i),
                ),
            ],
            totalElements: 8,
          ),
        );
        final cubit = build(PublishCommitmentRole.traveler);

        await cubit.start();

        final drafts = cubit.state.drafts;
        expect(drafts.first, isA<LocalPublishDraft>());
        expect(drafts.first.departureCity, 'Marseille');
        expect(drafts.first.arrivalCity, 'Douala');
        final server = drafts.skip(1).cast<ServerTripDraft>().toList();
        expect(server, hasLength(PublishGateCubit.maxServerDrafts));
        expect(server.first.announcement.id, 'd5');
        expect(server.first.departureCity, 'Paris');
        expect(server.first.date, DateTime(2026, 11, 20));
        expect(server.map((d) => d.announcement.id), isNot(contains('actif')));
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.publishDraftsSheetShown,
            properties: {
              'role': 'traveler',
              'local': true,
              'server_count': 5,
              'template_count': 0,
            },
          ),
        ).called(1);
      },
    );

    test('expéditeur : brouillon local et demandes DRAFT', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(senderRequired: false));
      await store.save(FormDraftKind.packageRequest, {
        'step': 0,
        'departureCity': 'Paris',
        'desiredDate': '2030-01-02',
      });
      when(() => requests.findMine(size: any(named: 'size'))).thenAnswer(
        (_) async => PackageRequestPage(
          content: [
            requestFixture(id: 'r1'),
            requestFixture(id: 'r2', status: PackageRequestStatus.open),
          ],
          totalElements: 2,
          page: 0,
          size: 50,
        ),
      );
      final cubit = build(PublishCommitmentRole.sender);

      await cubit.start();

      final drafts = cubit.state.drafts;
      expect(drafts, hasLength(2));
      final local = drafts.first as LocalPublishDraft;
      expect(local.date, DateTime(2030, 1, 2));
      expect(local.arrivalCity, isNull);
      final server = drafts.last as ServerRequestDraft;
      expect(server.request.id, 'r1');
      expect(server.arrivalCity, 'Abidjan');
      expect(server.date, DateTime(2026, 11, 15));
    });

    test(
      'brouillons serveur indisponibles : liste vide, pas d\'échec',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenAnswer((_) async => commitments(travelerRequired: false));
        when(
          () => announcements.getMyAnnouncements(),
        ).thenThrow(const NetworkException('x'));
        final cubit = build(PublishCommitmentRole.traveler);

        await cubit.start();

        expect(cubit.state.status, PublishGateStatus.ready);
        expect(cubit.state.drafts, isEmpty);
      },
    );
  });

  test('trackChoice : choix et ancienneté du brouillon local', () async {
    final cubit = build(PublishCommitmentRole.traveler);
    final local = LocalPublishDraft(
      draft: StoredFormDraft(data: const {'step': 2}, savedAt: DateTime.now()),
    );

    cubit
      ..trackChoice(PublishDraftChoice.local, entry: local)
      ..trackChoice(PublishDraftChoice.createNew);

    verify(
      () => analytics.logEvent(
        AnalyticsEvents.publishDraftChosen,
        properties: {
          'role': 'traveler',
          'choice': 'local',
          'step': 2,
          'age_days': 0,
        },
      ),
    ).called(1);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.publishDraftChosen,
        properties: {'role': 'traveler', 'choice': 'new'},
      ),
    ).called(1);
    expect(local.props, isNotEmpty);
  });

  test('trackChoice : brouillon en six écrans mesuré dans la numérotation '
      'actuelle', () {
    final cubit = build(PublishCommitmentRole.traveler);
    final old = LocalPublishDraft(
      draft: StoredFormDraft(
        // Ancien écran 4 « kilos et prix » : écran des kilos (index 4).
        data: const {'step': 3, 'wizard': true},
        savedAt: DateTime.now(),
      ),
    );
    final current = LocalPublishDraft(
      draft: StoredFormDraft(
        data: const {'step': 6, 'wizard': true, 'wizardVersion': 2},
        savedAt: DateTime.now(),
      ),
    );

    cubit
      ..trackChoice(PublishDraftChoice.local, entry: old)
      ..trackChoice(PublishDraftChoice.local, entry: current);

    for (final step in [4, 6]) {
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishDraftChosen,
          properties: {
            'role': 'traveler',
            'choice': 'local',
            'step': step,
            'age_days': 0,
          },
        ),
      ).called(1);
    }
  });

  group('trajets récurrents et modèles', () {
    test('groupTripDrafts : une série de brouillons tient sur une ligne', () {
      final entries = PublishGateCubit.groupTripDrafts([
        tripFixture(id: 'solo', updatedAt: DateTime.utc(2026, 10)),
        tripFixture(
          id: 's2',
          seriesId: 'serie',
          departureDate: DateTime(2026, 12, 4),
          updatedAt: DateTime.utc(2026, 10, 3),
        ),
        tripFixture(
          id: 's1',
          seriesId: 'serie',
          departureDate: DateTime(2026, 11, 27),
          updatedAt: DateTime.utc(2026, 10, 2),
        ),
        tripFixture(
          id: 'alone-in-series',
          seriesId: 'autre',
          updatedAt: DateTime.utc(2026, 9, 30),
        ),
      ]);

      expect(entries, hasLength(3));
      final series = entries.first as ServerTripDraftSeries;
      expect(series.announcements.map((a) => a.id), ['s1', 's2']);
      expect(series.date, DateTime(2026, 11, 27));
      expect(series.departureCity, 'Paris');
      expect(series.arrivalCity, 'Dakar');
      expect(series.props, ['s1', 's2']);
      expect((entries[1] as ServerTripDraft).announcement.id, 'solo');
      expect(
        (entries[2] as ServerTripDraft).announcement.id,
        'alone-in-series',
      );
    });

    test('voyageur : les modèles sont proposés, même sans brouillon', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(travelerRequired: false));
      when(
        () => templates.getAll(),
      ).thenAnswer((_) async => [templateFixture()]);
      final cubit = build(PublishCommitmentRole.traveler);

      await cubit.start();

      expect(cubit.state.drafts, isEmpty);
      expect(cubit.state.templates.single.id, templateFixture().id);
      expect(cubit.state.hasChoices, isTrue);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishDraftsSheetShown,
          properties: {
            'role': 'traveler',
            'local': false,
            'server_count': 0,
            'template_count': 1,
          },
        ),
      ).called(1);
    });

    test(
      'modèles illisibles : rien de proposé, la publication reste ouverte',
      () async {
        when(
          () => commitmentRepo.fetch(),
        ).thenAnswer((_) async => commitments(travelerRequired: false));
        when(
          () => templates.getAll(),
        ).thenThrow(const NetworkException('offline'));
        final cubit = build(PublishCommitmentRole.traveler);

        await cubit.start();

        expect(cubit.state.status, PublishGateStatus.ready);
        expect(cubit.state.hasChoices, isFalse);
      },
    );

    test('expéditeur : les modèles de trajet ne sont pas lus', () async {
      when(
        () => commitmentRepo.fetch(),
      ).thenAnswer((_) async => commitments(senderRequired: false));
      final cubit = build(PublishCommitmentRole.sender);

      await cubit.start();

      verifyNever(() => templates.getAll());
      expect(cubit.state.templates, isEmpty);
    });

    test('trackChoice : série et modèle', () {
      build(PublishCommitmentRole.traveler)
        ..trackChoice(PublishDraftChoice.series)
        ..trackChoice(PublishDraftChoice.template);

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishDraftChosen,
          properties: {'role': 'traveler', 'choice': 'series'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishDraftChosen,
          properties: {'role': 'traveler', 'choice': 'template'},
        ),
      ).called(1);
    });
  });

  test('PublishGateState.copyWith garde l\'erreur sans bumpError', () {
    const s = PublishGateState(error: PublishGateError.outdated, errorSeq: 3);
    final next = s.copyWith(checked: true);
    expect(next.error, PublishGateError.outdated);
    expect(next.errorSeq, 3);
    expect(
      s
          .copyWith(error: PublishGateError.acceptFailed, bumpError: true)
          .errorSeq,
      4,
    );
  });
}
