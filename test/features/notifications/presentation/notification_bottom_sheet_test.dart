import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_event.dart';
import 'package:dony/features/notifications/bloc/notification_state.dart';
import 'package:dony/features/notifications/data/notification_model.dart';
import 'package:dony/features/notifications/presentation/notification_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationBloc extends Mock implements NotificationBloc {}

class _FakeEvent extends Fake implements NotificationEvent {}

NotificationModel _notif({
  String id = 'n1',
  String title = 'Colis accepté',
  String body = 'Votre colis part demain',
  bool read = false,
  String type = 'BID_ACCEPTED',
}) => NotificationModel(
  id: id,
  type: type,
  title: title,
  body: body,
  data: const {},
  read: read,
  createdAt: DateTime.utc(2026, 3, 14),
);

void main() {
  late _MockNotificationBloc bloc;

  setUpAll(() async {
    // Les tuiles formatent la date de la notification en fr_FR.
    await initializeDateFormatting('fr_FR');
    registerFallbackValue(_FakeEvent());
  });

  setUp(() {
    bloc = _MockNotificationBloc();
    when(() => bloc.close()).thenAnswer((_) async {});
    when(() => bloc.add(any())).thenReturn(null);
  });

  void stub(NotificationState state) {
    when(() => bloc.state).thenReturn(state);
    when(
      () => bloc.stream,
    ).thenAnswer((_) => Stream<NotificationState>.value(state));
  }

  /// [settle] reste faux quand un CircularProgressIndicator est affiché : son
  /// animation ne s'arrête jamais, pumpAndSettle expirerait.
  Future<void> pumpSheet(WidgetTester tester, {bool settle = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<NotificationBloc>.value(
            value: bloc,
            child: const NotificationBottomSheet(),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  group('message de bienvenue du filleul : le code reste lisible', () {
    const welcomeBody =
        'Vous avez été parrainé par Jean-Christophe. Voici votre code '
        'JEANCHRISTOPHE05 : -5 % de réduction sur votre premier envoi.';

    Future<void> pumpNarrow(WidgetTester tester, NotificationModel n) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      stub(NotificationLoaded(notifications: [n], unreadCount: 1));
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: BlocProvider<NotificationBloc>.value(
              value: bloc,
              child: const NotificationBottomSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('REFERRAL_WELCOME : corps entier (code compris), sans coupure '
        'ni débordement, à 360 dp et x1,3', (tester) async {
      await pumpNarrow(
        tester,
        _notif(type: 'REFERRAL_WELCOME', body: welcomeBody),
      );

      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(welcomeBody),
      );
      expect(paragraph.maxLines, isNull);
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(find.textContaining('JEANCHRISTOPHE05'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('les autres types gardent le corps limité à 2 lignes', (
      tester,
    ) async {
      await pumpNarrow(tester, _notif(body: welcomeBody));

      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(welcomeBody),
      );
      expect(paragraph.maxLines, 2);
      expect(paragraph.didExceedMaxLines, isTrue);
    });
  });

  testWidgets('ouverture : la liste est demandée au bloc', (tester) async {
    stub(const NotificationInitial());

    await pumpSheet(tester, settle: false);

    verify(
      () => bloc.add(any(that: isA<NotificationsLoadRequested>())),
    ).called(1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('erreur : état d’erreur avec action de réessai', (tester) async {
    stub(const NotificationError(NetworkException('Hors ligne')));

    await pumpSheet(tester);

    expect(find.text('Erreur de chargement'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pump();

    // Un premier chargement a lieu à l'ouverture, le réessai en ajoute un.
    verify(
      () => bloc.add(any(that: isA<NotificationsLoadRequested>())),
    ).called(2);
  });

  testWidgets('aucune notification : état vide dédié', (tester) async {
    stub(const NotificationLoaded(notifications: [], unreadCount: 0));

    await pumpSheet(tester);

    expect(find.text('Aucune notification'), findsOneWidget);
  });

  testWidgets('notifications listées avec titre et corps', (tester) async {
    stub(
      NotificationLoaded(
        notifications: [
          _notif(),
          _notif(id: 'n2', title: 'Colis livré'),
        ],
        unreadCount: 2,
      ),
    );

    await pumpSheet(tester);

    expect(find.text('Colis accepté'), findsOneWidget);
    expect(find.text('Votre colis part demain'), findsWidgets);
    expect(find.text('Colis livré'), findsOneWidget);
  });

  testWidgets('« Tout lire » n’apparaît que s’il reste des non lues', (
    tester,
  ) async {
    stub(
      NotificationLoaded(notifications: [_notif(read: true)], unreadCount: 0),
    );

    await pumpSheet(tester);

    expect(find.text('Tout lire'), findsNothing);
  });

  testWidgets('« Tout lire » marque toutes les notifications lues', (
    tester,
  ) async {
    stub(NotificationLoaded(notifications: [_notif()], unreadCount: 1));

    await pumpSheet(tester);

    expect(find.text('Tout lire'), findsOneWidget);

    await tester.tap(find.text('Tout lire'));
    await tester.pump();

    verify(
      () => bloc.add(any(that: isA<NotificationsMarkAllReadRequested>())),
    ).called(1);
  });

  testWidgets('tap sur une notification la marque comme lue', (tester) async {
    stub(NotificationLoaded(notifications: [_notif()], unreadCount: 1));

    await pumpSheet(tester);

    await tester.tap(find.text('Colis accepté'));
    await tester.pump();

    verify(
      () => bloc.add(any(that: isA<NotificationMarkReadRequested>())),
    ).called(1);
  });

  group('icône par type', () {
    /// Monte une notification du [type] donné et rend l'asset de son icône.
    /// Null quand le type est rendu par un emoji (famille colis) plutôt que
    /// par un SVG.
    Future<String?> iconAssetFor(WidgetTester tester, String type) async {
      // Démontage explicite : sans ça, le pumpWidget suivant met à jour
      // l'arbre existant au lieu de le remonter, et le BlocBuilder garde la
      // tuile précédente — chaque cas verrait l'icône du cas d'avant.
      await tester.pumpWidget(const SizedBox.shrink());
      stub(
        NotificationLoaded(notifications: [_notif(type: type)], unreadCount: 1),
      );
      await pumpSheet(tester);
      // Dans la liste seulement : l'en-tête porte l'engrenage des réglages.
      final icons = tester
          .widgetList<DonyIcon>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(DonyIcon),
            ),
          )
          .toList();
      // La tuile porte aussi un chevron quand le type a une route : on ne
      // retient que la première icône, celle du carré de gauche.
      return icons.isEmpty ? null : icons.first.name;
    }

    testWidgets('les familles ont chacune leur icône', (tester) async {
      expect(await iconAssetFor(tester, 'BID_ACCEPTED'), 'circle-check');
      expect(await iconAssetFor(tester, 'PAYMENT_RELEASED'), 'banknote');
      expect(await iconAssetFor(tester, 'TRIP_CANCELLED'), 'ban');
      expect(await iconAssetFor(tester, 'DISPUTE_OPENED'), 'triangle-alert');
      expect(await iconAssetFor(tester, 'MM_PAYMENT_PENDING'), 'credit-card');
      expect(await iconAssetFor(tester, 'NEW_MESSAGE'), 'message-circle');
      expect(await iconAssetFor(tester, 'CORRIDOR_ALERT'), 'plane');
    });

    testWidgets('achat en ligne : une icône par famille', (tester) async {
      expect(await iconAssetFor(tester, 'SHOPPING_FIRST_ORDER'), 'inbox');
      expect(await iconAssetFor(tester, 'SHOPPING_RECEIVED'), 'circle-check');
      expect(await iconAssetFor(tester, 'SHOPPING_PROBLEM'), 'triangle-alert');
      expect(await iconAssetFor(tester, 'SHOPPING_DEFERRED'), 'calendar-sync');
      expect(
        await iconAssetFor(tester, 'SHOPPING_DEFERRED_TRAVELER'),
        'calendar-sync',
      );
      expect(await iconAssetFor(tester, 'SHOPPING_REMINDER'), 'clock');
      expect(
        await iconAssetFor(tester, 'SHOPPING_DEFERRAL_EXPIRED'),
        'timer-off',
      );
      expect(
        await iconAssetFor(tester, 'SHOPPING_DEFERRAL_EXPIRED_TRAVELER'),
        'timer-off',
      );
      expect(await iconAssetFor(tester, 'SHOPPING_STRAY_ARRIVAL'), 'inbox');
    });

    testWidgets('supplément de prix', (tester) async {
      expect(
        await iconAssetFor(tester, 'BID_SUPPLEMENT_REQUESTED'),
        'credit-card',
      );
      expect(await iconAssetFor(tester, 'BID_SUPPLEMENT_PAID'), 'banknote');
      expect(await iconAssetFor(tester, 'BID_SUPPLEMENT_PAID_OUT'), 'banknote');
      expect(await iconAssetFor(tester, 'BID_SUPPLEMENT_DECLINED'), 'circle-x');
      expect(await iconAssetFor(tester, 'BID_SUPPLEMENT_EXPIRED'), 'timer-off');
      expect(await iconAssetFor(tester, 'BID_SUPPLEMENT_WITHDRAWN'), 'ban');
      expect(
        await iconAssetFor(tester, 'BID_SUPPLEMENT_REFUNDED'),
        'refresh-cw',
      );
    });

    testWidgets('colis à recevoir et réponse du destinataire', (tester) async {
      expect(await iconAssetFor(tester, 'RECIPIENT_PARCEL_INCOMING'), 'inbox');
      expect(
        await iconAssetFor(tester, 'RECIPIENT_PARCEL_DEPARTED'),
        'plane-takeoff',
      );
      expect(
        await iconAssetFor(tester, 'RECIPIENT_PARCEL_ARRIVED'),
        'plane-landing',
      );
      expect(
        await iconAssetFor(tester, 'RECIPIENT_PARCEL_DELIVERED'),
        'circle-check',
      );
      expect(await iconAssetFor(tester, 'RECIPIENT_CODE_READY'), 'key-round');
      expect(await iconAssetFor(tester, 'RECIPIENT_CONFIRMED'), 'badge-check');
      expect(
        await iconAssetFor(tester, 'SENDER_NOSHOW_WITHDRAWN'),
        'circle-check',
      );
      expect(await iconAssetFor(tester, 'RECIPIENT_DECLINED'), 'user-x');
      expect(
        await iconAssetFor(tester, 'RECIPIENT_REPLACEMENT_REQUESTED'),
        'user-plus',
      );
      expect(await iconAssetFor(tester, 'RECIPIENT_PARCEL_CANCELLED'), 'ban');
      expect(
        await iconAssetFor(tester, 'RECIPIENT_PARCEL_REASSIGNED'),
        'user-x',
      );
      expect(await iconAssetFor(tester, 'RECIPIENT_CHANGED'), 'refresh-cw');
      expect(
        await iconAssetFor(tester, 'RECIPIENT_PARCEL_RESCHEDULED'),
        'calendar',
      );
      expect(await iconAssetFor(tester, 'RECIPIENT_PICKUP_UPDATED'), 'map-pin');
    });

    testWidgets('rappels de suivi du voyageur', (tester) async {
      expect(
        await iconAssetFor(tester, 'TRIP_DEPARTURE_PROMPT'),
        'plane-takeoff',
      );
      expect(
        await iconAssetFor(tester, 'TRIP_ARRIVAL_PROMPT'),
        'plane-landing',
      );
    });

    testWidgets('destinataire Yadony par invitation (lot 4)', (tester) async {
      expect(await iconAssetFor(tester, 'RECIPIENT_INVITATION'), 'user-plus');
      expect(
        await iconAssetFor(tester, 'RECIPIENT_INVITATION_ACCEPTED'),
        'badge-check',
      );
      expect(
        await iconAssetFor(tester, 'RECIPIENT_INVITATION_DECLINED'),
        'user-x',
      );
      expect(
        await iconAssetFor(tester, 'RECIPIENT_INVITATION_REMOVED'),
        'user-x',
      );
      expect(await iconAssetFor(tester, 'RECIPIENT_PARCEL_ANNOUNCED'), 'inbox');
    });

    /// Les trois familles qui tombaient sur la cloche générique avant d'être
    /// cartographiées — le test garde la régression fermée.
    testWidgets(
      'négociations, automatisations et expirations sont distinguées',
      (tester) async {
        expect(
          await iconAssetFor(tester, 'negotiation_counter'),
          'arrow-left-right',
        );
        expect(await iconAssetFor(tester, 'automation_last_minute'), 'zap');
        expect(await iconAssetFor(tester, 'negotiation_expired'), 'timer-off');
      },
    );

    testWidgets('un message du support Yadony a l icône d aide', (
      tester,
    ) async {
      expect(await iconAssetFor(tester, 'SUPPORT_MESSAGE'), 'circle-help');
    });

    testWidgets('une récompense de parrainage a l icône cadeau', (
      tester,
    ) async {
      expect(await iconAssetFor(tester, 'REFERRAL_REWARD_AVAILABLE'), 'gift');
    });

    testWidgets('le message de bienvenue du filleul a l icône cadeau', (
      tester,
    ) async {
      expect(await iconAssetFor(tester, 'REFERRAL_WELCOME'), 'gift');
    });

    testWidgets('une suggestion selon les recherches a l icône loupe', (
      tester,
    ) async {
      expect(await iconAssetFor(tester, 'SEARCH_SUGGESTION'), 'search');
    });

    testWidgets('un type inconnu garde la cloche neutre', (tester) async {
      expect(await iconAssetFor(tester, 'TYPE_INEXISTANT'), 'bell');
    });
  });

  group('icône par type — modification de colis', () {
    // Couleur attendue par type, lue sur le fond teinté de la pastille.
    Color? tileColor(WidgetTester tester) {
      final container = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(DonyEmoji),
              matching: find.byType(Container),
            )
            .first,
      );
      return (container.decoration as BoxDecoration).color;
    }

    ColorScheme schemeOf(WidgetTester tester) => Theme.of(
      tester.element(find.byType(NotificationBottomSheet)),
    ).colorScheme;

    final expected = <String, Color Function(ColorScheme)>{
      'BID_AMENDMENT_REQUESTED': (cs) => cs.warning,
      'BID_AMENDMENT_REMINDER': (cs) => cs.warning,
      'BID_AMENDMENT_ACCEPTED': (cs) => cs.success,
      'BID_AMENDMENT_DECLINED': (cs) => cs.error,
      'BID_AMENDMENT_CANCELLED': (cs) => cs.onSurfaceVariant,
      'BID_AMENDMENT_EXPIRED': (cs) => cs.onSurfaceVariant,
      'BID_AMENDMENT_NOT_BROUGHT': (cs) => cs.error,
      'BID_AMENDMENT_REFUNDED': (cs) => cs.primary,
    };

    for (final entry in expected.entries) {
      testWidgets('${entry.key} : icône colis et couleur de sa famille', (
        tester,
      ) async {
        stub(
          NotificationLoaded(
            notifications: [_notif(type: entry.key)],
            unreadCount: 1,
          ),
        );

        await pumpSheet(tester);

        expect(find.byType(DonyEmoji), findsOneWidget);
        expect(
          tileColor(tester),
          entry.value(schemeOf(tester)).withValues(alpha: 0.12),
        );
      });
    }
  });
}
