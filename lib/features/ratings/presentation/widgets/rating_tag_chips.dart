import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/ratings/presentation/rating_tag_catalog.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_queue_colors.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Cases de l'avis, en puces : un titre puis les puces qui passent à la
/// ligne. Cochée : aplat bleu (positive) ou terre cuite (négative), texte
/// blanc ; sinon fond de surface et contour fin.
class RatingTagChips extends StatelessWidget {
  const RatingTagChips({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onToggle,
  });

  final String title;
  final List<RatingTagOption> options;
  final Set<String> selected;
  final ValueChanged<String>? onToggle;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.labelLarge?.copyWith(color: cs.onSurface)),
        const SizedBox(height: DonySpacing.xs),
        Wrap(
          spacing: DonySpacing.sm,
          children: [
            for (final option in options)
              _TagChip(
                label: option.label(l),
                negative: option.negative,
                selected: selected.contains(option.code),
                onTap: onToggle == null ? null : () => onToggle!(option.code),
              ),
          ],
        ),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.negative,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool negative;
  final bool selected;
  final VoidCallback? onTap;

  /// Hauteur visible de la puce ; la zone tappable monte à [kDonyMinTapTarget].
  static const double _height = 36;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final colors = RatingQueueColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final fill = selected
        ? (negative ? colors.negativeChip : cs.primary)
        : cs.surface;
    final foreground = selected
        ? (negative ? DonyColors.neutral0 : cs.onPrimary)
        : cs.onSurface;

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: reduceMotion ? Duration.zero : DonyDuration.micro,
              curve: DonyCurve.easeOut,
              height: _height,
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(DonyRadius.full),
                border: Border.all(color: selected ? fill : cs.outline),
              ),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
