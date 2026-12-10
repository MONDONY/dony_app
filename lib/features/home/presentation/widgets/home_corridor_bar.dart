import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';

class HomeCorridorBar extends StatelessWidget {
  const HomeCorridorBar({
    super.key,
    required this.label,
    required this.activeFilterCount,
    required this.onTap,
    this.compact = false,
    this.showSearchIcon = true,
  });

  final String label;
  final int activeFilterCount;
  final VoidCallback onTap;

  /// Rangée du haut serrée (petit écran) : marges intérieures réduites.
  final bool compact;

  /// Loupe en tête de barre, retirée sur les écrans les plus étroits.
  final bool showSearchIcon;

  bool get _hasActive => activeFilterCount > 0;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.full),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: EdgeInsets.only(
          left: compact ? DonySpacing.md : DonySpacing.base,
          // Compact : 6 = (48 - 36) / 2, la pastille des filtres devient
          // concentrique à la pilule au lieu de flotter à 16 du bord.
          right: compact ? 6 : DonySpacing.base,
        ),
        child: Row(
          children: [
            if (showSearchIcon) ...[
              DonyIcon('search', size: 18, color: cs.onSurfaceVariant),
              const SizedBox(width: DonySpacing.sm),
            ],
            Expanded(
              child: Text(
                label,
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _hasActive
                        ? cs.primary
                        : Theme.of(context).scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: DonyIcon(
                    'sliders-horizontal',
                    size: 18,
                    color: _hasActive ? cs.surface : cs.onSurface,
                  ),
                ),
                if (_hasActive)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: DonySpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: cs.error,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(DonyRadius.sm),
                        ),
                      ),
                      child: Text(
                        '$activeFilterCount',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          // Sur cs.error, clair en thème sombre.
                          color: cs.onError,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
