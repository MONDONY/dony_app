import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Chip de filtre/sélection Yadony.
///
/// Usage simple :
/// ```dart
/// DonyChip(label: 'Paris', selected: _city == 'Paris', onTap: () => _city = 'Paris')
/// ```
///
/// Groupe de chips :
/// ```dart
/// DonyChipGroup<String>(
///   options: ['Paris', 'Lyon', 'Marseille'],
///   labelBuilder: (v) => v,
///   selected: _selectedCities,
///   onChanged: (v) => setState(() => _selectedCities = v),
/// )
/// ```
class DonyChip extends StatelessWidget {
  const DonyChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    final bg = selected ? cs.inverseSurface : cs.surfaceContainerHighest;
    final fg = selected ? cs.onInverseSurface : cs.onSurface;
    // Le fond suffit à délimiter la pastille, sauf en contraste élevé.
    final outlined = context.a11y.highContrast && !selected;

    // La pastille reste un peu sous la taille d'un pouce. On
    // agrandit la zone tappable sans toucher au visuel : `opaque` rend la
    // marge transparente cliquable, et le `Center` à facteur 1 laisse la
    // pastille à sa taille d'origine.
    // La sélection n'était portée que par la couleur : invisible pour un
    // lecteur d'écran, et contraire au 1.4.1. `selected` la fait annoncer,
    // `button` fait annoncer l'élément comme actionnable, ce qu'un
    // GestureDetector nu ne dit pas.
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Opacity(
              opacity: enabled ? 1.0 : 0.5,
              child: AnimatedContainer(
                duration: DonyDuration.micro,
                curve: DonyCurve.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                  vertical: 10,
                ),
                constraints: const BoxConstraints(minHeight: 40),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(DonyRadius.full),
                  border: outlined
                      ? Border.all(color: cs.outline, width: 1.5)
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 14, color: fg),
                      const SizedBox(width: DonySpacing.xs),
                    ],
                    // Flexible : un chip proche de la largeur max de son Wrap (ex.
                    // libellé long à 200 %) doit pouvoir passer sur deux lignes au
                    // lieu de déborder. N'a aucun effet quand le libellé tient déjà
                    // sur une ligne (rendu inchangé à 100 %).
                    Flexible(
                      child: Text(
                        label,
                        style: tt.labelMedium?.copyWith(
                          color: fg,
                          letterSpacing: 0,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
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

/// Groupe de chips mono ou multi-sélection.
class DonyChipGroup<T> extends StatelessWidget {
  const DonyChipGroup({
    super.key,
    required this.options,
    required this.labelBuilder,
    required this.selected,
    required this.onChanged,
    this.multiSelect = false,
    this.iconBuilder,
    this.spacing = DonySpacing.sm,
  });

  final List<T> options;
  final String Function(T) labelBuilder;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final bool multiSelect;
  final IconData? Function(T)? iconBuilder;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: DonySpacing.sm,
      children: options.map((opt) {
        final isSelected = selected.contains(opt);
        return DonyChip(
          label: labelBuilder(opt),
          selected: isSelected,
          icon: iconBuilder?.call(opt),
          onTap: () {
            if (multiSelect) {
              final next = Set<T>.from(selected);
              isSelected ? next.remove(opt) : next.add(opt);
              onChanged(next);
            } else {
              onChanged({opt});
            }
          },
        );
      }).toList(),
    );
  }
}
