import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/design/widgets/dony_snackbar.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/ratings/bloc/rating_queue_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_queue_event.dart';
import 'package:dony/features/ratings/bloc/rating_queue_state.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:dony/features/ratings/presentation/screens/rating_queue_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/mock_analytics_backend.dart';

class _MockQueueBloc extends MockBloc<RatingQueueEvent, RatingQueueState>
    implements RatingQueueBloc {}

class _MockRepo extends Mock implements RatingQueueRepository {}

/// Le nom le plus long des fixtures : sert au test de largeur à 360 dp.
const _longName = 'Marie-Christelle Ndiaye-Fall';

RatingRequest _request(
  String id, {
  String name = 'Fatou Diop',
  RaterRole role = RaterRole.sender,
  bool verified = true,
  List<String> bidIds = const ['bid-a', 'bid-b'],
}) => RatingRequest(
  id: id,
  raterRole: role,
  otherPartyId: 'u-$id',
  otherPartyName: name,
  identityVerified: verified,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime.utc(2026, 12, 12),
  parcelCount: 3,
  totalWeightKg: 8,
  lastDeliveredAt: DateTime.utc(2026, 12, 14),
  expiresAt: DateTime.utc(2026, 12, 28),
  bidIds: bidIds,
);

final _fatou = _request('r1');
final _moussa = _request('r2', name: 'Moussa Sow');

