import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Flèche de retour de la recherche complète vers l'écran d'avant (le nouvel
/// accueil, ou l'écran de recherche). Rond de la taille des autres boutons
/// de l'en-tête, posé à gauche de la barre de recherche, sans texte : la
/// lecture d'écran dit « Retour ».
class HomeHubBackButton extends StatelessWidget {
  const HomeHubBackButton({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.l10n.commonBack,
      excludeSemantics: true,
      child: Material(
        color: cs.surface,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        shape: const CircleBorder(),
        child: InkWell(
          key: const Key('home-hub-back'),
          customBorder: const CircleBorder(),
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: DonyIcon('arrow-left', size: 20, color: cs.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
