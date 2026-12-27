import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/sms_auth_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/calls/presentation/call_screen.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/gp_pro/presentation/widgets/gp_pro_info_sheet.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/kyc/bloc/kyc_bloc.dart';
import 'package:dony/features/kyc/bloc/kyc_event.dart';
import 'package:dony/features/kyc/bloc/kyc_state.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_event.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_state.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/conversation_presence/conversation_presence_cubit.dart';
import 'package:dony/features/messaging/data/chat_draft_store.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/settings/bloc/blocked_users_bloc.dart';
import 'package:dony/features/settings/data/models/blocked_user_model.dart';
import 'package:dony/features/settings/data/repositories/blocked_users_repository.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/l10n_test_helpers.dart';
import '../../../helpers/map_backed_box.dart';
import '../../../helpers/mock_analytics_backend.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockConfigRepository extends Mock implements IConfigRepository {}

class _MockKycBloc extends MockBloc<KycEvent, KycState> implements KycBloc {}

class _MockPresenceCubit extends MockCubit<Map<String, ConversationPresence>>
    implements ConversationPresenceCubit {}

class _MockContactRevealBloc
    extends MockBloc<ContactRevealEvent, ContactRevealState>
    implements ContactRevealBloc {}

const _participant = ParticipantModel(id: 'uid-1', name: 'Modibo Coulibaly');
const _conversation = ConversationModel(
  id: 'conv-1',
  bidId: 'bid-1',
  firestoreConversationId: 'conv_bid-1',
  otherParticipant: _participant,
);

MessageModel _makeMsg({
  required String id,
  required String body,
  String senderId = 'uid-1',
  MessageType type = MessageType.text,
  DateTime? sentAt,
}) => MessageModel(
  id: id,
  senderId: senderId,
  body: body,
  type: type,
  sentAt: sentAt ?? DateTime(2026, 4, 29, 10),
);

const _gpProConversation = ConversationModel(
  id: 'conv-gp',
  bidId: 'bid-gp',
  firestoreConversationId: 'conv_bid-gp',
  otherParticipant: ParticipantModel(
    id: 'uid-gp',
    name: 'Oumar Sow',
    gpPro: true,
  ),
);

