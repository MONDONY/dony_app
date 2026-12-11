import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Libellés rapides d'une adresse (Maison, Bureau…). Forme du filtre commun
/// (`DonyChip`, nouveau style lot 3b) : choisi en bleu nuit, sinon gris clair.
class AddressLabelChips extends StatelessWidget {
  const AddressLabelChips({
    super.key,
    required this.controller,
    required this.chips,
    required this.onSelected,
  });

  final TextEditingController controller;
  final List<String> chips;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: DonySpacing.sm,
      runSpacing: DonySpacing.sm,
      children: chips.map((label) {
        return DonyChip(
          label: label,
          selected: controller.text.trim() == label,
          onTap: () {
            controller.text = label;
            onSelected();
          },
        );
      }).toList(),
    );
  }
}
