import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_event.dart';
import 'package:dony/features/cancellation/bloc/cancellation_state.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_hero_card.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockTrackingBloc extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockCancellationBloc
    extends MockBloc<CancellationEvent, CancellationState>
    implements CancellationBloc {}

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class _MockBidRepository extends Mock implements BidRepository {}

const _copyLine =
    'Collez chaque ligne dans le champ de même nom chez le marchand.';

void main() {
  setUpAll(() async => initializeDateFormatting('fr'));

  setUp(() async {
    await getIt.reset();
    getIt.registerFactory<ContactRevealBloc>(
      () => ContactRevealBloc(_MockBidRepository()),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> pump(WidgetTester tester, BidModel bid) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tracking = _MockTrackingBloc();
    whenListen(
      tracking,
      const Stream<TrackingState>.empty(),
      initialState: TrackingInitial(),
    );
    final bids = _MockBidBloc();
    whenListen(
      bids,
      const Stream<BidState>.empty(),
      initialState: BidInitial(),
    );
    final cancellation = _MockCancellationBloc();
    whenListen(
      cancellation,
      const Stream<CancellationState>.empty(),
      initialState: CancellationInitial(),
    );
    final conversation = _MockConversationOpenBloc();
    whenListen(
      conversation,
      const Stream<ConversationOpenState>.empty(),
      initialState: const ConversationOpenInitial(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<TrackingBloc>.value(value: tracking),
              BlocProvider<BidBloc>.value(value: bids),
              BlocProvider<CancellationBloc>.value(value: cancellation),
              BlocProvider<ConversationOpenBloc>.value(value: conversation),
            ],
            child: SenderDetailBody(bid: bid, paymentLoaded: true),
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Finder section(String name) => find.byKey(ValueKey<String>(name));
  double top(WidgetTester tester, String name) =>
      tester.getTopLeft(section(name)).dy;

  group('fiche de l’expéditeur, achat en ligne', () {
    testWidgets('étape 3 : en-tête en tête, rappel de commande, aide à la '
        'copie dans « Livrer chez »', (tester) async {
      await pump(tester, shoppingTestBid());

      expect(find.text('Étape 3 sur 6'), findsOneWidget);
      expect(find.text('Commandez chez le marchand'), findsOneWidget);
      expect(top(tester, 'shopping-progress'), lessThan(top(tester, 'billet')));
      expect(section('shopping-reminder'), findsOneWidget);
      expect(top(tester, 'shopping-reminder'), lessThan(top(tester, 'billet')));
      expect(find.text('Vous avez payé chez Zara ?'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('shopping-delivery-card')),
          matching: find.text(_copyLine),
        ),
        findsOneWidget,
      );
      expect(section('shopping-waiting'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('étape 4 : « Commande enregistrée », plus de rappel', (
      tester,
    ) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(orders: [shoppingTestOrder()]),
        ),
      );
      expect(find.text('Étape 4 sur 6'), findsOneWidget);
      expect(find.text('Commande enregistrée'), findsOneWidget);
      expect(section('shopping-reminder'), findsNothing);
      expect(find.textContaining('Vous avez payé'), findsNothing);
    });

    testWidgets('étape 2 : carte d’attente, ni rappel ni adresse', (
      tester,
    ) async {
      await pump(
        tester,
        shoppingTestBid(
          status: 'PAYMENT_ESCROWED',
          shopping: shoppingTestView(
            state: ShoppingState.awaitingConsent,
            receptionAddress: null,
          ),
        ),
      );
      expect(find.text('Étape 2 sur 6'), findsOneWidget);
      expect(section('shopping-waiting'), findsOneWidget);
      expect(find.text('En attente de Moussa'), findsOneWidget);
      expect(section('shopping-reminder'), findsNothing);
      expect(find.textContaining('Livrer chez'), findsNothing);
    });

    testWidgets('mobile money accepté, à payer : étape 2 sans carte '
        'd’attente', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          status: 'AWAITING_PAYMENT',
          paymentMethod: BidPaymentMethod.mobileMoney,
          shopping: shoppingTestView(receptionAddress: null),
        ),
      );
      expect(find.text('Étape 2 sur 6'), findsOneWidget);
      // Le voyageur a déjà répondu : c'est à l'expéditeur de payer.
      expect(find.text('À vous de régler le transport'), findsOneWidget);
      expect(find.text('Le voyageur répond'), findsNothing);
      expect(section('shopping-waiting'), findsNothing);
    });

    testWidgets('reçu par le voyageur : étape 5, plus d’aide à la copie', (
      tester,
    ) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            state: ShoppingState.received,
            orders: [shoppingTestOrder()],
            reception: ShoppingReception(
              receivedAt: DateTime(2026, 12, 14),
              weightKg: 2,
              conform: true,
            ),
          ),
        ),
      );
      expect(find.text('Étape 5 sur 6'), findsOneWidget);
      expect(find.text(_copyLine), findsNothing);
    });

    testWidgets('colis reporté : « Reporté » dans l’en-tête', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            state: ShoppingState.deferred,
            orders: [shoppingTestOrder()],
          ),
        ),
      );
      expect(find.text('Étape 4 sur 6'), findsOneWidget);
      expect(
        find.descendant(
          of: section('shopping-progress'),
          matching: find.text('Reporté'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('colis reporté sans commande : étape 3 comme la frise, '
        '« Reporté », pas de rappel', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(state: ShoppingState.deferred),
        ),
      );
      expect(find.text('Étape 3 sur 6'), findsOneWidget);
      expect(
        find.descendant(
          of: section('shopping-progress'),
          matching: find.text('Reporté'),
        ),
        findsOneWidget,
      );
      expect(section('shopping-reminder'), findsNothing);
    });

    testWidgets('problème signalé sans commande : étape 4, jamais « Commandez '
        'chez le marchand »', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            state: ShoppingState.problem,
            reception: ShoppingReception(
              receivedAt: DateTime(2026, 12, 14),
              weightKg: 2,
              conform: false,
              problemReason: ShoppingProblemReason.damaged,
            ),
          ),
        ),
      );
      expect(find.text('Étape 4 sur 6'), findsOneWidget);
      expect(
        find.descendant(
          of: section('shopping-progress'),
          matching: find.text('Problème signalé'),
        ),
        findsOneWidget,
      );
      expect(find.text('Commandez chez le marchand'), findsNothing);
      expect(section('shopping-reminder'), findsNothing);
    });

    testWidgets('en route : « vers votre destinataire », « vers vous » si '
        'l’expéditeur reçoit lui-même', (tester) async {
      await pump(tester, shoppingTestBid(status: 'IN_TRANSIT'));
      expect(find.text('Étape 6 sur 6'), findsOneWidget);
      expect(find.text('En route vers votre destinataire'), findsOneWidget);
      expect(find.text('En route vers vous'), findsNothing);

      await pump(
        tester,
        shoppingTestBid(status: 'IN_TRANSIT', recipientIsSender: true),
      );
      expect(find.text('En route vers vous'), findsOneWidget);
    });

    for (final status in ['ARRIVED', 'COMPLETED', 'DELIVERED']) {
      testWidgets('$status : plus d’en-tête, la frise du billet suffit', (
        tester,
      ) async {
        await pump(tester, shoppingTestBid(status: status));
        expect(find.textContaining('Étape'), findsNothing);
        expect(section('shopping-progress'), findsNothing);
        expect(find.text('En route vers vous'), findsNothing);
      });
    }

    testWidgets('annulé : aucun en-tête', (tester) async {
      await pump(tester, shoppingTestBid(status: 'CANCELLED'));
      expect(find.textContaining('Étape'), findsNothing);
      expect(section('shopping-progress'), findsNothing);
    });
  });

  group('colis ordinaire inchangé', () {
    for (final status in ['PENDING', 'ACCEPTED', 'IN_TRANSIT']) {
      testWidgets('$status : ni en-tête, ni attente, ni rappel', (
        tester,
      ) async {
        await pump(
          tester,
          shoppingTestBid(
            status: status,
            parcelKind: 'STANDARD',
            withShopping: false,
          ),
        );
        expect(find.textContaining('Étape'), findsNothing);
        expect(section('shopping-progress'), findsNothing);
        expect(section('shopping-waiting'), findsNothing);
        expect(section('shopping-reminder'), findsNothing);
        expect(find.text(_copyLine), findsNothing);
      });
    }
  });

  group('résumé des tuiles Suivi et Lieux', () {
    Future<String?> statusLine(WidgetTester tester, BidModel bid) async {
      String? line;
      await tester.pumpWidget(
        MaterialApp(
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              line = SenderHeroCard.statusLine(context, bid);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return line;
    }

    testWidgets('achat en ligne accepté : livraison chez le voyageur, rien '
        'sur la remise au départ', (tester) async {
      final line = await statusLine(
        tester,
        shoppingTestBid(handoverDeadline: DateTime(2026, 12, 20, 18)),
      );
      expect(line, 'Livraison chez le voyageur vers le 15 décembre.');
    });

    testWidgets('date de la commande la plus tardive', (tester) async {
      final line = await statusLine(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            orders: [
              shoppingTestOrder(expectedDeliveryDate: DateTime(2026, 12, 18)),
            ],
          ),
        ),
      );
      expect(line, 'Livraison chez le voyageur vers le 18 décembre.');
    });

    testWidgets('sans date connue : « Livraison chez le voyageur. »', (
      tester,
    ) async {
      final line = await statusLine(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            expectedDeliveryDate: DateTime.fromMillisecondsSinceEpoch(0),
          ),
        ),
      );
      expect(line, 'Livraison chez le voyageur.');
    });

    testWidgets('colis ordinaire : remise au départ, comme avant', (
      tester,
    ) async {
      final line = await statusLine(
        tester,
        shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
      );
      expect(line, contains('Présentez le QR'));
    });
  });
}
