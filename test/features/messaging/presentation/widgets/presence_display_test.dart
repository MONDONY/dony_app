import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/messaging/bloc/conversation_presence/conversation_presence_cubit.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/features/messaging/data/presence_repository.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_participant_title.dart';
import 'package:dony/features/messaging/presentation/widgets/conversation_tile.dart';
import 'package:dony/features/messaging/presentation/widgets/presence_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/l10n_test_helpers.dart';

class _MockPresenceRepository extends Mock implements PresenceRepository {}

final _now = DateTime(2026, 12, 27, 12);

ConversationPresence _online() =>
    ConversationPresence(online: true, lastSeenAt: _now, readAt: _now);

ConversationPresence _away(Duration ago) => ConversationPresence(
  online: false,
  lastSeenAt: _now.subtract(ago),
  readAt: _now,
);

const _conversation = ConversationModel(
  id: 'conv-1',
  bidId: 'bid-1',
  firestoreConversationId: 'conv_bid-1',
  otherParticipant: ParticipantModel(id: 'uid-1', name: 'Awa D.'),
);

Widget _title(
  ConversationPresence? presence, {
  double width = 160,
  String? subtitle = 'Voyageur',
  int maxLines = 1,
  double textScale = 1,
}) => MaterialApp(
  theme: AppTheme.light(),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: SizedBox(
        width: width,
        child: ChatParticipantTitle(
          name: 'Awa D.',
          subtitle: subtitle,
          subtitleMaxLines: maxLines,
          presence: presence,
        ),
      ),
    ),
  ),
);

String _subtitle(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const Key('chat-participant-subtitle')))
    .textSpan!
    .toPlainText(includePlaceholders: false);

