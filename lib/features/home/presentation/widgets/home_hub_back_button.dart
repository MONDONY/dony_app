import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// « ← Accueil » : ramène de la recherche complète au nouvel accueil.
/// Flèche et texte sur une ligne, pilule à la hauteur de la barre de
/// recherche, posée à sa gauche.
class HomeHubBackButton extends StatelessWidget {
  const HomeHubBackButton({super.key, this.height = 44});

  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final label = context.l10n.homeHubBackHome;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: cs.surface,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(DonyRadius.full),
        child: InkWell(
          key: const Key('home-hub-back'),
          borderRadius: BorderRadius.circular(DonyRadius.full),
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.only(
                left: DonySpacing.sm + 2,
                right: DonySpacing.base,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DonyIcon('arrow-left', size: 20, color: cs.onSurface),
                  const SizedBox(width: DonySpacing.xs + 2),
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: tt.labelLarge?.copyWith(color: cs.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
