import 'package:dony/features/matching/presentation/screens/bid_negotiation_page.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/conversation_page.dart';
import 'package:flutter/material.dart';

/// Conversation ouverte depuis Messages ou une notification. Celle d'un achat en
/// ligne s'affiche avec sa demande, comme depuis la demande elle-même ; toute
/// autre, et toutes celles d'un ancien back, restent ordinaires.
class ConversationEntry extends StatelessWidget {
  const ConversationEntry({super.key, required this.conversation});

  final ConversationModel conversation;

  @override
  Widget build(BuildContext context) => conversation.isShoppingDeal
      ? BidNegotiationPage(
          bidId: conversation.bidId!,
          conversation: conversation,
        )
      : ConversationPage(conversation: conversation);
}
