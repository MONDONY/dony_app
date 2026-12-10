import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/features/profile/bloc/profile_public_bloc.dart';
import 'package:dony/features/profile/bloc/profile_public_event.dart';
import 'package:dony/features/profile/bloc/profile_public_state.dart';
import 'package:dony/features/profile/data/models/profile_public_model.dart';
import 'package:dony/features/ratings/data/models/rating_summary.dart';
import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/bloc/poster_placement_cubit.dart';
import 'package:dony/features/vitrine/data/models/my_vitrine.dart';
import 'package:dony/features/vitrine/data/vitrine_refresh_notifier.dart';
import 'package:dony/features/vitrine/presentation/my_vitrine_screen.dart';
import 'package:dony/features/vitrine/presentation/poster_placement_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/l10n_test_helpers.dart';

class _MockVitrine extends MockCubit<MyVitrineState>
    implements MyVitrineCubit {}

class _MockProfile extends MockBloc<ProfilePublicEvent, ProfilePublicState>
    implements ProfilePublicBloc {}

const _pro = ProfilePublicModel(
  userId: 'me',
  displayName: 'Baobab Express',
  kycVerified: true,
  isProAccount: false,
  gpPro: true,
  completedBidsCount: 0,
  averageRating: 0,
  ratingCount: 0,
  memberSince: 'mars 2025',
  badges: [],
);

const _ratings = RatingSummary(
  averageRating: 0,
  ratingCount: 0,
  distribution: {},
  ratings: [],
  page: 0,
  totalPages: 0,
);

Widget _vitrineApp(
  _MockVitrine vitrine, {
  List<String>? pushed,
  VitrineRefreshNotifier? refresh,
}) {
  final profile = _MockProfile();
  const loaded = ProfilePublicLoaded(profile: _pro, recentRatings: _ratings);
  when(() => profile.state).thenReturn(loaded);
  return MultiBlocProvider(
    providers: [
      BlocProvider<MyVitrineCubit>.value(value: vitrine),
      BlocProvider<ProfilePublicBloc>.value(value: profile),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => MyVitrineScreen(refreshNotifier: refresh),
          ),
          GoRoute(
            path: '/profile/price-grid',
            builder: (_, _) {
              pushed?.add('/profile/price-grid');
              return const Scaffold(body: Text('Grille'));
            },
          ),
        ],
      ),
    ),
  );
}

void _stub(_MockVitrine v, MyVitrineState s) {
  when(() => v.state).thenReturn(s);
  whenListen(v, const Stream<MyVitrineState>.empty(), initialState: s);
}

