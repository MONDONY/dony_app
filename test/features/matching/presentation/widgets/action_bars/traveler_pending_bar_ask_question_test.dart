import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/action_bars/bid_detail_action_bars.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

class _MockOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

BidModel _bid() => BidModel(
  id: 'bid-001',
  announcementId: 'ann-001',
  senderId: 'sender-001',
  weightKg: 5,
  status: 'PENDING',
  paymentMethod: BidPaymentMethod.cash,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(() {
    registerFallbackValue(const ConversationOpenRequested('x'));
    registerFallbackValue(const PendingBidQuestionOpenRequested('x'));
  });

  late _MockBidBloc bidBloc;
  late _MockAcceptanceBloc accBloc;
  late _MockOpenBloc openBloc;

  setUp(() {
    bidBloc = _MockBidBloc();
    accBloc = _MockAcceptanceBloc();
    openBloc = _MockOpenBloc();
    when(() => bidBloc.state).thenReturn(BidInitial());
    when(() => accBloc.state).thenReturn(acs.BidAcceptanceInitial());
    when(() => openBloc.state).thenReturn(const ConversationOpenInitial());
  });

  Future<void> pump(
    WidgetTester tester, {
    required Locale locale,
    bool showAskQuestion = true,
    bool isLoading = false,
  }) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<BidAcceptanceBloc>.value(value: accBloc),
            BlocProvider<ConversationOpenBloc>.value(value: openBloc),
          ],
          child: Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: TravelerPendingBar(
              bid: _bid(),
              isLoading: isLoading,
              showAskQuestion: showAskQuestion,
            ),
          ),
        ),
      ),
    );
    // Le bouton Accepter tourne tant que isLoading : pumpAndSettle ne rendrait pas la main.
    if (isLoading) {
      await tester.pump(const Duration(milliseconds: 300));
    } else {
      await tester.pumpAndSettle();
    }
  }

  group('TravelerPendingBar : Poser une question', () {
    testWidgets('affiche le bouton par défaut', (tester) async {
      await pump(tester, locale: const Locale('fr'));

      expect(
        find.widgetWithText(DonyButton, 'Poser une question'),
        findsOneWidget,
      );
      expect(find.widgetWithText(DonyButton, 'Refuser'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Accepter'), findsOneWidget);
    });

    testWidgets('masqué quand showAskQuestion est faux', (tester) async {
      await pump(tester, locale: const Locale('fr'), showAskQuestion: false);

      expect(find.text('Poser une question'), findsNothing);
      expect(find.widgetWithText(DonyButton, 'Accepter'), findsOneWidget);
    });

    testWidgets('le tap envoie PendingBidQuestionOpenRequested(bid.id)', (
      tester,
    ) async {
      await pump(tester, locale: const Locale('fr'));

      await tester.tap(find.widgetWithText(DonyButton, 'Poser une question'));
      await tester.pump();

      verify(
        () => openBloc.add(
          any(
            that: isA<PendingBidQuestionOpenRequested>().having(
              (e) => e.bidId,
              'bidId',
              'bid-001',
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets('désactivé pendant le chargement', (tester) async {
      await pump(tester, locale: const Locale('fr'), isLoading: true);

      await tester.tap(
        find.widgetWithText(DonyButton, 'Poser une question'),
        warnIfMissed: false,
      );
      await tester.pump();

      verifyNever(() => openBloc.add(any()));
    });

    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets('pas de débordement à 360 dp en ${locale.languageCode}', (
        tester,
      ) async {
        if (locale.languageCode == 'en') enableEnglish();
        await pump(tester, locale: locale);

        expect(tester.takeException(), isNull);
        final ask = find.byWidgetPredicate(
          (w) =>
              w is DonyButton &&
              (w.label == 'Poser une question' || w.label == 'Ask a question'),
        );
        expect(ask, findsOneWidget);
        // Une ligne, pleine largeur : la hauteur d'un bouton de 52 dp.
        expect(tester.getSize(ask).height, lessThanOrEqualTo(56));
        expect(tester.getSize(ask).width, greaterThan(250));
      });
    }
  });
}