void main() {
  group('en-tête de la discussion', () {
    testWidgets('en ligne : point et texte verts, puis le rôle', (
      tester,
    ) async {
      await tester.pumpWidget(_title(_online()));

      expect(_subtitle(tester), 'En ligne · Voyageur');
      expect(find.byType(DonyPresenceDot), findsOneWidget);
    });

    testWidgets('absente : temps passé, sans point', (tester) async {
      await tester.pumpWidget(_title(_away(const Duration(minutes: 12))));

      expect(_subtitle(tester), 'Actif il y a 12 min · Voyageur');
      expect(find.byType(DonyPresenceDot), findsNothing);
    });

    testWidgets('anglais', (tester) async {
      useEnglish();
      await tester.pumpWidget(_title(_away(const Duration(minutes: 12))));

      expect(_subtitle(tester), 'Active 12 min ago · Voyageur');
    });

    testWidgets('sans rôle : la présence seule', (tester) async {
      await tester.pumpWidget(_title(_online(), subtitle: null));

      expect(_subtitle(tester), 'En ligne');
    });

    testWidgets('sans présence : exactement comme avant', (tester) async {
      await tester.pumpWidget(_title(null));

      expect(find.text('Voyageur'), findsOneWidget);
      expect(find.byType(DonyPresenceDot), findsNothing);
    });

    testWidgets('la présence qui arrive ne fait pas bouger le nom', (
      tester,
    ) async {
      await tester.pumpWidget(_title(null));
      final name = tester.getRect(find.text('Awa D.'));
      final title = tester.getSize(find.byType(ChatParticipantTitle));

      await tester.pumpWidget(_title(_online()));

      expect(tester.getRect(find.text('Awa D.')), name);
      expect(tester.getSize(find.byType(ChatParticipantTitle)), title);
    });

    testWidgets(
      'place étroite ou texte agrandi : une ligne, sans débordement',
      (tester) async {
        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            _title(
              _away(const Duration(minutes: 45)),
              subtitle: 'Destinataire',
              textScale: scale,
            ),
          );
          expect(tester.takeException(), isNull);
          final text = tester.widget<Text>(
            find.byKey(const Key('chat-participant-subtitle')),
          );
          expect(text.maxLines, 1);
          expect(text.overflow, TextOverflow.ellipsis);
        }
      },
    );
  });

  group('écrans branchés sur la présence', () {
    late _MockPresenceRepository repository;

    setUp(() {
      repository = _MockPresenceRepository();
      when(() => repository.readUnsupported).thenReturn(false);
      getIt.registerFactoryParam<ConversationPresenceCubit, String?, void>(
        (id, _) => ConversationPresenceCubit(repository, conversationId: id),
      );
    });

    tearDown(() => getIt.unregister<ConversationPresenceCubit>());

    void serve(Map<String, ConversationPresence> presences) => when(
      () => repository.fetch(conversationId: any(named: 'conversationId')),
    ).thenAnswer((_) async => presences);

    Widget list({
      bool visible = true,
      ConversationModel conversation = _conversation,
      double textScale = 1,
    }) => MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: TickerMode(
            enabled: visible,
            child: PresenceScope(
              child: ConversationTile(conversation: conversation),
            ),
          ),
        ),
      ),
    );

    testWidgets('liste : point vert annoncé pour une personne en ligne', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      serve({'conv-1': _online()});
      await tester.pumpWidget(list());
      await tester.pump();

      expect(find.byType(DonyPresenceDot), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('En ligne')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('liste : en ligne, le texte accompagne le point', (
      tester,
    ) async {
      serve({'conv-1': _online()});
      await tester.pumpWidget(list());
      await tester.pump();

      expect(find.text('En ligne'), findsOneWidget);
      expect(find.byType(DonyPresenceDot), findsOneWidget);
    });

    testWidgets('liste : temps passé pour une personne absente, sans point', (
      tester,
    ) async {
      serve({'conv-1': _away(const Duration(hours: 2)), 'autre': _online()});
      await tester.pumpWidget(list());
      await tester.pump();

      expect(find.text('Actif il y a 2 h'), findsOneWidget);
      expect(find.byType(DonyPresenceDot), findsNothing);
    });

    testWidgets('liste, anglais', (tester) async {
      useEnglish();
      serve({'conv-1': _away(const Duration(hours: 2))});
      await tester.pumpWidget(list());
      await tester.pump();

      expect(find.text('Active 2 h ago'), findsOneWidget);
    });

    testWidgets('liste : rien pour une présence inconnue', (tester) async {
      serve({'autre': _online()});
      await tester.pumpWidget(list());
      await tester.pump();

      expect(find.byKey(const Key('conversation-tile-presence')), findsNothing);
    });

    testWidgets('liste : la ligne ne bouge pas quand la présence arrive', (
      tester,
    ) async {
      serve({'conv-1': _away(const Duration(days: 45))});
      await tester.pumpWidget(list());
      final tile = tester.getSize(find.byType(ConversationTile));
      final name = tester.getTopLeft(find.text('Awa D.'));

      await tester.pump();

      expect(find.text("Actif il y a plus d'un mois"), findsOneWidget);
      expect(tester.getSize(find.byType(ConversationTile)), tile);
      expect(tester.getTopLeft(find.text('Awa D.')), name);
    });

    testWidgets('liste, 360 dp : présence entière à côté d’un nom long, et '
        'aucun débordement en grand texte', (tester) async {
      await loadAppFonts();
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      serve({'conv-1': _away(const Duration(days: 45))});
      final conversation = ConversationModel(
        id: 'conv-1',
        bidId: 'bid-1',
        firestoreConversationId: 'conv_bid-1',
        lastMessageAt: DateTime(2026, 11, 3, 9, 30),
        otherParticipant: const ParticipantModel(
          id: 'uid-1',
          name: 'Marie-Antoinette Coulibaly',
        ),
      );

      await tester.pumpWidget(list(conversation: conversation));
      await tester.pump();
      final presence = tester.renderObject<RenderParagraph>(
        find.text("Actif il y a plus d'un mois"),
      );
      expect(presence.didExceedMaxLines, isFalse);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(list(conversation: conversation, textScale: 2));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('onglet masqué : aucune lecture, reprise à l’affichage', (
      tester,
    ) async {
      serve({'conv-1': _online()});
      await tester.pumpWidget(list(visible: false));
      await tester.pump(const Duration(minutes: 3));
      verifyNever(() => repository.fetch());

      await tester.pumpWidget(list());
      await tester.pump();
      verify(() => repository.fetch()).called(1);
      expect(find.byType(DonyPresenceDot), findsOneWidget);
    });

    testWidgets('app en arrière-plan : lecture suspendue', (tester) async {
      serve({'conv-1': _online()});
      await tester.pumpWidget(list());
      await tester.pump();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      clearInteractions(repository);
      await tester.pump(const Duration(minutes: 3));
      verifyNever(() => repository.fetch());

      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      verify(() => repository.fetch()).called(1);
    });
  });
}
