// Discussion posée dans un écran qui a déjà sa barre du haut : une bande à la
// place de la barre, le reste de la conversation inchangé.
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/messaging/presentation/chat_deal_shell.dart';
import 'package:dony/features/messaging/presentation/chat_embed.dart';
import 'package:dony/features/messaging/presentation/conversation_page.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_deal_test_helpers.dart';

const _settle = Duration(milliseconds: 600);

void main() {
  late ShoppingDealFakes fakes;
  late BlockEventsService blocks;
  late int parcelOpened;
  late int blocked;
  late List<String> pushed;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    ShoppingDealFakes.registerFallbacks();
  });

  setUp(() async {
    await getIt.reset();
    DonySnackbar.clearDedup();
    fakes = ShoppingDealFakes()..register();
    blocks = BlockEventsService();
    getIt.registerSingleton<BlockEventsService>(blocks);
    parcelOpened = 0;
    blocked = 0;
    pushed = [];
  });

  tearDown(getIt.reset);

  Finder k(String key) => find.byKey(Key(key));

  ChatEmbed embed() => ChatEmbed(
    subtitle: 'Part le mar. 5 janv.',
    onOpenParcel: () => parcelOpened++,
    onBlocked: () => blocked++,
  );

  ConversationModel conversation({bool call = true, bool readOnly = false}) =>
      dealConversation(
        call: call,
        voice: true,
        status: 'ACCEPTED',
        readOnly: readOnly,
      );

  /// L'hôte a sa barre et ne se redimensionne pas : la discussion s'en charge.
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(390, 844),
    Locale locale = AppL10n.fr,
    double textScale = 1,
    double keyboard = 0,
    bool dark = false,
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = size * 3;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
    addTearDown(tester.view.reset);
    GoRoute screen(String path) => GoRoute(
      path: path,
      builder: (_, state) {
        pushed.add(state.uri.path);
        return Scaffold(body: Text('écran $path'));
      },
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            appBar: AppBar(title: const Text('hôte')),
            resizeToAvoidBottomInset: false,
            body: child,
          ),
        ),
        screen('/profile/public'),
        screen('/messages'),
        screen('/bids/:id'),
        screen('/settings/report-incident'),
        screen('/calls/pending'),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    await tester.pump(_settle);
    await tester.pump(_settle);
  }

  testWidgets('une bande, pas de seconde barre : avatar, nom, départ, Appeler, '
      '⋯ sans « Supprimer »', (tester) async {
    await pump(
      tester,
      ConversationPage(conversation: conversation(), embed: embed()),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(DonyAppBarBackButton), findsNothing);
    final band = k('chat-embed-band');
    expect(band, findsOneWidget);
    for (final finder in [
      find.byType(DonyAvatar),
      find.text('Moussa Diallo'),
      find.text('Part le mar. 5 janv.'),
      find.text('Appeler'),
    ]) {
      expect(find.descendant(of: band, matching: finder), findsOneWidget);
    }

    await tester.tap(k('chat-menu'));
    await tester.pumpAndSettle();
    expect(find.text('Mettre en sourdine'), findsOneWidget);
    expect(find.textContaining('Signaler'), findsOneWidget);
    expect(find.textContaining('Bloquer'), findsOneWidget);
    expect(find.textContaining('Supprimer'), findsNothing);
  });

  testWidgets('le nom ouvre le profil', (tester) async {
    await pump(
      tester,
      ConversationPage(conversation: conversation(), embed: embed()),
    );
    await tester.tap(find.text('Moussa Diallo'));
    await tester.pumpAndSettle();
    expect(pushed, ['/profile/public']);
  });

  testWidgets(
    '« Appeler » lance l appel ; sans droit, le bouton n est pas là',
    (tester) async {
      await pump(
        tester,
        ConversationPage(conversation: conversation(), embed: embed()),
      );
      await tester.tap(find.text('Appeler'));
      await tester.pumpAndSettle();
      expect(pushed, ['/calls/pending']);

      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        ConversationPage(
          conversation: conversation(call: false),
          embed: embed(),
        ),
      );
      expect(find.text('Appeler'), findsNothing);
      expect(find.byTooltip('Appeler'), findsNothing);
      expect(k('chat-menu'), findsOneWidget);
    },
  );

  testWidgets('sans échange lisible : messages et rappels, sans les bandeaux '
      'du trajet que l écran autour montre déjà', (tester) async {
    fakes.messages([dealMessage('a', 'Bonjour', DateTime.utc(2026, 12, 24))]);
    await pump(
      tester,
      ConversationPage(conversation: conversation(), embed: embed()),
    );
    expect(find.text('Bonjour'), findsOneWidget);
    expect(k('chat-composer-field'), findsOneWidget);
    expect(find.textContaining('3 jours après la livraison'), findsOneWidget);
    expect(k('chat-trip-banner'), findsNothing);
    expect(k('chat-deal-bar'), findsNothing);
  });

  testWidgets('les éléments de l échange se posent dans le fil, sans résumé ni '
      'barre', (tester) async {
    fakes.messages([dealMessage('a', 'Bonjour', DateTime.utc(2026, 12, 24))]);
    await pump(
      tester,
      ConversationPage(
        conversation: conversation(),
        embed: embed(),
        deal: ChatDeal(
          parcelStatus: 'ACCEPTED',
          items: [
            ChatDealItem(
              id: 'prix',
              at: DateTime.utc(2026, 12, 23),
              builder: (_) => const Text('Prix accepté'),
            ),
          ],
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Prix accepté')).dy,
      lessThan(tester.getTopLeft(find.text('Bonjour')).dy),
    );
    expect(find.textContaining('3 jours après la livraison'), findsOneWidget);
    expect(k('chat-deal-bar'), findsNothing);
  });

  testWidgets('lecture seule : le bandeau le dit', (tester) async {
    await pump(
      tester,
      ConversationPage(
        conversation: conversation(readOnly: true),
        embed: embed(),
        deal: const ChatDeal(),
      ),
    );
    expect(k('chat-embed-band'), findsOneWidget);
  });

  testWidgets('« dans le suivi » d un message système ouvre l onglet du colis, '
      'pas une seconde fiche', (tester) async {
    fakes.messages([
      dealMessage(
        's',
        'Votre voyageur est arrivé. Consultez les instructions dans le suivi.',
        DateTime.utc(2026, 12, 24),
        system: true,
      ),
    ]);
    await pump(
      tester,
      ConversationPage(conversation: conversation(), embed: embed()),
    );
    await tester.tap(k('chat-system-open-tracking'));
    await tester.pumpAndSettle();
    expect(parcelOpened, 1);
    expect(pushed, isEmpty);
  });

  testWidgets('personne bloquée : l écran autour est prévenu, jamais renvoyé à '
      'Messages', (tester) async {
    await pump(
      tester,
      ConversationPage(conversation: conversation(), embed: embed()),
    );
    blocks.notifyBlocked('quelqu-un-d-autre');
    await tester.pump(_settle);
    expect(blocked, 0);

    blocks.notifyBlocked('other');
    await tester.pump(_settle);
    expect(blocked, 1);
    expect(pushed, isEmpty);
  });

  testWidgets('clavier ouvert : la saisie est juste au-dessus, les rappels '
      's effacent, rien ne déborde', (tester) async {
    await pump(
      tester,
      ConversationPage(
        conversation: conversation(),
        embed: embed(),
        deal: const ChatDeal(),
      ),
      size: const Size(360, 640),
      keyboard: 280,
    );
    expect(tester.takeException(), isNull);
    final field = tester.getRect(k('chat-composer-field'));
    expect(field.bottom, lessThanOrEqualTo(640 - 280));
    expect(field.bottom, greaterThan(640 - 280 - 40));
    expect(find.textContaining('3 jours après la livraison'), findsNothing);
  });

  group('conversation pas encore lue', () {
    testWidgets('en route : la bande et un squelette, une seule barre', (
      tester,
    ) async {
      await pump(
        tester,
        ChatDealShell(
          name: 'Moussa Diallo',
          deal: const ChatDeal(),
          onRetry: () {},
          embed: embed(),
        ),
      );
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(DonyAppBarBackButton), findsNothing);
      expect(k('chat-embed-band'), findsOneWidget);
      expect(find.text('Moussa Diallo'), findsOneWidget);
      expect(find.text('Part le mar. 5 janv.'), findsOneWidget);
      expect(k('chat-deal-loading'), findsOneWidget);
      expect(k('chat-menu'), findsNothing);
    });

    testWidgets('illisible : « Réessayer »', (tester) async {
      var retried = 0;
      await pump(
        tester,
        ChatDealShell(
          name: 'Moussa Diallo',
          deal: const ChatDeal(),
          error: const OfflineException(),
          onRetry: () => retried++,
          embed: embed(),
        ),
      );
      await tester.tap(find.text('Réessayer'));
      expect(retried, 1);
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('360 × 640 (${locale.languageCode}, sombre, × $scale) : rien '
          'de coupé dans la bande', (tester) async {
        await pump(
          tester,
          ConversationPage(
            conversation: conversation(),
            embed: ChatEmbed(
              subtitle: locale == AppL10n.fr
                  ? 'Part le mer. 30 sept.'
                  : 'Leaves on Wed, Sep 30',
              onOpenParcel: () {},
              onBlocked: () {},
            ),
            deal: const ChatDeal(),
          ),
          size: const Size(360, 640),
          locale: locale,
          textScale: scale,
          dark: true,
        );
        expect(tester.takeException(), isNull);
        for (final paragraph in renderedParagraphs(
          tester,
          k('chat-embed-band'),
        )) {
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: paragraph.text.toPlainText(),
          );
        }
      });
    }
  }
}