void main() {
  setUpAll(() {
    registerFallbackValue(const RatingQueueSnoozed());
  });

  setUp(DonySnackbar.clearDedup);

  /// Monte l'écran derrière une page d'accueil, pour vérifier la fermeture,
  /// avec la route du signalement d'incident.
  Future<List<Object?>> pumpScreen(
    WidgetTester tester,
    RatingQueueBloc bloc, {
    Locale locale = AppL10n.fr,
    bool atRoot = false,
  }) async {
    final incidentExtras = <Object?>[];
    final router = GoRouter(
      initialLocation: atRoot ? '/ratings/pending' : '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('accueil-test')),
        ),
        GoRoute(
          path: '/ratings/pending',
          builder: (_, _) => BlocProvider<RatingQueueBloc>.value(
            value: bloc,
            child: const RatingQueueScreen(focusBidId: 'bid-a', source: 'test'),
          ),
        ),
        GoRoute(
          path: '/settings/report-incident',
          builder: (_, state) {
            incidentExtras.add(state.extra);
            return const Scaffold(body: Text('incident-test'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    if (!atRoot) unawaited(router.push('/ratings/pending'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return incidentExtras;
  }

  _MockQueueBloc mockBloc(RatingQueueState state) {
    final bloc = _MockQueueBloc();
    when(() => bloc.state).thenReturn(state);
    return bloc;
  }

  DonyButton mainButton(WidgetTester tester) =>
      tester.widget<DonyButton>(find.byType(DonyButton).first);

  testWidgets('demande la file au montage, avec le colis visé et la source', (
    tester,
  ) async {
    final bloc = mockBloc(const RatingQueueLoading());
    await pumpScreen(tester, bloc);
    verify(
      () => bloc.add(
        const RatingQueueLoadRequested(focusBidId: 'bid-a', source: 'test'),
      ),
    ).called(1);
  });

  testWidgets('Ready : en-tête, carte de contexte, question et bouton', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou, _moussa]));
    await pumpScreen(tester, bloc);

    expect(find.text('vos avis à donner'), findsOneWidget);
    expect(find.text('1 sur 2'), findsOneWidget);
    expect(find.text('Fatou Diop'), findsOneWidget);
    expect(find.text('Identité'), findsOneWidget);
    expect(find.textContaining('Paris → Dakar'), findsOneWidget);
    expect(find.textContaining('3 colis · 8 kg · remis le'), findsOneWidget);
    expect(find.text('comment ça s\'est passé avec Fatou ?'), findsOneWidget);
    expect(find.text('suivant : Moussa'), findsOneWidget);
    expect(find.text('plus tard'), findsOneWidget);
    // Aucune étoile choisie : rien à envoyer.
    expect(mainButton(tester).onPressed, isNull);
    // Pas de lien de signalement tant que la note n'est pas basse.
    expect(find.text('signaler'), findsNothing);
  });

  testWidgets('dernier avis : le bouton dit « envoyer »', (tester) async {
    final bloc = mockBloc(
      RatingQueueReady(items: [_fatou, _moussa], index: 1, stars: 5),
    );
    await pumpScreen(tester, bloc);
    expect(find.text('2 sur 2'), findsOneWidget);
    expect(find.text('envoyer'), findsOneWidget);
    expect(mainButton(tester).onPressed, isNotNull);
  });

  testWidgets(
    'toucher 2 étoiles : sens « décevant », cases négatives, bouton bloqué '
    'jusqu\'à une case',
    (tester) async {
      final repo = _MockRepo();
      when(
        () => repo.fetchQueue(),
      ).thenAnswer((_) async => RatingQueueLoaded([_fatou, _moussa]));
      final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
      unawaited(analytics.onConfigured());
      final bloc = RatingQueueBloc(repo, analytics);
      addTearDown(bloc.close);
      await pumpScreen(tester, bloc);
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Noter 2 sur 5'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('2 ★  décevant'), findsOneWidget);
      expect(
        find.text('qu\'est-ce qui n\'a pas été ? (au moins un choix)'),
        findsOneWidget,
      );
      expect(find.text('colis abîmé'), findsOneWidget);
      expect(find.text('signaler'), findsOneWidget);
      expect(mainButton(tester).onPressed, isNull);

      await tester.ensureVisible(find.text('colis abîmé'));
      await tester.tap(find.text('colis abîmé'));
      await tester.pump();
      expect(mainButton(tester).onPressed, isNotNull);
    },
  );

  testWidgets('envoyer transmet le commentaire saisi', (tester) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou], stars: 4));
    await pumpScreen(tester, bloc);

    await tester.enterText(find.byType(TextField), '  très bien  ');
    await tester.tap(find.text('envoyer'));
    await tester.pump();

    verify(
      () =>
          bloc.add(const RatingQueueSubmitRequested(comment: '  très bien  ')),
    ).called(1);
  });

  testWidgets('« signaler » ouvre le signalement du dernier colis', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou], stars: 1));
    final extras = await pumpScreen(tester, bloc);

    await tester.ensureVisible(find.text('signaler'));
    await tester.tap(find.text('signaler'));
    await tester.pumpAndSettle();

    expect(find.text('incident-test'), findsOneWidget);
    expect(extras.single, {
      'targetType': IncidentTargetType.bid,
      'targetId': 'bid-b',
    });
  });

  testWidgets('« plus tard » envoie Snoozed puis ferme l\'écran', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou, _moussa]));
    await pumpScreen(tester, bloc);

    await tester.tap(find.text('plus tard'));
    await tester.pumpAndSettle();

    verify(() => bloc.add(const RatingQueueSnoozed())).called(1);
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('la croix pendant la file envoie Snoozed et ferme', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou, _moussa]));
    await pumpScreen(tester, bloc);

    await tester.tap(find.bySemanticsLabel('Fermer'));
    await tester.pumpAndSettle();

    verify(() => bloc.add(const RatingQueueSnoozed())).called(1);
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('retour Android pendant la file : Snoozed puis fermeture', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou, _moussa]));
    await pumpScreen(tester, bloc);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    verify(() => bloc.add(const RatingQueueSnoozed())).called(1);
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('retour Android, file ouverte à la racine : Snoozed et accueil', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou, _moussa]));
    await pumpScreen(tester, bloc, atRoot: true);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    verify(() => bloc.add(const RatingQueueSnoozed())).called(1);
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('retour Android pendant un envoi : rien', (tester) async {
    final bloc = mockBloc(
      RatingQueueReady(items: [_fatou, _moussa], stars: 4, submitting: true),
    );
    await pumpScreen(tester, bloc);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    verifyNever(() => bloc.add(const RatingQueueSnoozed()));
    expect(find.text('vos avis à donner'), findsOneWidget);
  });

  testWidgets('Done avec un avis déjà publié : « avis publié »', (
    tester,
  ) async {
    final bloc = mockBloc(
      const RatingQueueDone(
        1,
        rated: [
          RatingQueueRated(name: 'Fatou Diop', stars: 4, published: true),
        ],
      ),
    );
    await pumpScreen(tester, bloc);

    expect(find.text('avis publié'), findsOneWidget);
    expect(find.text('visible quand Fatou aura noté'), findsNothing);
    expect(find.textContaining('reste caché'), findsNothing);
  });

  testWidgets('pendant un envoi, la croix ne fait rien', (tester) async {
    final bloc = mockBloc(
      RatingQueueReady(items: [_fatou, _moussa], stars: 4, submitting: true),
    );
    await pumpScreen(tester, bloc);

    await tester.tap(find.bySemanticsLabel('Fermer'));
    await tester.pump();

    verifyNever(() => bloc.add(const RatingQueueSnoozed()));
    expect(find.text('vos avis à donner'), findsOneWidget);
  });

  testWidgets('ouvert à la racine, « retour » rejoint l\'accueil', (
    tester,
  ) async {
    final bloc = mockBloc(const RatingQueueEmpty());
    await pumpScreen(tester, bloc, atRoot: true);

    await tester.tap(find.text('retour'));
    await tester.pumpAndSettle();
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('le champ commentaire est nommé et borné à 200 caractères', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou], stars: 4));
    await pumpScreen(tester, bloc);

    expect(
      find.bySemanticsLabel(RegExp('un mot pour les autres')),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 200);
  });

  testWidgets('commentaire : 200 unités UTF-16 au plus, emojis entiers', (
    tester,
  ) async {
    final bloc = mockBloc(RatingQueueReady(items: [_fatou], stars: 4));
    await pumpScreen(tester, bloc);
    String typed() =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    // 150 emojis = 150 caractères affichés mais 300 unités pour le back.
    await tester.enterText(find.byType(TextField), '👍' * 150);
    await tester.pump();
    expect(typed(), '👍' * 100);

    // Un emoji qui chevauche la limite est retiré en entier.
    await tester.enterText(find.byType(TextField), '');
    await tester.enterText(find.byType(TextField), '${'a' * 199}👍');
    await tester.pump();
    expect(typed(), 'a' * 199);
  });

  testWidgets('une notice s\'affiche en message', (tester) async {
    final bloc = _MockQueueBloc();
    final ready = RatingQueueReady(items: [_fatou, _moussa], stars: 4);
    whenListen(
      bloc,
      Stream.fromIterable([
        ready.copyWith(notice: RatingQueueNotice.sendFailed),
      ]),
      initialState: ready,
    );
    await pumpScreen(tester, bloc);
    await tester.pump();
    expect(find.text('envoi impossible, réessayez'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Done : remerciement et liste des avis envoyés', (tester) async {
    final bloc = mockBloc(
      const RatingQueueDone(
        2,
        rated: [
          RatingQueueRated(name: 'Fatou Diop', stars: 4),
          RatingQueueRated(name: 'Moussa Sow', stars: 5),
        ],
      ),
    );
    await pumpScreen(tester, bloc);

    expect(find.text('merci, vos 2 avis sont envoyés'), findsOneWidget);
    expect(find.text('Fatou Diop'), findsOneWidget);
    expect(find.text('★ 4'), findsOneWidget);
    expect(find.text('visible quand Fatou aura noté'), findsOneWidget);
    expect(find.text('visible quand Moussa aura noté'), findsOneWidget);
    expect(
      find.text(
        'votre avis reste caché tant que l\'autre personne n\'a pas noté, '
        'ou 14 jours au plus.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('terminé'));
    await tester.pumpAndSettle();
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('Done(0) : aucun remerciement, l\'état vide', (tester) async {
    final bloc = mockBloc(const RatingQueueDone(0));
    await pumpScreen(tester, bloc);
    expect(find.textContaining('merci'), findsNothing);
    expect(find.text('rien à noter pour l\'instant'), findsOneWidget);
  });

  testWidgets('Empty : texte et bouton retour qui ferme', (tester) async {
    final bloc = mockBloc(const RatingQueueEmpty());
    await pumpScreen(tester, bloc);
    expect(find.text('rien à noter pour l\'instant'), findsOneWidget);
    await tester.tap(find.text('retour'));
    await tester.pumpAndSettle();
    expect(find.text('accueil-test'), findsOneWidget);
  });

  testWidgets('Failure : message et nouvel essai', (tester) async {
    final bloc = mockBloc(RatingQueueFailure(Exception('x')));
    await pumpScreen(tester, bloc);
    expect(find.text('impossible de charger vos avis'), findsOneWidget);
    clearInteractions(bloc);
    await tester.tap(find.text('réessayer'));
    await tester.pump();
    verify(
      () => bloc.add(
        const RatingQueueLoadRequested(focusBidId: 'bid-a', source: 'test'),
      ),
    ).called(1);
  });

  for (final (locale, nextLabel, laterLabel) in [
    (AppL10n.en, 'next: Marie-Christelle', 'later'),
    (AppL10n.fr, 'suivant : Marie-Christelle', 'plus tard'),
  ]) {
    testWidgets(
      '360 × 780 en ${locale.languageCode}, nom le plus long : rien ne '
      'déborde et le libellé du bouton garde sa taille',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        // Vraies polices : la police de test (un carré par caractère) ne dit
        // rien de la largeur réelle d'un libellé.
        await loadAppFonts();
        final long = _request('r3', name: _longName);
        // 1 étoile : boîte de sens, cases négatives et ligne « signaler »
        // affichées, la page la plus chargée.
        final bloc = mockBloc(
          RatingQueueReady(items: [_fatou, long], stars: 1),
        );
        await pumpScreen(tester, bloc, locale: locale);
        expect(tester.takeException(), isNull);

        final label = find.text(nextLabel);
        expect(label, findsOneWidget);
        // DonyButton passe son libellé dans un FittedBox(scaleDown) : un
        // libellé trop large y serait rétréci. Il doit tenir à sa taille.
        final fitted = find.ancestor(
          of: label,
          matching: find.byType(FittedBox),
        );
        expect(
          tester.getSize(label).width,
          lessThanOrEqualTo(tester.getSize(fitted).width + 0.01),
        );
        final buttonHeight = tester
            .getSize(find.byType(DonyButton).first)
            .height;
        expect(find.text(laterLabel), findsOneWidget);

        // Même hauteur qu'avec un libellé court (« send » / « envoyer »).
        final shortBloc = mockBloc(RatingQueueReady(items: [_fatou], stars: 1));
        await pumpScreen(tester, shortBloc, locale: locale);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(DonyButton).first).height,
          buttonHeight,
        );
      },
    );
  }
}
