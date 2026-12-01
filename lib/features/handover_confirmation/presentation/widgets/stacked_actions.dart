import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Boutons empilés en pleine largeur, le principal en haut.
class StackedActions extends StatelessWidget {
  const StackedActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: DonySpacing.sm),
          children[i],
        ],
      ],
    );
  }
}
