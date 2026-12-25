import 'dart:typed_data';

import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';

abstract class ChatEvent {
  const ChatEvent();
}

class ChatSubscribeRequested extends ChatEvent {
  final String firestoreConversationId;
  final String currentUserUid;
  final bool isReadOnly;

  /// Id API de la conversation (`conversations.id`), nécessaire à l'envoi
  /// d'une photo et à la relecture de la conversation après un refus.
  final String conversationId;

  /// Photos permises à l'ouverture (`ConversationModel.mediaAllowed`).
  final bool mediaAllowed;

  /// Vocaux permis à l'ouverture (`ConversationModel.voiceAllowed`), nul quand
  /// le back ne les sépare pas des photos.
  final bool? voiceAllowed;

  /// Conversation de questions avant réservation dont le quota n'est pas levé
  /// (`ConversationModel.inquiryLimited`). Le bloc cherche alors lui-même si
  /// l'utilisateur est le demandeur (soumis au plafond) ou le créateur.
  final bool inquiryLimited;

  /// Plafond servi par le back ; `null` : 10 (`InquiryPolicy` du back).
  final int? inquiryMessageLimit;

  /// Annonce de la question, nécessaire au recalage du quota. Non vide pour
  /// tout fil né d'une question, même promu : son parent est alors suivi.
  final String announcementId;

  /// Type de la conversation à l'ouverture (`ConversationModel.kind`), repris
  /// par la mesure `message_sent`.
  final String conversationKind;
  const ChatSubscribeRequested(
    this.firestoreConversationId, {
    this.currentUserUid = '',
    this.isReadOnly = false,
    this.conversationId = '',
    this.mediaAllowed = false,
    this.voiceAllowed,
    this.inquiryLimited = false,
    this.inquiryMessageLimit,
    this.announcementId = '',
    this.conversationKind = ConversationModel.kindSenderTraveler,
  });
}

class ChatTextSendRequested extends ChatEvent {
  final String firestoreConversationId;
  final String conversationId;
  final String senderFirebaseUid;
  final String body;

  /// Message cité (FLUTTER-86), `null` hors réponse.
  final String? replyToId;
  const ChatTextSendRequested({
    required this.firestoreConversationId,
    required this.conversationId,
    required this.senderFirebaseUid,
    required this.body,
    this.replyToId,
  });
}

/// Envoi d'une photo validée dans l'aperçu (FLUTTER-B4) : le back la stocke
/// et écrit lui-même le message dans Firestore. Une bulle locale « Envoi… »
/// s'affiche jusqu'à l'arrivée du vrai message.
class ChatImageSendRequested extends ChatEvent {
  final String conversationId;
  final Uint8List bytes;
  final String? replyToId;
  const ChatImageSendRequested({
    required this.conversationId,
    required this.bytes,
    this.replyToId,
  });
}

/// « Réessayer » sur une bulle photo non envoyée.
class ChatImageRetryRequested extends ChatEvent {
  final String localId;
  const ChatImageRetryRequested(this.localId);
}

/// « Supprimer » sur une bulle photo non envoyée : elle disparaît du fil.
class ChatImageDiscardRequested extends ChatEvent {
  final String localId;
  const ChatImageDiscardRequested(this.localId);
}

/// Envoi d'un message vocal enregistré (YADO-2249) : le back le stocke et écrit
/// lui-même le message dans Firestore. Une bulle locale « Envoi… » s'affiche
/// jusqu'à l'arrivée du vrai message.
class ChatVoiceSendRequested extends ChatEvent {
  final String conversationId;
  final Uint8List bytes;

  /// Durée enregistrée, de 1000 à 60000 ms (bornes du back).
  final int durationMs;
  final String? replyToId;
  const ChatVoiceSendRequested({
    required this.conversationId,
    required this.bytes,
    required this.durationMs,
    this.replyToId,
  });
}

/// « Réessayer » sur une bulle vocale non envoyée.
class ChatVoiceRetryRequested extends ChatEvent {
  final String localId;
  const ChatVoiceRetryRequested(this.localId);
}

/// « Supprimer » sur une bulle vocale non envoyée : elle disparaît du fil.
class ChatVoiceDiscardRequested extends ChatEvent {
  final String localId;
  const ChatVoiceDiscardRequested(this.localId);
}

class ChatLocationSendRequested extends ChatEvent {
  final String firestoreConversationId;
  final String conversationId;
  final String senderFirebaseUid;
  final double latitude;
  final double longitude;
  final String? replyToId;
  const ChatLocationSendRequested({
    required this.firestoreConversationId,
    required this.conversationId,
    required this.senderFirebaseUid,
    required this.latitude,
    required this.longitude,
    this.replyToId,
  });
}

class ChatConversationDeleteRequested extends ChatEvent {
  final String conversationId;
  final String firestoreConversationId;
  const ChatConversationDeleteRequested({
    required this.conversationId,
    required this.firestoreConversationId,
  });
}

/// Appui long « Répondre » ou balayage d'une bulle : [message] devient la
/// citation du prochain envoi (FLUTTER-86).
class ChatReplyStarted extends ChatEvent {
  final MessageModel message;
  const ChatReplyStarted(this.message);
}

/// ✕ de la barre « Réponse à … » : le prochain envoi n'est plus une réponse.
class ChatReplyCancelled extends ChatEvent {
  const ChatReplyCancelled();
}

/// « Modifier » sur son propre message texte, moins de 15 minutes après
/// l'envoi (FLUTTER-MG). [text] a déjà passé `ChatMessageValidator`.
class ChatMessageEditRequested extends ChatEvent {
  final String messageId;
  final String text;
  const ChatMessageEditRequested({required this.messageId, required this.text});
}

/// « Supprimer » sur son propre message texte, confirmé par l'utilisateur.
class ChatMessageDeleteRequested extends ChatEvent {
  final String messageId;
  const ChatMessageDeleteRequested(this.messageId);
}

/// L'app passe au premier plan ([visible] vrai) ou en arrière-plan, fil
/// ouvert. Au premier plan, les messages arrivés entre-temps sont marqués lus ;
/// en arrière-plan, rien n'est marqué : l'utilisateur ne les a pas vus
/// (FLUTTER-NX).
class ChatAppVisibilityChanged extends ChatEvent {
  final bool visible;
  const ChatAppVisibilityChanged({required this.visible});
}

/// Relit la conversation auprès du back : après la levée du plafond d'un fil
/// de questions (suivie sur Firestore) ou au retour de la fiche du trajet. Si
/// le fil est passé en direct, l'écran reçoit le modèle à jour (`bidId`).
class ChatConversationRefreshRequested extends ChatEvent {
  const ChatConversationRefreshRequested();
}

/// Le colis vient de changer d'état (demande acceptée ou refusée depuis la
/// barre du chat, transport payé) : relit la conversation. Acceptée, photos,
/// vocaux et appels s'ouvrent ; refusée, le back rend le fil en lecture seule et
/// le composeur se ferme.
class ChatBidDecided extends ChatEvent {
  const ChatBidDecided();
}

/// Bouton « Faire une demande » d'un fil de questions avant réservation.
enum InquiryBookingSource {
  /// Carte « Prêt à réserver ? » en bas du fil.
  card,

  /// Barre qui remplace le composeur, plafond atteint.
  lock,
}

/// « Faire une demande » touché dans un fil de questions : mesure seule, la
/// navigation reste à l'écran.
class ChatInquiryBookingTapped extends ChatEvent {
  final InquiryBookingSource source;
  const ChatInquiryBookingTapped(this.source);
}
