import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/widgets/pending_ratings_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

RatingRequest _request(
  String id, {
  required String name,
  required DateTime expiresAt,
  List<String>? bidIds,
}) => RatingRequest(
  id: id,
  raterRole: RaterRole.traveler,
  otherPartyId: 'u-$id',
  otherPartyName: name,
  identityVerified: true,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime.utc(2026, 12, 12),
  parcelCount: 3,
  totalWeightKg: 8,
  lastDeliveredAt: DateTime.utc(2026, 12, 14),
  expiresAt: expiresAt,
  bidIds: bidIds ?? ['bid-$id'],
);

void main() {
  final now = DateTime.utc(2026, 12, 15, 9);
  final requests = [
    _request('1', name: 'Fatou Diop', expiresAt: DateTime.utc(2026, 12, 28)),
    _request(
      '2',
      name: 'Moussa Sow',
      expiresAt: DateTime.utc(2026, 12, 26, 10),
    ),
  ];

  Future<List<String>> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    List<RatingRequest>? items,
  }) async {
    final pushed = <String>[];
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => PendingRatingsSheet.show(
                  context,
                  items ?? requests,
                  now: now,
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/ratings/pending',
          builder: (_, state) {
            pushed.add(state.uri.toString());
            return const Scaffold(body: Text('file-test'));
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
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    return pushed;
  }

  testWidgets('titre au pluriel, une ligne par avis, délai le plus court', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('2 avis à donner'), findsOneWidget);
    expect(find.text('Fatou Diop'), findsOneWidget);
    expect(find.text('Moussa Sow'), findsOneWidget);
    // Moussa expire le 26 à 10 h : 11 jours pleins après le 15 à 9 h.
    expect(find.text('encore 11 jours pour noter'), findsOneWidget);
  });

  testWidgets('boutons empilés en pleine largeur, principal en haut', (
    tester,
  ) async {
    await pump(tester);
    final cta = find.widgetWithText(DonyButton, 'donner mes avis');
    final later = find.text('plus tard');
    expect(cta, findsOneWidget);
    expect(later, findsOneWidget);
    final ctaRect = tester.getRect(cta);
    final laterButton = find.ancestor(
      of: later,
      matching: find.byType(TextButton),
    );
    final laterRect = tester.getRect(laterButton);
    expect(laterRect.top, greaterThanOrEqualTo(ctaRect.bottom));
    expect(laterRect.width, closeTo(ctaRect.width, 1));
  });

  testWidgets('« donner mes avis » ouvre la file, source app_open', (
    tester,
  ) async {
    final pushed = await pump(tester);
    await tester.tap(find.text('donner mes avis'));
    await tester.pumpAndSettle();
    expect(pushed, ['/ratings/pending?source=app_open']);
  });

  testWidgets('une ligne ouvre la file sur cet avis', (tester) async {
    final pushed = await pump(tester);
    await tester.tap(find.text('Moussa Sow'));
    await tester.pumpAndSettle();
    expect(pushed, ['/ratings/pending?focus=bid-2&source=app_open']);
  });

  testWidgets('« plus tard » ferme la feuille sans rien ouvrir', (
    tester,
  ) async {
    final pushed = await pump(tester);
    await tester.tap(find.text('plus tard'));
    await tester.pumpAndSettle();
    expect(pushed, isEmpty);
    expect(find.text('2 avis à donner'), findsNothing);
  });

  testWidgets('anglais, 360 dp : libellés sur une ligne, sans débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(
      tester,
      locale: AppL10n.en,
      items: [
        _request(
          '1',
          name: 'Marie-Christelle Ndiaye-Fall',
          expiresAt: DateTime.utc(2026, 12, 15, 20),
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('1 review to give'), findsOneWidget);
    expect(find.text('last day to rate'), findsOneWidget);
    expect(find.text('give my reviews'), findsOneWidget);
    expect(find.text('later'), findsOneWidget);
  });
}
