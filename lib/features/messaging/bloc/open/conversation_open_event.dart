abstract class ConversationOpenEvent {
  const ConversationOpenEvent();
}

class ConversationOpenRequested extends ConversationOpenEvent {
  final String bidId;
  const ConversationOpenRequested(this.bidId);
}

/// Côté depuis lequel une conversation voyageur ↔ destinataire est ouverte.
/// Sa valeur `name` part telle quelle dans l'analytics (`role`).
enum RecipientConversationRole { traveler, recipient }

/// Ouvre (ou crée) la conversation séparée voyageur ↔ destinataire du bid
/// (lot 3C), `GET /conversations/bid/{bidId}/recipient`.
class RecipientConversationOpenRequested extends ConversationOpenEvent {
  final String bidId;
  final RecipientConversationRole role;
  const RecipientConversationOpenRequested(this.bidId, {required this.role});
}

/// « Discuter » du fil de négociation d'une commande en ligne (lot 3) : même
/// conversation du colis que [ConversationOpenRequested]
/// (`GET /conversations/bid/{bidId}`), mesurée par
/// `shopping_thread_chat_opened` une fois ouverte. [role] : rôle du lecteur
/// (`sender` / `traveler`), jamais un nom.
class ShoppingThreadChatOpenRequested extends ConversationOpenEvent {
  final String bidId;
  final String role;
  const ShoppingThreadChatOpenRequested(this.bidId, {required this.role});
}

/// « Poser une question » d'une demande encore en attente, côté voyageur : même
/// conversation du colis que [ConversationOpenRequested]
/// (`GET /conversations/bid/{bidId}`), mesurée par `ask_question_before_accept`
/// dès l'appui (un refus du serveur est aussi une intention).
class PendingBidQuestionOpenRequested extends ConversationOpenEvent {
  final String bidId;
  const PendingBidQuestionOpenRequested(this.bidId);
}
