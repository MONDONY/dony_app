import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_stray_notice.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/l10n_test_helpers.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class _FakeOpenEvent extends Fake implements ConversationOpenEvent {}

final _write = find.byKey(const Key('shopping-stray-write'));
final _report = find.byKey(const Key('shopping-stray-report'));

BidModel _stray({DateTime? arrival, String parcelKind = 'SHOPPING'}) =>
    shoppingTestBid(
      status: 'CANCELLED',
      parcelKind: parcelKind,
      shopping: ShoppingView(
        state: ShoppingState.closed,
        merchantName: 'Zara',
        merchantCode: 'zara',
        expectedDeliveryDate: DateTime(2026, 12, 15),
        consentGiven: true,
        strayArrivalAt: arrival,
      ),
    );

void main() {
  late _MockConversationOpenBloc openBloc;
  Object? reportExtra;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(_FakeOpenEvent());
  });

  setUp(() {
    openBloc = _MockConversationOpenBloc();
    reportExtra = null;
    whenListen<ConversationOpenState>(
      openBloc,
      const Stream.empty(),
      initialState: const ConversationOpenInitial(),
    );
    setShoppingConfig(const ShoppingConfig(enabled: true));
  });

  tearDown(resetShoppingFlagForTest);

  Future<void> pump(
    WidgetTester tester,
    BidModel bid, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
    DateTime? now,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: BlocProvider<ConversationOpenBloc>.value(
              value: openBloc,
              child: SingleChildScrollView(
                child: ShoppingStrayNotice(
                  bid: bid,
                  clock: () => now ?? DateTime(2026, 12, 22, 10),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/settings/report-incident',
          builder: (_, state) {
            reportExtra = state.extra;
            return const Scaffold(body: Text('signalement'));
          },
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump();
  }

  group('visibilité', () {
    test('seulement quand le back a daté l\'arrivée du carton', () {
      expect(
        ShoppingStrayNotice.shows(_stray(arrival: DateTime(2026, 12, 20))),
        isTrue,
      );
      expect(ShoppingStrayNotice.shows(_stray()), isFalse);
      expect(
        ShoppingStrayNotice.shows(
          shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        ),
        isFalse,
      );
    });

    testWidgets('rien sans arrivée de carton', (tester) async {
      await pump(tester, _stray());
      expect(find.byKey(const Key('shopping-stray-notice')), findsNothing);
      expect(find.byType(DonyButton), findsNothing);
    });
  });

  testWidgets('message du back : jours restants depuis l\'arrivée, date '
      'limite, adresse masquée, deux boutons', (tester) async {
    // Arrivé le 20/12, aujourd'hui le 22/12 : 30 - 2 = 28 jours, jusqu'au
    // 19/01.
    await pump(tester, _stray(arrival: DateTime(2026, 12, 20)));

    expect(find.text('Le colis est arrivé chez Moussa'), findsOneWidget);
    expect(
      find.text(
        "Le voyageur a reçu le colis malgré l'annulation. Il vous reste 28 "
        'jours pour le faire récupérer, jusqu\'au mar. 19 janv. (un proche en '
        'France, ou une étiquette de retour du marchand).',
      ),
      findsOneWidget,
    );
    expect(find.text('28 jours'), findsOneWidget);
    expect(
      find.text(
        "L'adresse reste masquée : parlez-en au voyageur dans la conversation.",
      ),
      findsOneWidget,
    );
    expect(find.text('Écrire au voyageur'), findsOneWidget);
    expect(find.text('Signaler un problème'), findsOneWidget);
  });

  testWidgets('le jour de l\'arrivée : tout le délai du back', (tester) async {
    await pump(
      tester,
      _stray(arrival: DateTime(2026, 12, 20, 18)),
      now: DateTime(2026, 12, 20, 8),
    );
    expect(find.text('30 jours'), findsOneWidget);
    expect(find.textContaining('Il vous reste 30 jours'), findsOneWidget);
  });

  testWidgets('le délai suit le réglage du back (strayPickupDays)', (
    tester,
  ) async {
    setShoppingConfig(const ShoppingConfig(enabled: true, strayPickupDays: 14));
    await pump(tester, _stray(arrival: DateTime(2026, 12, 20)));
    // 14 - 2 jours écoulés.
    expect(find.text('12 jours'), findsOneWidget);
    expect(find.textContaining('Il vous reste 12 jours'), findsOneWidget);
  });

  testWidgets('un seul jour restant : singulier', (tester) async {
    setShoppingConfig(const ShoppingConfig(enabled: true, strayPickupDays: 3));
    await pump(tester, _stray(arrival: DateTime(2026, 12, 20)));
    expect(find.text('1 jour'), findsOneWidget);
    expect(find.textContaining('Il vous reste 1 jour pour'), findsOneWidget);
  });

  testWidgets('délai écoulé : le support prend le relais, jamais négatif, '
      'les boutons restent', (tester) async {
    await pump(
      tester,
      _stray(arrival: DateTime(2026, 12, 20)),
      now: DateTime(2027, 2, 15),
    );
    expect(
      find.text(
        "Le voyageur a reçu le colis malgré l'annulation. Le délai est "
        'écoulé, le support prend le relais.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Il vous reste'), findsNothing);
    expect(find.text('0 jour'), findsNothing);
    expect(find.text('0 jours'), findsNothing);
    expect(_write, findsOneWidget);
    expect(_report, findsOneWidget);
  });

  testWidgets('anglais : jours restants et délai écoulé', (tester) async {
    enableEnglish();
    await pump(
      tester,
      _stray(arrival: DateTime(2026, 12, 20)),
      locale: const Locale('en'),
    );
    expect(find.text('28 days'), findsOneWidget);
    expect(find.textContaining('You have 28 days left'), findsOneWidget);

    await pump(
      tester,
      _stray(arrival: DateTime(2026, 12, 20)),
      locale: const Locale('en'),
      now: DateTime(2027, 3),
    );
    expect(
      find.textContaining(
        'The deadline has passed, and support is taking over',
      ),
      findsOneWidget,
    );
  });

  testWidgets('« Écrire au voyageur » ouvre la conversation du colis', (
    tester,
  ) async {
    await pump(tester, _stray(arrival: DateTime(2026, 12, 20)));
    await tester.tap(_write);
    await tester.pump();
    final event =
        verify(() => openBloc.add(captureAny())).captured.single
            as ConversationOpenRequested;
    expect(event.bidId, 'bid-shop-1');
  });

  testWidgets('« Signaler un problème » ouvre le signalement du colis', (
    tester,
  ) async {
    await pump(tester, _stray(arrival: DateTime(2026, 12, 20)));
    await tester.tap(_report);
    await tester.pumpAndSettle();
    expect(find.text('signalement'), findsOneWidget);
    expect(reportExtra, {
      'targetType': IncidentTargetType.bid,
      'targetId': 'bid-shop-1',
    });
  });

  for (final (name, locale) in [
    ('FR', AppL10n.fr),
    ('EN', const Locale('en')),
  ]) {
    testWidgets('360 dp $name : aucun débordement, boutons sur une ligne', (
      tester,
    ) async {
      enableEnglish();
      await pump(
        tester,
        _stray(arrival: DateTime(2026, 12, 20)),
        locale: locale,
        size: const Size(360, 780),
      );
      expect(tester.takeException(), isNull);
      for (final button in [_write, _report]) {
        final size = tester.getSize(button);
        expect(size.height, lessThanOrEqualTo(56));
        expect(size.width, greaterThan(250));
      }
    });
  }
}
