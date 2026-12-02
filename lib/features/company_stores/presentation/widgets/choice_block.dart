import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Gros bloc à toucher pour un choix exclusif (maquette 5 : rôle, magasin) :
/// rond de sélection, titre, explication facultative. Choisi : fond bleu
/// pâle et bord bleu. Désactivé : estompé, l'explication dit pourquoi.
class ChoiceBlock extends StatelessWidget {
  const ChoiceBlock({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  /// Visuel facultatif entre le rond et le titre (initiales d'une personne).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final on = selected && enabled;
    return Semantics(
      button: true,
      selected: on,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      excludeSemantics: true,
      label: [title, ?subtitle].join('. '),
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: on ? cs.primaryContainer : cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DonyRadius.lg),
            side: BorderSide(
              color: on ? cs.primary : cs.outline,
              width: on ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.md + 2,
                  vertical: DonySpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: subtitle == null
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    _Dot(selected: on),
                    const SizedBox(width: DonySpacing.md),
                    if (leading case final widget?) ...[
                      widget,
                      const SizedBox(width: DonySpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: tt.titleLarge?.copyWith(color: cs.onSurface),
                          ),
                          if (subtitle case final text?) ...[
                            const SizedBox(height: DonySpacing.xxs),
                            Text(
                              text,
                              style: tt.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: DonyDuration.micro,
      width: 22,
      height: 22,
      margin: const EdgeInsets.only(top: 1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? cs.primary : cs.onSurfaceVariant,
          width: 2,
        ),
      ),
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: cs.primary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}
