import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Teintes de la file d'avis (maquette validée du 10/12) : bleu doux pour une
/// note de 3 étoiles et plus, terre cuite douce pour 1 ou 2 étoiles. Aplats
/// unis, clairs ou sombres selon le thème, jamais de dégradé.
class RatingQueueColors {
  const RatingQueueColors._({
    required this.blueSoft,
    required this.blueStrong,
    required this.terraSoft,
    required this.terraStrong,
    required this.starFilled,
    required this.starEmpty,
    required this.negativeChip,
  });

  factory RatingQueueColors.of(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return light
        ? const RatingQueueColors._(
            blueSoft: DonyColors.blue50,
            blueStrong: DonyColors.blue700,
            terraSoft: DonyColors.terra50,
            terraStrong: DonyColors.terra700,
            starFilled: DonyColors.terra500,
            starEmpty: DonyColors.neutral400,
            negativeChip: DonyColors.terra700,
          )
        : const RatingQueueColors._(
            blueSoft: DonyColors.blueDark50,
            blueStrong: DonyColors.blueDark600,
            terraSoft: DonyColors.terraDark50,
            terraStrong: DonyColors.terraDark500,
            starFilled: DonyColors.terraDark500,
            starEmpty: DonyColors.neutralDark400,
            negativeChip: DonyColors.terraDark700,
          );
  }

  /// Fond de la pastille, du bouton fermer, de la boîte de sens positive et
  /// de la note de fin.
  final Color blueSoft;

  /// Texte et icône posés sur [blueSoft].
  final Color blueStrong;

  /// Fond de la boîte de sens à 1 ou 2 étoiles.
  final Color terraSoft;

  /// Titre sur [terraSoft], puces négatives cochées.
  final Color terraStrong;

  final Color starFilled;
  final Color starEmpty;

  /// Fond d'une puce négative cochée (texte blanc dessus).
  final Color negativeChip;
}
