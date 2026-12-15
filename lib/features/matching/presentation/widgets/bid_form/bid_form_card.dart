import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Carte blanche des champs d'une demande : bords arrondis à 16, fin contour
/// gris, ombre légère. Partagée par le formulaire « Faire une demande » et
/// la proposition d'une commande en ligne.
class BidFormCard extends StatelessWidget {
  const BidFormCard({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: child,
    );
  }
}
