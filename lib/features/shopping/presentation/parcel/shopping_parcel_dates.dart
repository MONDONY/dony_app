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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, step) in steps.indexed)
                  Expanded(
                    child: _Step(
                      key: Key('shopping-date-${step.line.step.name}'),
                      line: step.line,
                      label: step.label,
                      date: step.date,
                      labelStyle: label,
                      dateStyle: date,
                      before: i == 0 ? null : steps[i - 1].line.done,
                      last: i == steps.length - 1,
                    ),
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
    final day = _shortDay(l, date, previous);
    return switch (line.kind) {
      ShoppingTrackDateKind.exact => shoppingEstimatedDayLabel(l, date),
      ShoppingTrackDateKind.around => l.shoppingTrackAround(day),
      ShoppingTrackDateKind.from => l.shoppingTrackFrom(day),
      ShoppingTrackDateKind.after => l.shoppingTrackAfter(day),
      ShoppingTrackDateKind.unknown => l.shoppingTrackDateUnknown,
    };
  }

  /// « 31 » plutôt que « 31 déc. » quand la date d'avant dit déjà le mois :
  /// un quart de la largeur suffit alors. Français seulement (« around 31 » ne
  /// se dit pas), jamais pour le premier du mois.
  static String _shortDay(
    AppLocalizations l,
    DateTime date,
    DateTime? previous,
  ) {
    final sameMonth =
        previous != null &&
        previous.year == date.year &&
        previous.month == date.month;
    return l.localeName == 'fr' && sameMonth && date.day > 1
        ? '${date.day}'
        : shoppingEstimatedDayLabel(l, date);
  }
}

/// Une étape : son rond, relié à ses voisins, son libellé et sa date.
class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.line,
    required this.label,
    required this.date,
    required this.labelStyle,
    required this.dateStyle,
    required this.before,
    required this.last,
  });

  final ShoppingTrackLine line;
  final String label;
  final String date;
  final TextStyle? labelStyle;
  final TextStyle? dateStyle;

  /// L'étape d'avant est faite, nul pour la première.
  final bool? before;
  final bool last;

  static const double _dot = 24;

  /// Marge de chaque côté du texte.
  static const double gap = 2;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final strong = line.done || line.current;
    Widget link(bool? done) => Expanded(
      child: Container(
        height: 2,
        color: done == null
            ? Colors.transparent
            : done
            ? cs.success
            : cs.outline,
      ),
    );
    return MergeSemantics(
      child: Semantics(
        value: line.done ? context.l10n.shoppingCartItemDone : null,
        child: Column(
          children: [
            Row(
              children: [
                link(before),
                Container(
                  width: _dot,
                  height: _dot,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: line.done ? cs.success : cs.surface,
                    border: line.done
                        ? null
                        : Border.all(
                            color: line.current ? cs.primary : cs.outline,
                            width: line.current ? 7 : 2,
                          ),
                  ),
                  child: line.done
                      ? DonyIcon('check', size: 14, color: cs.surface)
                      : null,
                ),
                link(last ? null : line.done),
              ],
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
