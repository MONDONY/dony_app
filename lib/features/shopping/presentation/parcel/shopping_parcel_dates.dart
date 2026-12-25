import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Les quatre dates d'un achat commandé sur une rangée : commandé, chez le
/// voyageur, départ, à retirer.
///
/// Un libellé passe sur deux lignes au plus, sans jamais couper un mot ; si un
/// texte ne tient pas (texte agrandi, prénom très long), la rangée laisse place
/// à la liste verticale ([ShoppingTrackLines]).
class ShoppingParcelDates extends StatelessWidget {
  const ShoppingParcelDates({
    super.key,
    required this.bid,
    required this.track,
  });

  final BidModel bid;
  final ShoppingTrack track;

  static const double _padding = DonySpacing.sm;

  /// Épaisseur du lien entre deux ronds.
  static const double _link = 2;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final steps = _steps(l);
    final label = tt.bodySmall?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.35,
      letterSpacing: 0,
    );
    final date = tt.bodySmall?.copyWith(height: 1.35, letterSpacing: 0);
    return DonyCard(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.base),
      child: LayoutBuilder(
        builder: (context, space) {
          final width = (space.maxWidth - 2 * _padding) / steps.length;
          final fits = steps.every(
            (step) =>
                _fits(context, step.label, label, width) &&
                _fits(context, step.date, date, width),
          );
          if (!fits) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: ShoppingTrackLines(bid: bid, track: track),
            );
          }
          return Padding(
            key: const Key('shopping-parcel-dates'),
            padding: const EdgeInsets.symmetric(horizontal: _padding),
            child: Stack(
              children: [
                // Les liens passent sous les ronds, d'un centre à l'autre.
                Positioned(
                  left: width / 2,
                  right: width / 2,
                  top: (_Step.dot - _link) / 2,
                  height: _link,
                  child: Row(
                    children: [
                      for (final step in steps.take(steps.length - 1))
                        Expanded(
                          child: ColoredBox(
                            color: step.line.done ? cs.success : cs.outline,
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final step in steps)
                      Expanded(
                        child: _Step(
                          key: Key('shopping-date-${step.line.step.name}'),
                          line: step.line,
                          label: step.label,
                          date: step.date,
                          labelStyle: label,
                          dateStyle: date,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// [text] tient dans [width] sur deux lignes au plus, sans couper un mot.
  static bool _fits(
    BuildContext context,
    String text,
    TextStyle? style,
    double width,
  ) {
    if (text.isEmpty) return true;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width - 2 * _Step.gap);
    final fits =
        painter.minIntrinsicWidth <= width - 2 * _Step.gap &&
        painter.computeLineMetrics().length <= 2;
    painter.dispose();
    return fits;
  }

  List<({ShoppingTrackLine line, String label, String date})> _steps(
    AppLocalizations l,
  ) {
    DateTime? previous;
    return [
      for (final line in track.lines)
        (
          line: line,
          label: switch (line.step) {
            ShoppingTrackStep.ordered => l.shoppingTrackLineOrdered,
            ShoppingTrackStep.received => l.shoppingParcelStepTraveler(
              shoppingTravelerMid(l, bid),
            ),
            ShoppingTrackStep.departure => l.shoppingParcelStepDeparture,
            ShoppingTrackStep.pickup =>
              line.done
                  ? l.shoppingParcelStepPickedUp
                  : l.shoppingParcelStepPickup,
          },
          date: _date(l, line, previous, onDate: (day) => previous = day),
        ),
    ];
  }

  /// Date sous l'étape, vide pour une étape faite dont le jour n'est pas servi.
  static String _date(
    AppLocalizations l,
    ShoppingTrackLine line,
    DateTime? previous, {
    required ValueChanged<DateTime> onDate,
  }) {
    final date = line.date;
    if (date == null) return line.done ? '' : l.shoppingTrackDateUnknown;
    onDate(date);
    final full = _unbroken(shoppingEstimatedDayLabel(l, date));
    final day = _shortDay(l, date, previous) ?? full;
    return switch (line.kind) {
      ShoppingTrackDateKind.exact => full,
      ShoppingTrackDateKind.around => l.shoppingTrackAround(day),
      ShoppingTrackDateKind.from => l.shoppingTrackFrom(day),
      ShoppingTrackDateKind.after => l.shoppingTrackAfter(day),
      ShoppingTrackDateKind.unknown => l.shoppingTrackDateUnknown,
    };
  }

  /// « 31 » plutôt que « 31 déc. » quand la date d'avant dit déjà le mois :
  /// un quart de la largeur suffit alors ; nul sinon. Français seulement (« around 31 » ne
  /// se dit pas), jamais pour le premier du mois.
  static String? _shortDay(
    AppLocalizations l,
    DateTime date,
    DateTime? previous,
  ) =>
      l.localeName == 'fr' &&
          date.day > 1 &&
          previous != null &&
          previous.year == date.year &&
          previous.month == date.month
      ? '${date.day}'
      : null;

  /// Le jour et son mois restent sur la même ligne.
  static String _unbroken(String day) => day.replaceAll(' ', '\u00a0');
}

/// Une étape : son rond, son libellé et sa date.
class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.line,
    required this.label,
    required this.date,
    required this.labelStyle,
    required this.dateStyle,
  });

  final ShoppingTrackLine line;
  final String label;
  final String date;
  final TextStyle? labelStyle;
  final TextStyle? dateStyle;

  /// Diamètre du rond.
  static const double dot = 24;

  /// Marge de chaque côté du texte.
  static const double gap = 2;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final strong = line.done || line.current;
    return MergeSemantics(
      child: Semantics(
        value: line.done ? context.l10n.shoppingCartItemDone : null,
        child: Column(
          children: [
            Container(
              width: dot,
              height: dot,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: line.done ? cs.success : cs.surface,
                border: line.done
                    ? null
                    : Border.all(
                        color: line.current
                            ? cs.primary
                            : cs.onSurfaceVariant.withValues(alpha: 0.65),
                        width: line.current ? 7 : 2,
                      ),
              ),
              child: line.done
                  ? DonyIcon('check', size: 14, color: cs.surface)
                  : null,
            ),
            const SizedBox(height: DonySpacing.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: gap),
              child: Column(
                children: [
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: labelStyle?.copyWith(
                      color: strong ? cs.onSurface : cs.onSurfaceVariant,
                    ),
                  ),
                  if (date.isNotEmpty)
                    Text(
                      date,
                      textAlign: TextAlign.center,
                      style: dateStyle?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
