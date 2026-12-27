import 'package:dony/core/di/injection.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/conversation_notifications/conversation_notifications_cubit.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/messaging/presentation/chat_embed.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:dony/features/messaging/presentation/widgets/presence_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// [ChatScreen] et les blocs qu'il attend, pour toutes ses entrées : la route
/// `/conversations/:id`, une notification, la demande d'un achat en ligne
/// ([deal]), l'onglet « Discussion » de son colis ([embed]).
class ConversationPage extends StatelessWidget {
  const ConversationPage({
    super.key,
    required this.conversation,
    this.deal,
    this.embed,
  });

  final ConversationModel conversation;
  final ChatDeal? deal;
  final ChatEmbed? embed;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<ChatBloc>()),
      // Le numéro n'est pas dans la conversation : il est demandé au tap.
      BlocProvider(create: (_) => getIt<ContactRevealBloc>()),
      BlocProvider(
        create: (_) =>
            getIt<ConversationNotificationsCubit>(param1: conversation),
      ),
    ],
    child: PresenceScope(
      conversationId: conversation.id,
      child: ChatScreen(conversation: conversation, deal: deal, embed: embed),
    ),
  );
}
