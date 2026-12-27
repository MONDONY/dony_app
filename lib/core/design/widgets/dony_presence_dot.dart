import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:flutter/material.dart';

/// Point vert « en ligne ».
///
/// Jamais porteur d'information à lui seul : [semanticLabel] le nomme au
/// lecteur d'écran ; à omettre seulement à côté d'un texte qui le dit déjà.
class DonyPresenceDot extends StatelessWidget {
  const DonyPresenceDot({
    super.key,
    this.size = 13,
    this.ringColor,
    this.semanticLabel,
  });

  final double size;

  /// Contour qui détache le point d'une photo : la couleur du fond derrière
  /// elle. Sans contour si nul.
  final Color? ringColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ring = ringColor;
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.success,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring, width: 2),
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: dot)
        : Semantics(label: label, child: dot);
  }
}
