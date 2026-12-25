import 'package:flutter/foundation.dart';

/// Discussion posée dans un écran qui a déjà sa barre du haut (l'onglet
/// « Discussion » du colis d'un achat en ligne) : une bande avec
/// l'interlocuteur remplace la barre, et ce qui ramènerait à cet écran le lui
/// demande au lieu de l'ouvrir une seconde fois.
///
/// L'écran autour ne se redimensionne pas quand le clavier s'ouvre
/// (`resizeToAvoidBottomInset: false`) : la discussion s'en charge.
@immutable
class ChatEmbed {
  const ChatEmbed({
    required this.onOpenParcel,
    required this.onBlocked,
    this.subtitle,
  });

  /// Sous le nom, à la place du rôle.
  final String? subtitle;

  /// Montre le colis, que l'écran autour porte déjà.
  final VoidCallback onOpenParcel;

  /// L'interlocuteur vient d'être bloqué : les droits ont changé.
  final VoidCallback onBlocked;
}
