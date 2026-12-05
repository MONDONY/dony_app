import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Frise du colis au magasin : « Au départ / En route / Arrivé / Livré ».
/// [current] (0 à 3) est l'étape à faire, en bleu ; celles d'avant sont
/// faites, en vert. Une pastille au-dessus de chaque mot : quatre colonnes
/// égales qui tiennent à 360 dp, en français comme en anglais.
class StoreStepperFour extends StatelessWidget {
  const StoreStepperFour({super.key, required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = [
      l.storeStepDeparture,
      l.storeStepOnTheWay,
      l.storeStepArrived,
      l.storeStepDelivered,
    ];
    final index = current.clamp(0, labels.length - 1);
    return Semantics(
      label: l.storeStepperSemantics(index + 1, labels[index]),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: _Step(
                number: i + 1,
                label: label,
                done: i < index,
                active: i == index,
                first: i == 0,
                last: i == labels.length - 1,
                barDone: i <= index,
              ),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.label,
    required this.done,
    required this.active,
    required this.first,
    required this.last,
    required this.barDone,
  });

  final int number;
  final String label;
  final bool done;
  final bool active;
  final bool first;
  final bool last;

  /// Trait qui mène à cette pastille : vert quand on l'a atteinte.
  final bool barDone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final dotColor = done
        ? cs.success
        : active
        ? cs.primary
        : cs.surfaceContainerHighest;
    final numberColor = done || active ? cs.onPrimary : cs.onSurfaceVariant;
    Widget bar(bool visible, bool green) => Expanded(
      child: Container(
        height: 2,
        color: visible
            ? (green ? cs.success : cs.outlineVariant)
            : Colors.transparent,
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            bar(!first, barDone),
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
              child: done
                  ? DonyIcon('check', size: 14, color: numberColor)
                  : Text(
                      '$number',
                      style: tt.labelMedium?.copyWith(
                        color: numberColor,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
            ),
            bar(!last, done),
          ],
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: tt.bodyMedium?.copyWith(
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? cs.onSurface : cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