Future<void> _pump(WidgetTester tester, ChatBloc bloc) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: BlocProvider<ChatBloc>.value(
        value: bloc,
        child: const ChatScreen(conversation: _conversation),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

/// Ces tests ouvrent le menu du chat mais ne confirment jamais un blocage :
/// le dépôt n'a donc qu'à exister pour que le BLoC du dialog se construise.
class _StubBlockedUsersRepository implements BlockedUsersRepository {
  @override
  Future<List<BlockedUserModel>> fetchBlockedUsers() async => [];

  @override
  Future<void> blockUser(String blockedUserId) async {}

  @override
  Future<void> unblockUser(String userId) async {}
}

void main() {
  late MockChatBloc bloc;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(
      const ChatTextSendRequested(
        firestoreConversationId: 'x',
        conversationId: 'x',
        senderFirebaseUid: 'x',
        body: 'x',
      ),
    );
    if (!getIt.isRegistered<AnalyticsService>()) {
      final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
      getIt.registerSingleton<AnalyticsService>(analytics);
    }
    // Vrai service (simple StreamController) : les tests de blocage veulent
    // observer le flux réel, pas un mock.
    if (!getIt.isRegistered<BlockEventsService>()) {
      getIt.registerSingleton<BlockEventsService>(BlockEventsService());
    }
    // Le dialog de confirmation de blocage résout son propre BLoC via getIt :
    // sans cet enregistrement, ouvrir « Bloquer » depuis le menu du chat lève.
    if (!getIt.isRegistered<BlockedUsersBloc>()) {
      getIt.registerFactory<BlockedUsersBloc>(
        () => BlockedUsersBloc(
          _StubBlockedUsersRepository(),
          getIt<AnalyticsService>(),
          getIt<BlockEventsService>(),
        ),
      );
    }
  });

  tearDownAll(() {
    GetIt.instance.reset();
  });

  setUp(() {
    // L'écran de chat (pas encore traduit) formate des dates sans locale :
    // intl fixe alors Intl.defaultLocale à en_US, et le dialogue de blocage,
    // traduit, passerait en anglais. On fixe le français pour chaque test.
    final previousLocale = Intl.defaultLocale;
    Intl.defaultLocale = 'fr';
    addTearDown(() => Intl.defaultLocale = previousLocale);
    bloc = MockChatBloc();
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() => bloc.close());

  group('ChatScreen', () {
    testWidgets('en-tête : plus de scarabée, menu à trois points horizontaux', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      expect(find.byType(DonyFeedbackButton), findsNothing);
      final menu = find.byType(PopupMenuButton<String>);
      expect(menu, findsOneWidget);
      expect(
        find.descendant(of: menu, matching: find.byType(DonyIcon)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<DonyIcon>(
              find.descendant(of: menu, matching: find.byType(DonyIcon)),
            )
            .name,
        'ellipsis',
      );
    });

    testWidgets('shows skeleton when state is ChatLoading', (tester) async {
      when(() => bloc.state).thenReturn(const ChatLoading());
      await _pump(tester, bloc);

      expect(find.byType(DonyChatSkeleton), findsOneWidget);
    });

    testWidgets('shows empty prompt when conversation has no messages', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      expect(find.text('Démarrez la conversation !'), findsOneWidget);
    });

    testWidgets('renders message bubbles when messages present', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        ChatLoaded([_makeMsg(id: 'm1', body: 'Bonjour, colis reçu !')]),
      );
      await _pump(tester, bloc);

      expect(find.text('Bonjour, colis reçu !'), findsOneWidget);
    });

    // Sentry FLUTTER-5F puis FLUTTER-7H : la bulle se copie entière, mais le
    // testeur voulait n'en prendre qu'un mot (un code). Le texte est désormais
    // sélectionnable, et le menu de sélection garde « Copier le message ».
    testWidgets('bulle de texte sélectionnable : appui long → menu avec '
        '« Copier le message » qui copie la bulle entière + toast', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      when(() => bloc.state).thenReturn(
        ChatLoaded([_makeMsg(id: 'm1', body: 'Le code est 482913 merci')]),
      );
      await _pump(tester, bloc);

      expect(
        find.widgetWithText(SelectableText, 'Le code est 482913 merci'),
        findsOneWidget,
      );

      await tester.longPress(find.text('Le code est 482913 merci'));
      await tester.pumpAndSettle();

      // Menu natif (Copier, Tout sélectionner…) enrichi de l'entrée maison.
      expect(find.text('Copier le message'), findsOneWidget);
      await tester.tap(find.text('Copier le message'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(copied, 'Le code est 482913 merci');
      expect(find.text('Message copié'), findsOneWidget);
      expect(find.text('Copier le message'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    // Sentry FLUTTER-8E : dans sa propre bulle (fond primary), le surlignage
    // par défaut, primary lui aussi, cachait le texte sélectionné.
    testWidgets('ma bulle : sélection sur voile sombre, poignées foncées ; '
        'bulle reçue : thème par défaut', (tester) async {
      when(() => bloc.state).thenReturn(
        ChatLoaded([
          // Sans Firebase en test, mon UID vaut '' : ce message est le mien.
          _makeMsg(id: 'm1', body: 'merci la destinataire', senderId: ''),
          _makeMsg(id: 'm2', body: '146205'),
        ]),
      );
      await _pump(tester, bloc);

      final cs = AppTheme.light().colorScheme;
      final mine = Theme.of(
        tester.element(
          find.widgetWithText(SelectableText, 'merci la destinataire'),
        ),
      ).textSelectionTheme;
      expect(mine, ownBubbleSelectionTheme(cs));
      expect(mine.selectionColor, isNot(cs.primary));
      expect(mine.selectionHandleColor, cs.onSurface);

      final theirs = Theme.of(
        tester.element(find.widgetWithText(SelectableText, '146205')),
      ).textSelectionTheme;
      expect(theirs, AppTheme.light().textSelectionTheme);
    });

    // En sombre, `onPrimary` est noir : un voile noir sous le texte noir
    // tombait à 3,35:1. Le voile devient clair.
    test('ma bulle en thème sombre : voile clair sous le texte noir', () {
      final cs = AppTheme.dark().colorScheme;
      final theme = ownBubbleSelectionTheme(cs);
      expect(theme.selectionColor, Colors.white.withValues(alpha: 0.4));
      expect(theme.selectionHandleColor, cs.onSurface);
      expect(theme.cursorColor, cs.onPrimary);
    });

    testWidgets(
      'lecteur d\'écran : action « Copier le message » sur la bulle',
      (tester) async {
        final handle = tester.ensureSemantics();
        when(() => bloc.state).thenReturn(
          ChatLoaded([_makeMsg(id: 'm1', body: 'Adresse : 12 rue des Lilas')]),
        );
        await _pump(tester, bloc);

        // Parcourt tout l'arbre sémantique : l'action est fusionnée dans le
        // nœud qui porte la bulle.
        final labels = <String?>[];
        void visit(SemanticsNode node) {
          final ids = node.getSemanticsData().customSemanticsActionIds ?? [];
          labels.addAll(
            ids.map((id) => CustomSemanticsAction.getAction(id)?.label),
          );
          node.visitChildren((child) {
            visit(child);
            return true;
          });
        }

        // Laisse finir l'apparition en fondu de la bulle : à opacité nulle, sa
        // sémantique est exclue de l'arbre.
        await tester.pump(const Duration(seconds: 1));
        visit(
          tester
              .binding
              .renderViews
              .first
              .owner!
              .semanticsOwner!
              .rootSemanticsNode!,
        );
        expect(labels, contains('Copier le message'));
        handle.dispose();
      },
    );

    // Régression finale F : 'd MMMM y' + 'HH:mm' fixes (AppL10n.localeName)
    // → DateFormat.yMMMMd/.jm(l.localeName). Rendu fr identique à l'ancien
    // motif pour le séparateur de date et l'horodatage du message.
    testWidgets(
      'date separator and message time render like the old fr pattern',
      (tester) async {
        // Date passée fixe : le 6 octobre 2026, ce test lisait « Aujourd'hui »
        // au lieu de la date complète.
        final date = DateTime(2025, 10, 6, 14, 5);
        when(() => bloc.state).thenReturn(
          ChatLoaded([_makeMsg(id: 'm1', body: 'Bien reçu', sentAt: date)]),
        );
        await _pump(tester, bloc);

        expect(find.text('6 octobre 2025'), findsOneWidget);
        expect(find.text('14:05'), findsOneWidget);
      },
    );

    testWidgets('date separator and message time render in English', (
      tester,
    ) async {
      useEnglish();
      final date = DateTime(2025, 10, 6, 14, 5);
      when(() => bloc.state).thenReturn(
        ChatLoaded([_makeMsg(id: 'm1', body: 'Got it', sentAt: date)]),
      );
      await _pump(tester, bloc);

      expect(find.text(DateFormat.yMMMMd('en').format(date)), findsOneWidget);
      expect(find.text(DateFormat.jm('en').format(date)), findsOneWidget);
    });

    testWidgets('shows participant name in app bar', (tester) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      expect(find.text('Modibo Coulibaly'), findsOneWidget);
    });

    testWidgets('shows error state with retry', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(const ChatError(NetworkException('Erreur de connexion')));
      await _pump(tester, bloc);

      expect(find.text('Connexion interrompue'), findsOneWidget);
    });

    testWidgets(
      'en anglais : état vide et titre de la barre de saisie traduits',
      (tester) async {
        useEnglish();
        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        await _pump(tester, bloc);

        expect(find.text('Start the conversation!'), findsOneWidget);
        expect(find.text('Démarrez la conversation !'), findsNothing);
      },
    );

    testWidgets('en anglais : état d\'erreur traduit', (tester) async {
      useEnglish();
      when(
        () => bloc.state,
      ).thenReturn(const ChatError(NetworkException('Erreur de connexion')));
      await _pump(tester, bloc);

      expect(find.text('Connection lost'), findsOneWidget);
    });

    testWidgets('footer texte : envoi présent, plus de bouton image/position', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      expect(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'image'),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'map-pin'),
        findsNothing,
      );
    });

    // Régression : le champ du chat est multiligne (`maxLines: null`), ce qui
    // déclenche la barre « Terminé » de DonyKeyboardScope. Cette barre est
    // posée en surimpression juste au-dessus du clavier — exactement là où se
    // place le composer — et le recouvrait entièrement.
    testWidgets(
      'clavier ouvert : la barre « Terminé » ne recouvre pas le champ',
      (tester) async {
        when(() => bloc.state).thenReturn(const ChatLoaded([]));

        const screen = Size(390, 844); // iPhone 14
        const keyboard = 336.0; // clavier iOS avec barre de suggestions

        // `tester.view` pilote la vraie surface de rendu. Passer par un
        // MediaQuery injecté ne suffit pas : la surface resterait 800×600 et le
        // Scaffold calculerait sa hauteur sur des contraintes sans rapport.
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = screen;
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            // Comme en production : le scope enveloppe le Navigator racine.
            builder: (context, child) =>
                DonyKeyboardScope(child: child ?? const SizedBox.shrink()),
            home: BlocProvider<ChatBloc>.value(
              value: bloc,
              child: const ChatScreen(conversation: _conversation),
            ),
          ),
        );
        // Le focus pilote l'affichage de la barre.
        await tester.tap(find.byType(TextField));
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);

        final doneBar = find.byKey(const Key('donyKeyboardDoneBar'));
        expect(
          doneBar,
          findsOneWidget,
          reason: 'champ multiligne → barre requise',
        );

        // Le champ doit rester au-dessus de la barre, pas dessous.
        final field = tester.getRect(find.byType(TextField));
        expect(field.bottom, lessThanOrEqualTo(tester.getRect(doneBar).top));
      },
    );

    testWidgets('texte valide → ChatTextSendRequested dispatché', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      await tester.enterText(find.byType(TextField), 'Bonjour Kadi');
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
      );
      await tester.pump();

      verify(() => bloc.add(any(that: isA<ChatTextSendRequested>()))).called(1);
    });

    testWidgets('numéro de téléphone → bloqué (aucun envoi + avertissement)', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      await tester.enterText(
        find.byType(TextField),
        'appelle moi au 06 12 34 56 78',
      );
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
      );
      await tester.pump(const Duration(milliseconds: 100));

      verifyNever(() => bloc.add(any(that: isA<ChatTextSendRequested>())));
      expect(find.textContaining('gardez les échanges'), findsOneWidget);
    });

    testWidgets(
      'partage de numéro autorisé par l’admin → le numéro part, plus d’avertissement',
      (tester) async {
        final config = _MockConfigRepository();
        when(config.getChatPhoneSharing).thenAnswer((_) async => true);
        getIt.registerSingleton<IConfigRepository>(config);
        addTearDown(() => getIt.unregister<IConfigRepository>());

        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        await _pump(tester, bloc);

        await tester.enterText(
          find.byType(TextField),
          'appelle moi au 06 12 34 56 78',
        );
        await tester.pump();
        await tester.tap(
          find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
        );
        await tester.pump(const Duration(milliseconds: 400));

        verify(
          () => bloc.add(any(that: isA<ChatTextSendRequested>())),
        ).called(1);
        expect(find.textContaining('gardez les échanges'), findsNothing);
      },
    );

    testWidgets('partage autorisé : un e-mail reste bloqué', (tester) async {
      final config = _MockConfigRepository();
      when(config.getChatPhoneSharing).thenAnswer((_) async => true);
      getIt.registerSingleton<IConfigRepository>(config);
      addTearDown(() => getIt.unregister<IConfigRepository>());

      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      await tester.enterText(find.byType(TextField), 'écris à kadi@gmail.com');
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
      );
      await tester.pump(const Duration(milliseconds: 400));

      verifyNever(() => bloc.add(any(that: isA<ChatTextSendRequested>())));
      expect(find.textContaining('gardez les échanges'), findsOneWidget);
    });

    testWidgets('le menu ⋯ propose de signaler et de bloquer l interlocuteur', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      expect(find.text('Signaler Modibo Coulibaly'), findsOneWidget);
      expect(find.text('Bloquer Modibo Coulibaly'), findsOneWidget);
      expect(find.text('Supprimer la conversation'), findsOneWidget);
    });

    testWidgets(
      // I4 : « Bloquer X » depuis le menu ⋯ du chat doit ouvrir directement
      // le dialogue de confirmation (showBlockConfirmDialog), jamais un
      // second menu ⋯ intermédiaire (showBlockMenu) qui redirait le même
      // libellé une deuxième fois.
      'bloquer depuis le menu du chat ouvre directement le dialogue de confirmation',
      (tester) async {
        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        await _pump(tester, bloc);

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bloquer Modibo Coulibaly'));
        await tester.pumpAndSettle();

        // Le dialogue de confirmation est là, sans passer par un second menu
        // à une seule entrée qui répéterait « Bloquer Modibo Coulibaly ».
        expect(find.text('Bloquer Modibo ?'), findsOneWidget);
        expect(find.text('Bloquer Modibo Coulibaly'), findsNothing);
      },
    );

    // Sentry FLUTTER-5E : l'en-tête (avatar + nom) ouvre le profil public.
    testWidgets('toucher l en-tête ouvre le profil public du correspondant', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      String? pushedPath;
      Object? pushedExtra;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: ChatScreen(
              conversation: _conversation,
              onNavigate: (path, extra) {
                pushedPath = path;
                pushedExtra = extra;
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.bySemanticsLabel('Voir le profil de Modibo Coulibaly'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('chat-participant-header')));
      await tester.pump();

      expect(pushedPath, '/profile/public');
      expect(pushedExtra, isA<ProfilePublicArgs>());
      expect((pushedExtra! as ProfilePublicArgs).userId, 'uid-1');
    });

    group('présence de l’interlocuteur', () {
      final now = DateTime(2026, 12, 27, 12);

      Future<void> pumpWithPresence(
        WidgetTester tester,
        ConversationPresence presence, {
        ThemeData? theme,
        ConversationModel conversation = _conversation,
      }) async {
        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        final reveal = _MockContactRevealBloc();
        when(() => reveal.state).thenReturn(const ContactRevealInitial());
        final cubit = _MockPresenceCubit();
        whenListen(
          cubit,
          const Stream<Map<String, ConversationPresence>>.empty(),
          initialState: {conversation.id: presence},
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme ?? AppTheme.light(),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<ChatBloc>.value(value: bloc),
                BlocProvider<ConversationPresenceCubit>.value(value: cubit),
                BlocProvider<ContactRevealBloc>.value(value: reveal),
              ],
              child: ChatScreen(conversation: conversation),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
      }

      testWidgets('affichée sous le nom et annoncée au lecteur d’écran', (
        tester,
      ) async {
        await pumpWithPresence(
          tester,
          ConversationPresence(online: true, lastSeenAt: now, readAt: now),
        );

        expect(find.byType(DonyPresenceDot), findsOneWidget);
        expect(
          find.bySemanticsLabel('Voir le profil de Modibo Coulibaly, En ligne'),
          findsOneWidget,
        );
      });

      for (final (name, setLanguage, text) in [
        ('français', () {}, 'Actif il y a 45 min'),
        ('anglais', useEnglish, 'Active 45 min ago'),
      ]) {
        testWidgets('360 dp avec le bouton d’appel, $name : présence entière, '
            'seul le rôle est coupé', (tester) async {
          setLanguage();
          await loadAppFonts();
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pumpWithPresence(
            tester,
            ConversationPresence(
              online: false,
              lastSeenAt: now.subtract(const Duration(minutes: 45)),
              readAt: now,
            ),
            conversation: const ConversationModel(
              id: 'conv-1',
              bidId: 'bid-1',
              firestoreConversationId: 'conv_bid-1',
              callAvailable: true,
              otherParticipant: ParticipantModel(
                id: 'uid-1',
                name: 'Ibrahim B.',
                role: 'Destinataire',
                kycVerified: true,
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          final subtitle = find.byKey(const Key('chat-participant-subtitle'));
          final widget = tester.widget<Text>(subtitle);
          expect(widget.textSpan!.toPlainText(), '$text · Destinataire');
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: widget.style!.copyWith(fontWeight: FontWeight.w600),
            ),
            textDirection: Directionality.of(tester.element(subtitle)),
          )..layout();
          expect(painter.width, lessThan(tester.getSize(subtitle).width));
        });
      }
    });

    testWidgets('compte supprimé (readOnly) : en-tête non cliquable', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: const ChatScreen(
              conversation: ConversationModel(
                id: 'conv-1',
                bidId: 'bid-1',
                firestoreConversationId: 'conv_bid-1',
                otherParticipant: _participant,
                readOnly: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('chat-participant-header')), findsNothing);
    });

    testWidgets(
      'fil purgé après livraison : vide, en lecture seule, bandeau de constat',
      (tester) async {
        when(() => bloc.state).thenReturn(const ChatReadOnly([]));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<ChatBloc>.value(
              value: bloc,
              child: const ChatScreen(
                conversation: ConversationModel(
                  id: 'conv-1',
                  bidId: 'bid-1',
                  firestoreConversationId: 'conv_bid-1',
                  otherParticipant: _participant,
                  messagesPurged: true,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Messages supprimés'), findsOneWidget);
        expect(
          find.textContaining('ont été supprimés 3 jours après la livraison'),
          findsOneWidget,
        );
        expect(
          find.textContaining('a quitté cette conversation'),
          findsNothing,
        );
        verify(
          () => bloc.add(
            any(
              that: isA<ChatSubscribeRequested>().having(
                (e) => e.isReadOnly,
                'isReadOnly',
                isTrue,
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets('fil ouvert : la règle des 3 jours est rappelée en tête', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);
      expect(
        find.textContaining('supprimés 3 jours après la livraison du colis'),
        findsOneWidget,
      );
    });

    testWidgets('signaler ouvre le formulaire avec la cible utilisateur', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));

      Object? pushedExtra;
      String? pushedPath;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: ChatScreen(
              conversation: _conversation,
              onNavigate: (path, extra) {
                pushedPath = path;
                pushedExtra = extra;
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Signaler Modibo Coulibaly'));
      await tester.pumpAndSettle();

      expect(pushedPath, '/settings/report-incident');
      expect(pushedExtra, {
        'targetType': IncidentTargetType.user,
        'targetId': 'uid-1',
      });
    });
  });

  // ── Réaction aux blocages ────────────────────────────────────────────────
  group('ChatScreen — blocage de l\'interlocuteur', () {
    /// Monte l'écran et collecte les navigations demandées.
    Future<List<String>> pumpAndCollect(WidgetTester tester) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      final routes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: ChatScreen(
              conversation: _conversation,
              onNavigate: (path, _) => routes.add(path),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      return routes;
    }

    testWidgets('bloquer l\'interlocuteur ramène à la liste', (tester) async {
      final routes = await pumpAndCollect(tester);

      getIt<BlockEventsService>().notifyBlocked('uid-1');
      await tester.pump(const Duration(milliseconds: 50));

      expect(routes, ['/messages']);
    });

    testWidgets('un déblocage laisse la conversation ouverte', (tester) async {
      final routes = await pumpAndCollect(tester);

      getIt<BlockEventsService>().notifyUnblocked('uid-1');
      await tester.pump(const Duration(milliseconds: 50));

      expect(routes, isEmpty);
    });

    testWidgets('bloquer quelqu\'un d\'autre ne quitte pas l\'écran', (
      tester,
    ) async {
      final routes = await pumpAndCollect(tester);

      getIt<BlockEventsService>().notifyBlocked('un-autre-uid');
      await tester.pump(const Duration(milliseconds: 50));

      expect(routes, isEmpty);
    });
  });

  // K3 : `state.error.message` (detail brut du serveur) remplacé par
  // ErrorPresenter.show, qui résout via ErrorCatalog selon la langue.
  group('appel — erreur ContactReveal', () {
    setUp(() => setSmsAuthEnabled(true));
    tearDown(() => setSmsAuthEnabled(kSmsAuthEnabledDefault));

    testWidgets(
      'en anglais : échec serveur affiche le texte anglais du catalogue',
      (tester) async {
        useEnglish();
        DonySnackbar.clearDedup();
        when(() => bloc.state).thenReturn(const ChatLoaded([]));

        const participant = ParticipantModel(
          id: 'uid-2',
          name: 'Fatou Ba',
          phoneAvailable: true,
        );
        const conversation = ConversationModel(
          id: 'conv-2',
          bidId: 'bid-2',
          firestoreConversationId: 'conv_bid-2',
          otherParticipant: participant,
          // Le téléphone n'est proposé qu'à côté de l'appel Yadony.
          callAvailable: true,
        );

        final reveal = _MockContactRevealBloc();
        whenListen(
          reveal,
          Stream<ContactRevealState>.fromIterable([
            const ContactRevealError(ForbiddenException('Numéro indisponible')),
          ]),
          initialState: const ContactRevealInitial(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<ChatBloc>.value(value: bloc),
                BlocProvider<ContactRevealBloc>.value(value: reveal),
              ],
              child: const ChatScreen(conversation: conversation),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.textContaining('Numéro indisponible'), findsNothing);
        expect(
          find.textContaining('You don\'t have permission to do this.'),
          findsOneWidget,
        );
      },
    );
  });

  group('badge GP Pro dans l\'en-tête', () {
    testWidgets('interlocuteur GP Pro → badge compact affiché', (tester) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: const ChatScreen(conversation: _gpProConversation),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(GpProBadge), findsOneWidget);
    });

    testWidgets('tap sur le badge : ouvre le profil, pas la feuille GP Pro', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      String? pushedPath;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: ChatScreen(
              conversation: _gpProConversation,
              onNavigate: (path, extra) => pushedPath = path,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      final badge = tester.widget<GpProBadge>(find.byType(GpProBadge));
      expect(badge.interactive, isFalse);
      await tester.tap(find.byType(GpProBadge));
      await tester.pump();
      expect(pushedPath, '/profile/public');
      expect(find.byType(GpProInfoSheet), findsNothing);
    });

    testWidgets('libellé de l\'en-tête : annonce GP Pro seulement si GP Pro', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: const ChatScreen(conversation: _gpProConversation),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.bySemanticsLabel('Voir le profil de Oumar Sow, GP Pro'),
        findsOneWidget,
      );

      await _pump(tester, bloc);
      expect(
        find.bySemanticsLabel('Voir le profil de Modibo Coulibaly'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('GP Pro')), findsNothing);
    });

    testWidgets('interlocuteur ordinaire → pas de badge', (tester) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      await _pump(tester, bloc);

      expect(find.byType(GpProBadge), findsNothing);
    });
  });

  group('conversation voyageur ↔ destinataire (lot 3C)', () {
    setUp(() => setSmsAuthEnabled(true));
    tearDown(() => setSmsAuthEnabled(kSmsAuthEnabledDefault));

    ConversationModel recipientConversation(
      String role, {
      String? viewerRole,
    }) => ConversationModel(
      id: 'conv-r',
      bidId: 'bid-r',
      firestoreConversationId: 'rconv_bid-r',
      otherParticipant: ParticipantModel(
        id: 'uid-r',
        name: 'Awa Diallo',
        role: role,
        // Même si un back le laissait passer, aucun appel dans ce type.
        phoneAvailable: true,
      ),
      tripOrigin: 'Paris',
      tripDestination: 'Dakar',
      kind: ConversationModel.kindRecipientTraveler,
      viewerRole: viewerRole,
    );

    Future<List<String>> pumpRecipient(
      WidgetTester tester,
      ConversationModel conversation,
    ) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      final reveal = _MockContactRevealBloc();
      when(() => reveal.state).thenReturn(const ContactRevealInitial());
      final routes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider<ChatBloc>.value(value: bloc),
              BlocProvider<ContactRevealBloc>.value(value: reveal),
            ],
            child: ChatScreen(
              conversation: conversation,
              onNavigate: (path, _) => routes.add(path),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      return routes;
    }

    testWidgets('destinataire : rôle servi, pas d\'appel, bandeau vers '
        '/receptions', (tester) async {
      final routes = await pumpRecipient(
        tester,
        recipientConversation('Voyageur'),
      );

      expect(find.text('Voyageur'), findsOneWidget);
      expect(find.byTooltip('Appeler'), findsNothing);
      expect(find.text('Colis à recevoir'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-trip-banner')));
      await tester.pump();

      expect(routes, ['/receptions/bid-r']);
    });

    testWidgets('voyageur : bandeau vers /bids, toujours sans appel', (
      tester,
    ) async {
      final routes = await pumpRecipient(
        tester,
        recipientConversation('Destinataire'),
      );

      expect(find.text('Destinataire'), findsOneWidget);
      expect(find.byTooltip('Appeler'), findsNothing);
      expect(find.text('Trajet lié'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-trip-banner')));
      await tester.pump();

      expect(routes, ['/bids/bid-r']);
    });

    testWidgets('viewerRole RECIPIENT prime sur le rôle servi', (tester) async {
      final routes = await pumpRecipient(
        tester,
        recipientConversation('Destinataire', viewerRole: 'RECIPIENT'),
      );

      expect(find.text('Colis à recevoir'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-trip-banner')));
      await tester.pump();

      expect(routes, ['/receptions/bid-r']);
    });

    testWidgets('viewerRole TRAVELER prime sur le rôle servi', (tester) async {
      final routes = await pumpRecipient(
        tester,
        recipientConversation('Voyageur', viewerRole: 'TRAVELER'),
      );

      expect(find.text('Trajet lié'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-trip-banner')));
      await tester.pump();

      expect(routes, ['/bids/bid-r']);
    });

    testWidgets('fil expéditeur ↔ voyageur : appel et bandeau inchangés', (
      tester,
    ) async {
      final routes = await pumpRecipient(
        tester,
        const ConversationModel(
          id: 'conv-s',
          bidId: 'bid-s',
          firestoreConversationId: 'conv_bid-s',
          otherParticipant: ParticipantModel(
            id: 'uid-s',
            name: 'Moussa',
            role: 'Voyageur',
            phoneAvailable: true,
          ),
          tripOrigin: 'Paris',
          tripDestination: 'Dakar',
          callAvailable: true,
        ),
      );

      expect(find.byTooltip('Appeler'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-trip-banner')));
      await tester.pump();

      expect(routes, ['/bids/bid-s']);
    });
  });

  group('appel Yadony ou téléphone (appels audio)', () {
    setUpAll(
      () => registerFallbackValue(const ContactRevealRequested('fallback')),
    );
    setUp(() => setSmsAuthEnabled(true));
    tearDown(() => setSmsAuthEnabled(kSmsAuthEnabledDefault));

    ConversationModel conversation({
      required bool callAvailable,
      bool phoneAvailable = true,
      String kind = ConversationModel.kindSenderTraveler,
      String? parcelStatus,
      bool mediaAllowed = false,
    }) => ConversationModel(
      id: 'conv-c',
      bidId: 'bid-c',
      firestoreConversationId: 'conv_bid-c',
      otherParticipant: ParticipantModel(
        id: 'uid-c',
        name: 'Moussa K.',
        phoneAvailable: phoneAvailable,
      ),
      kind: kind,
      callAvailable: callAvailable,
      parcelStatus: parcelStatus,
      mediaAllowed: mediaAllowed,
    );

    late _MockKycBloc kycBloc;

    setUp(() {
      kycBloc = _MockKycBloc();
      when(() => kycBloc.state).thenReturn(const KycInitial());
    });

    _MockAuthBloc authFor(String kycStatus) {
      final auth = _MockAuthBloc();
      when(() => auth.isClosed).thenReturn(false);
      when(() => auth.state).thenReturn(
        AuthAuthenticated(
          UserModel(
            id: 'me',
            roles: const ['SENDER'],
            kycStatus: kycStatus,
            status: 'ACTIVE',
          ),
        ),
      );
      return auth;
    }

    Future<(List<(String, Object?)>, _MockContactRevealBloc)> pumpChat(
      WidgetTester tester,
      ConversationModel conv, {
      String? viewerKycStatus,
    }) async {
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
      final reveal = _MockContactRevealBloc();
      when(() => reveal.state).thenReturn(const ContactRevealInitial());
      final routes = <(String, Object?)>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider<ChatBloc>.value(value: bloc),
              BlocProvider<ContactRevealBloc>.value(value: reveal),
              if (viewerKycStatus != null) ...[
                BlocProvider<AuthBloc>.value(value: authFor(viewerKycStatus)),
                BlocProvider<KycBloc>.value(value: kycBloc),
              ],
            ],
            child: ChatScreen(
              conversation: conv,
              onNavigate: (path, extra) => routes.add((path, extra)),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      return (routes, reveal);
    }

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Appeler'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets(
      'les deux modes : la feuille propose Yadony ou téléphone, Yadony ouvre l\'appel',
      (tester) async {
        final (routes, _) = await pumpChat(
          tester,
          conversation(callAvailable: true),
        );

        await openSheet(tester);
        expect(find.text('Appel Yadony'), findsOneWidget);
        expect(find.text('Appel téléphone'), findsOneWidget);

        await tester.tap(find.text('Appel Yadony'));
        await tester.pump(const Duration(milliseconds: 400));

        expect(routes.single.$1, '/calls/pending');
        final args = routes.single.$2! as CallScreenArgs;
        expect(args.conversationId, 'conv-c');
        expect(args.remoteName, 'Moussa K.');
      },
    );

    testWidgets('les deux modes : téléphone révèle le numéro', (tester) async {
      final (routes, reveal) = await pumpChat(
        tester,
        conversation(callAvailable: true),
      );

      await openSheet(tester);
      await tester.tap(find.text('Appel téléphone'));
      await tester.pump(const Duration(milliseconds: 400));

      verify(
        () => reveal.add(any(that: isA<ContactRevealRequested>())),
      ).called(1);
      expect(routes, isEmpty);
    });

    testWidgets(
      'numéro masqué : un seul tap lance l\'appel Yadony, sans feuille',
      (tester) async {
        final (routes, _) = await pumpChat(
          tester,
          conversation(callAvailable: true, phoneAvailable: false),
        );

        await tester.tap(find.byTooltip('Appeler'));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Appel téléphone'), findsNothing);
        expect(routes.single.$1, '/calls/pending');
      },
    );

    group('commande en ligne en discussion (shopping lot 3)', () {
      testWidgets('banner links back to the negotiation', (tester) async {
        final (routes, _) = await pumpChat(
          tester,
          conversation(
            callAvailable: true,
            parcelStatus: 'NEGOTIATING',
            mediaAllowed: true,
          ),
        );

        expect(
          find.byKey(const Key('chat-shopping-negotiation-banner')),
          findsOneWidget,
        );
        expect(find.text('Commande en discussion'), findsOneWidget);
        await tester.tap(find.text('Voir les propositions'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(routes.single.$1, '/bids/bid-c/negotiation');
      });

      for (final locale in [AppL10n.fr, AppL10n.en]) {
        testWidgets('banner fits one line per text at 360 dp '
            '(${locale.languageCode})', (tester) async {
          if (locale == AppL10n.en) {
            enableEnglish();
            useEnglish();
          }
          await tester.binding.setSurfaceSize(const Size(360, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          when(() => bloc.state).thenReturn(const ChatLoaded([]));
          final reveal = _MockContactRevealBloc();
          when(() => reveal.state).thenReturn(const ContactRevealInitial());
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<ChatBloc>.value(value: bloc),
                  BlocProvider<ContactRevealBloc>.value(value: reveal),
                ],
                child: ChatScreen(
                  conversation: conversation(
                    callAvailable: true,
                    parcelStatus: 'NEGOTIATING',
                  ),
                  onNavigate: (_, _) {},
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));

          expect(tester.takeException(), isNull);
          final link = find.byKey(const Key('chat-shopping-negotiation-link'));
          expect(link, findsOneWidget);
          expect(
            tester.widget<Text>(link).data,
            locale == AppL10n.en ? 'See offers' : 'Voir les propositions',
          );
          // Une seule ligne : hauteur d'une ligne de texte.
          expect(tester.getSize(link).height, lessThan(24));
        });
      }

      testWidgets('ordinary conversation: no order banner', (tester) async {
        await pumpChat(
          tester,
          conversation(callAvailable: true, parcelStatus: 'ACCEPTED'),
        );
        expect(
          find.byKey(const Key('chat-shopping-negotiation-banner')),
          findsNothing,
        );
      });

      testWidgets('voice and call follow mediaAllowed and callAvailable', (
        tester,
      ) async {
        await pumpChat(
          tester,
          conversation(callAvailable: true, parcelStatus: 'NEGOTIATING'),
        );
        expect(find.byTooltip('Appeler'), findsOneWidget);
      });

      testWidgets('call hidden when the back says callAvailable false', (
        tester,
      ) async {
        await pumpChat(
          tester,
          conversation(callAvailable: false, parcelStatus: 'NEGOTIATING'),
        );
        expect(find.byTooltip('Appeler'), findsNothing);
      });

      for (final status in ['NEGOTIATING', 'AWAITING_PAYMENT', 'PENDING']) {
        testWidgets('phone number never shown during negotiation ($status)', (
          tester,
        ) async {
          final (routes, reveal) = await pumpChat(
            tester,
            conversation(callAvailable: true, parcelStatus: status),
          );

          await tester.tap(find.byTooltip('Appeler'));
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.text('Appel téléphone'), findsNothing);
          expect(routes.single.$1, '/calls/pending');
          verifyNever(() => reveal.add(any()));
        });
      }
    });

    testWidgets(
      'appel Yadony impossible : pas de bouton, même avec le numéro',
      (tester) async {
        await pumpChat(tester, conversation(callAvailable: false));
        expect(find.byTooltip('Appeler'), findsNothing);
      },
    );

    testWidgets('compte vérifié : un tap lance l\'appel, aucune feuille KYC', (
      tester,
    ) async {
      final (routes, _) = await pumpChat(
        tester,
        conversation(callAvailable: true, phoneAvailable: false),
        viewerKycStatus: 'VERIFIED',
      );

      await tester.tap(find.byTooltip('Appeler'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Vérification requise'), findsNothing);
      expect(routes.single.$1, '/calls/pending');
    });

    testWidgets(
      'compte non vérifié : l\'icône reste, la feuille de vérification '
      's\'ouvre et aucun appel ne part',
      (tester) async {
        final (routes, reveal) = await pumpChat(
          tester,
          conversation(callAvailable: true),
          viewerKycStatus: 'NOT_STARTED',
        );
        expect(find.byTooltip('Appeler'), findsOneWidget);

        await openSheet(tester);

        expect(find.text('Vérification requise'), findsOneWidget);
        expect(
          find.textContaining('seuls les comptes vérifiés peuvent appeler'),
          findsOneWidget,
        );
        expect(find.text('Vérifier mon identité'), findsOneWidget);
        expect(find.text('Plus tard'), findsOneWidget);
        expect(find.text('Appel Yadony'), findsNothing);
        expect(routes, isEmpty);
        verifyNever(() => reveal.add(any()));
        tester.takeException();
      },
    );

    testWidgets('identité en cours : message adapté, aucun appel', (
      tester,
    ) async {
      final (routes, _) = await pumpChat(
        tester,
        conversation(callAvailable: true),
        viewerKycStatus: 'PENDING',
      );

      await openSheet(tester);

      expect(
        find.textContaining('Vous pourrez appeler une fois votre identité'),
        findsOneWidget,
      );
      expect(routes, isEmpty);
    });

    testWidgets(
      'question avant réservation : jamais le téléphone, un tap lance '
      'l\'appel Yadony',
      (tester) async {
        final (routes, reveal) = await pumpChat(
          tester,
          conversation(
            callAvailable: true,
            kind: ConversationModel.kindInquiry,
          ),
          viewerKycStatus: 'VERIFIED',
        );

        await tester.tap(find.byTooltip('Appeler'));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Appel téléphone'), findsNothing);
        expect(routes.single.$1, '/calls/pending');
        verifyNever(() => reveal.add(any()));
      },
    );

    testWidgets(
      'destinataire : jamais le téléphone, un tap lance l\'appel Yadony',
      (tester) async {
        final (routes, reveal) = await pumpChat(
          tester,
          conversation(
            callAvailable: true,
            kind: ConversationModel.kindRecipientTraveler,
          ),
        );

        await tester.tap(find.byTooltip('Appeler'));
        await tester.pump(const Duration(milliseconds: 400));

        expect(routes.single.$1, '/calls/pending');
        verifyNever(() => reveal.add(any()));
      },
    );
    group('messagerie coupée par un admin (FLUTTER-CT/CV)', () {
      late _MockAuthBloc auth;

      setUp(() {
        auth = _MockAuthBloc();
        registerFallbackValue(const AuthProfileRefreshRequested());
        when(() => auth.isClosed).thenReturn(false);
      });

      Future<void> pumpWithAuth(WidgetTester tester, AuthState state) async {
        when(() => auth.state).thenReturn(state);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: auth),
                BlocProvider<ChatBloc>.value(value: bloc),
              ],
              child: const ChatScreen(conversation: _conversation),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
      }

      UserModel user({DateTime? mutedUntil}) => UserModel(
        id: 'me',
        roles: const ['SENDER'],
        kycStatus: 'VERIFIED',
        status: 'ACTIVE',
        messagingMutedUntil: mutedUntil,
      );

      testWidgets('coupure en cours : bandeau à la place de la saisie, '
          'profil relu', (tester) async {
        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        final until = DateTime.now().add(const Duration(days: 2));
        await pumpWithAuth(tester, AuthAuthenticated(user(mutedUntil: until)));

        expect(find.text('Messagerie suspendue'), findsOneWidget);
        expect(
          find.textContaining(
            'Un administrateur a suspendu votre messagerie '
            "jusqu'au",
          ),
          findsOneWidget,
        );
        expect(find.text('Contacter le support'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        verify(() => auth.add(const AuthProfileRefreshRequested())).called(1);
      });

      testWidgets('coupure sans fin : « jusqu\'à nouvel ordre »', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        final until = DateTime.now().add(const Duration(days: 36500));
        await pumpWithAuth(tester, AuthAuthenticated(user(mutedUntil: until)));

        expect(find.textContaining("jusqu'à nouvel ordre"), findsOneWidget);
      });

      testWidgets('sans coupure : saisie normale, profil non relu', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(const ChatLoaded([]));
        await pumpWithAuth(tester, AuthAuthenticated(user()));

        expect(find.text('Messagerie suspendue'), findsNothing);
        expect(find.byType(TextField), findsOneWidget);
        verifyNever(() => auth.add(any()));
      });

      testWidgets('envoi refusé : texte rendu, message, profil relu', (
        tester,
      ) async {
        const loaded = ChatLoaded([]);
        final controller = StreamController<ChatState>.broadcast();
        addTearDown(controller.close);
        when(() => bloc.state).thenReturn(loaded);
        when(() => bloc.stream).thenAnswer((_) => controller.stream);
        await pumpWithAuth(tester, AuthAuthenticated(user()));

        controller.add(const ChatSendRejected(loaded, text: 'Bonjour Kadi'));
        await tester.pump();
        controller.add(loaded);
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          find.textContaining("Votre message n'a pas pu être envoyé"),
          findsOneWidget,
        );
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.controller?.text, 'Bonjour Kadi');
        verify(() => auth.add(const AuthProfileRefreshRequested())).called(1);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets(
        'envoi échoué (FLUTTER-KW) : texte rendu, « Réessayer » rejoue '
        "l'envoi et vide le champ",
        (tester) async {
          const loaded = ChatLoaded([]);
          const retry = ChatTextSendRequested(
            firestoreConversationId: 'conv_bid-1',
            conversationId: 'conv-1',
            senderFirebaseUid: 'uid-1',
            body: 'Bonjour Kadi',
          );
          final controller = StreamController<ChatState>.broadcast();
          addTearDown(controller.close);
          when(() => bloc.state).thenReturn(loaded);
          when(() => bloc.isClosed).thenReturn(false);
          when(() => bloc.stream).thenAnswer((_) => controller.stream);
          await pumpWithAuth(tester, AuthAuthenticated(user()));

          controller.add(
            const ChatSendFailed(loaded, retry: retry, text: 'Bonjour Kadi'),
          );
          await tester.pump();
          controller.add(loaded);
          await tester.pump(const Duration(milliseconds: 400));

          expect(
            find.textContaining('Vérifiez votre connexion'),
            findsOneWidget,
          );
          final field = tester.widget<TextField>(find.byType(TextField));
          expect(field.controller?.text, 'Bonjour Kadi');
          verifyNever(() => auth.add(any()));

          // La SnackBar flotte hors de la zone de test : l'action est
          // déclenchée directement.
          tester
              .widget<SnackBarAction>(find.byType(SnackBarAction))
              .onPressed();
          await tester.pump();

          verify(() => bloc.add(retry)).called(1);
          expect(field.controller?.text, isEmpty);
          await tester.pump(const Duration(seconds: 5));
        },
      );
    });
  });

  // ── Brouillon par conversation (FLUTTER-CY) ──────────────────────────────
  group('brouillon de message', () {
    final stored = <String, dynamic>{};
    late ChatDraftStore drafts;

    const otherConversation = ConversationModel(
      id: 'conv-2',
      bidId: 'bid-2',
      firestoreConversationId: 'conv_bid-2',
      otherParticipant: _participant,
    );

    setUp(() {
      stored.clear();
      drafts = ChatDraftStore(mapBackedBox(stored));
      getIt.registerSingleton<ChatDraftStore>(drafts);
      when(() => bloc.state).thenReturn(const ChatLoaded([]));
    });

    tearDown(() => getIt.unregister<ChatDraftStore>());

    Future<void> open(
      WidgetTester tester, [
      ConversationModel conversation = _conversation,
    ]) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: ChatScreen(conversation: conversation),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// Quitte le chat : l'écran est démonté, comme au retour arrière.
    Future<void> leave(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }

    String fieldText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    testWidgets('le texte non envoyé est gardé à la sortie du chat', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Je passe demain');
      await leave(tester);

      expect(drafts.read('conv-1'), 'Je passe demain');
    });

    testWidgets('le brouillon revient à la réouverture', (tester) async {
      await drafts.save('conv-1', 'Je passe demain');
      await open(tester);

      expect(fieldText(tester), 'Je passe demain');
    });

    testWidgets('envoyer efface le brouillon', (tester) async {
      await drafts.save('conv-1', 'Bonjour Kadi');
      await open(tester);

      await tester.tap(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
      );
      await tester.pump();

      verify(() => bloc.add(any(that: isA<ChatTextSendRequested>()))).called(1);
      expect(drafts.read('conv-1'), '');
      await leave(tester);
      expect(drafts.read('conv-1'), '');
    });

    testWidgets('chaque conversation garde son propre brouillon', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'pour la conv 1');
      await leave(tester);

      await open(tester, otherConversation);
      expect(fieldText(tester), isEmpty);
      await tester.enterText(find.byType(TextField), 'pour la conv 2');
      await leave(tester);

      await open(tester);
      expect(fieldText(tester), 'pour la conv 1');
      expect(drafts.read('conv-2'), 'pour la conv 2');
    });

    testWidgets('un envoi bloqué par le filtre garde le brouillon', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(
        find.byType(TextField),
        'appelle moi au 06 12 34 56 78',
      );
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'send'),
      );
      await tester.pump(const Duration(milliseconds: 100));
      verifyNever(() => bloc.add(any(that: isA<ChatTextSendRequested>())));
      await leave(tester);

      expect(drafts.read('conv-1'), 'appelle moi au 06 12 34 56 78');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('vider le champ puis sortir supprime le brouillon', (
      tester,
    ) async {
      await drafts.save('conv-1', 'ancien texte');
      await open(tester);
      await tester.enterText(find.byType(TextField), '');
      await leave(tester);

      expect(drafts.read('conv-1'), '');
    });

    testWidgets('fil en lecture seule : ni restauré ni enregistré', (
      tester,
    ) async {
      const readOnly = ConversationModel(
        id: 'conv-ro',
        bidId: 'bid-ro',
        firestoreConversationId: 'conv_bid-ro',
        otherParticipant: _participant,
        readOnly: true,
      );
      await drafts.save('conv-ro', 'vieux brouillon');
      await open(tester, readOnly);
      expect(fieldText(tester), isEmpty);
      await leave(tester);
      expect(drafts.read('conv-ro'), 'vieux brouillon');
    });

    testWidgets('app passée en arrière-plan : brouillon écrit sans sortir', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'en cours');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();

      expect(drafts.read('conv-1'), 'en cours');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });

  // FLUTTER-CD : « Consultez les instructions de retrait dans le suivi »
  // laissait l'utilisateur chercher le suivi lui-même.
  group('message système qui renvoie au suivi', () {
    const arrived =
        'Votre voyageur est arrivé à destination. Consultez les instructions '
        'de retrait dans le suivi.';

    Future<List<String>> pumpWith(
      WidgetTester tester,
      List<MessageModel> messages, {
      ConversationModel conversation = _conversation,
    }) async {
      when(() => bloc.state).thenReturn(ChatLoaded(messages));
      final reveal = _MockContactRevealBloc();
      when(() => reveal.state).thenReturn(const ContactRevealInitial());
      final routes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider<ChatBloc>.value(value: bloc),
              BlocProvider<ContactRevealBloc>.value(value: reveal),
            ],
            child: ChatScreen(
              conversation: conversation,
              onNavigate: (path, _) => routes.add(path),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      return routes;
    }

    testWidgets('lien « Voir le suivi » sous le message, vers le bid', (
      tester,
    ) async {
      final routes = await pumpWith(tester, [
        _makeMsg(
          id: 's1',
          body: arrived,
          senderId: 'SYSTEM',
          type: MessageType.system,
        ),
      ]);

      final link = find.byKey(const Key('chat-system-open-tracking'));
      expect(link, findsOneWidget);
      expect(find.text('Voir le suivi'), findsOneWidget);
      // Juste sous le message.
      expect(
        tester.getTopLeft(link).dy,
        greaterThan(tester.getBottomLeft(find.text(arrived)).dy - 1),
      );

      await tester.tap(link);
      await tester.pump();
      expect(routes, ['/bids/bid-1']);
    });

    // Le back écrit le message une seule fois, avec les deux langues : l'app en
    // français d'un voyageur le lisait en anglais, langue de l'expéditeur.
    testWidgets('écrit dans deux langues : affiché dans celle de l’app', (
      tester,
    ) async {
      await pumpWith(tester, [
        MessageModel.fromFirestore('s1', {
          'senderId': 'SYSTEM',
          'type': 'SYSTEM',
          'body':
              'Your traveler has arrived. Check the pickup instructions '
              'in the tracking.',
          'bodyByLanguage': {
            'fr': arrived,
            'en':
                'Your traveler has arrived. Check the pickup instructions '
                'in the tracking.',
          },
          'sentAt': '2026-12-25T10:00:00.000Z',
        }),
      ]);

      expect(find.text(arrived), findsOneWidget);
      expect(find.textContaining('Your traveler'), findsNothing);
      expect(
        find.byKey(const Key('chat-system-open-tracking')),
        findsOneWidget,
      );
    });

    testWidgets('destinataire : le lien mène à sa réception', (tester) async {
      setSmsAuthEnabled(true);
      addTearDown(() => setSmsAuthEnabled(kSmsAuthEnabledDefault));
      final routes = await pumpWith(
        tester,
        [
          _makeMsg(
            id: 's1',
            body: arrived,
            senderId: 'SYSTEM',
            type: MessageType.system,
          ),
        ],
        conversation: const ConversationModel(
          id: 'conv-r',
          bidId: 'bid-r',
          firestoreConversationId: 'rconv_bid-r',
          otherParticipant: ParticipantModel(
            id: 'uid-r',
            name: 'Awa Diallo',
            role: 'Voyageur',
          ),
          kind: ConversationModel.kindRecipientTraveler,
          viewerRole: 'RECIPIENT',
        ),
      );

      await tester.tap(find.byKey(const Key('chat-system-open-tracking')));
      await tester.pump();
      expect(routes, ['/receptions/bid-r']);
    });

    testWidgets('autre message système ou message d\'un participant : rien', (
      tester,
    ) async {
      await pumpWith(tester, [
        _makeMsg(
          id: 's0',
          body:
              'Connexion établie ! Vous pouvez maintenant échanger pour '
              'organiser la remise.',
          senderId: 'SYSTEM',
          type: MessageType.system,
        ),
        // Même texte écrit par une personne : pas un message de la plateforme.
        _makeMsg(id: 'm1', body: arrived),
      ]);

      expect(find.byKey(const Key('chat-system-open-tracking')), findsNothing);
    });
  });

  group('systemMessageLinksToTracking', () {
    MessageModel sys(String? body, {String? deletedAt}) => MessageModel(
      id: 's',
      senderId: 'SYSTEM',
      body: body,
      type: MessageType.system,
      sentAt: DateTime(2026, 10, 7),
      deletedAt: deletedAt,
    );

    test('détecte les renvois au suivi, sans tenir compte de la casse', () {
      expect(
        systemMessageLinksToTracking(
          sys('Consultez les instructions de retrait dans le suivi.'),
        ),
        isTrue,
      );
      expect(
        systemMessageLinksToTracking(sys('Les instructions DANS LE SUIVI')),
        isTrue,
      );
      expect(
        systemMessageLinksToTracking(
          sys('See the pickup instructions in the tracking.'),
        ),
        isTrue,
      );
    });

    test('ignore les autres messages', () {
      expect(systemMessageLinksToTracking(sys('Connexion établie !')), isFalse);
      expect(systemMessageLinksToTracking(sys(null)), isFalse);
      expect(systemMessageLinksToTracking(sys('')), isFalse);
      expect(
        systemMessageLinksToTracking(sys('dans le suivi', deletedAt: 'x')),
        isFalse,
      );
      expect(
        systemMessageLinksToTracking(
          _makeMsg(id: 't', body: 'regarde dans le suivi'),
        ),
        isFalse,
      );
    });

    test('trackingPathFor : bid ou réception selon le spectateur', () {
      expect(trackingPathFor(_conversation), '/bids/bid-1');
    });
  });
}
