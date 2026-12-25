import 'package:flutter/widgets.dart';

/// Construit le bas de la discussion. [compact] : le clavier est ouvert, le
/// contenu se réduit au plus court.
typedef ChatDealSlot =
    Widget Function(BuildContext context, {required bool compact});

/// Construit le haut épinglé de la discussion. [notices] : les rappels de la
/// conversation (rétention, support, lecture seule), à poser sous lui tant qu'il
/// est replié.
typedef ChatDealHeader =
    Widget Function(
      BuildContext context, {
      required bool compact,
      required Widget notices,
    });

/// Échange porté par une conversation (la demande d'un achat en ligne) : ce
/// qu'il ajoute à `ChatScreen`, qui ne sait rien de lui. Ses emplacements
/// remplacent les bandeaux du trajet, du statut et de la négociation ; la
/// rétention, la lecture seule et le support restent.
@immutable
class ChatDeal {
  const ChatDeal({
    this.subtitle,
    this.header,
    this.items = const [],
    this.bar,
    this.quickReplies = const [],
    this.onQuickReply,
    this.menu = const [],
    this.parcelStatus,
  });

  /// Sous le nom, à la place du rôle.
  final String? subtitle;

  /// Épinglé sous la barre du haut.
  final ChatDealHeader? header;

  /// Éléments à intercaler dans le fil, du plus ancien au plus récent.
  final List<ChatDealItem> items;

  /// Au-dessus de la saisie. Nulle : rien à décider.
  final ChatDealSlot? bar;

  /// Phrases proposées tant que le lecteur n'a rien écrit : un toucher remplit
  /// la saisie, sans envoyer.
  final List<String> quickReplies;

  /// Phrase touchée, par sa position.
  final ValueChanged<int>? onQuickReply;

  /// Entrées en plus du menu ⋯, avant « Signaler ».
  final List<ChatDealAction> menu;

  /// Statut brut du colis d'après l'échange. Différent de celui de la
  /// conversation, elle est relue : vocaux et appel s'ouvrent au paiement.
  final String? parcelStatus;
}

/// Élément daté du fil qui n'est pas un message : une proposition de prix, un
/// accord, une adresse.
@immutable
class ChatDealItem {
  const ChatDealItem({
    required this.id,
    required this.builder,
    this.at,
    this.afterMessageId,
  });

  /// Stable d'un affichage à l'autre.
  final String id;

  /// Instant de l'élément. Nul : il suit l'élément d'avant.
  final DateTime? at;

  /// Message du fil juste après lequel l'élément se pose, quand il y est ;
  /// sinon sa place suit [at].
  final String? afterMessageId;
  final WidgetBuilder builder;

  /// Jamais le contenu.
  @override
  String toString() => 'ChatDealItem($id)';
}

/// Entrée du menu ⋯ apportée par l'échange.
@immutable
class ChatDealAction {
  const ChatDealAction({
    required this.id,
    required this.label,
    required this.icon,
    required this.onSelected,
  });

  final String id;
  final String label;

  /// Nom d'une icône de `assets/icons/`.
  final String icon;
  final VoidCallback onSelected;
}