void main() {
  group('Ma vitrine', () {
    testWidgets('première fois : aperçu, aucune affiche, phrase vide', (
      tester,
    ) async {
      final v = _MockVitrine();
      _stub(v, const MyVitrineLoaded(MyVitrine()));
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vitrine-preview')), findsOneWidget);
      expect(find.text('Aucune pour le moment'), findsOneWidget);
      expect(find.text('Une ligne sous votre nom'), findsOneWidget);
      expect(find.text('Voir mon profil'), findsOneWidget);
    });

    testWidgets('en vérification, refusée avec son motif, en ligne', (
      tester,
    ) async {
      final v = _MockVitrine();
      _stub(
        v,
        const MyVitrineLoaded(
          MyVitrine(pendingPoster: VitrinePoster(url: 'u', focalY: 0.5)),
        ),
      );
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();
      expect(find.text('En vérification'), findsOneWidget);

      _stub(
        v,
        const MyVitrineLoaded(
          MyVitrine(
            rejectedPoster: RejectedPoster(reason: PosterRejectReason.link),
          ),
        ),
      );
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();
      expect(
        find.text('Refusée : contient un lien ou une adresse de site'),
        findsOneWidget,
      );
      expect(find.text('À corriger'), findsOneWidget);
    });

    testWidgets('serveur sans la fonction : « bientôt disponible »', (
      tester,
    ) async {
      final v = _MockVitrine();
      _stub(v, const MyVitrineUnavailable());
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vitrine-unavailable')), findsOneWidget);
    });

    testWidgets('phrase : un numéro est refusé dans la feuille, une phrase '
        'valide l enregistre et ferme', (tester) async {
      final v = _MockVitrine();
      _stub(v, const MyVitrineLoaded(MyVitrine()));
      when(
        () => v.saveTagline('Appelez le 0612345678'),
      ).thenAnswer((_) async => TaglineSave.contact);
      when(
        () => v.saveTagline('Un départ par semaine'),
      ).thenAnswer((_) async => TaglineSave.saved);
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('vitrine-tagline-row')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('vitrine-tagline-field')),
        'Appelez le 0612345678',
      );
      await tester.tap(find.byKey(const Key('vitrine-tagline-save')));
      await tester.pumpAndSettle();
      expect(
        find.text("Un numéro de téléphone ou un lien n'est pas permis."),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('vitrine-tagline-field')),
        'Un départ par semaine',
      );
      await tester.tap(find.byKey(const Key('vitrine-tagline-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vitrine-tagline-field')), findsNothing);
    });

    testWidgets('prix par article : ouvre la grille', (tester) async {
      final v = _MockVitrine();
      _stub(v, const MyVitrineLoaded(MyVitrine()));
      final pushed = <String>[];
      await tester.pumpWidget(_vitrineApp(v, pushed: pushed));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vitrine-prices-row')));
      await tester.pumpAndSettle();
      expect(pushed, ['/profile/price-grid']);
    });

    testWidgets('compte qui n est plus GP Pro : message clair', (tester) async {
      final v = _MockVitrine();
      _stub(v, const MyVitrineNotGpPro());
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vitrine-not-gp-pro')), findsOneWidget);
    });

    testWidgets('phrase : feuille fermée pendant l enregistrement, Ma vitrine '
        'reste ouverte', (tester) async {
      final v = _MockVitrine();
      _stub(v, const MyVitrineLoaded(MyVitrine()));
      final done = Completer<TaglineSave>();
      when(() => v.saveTagline(any())).thenAnswer((_) => done.future);
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vitrine-tagline-row')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('vitrine-tagline-field')),
        'Un départ par semaine',
      );
      await tester.tap(find.byKey(const Key('vitrine-tagline-save')));
      await tester.pump();
      // Le pro referme la feuille avant la réponse.
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.pop();
      await tester.pump(const Duration(milliseconds: 50));
      done.complete(TaglineSave.saved);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('vitrine-tagline-row')), findsOneWidget);
    });

    testWidgets(
      'tirer vers le bas, ou une notification d affiche : relecture',
      (tester) async {
        final v = _MockVitrine();
        _stub(v, const MyVitrineLoaded(MyVitrine()));
        when(v.refresh).thenAnswer((_) async {});
        final notifier = VitrineRefreshNotifier();
        await tester.pumpWidget(_vitrineApp(v, refresh: notifier));
        await tester.pumpAndSettle();

        // Liste plus courte que l'écran : on doit pouvoir tirer quand même.
        await tester.fling(
          find.byKey(const Key('vitrine-poster-row')),
          const Offset(0, 400),
          1000,
        );
        await tester.pumpAndSettle();
        verify(v.refresh).called(1);

        notifier.requestRefresh();
        await tester.pump();
        verify(v.refresh).called(1);
      },
    );

    testWidgets('anglais : libellés traduits', (tester) async {
      useEnglish();
      final v = _MockVitrine();
      _stub(v, const MyVitrineLoaded(MyVitrine()));
      await tester.pumpWidget(_vitrineApp(v));
      await tester.pumpAndSettle();
      expect(find.text('My storefront'), findsOneWidget);
      expect(find.text('None yet'), findsOneWidget);
    });
  });

  group('Placer l affiche', () {
    testWidgets('glisser déplace le cadre ; envoyer montre « Affiche '
        'envoyée » ; retour ferme', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final vitrine = _MockVitrine();
      when(
        () => vitrine.submitPoster(any(), any()),
      ).thenAnswer((_) async => true);
      final cubit = PosterPlacementCubit(
        vitrine: vitrine,
        filePath: '/inexistant.jpg',
        readSize: (_) async => const Size(1000, 2000),
      );
      await cubit.init();
      bool? popped;
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                  body: TextButton(
                    onPressed: () async =>
                        popped = await context.push<bool>('/place'),
                    child: const Text('Ouvrir'),
                  ),
                ),
              ),
              GoRoute(
                path: '/place',
                builder: (_, _) => PosterPlacementScreen(
                  args: PosterPlacementArgs(
                    filePath: '/inexistant.jpg',
                    vitrine: vitrine,
                  ),
                  cubit: cubit,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('Choisissez la partie visible'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('vitrine-place-frame')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(cubit.state.focalY, lessThan(0.5));
      // La bande cachée par la carte du profil est voilée dans le cadre et
      // dans l'aperçu, au même format que le bandeau réel.
      expect(find.byKey(const Key('vitrine-frame-hidden')), findsOneWidget);
      expect(find.byKey(const Key('vitrine-band-hidden')), findsOneWidget);
      final preview = tester.getSize(
        find.byKey(const Key('vitrine-band-preview')),
      );
      expect(preview.height / preview.width, closeTo(150 / 390, 0.01));

      await tester.tap(find.byKey(const Key('vitrine-place-send')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vitrine-sent')), findsOneWidget);
      expect(find.byKey(const Key('vitrine-band-hidden')), findsWidgets);
      verify(
        () => vitrine.submitPoster('/inexistant.jpg', cubit.state.focalY),
      ).called(1);

      await tester.tap(find.byKey(const Key('vitrine-sent-back')));
      await tester.pumpAndSettle();
      expect(popped, isTrue);
    });
  });
}
