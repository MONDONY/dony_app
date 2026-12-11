import 'package:bloc_test/bloc_test.dart';
import 'package:dony/app/router.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/notifications/data/notification_model.dart';
import 'package:dony/features/notifications/presentation/notification_bottom_sheet.dart';
import 'package:dony/features/ratings/bloc/rating_queue_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_queue_event.dart';
import 'package:dony/features/ratings/bloc/rating_queue_state.dart';
import 'package:dony/features/ratings/presentation/rating_routes.dart';
import 'package:dony/features/ratings/presentation/screens/rating_queue_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockQueueBloc extends MockBloc<RatingQueueEvent, RatingQueueState>
    implements RatingQueueBloc {}

/// File des avis après livraison : route absolue hors shell, ouverte par la
/// fiche d'un colis (`?action=rate`), la push de rappel et le lien du back
/// `ratings/pending`.
void main() {
  // PosthogObserver (observers du routeur) lit WidgetsBinding.instance.
  TestWidgetsFlutterBinding.ensureInitialized();

  const bidId = 'b1b2c3d4-e5f6-7890-abcd-ef1234567890';

  setUpAll(() {
    registerFallbackValue(const RatingQueueSnoozed());
  });

  tearDown(() async {
    if (getIt.isRegistered<RatingQueueBloc>()) {
      await getIt.unregister<RatingQueueBloc>();
    }
  });

  test('/ratings/pending est une route de premier niveau résolue', () {
    final routes = appRouter.configuration.routes.whereType<GoRoute>();
    expect(routes.where((r) => r.path == kRatingQueueRoute), hasLength(1));

    final match = appRouter.configuration.findMatch(
      Uri.parse('/ratings/pending?focus=b1&source=push'),
    );
    expect(match.isError, isFalse);
    expect(match.uri.path, '/ratings/pending');
    expect(match.uri.queryParameters['focus'], 'b1');
    expect(match.uri.queryParameters['source'], 'push');
  });

  testWidgets('monte RatingQueueScreen avec le colis visé et la source', (
    tester,
  ) async {
    final bloc = _MockQueueBloc();
    when(() => bloc.state).thenReturn(const RatingQueueLoading());
    getIt.registerFactory<RatingQueueBloc>(() => bloc);

    final router = GoRouter(
      initialLocation: '/ratings/pending?focus=b1&source=push',
      routes: [buildRatingQueueRoute()],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump();

    final screen = tester.widget<RatingQueueScreen>(
      find.byType(RatingQueueScreen),
    );
    expect(screen.focusBidId, 'b1');
    expect(screen.source, 'push');
  });

  testWidgets('sans paramètre : la source par défaut est « link »', (
    tester,
  ) async {
    final bloc = _MockQueueBloc();
    when(() => bloc.state).thenReturn(const RatingQueueLoading());
    getIt.registerFactory<RatingQueueBloc>(() => bloc);

    final router = GoRouter(
      initialLocation: '/ratings/pending',
      routes: [buildRatingQueueRoute()],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump();

    final screen = tester.widget<RatingQueueScreen>(
      find.byType(RatingQueueScreen),
    );
    expect(screen.focusBidId, isNull);
    expect(screen.source, 'link');
  });

  testWidgets('source inconnue d\'un lien : ramenée à « link »', (
    tester,
  ) async {
    final bloc = _MockQueueBloc();
    when(() => bloc.state).thenReturn(const RatingQueueLoading());
    getIt.registerFactory<RatingQueueBloc>(() => bloc);

    final router = GoRouter(
      initialLocation: '/ratings/pending?source=jean%40exemple.com',
      routes: [buildRatingQueueRoute()],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump();

    expect(
      tester.widget<RatingQueueScreen>(find.byType(RatingQueueScreen)).source,
      'link',
    );
  });

  test('les sources de l\'app sont gardées telles quelles', () {
    for (final source in [
      'scan',
      'push',
      'reminder',
      'app_open',
      'button',
      'received',
      'link',
    ]) {
      expect(ratingQueueSource(source), source);
    }
    expect(ratingQueueSource(null), 'link');
    expect(ratingQueueSource('autre'), 'link');
  });

  // La boîte de notifications suit d'abord le lien du serveur : les deux
  // formes du back doivent atterrir sur une route que l'app connaît.
  group('boîte de notifications : liens du back', () {
    NotificationModel row(String type, String deeplink) =>
        NotificationModel.fromJson({
          'id': '11111111-1111-4111-8111-111111111111',
          'type': type,
          'category': 'colis',
          'title': 't',
          'body': 'b',
          'deeplink': deeplink,
          'data': {'type': type, 'bidId': bidId},
          'read': false,
          'createdAt': '2026-12-10T10:00:00',
          'count': 1,
        });

    bool exists(String r) => notificationRouteExists(appRouter, r);

    test('bids/{id}?action=rate ouvre la fiche avec action=rate', () {
      final n = row('RATING_REQUESTED', 'yadony://bids/$bidId?action=rate');
      expect(routeForNotification(n), '/bids/$bidId?action=rate');
      expect(
        openableRouteForNotification(n, exists),
        '/bids/$bidId?action=rate',
      );
    });

    test('ratings/pending ouvre la file', () {
      final n = row('RATING_REMINDER', 'yadony://ratings/pending');
      expect(routeForNotification(n), '/ratings/pending');
      expect(openableRouteForNotification(n, exists), '/ratings/pending');
    });

    test('sans lien, le rappel passe par le type : file, source reminder', () {
      final n = NotificationModel.fromJson({
        'id': '11111111-1111-4111-8111-111111111111',
        'type': 'RATING_REMINDER',
        'title': 't',
        'body': 'b',
        'data': <String, dynamic>{},
        'read': false,
        'createdAt': '2026-12-10T10:00:00',
      });
      expect(routeForNotification(n), '/ratings/pending?source=reminder');
    });
  });
}
