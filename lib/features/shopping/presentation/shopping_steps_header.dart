import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Avancée dans l'étape en cours : [filled] segments pleins sur [total].
typedef ShoppingStepProgress = ({int filled, int total});

/// Les trois étapes d'un achat en ligne, les mêmes sur tous les écrans :
/// Choisir, Réserver, Commander. Une barre et un mot par étape, celle en
/// cours en gras, les étapes faites cochées. Sur la fiche du colis, [title]
/// dit dessous où l'on en est (« À vous de régler le transport »). Dans
/// « Réserver », [progress] découpe la barre de l'étape en segments.
///
/// Le lecteur d'écran lit l'étape en une phrase, une seule fois. Le texte
/// n'est agrandi que jusqu'à [_maxTextScale] : au-delà, trois mots ne
/// tiennent plus côte à côte.
class ShoppingStepsHeader extends StatelessWidget {
  const ShoppingStepsHeader({
    super.key,
    required this.step,
    this.done = false,
    this.title,
    this.progress,
  });

  /// Étape en cours.
  final ShoppingJourneyStep step;

  /// Nulle : une seule barre pleine, et trois étapes de même largeur.
  final ShoppingStepProgress? progress;

  /// Vrai quand le voyageur a le colis : les trois étapes sont cochées.
  final bool done;

  /// État du colis affiché sous les étapes, `null` ailleurs que sur sa fiche.
  final ShoppingSenderTitle? title;

  static const double _maxTextScale = 1.2;

  /// Au-delà, le numéro et la coche laissent leur place au mot.
  static const double _markTextScale = 1.1;

  /// Largeurs quand « Réserver » est découpé : elle prend plus que les deux
  /// autres, sans couper « 3. Commander » à 360 dp.
  static int _segmentedFlex(ShoppingJourneyStep step) => switch (step) {
    ShoppingJourneyStep.choose => 7,
    ShoppingJourneyStep.reserve => 10,
    ShoppingJourneyStep.order => 8,
  };

  static String _name(AppLocalizations l, ShoppingJourneyStep step) =>
      switch (step) {
        ShoppingJourneyStep.choose => l.shoppingJourneyChoose,
        ShoppingJourneyStep.reserve => l.shoppingJourneyReserve,
        ShoppingJourneyStep.order => l.shoppingJourneyOrder,
      };

  static String _titleText(
    AppLocalizations l,
    ShoppingSenderTitle title,
  ) => switch (title) {
    ShoppingSenderTitle.travelerReplies => l.shoppingProgressTravelerReplies,
    ShoppingSenderTitle.travelerConfirms => l.shoppingProgressTravelerConfirms,
    ShoppingSenderTitle.payTransport => l.shoppingProgressPayTransport,
    ShoppingSenderTitle.orderAtStore => l.shoppingProgressOrderAtStore,
    ShoppingSenderTitle.orderSaved => l.shoppingProgressOrderSaved,
    ShoppingSenderTitle.problem => l.shoppingStampProblem,
    ShoppingSenderTitle.deferred => l.shoppingStampDeferred,
    ShoppingSenderTitle.received => l.shoppingProgressReceived,
    ShoppingSenderTitle.onTheWayToYou => l.shoppingProgressOnTheWay,
    ShoppingSenderTitle.onTheWayToRecipient =>
      l.shoppingProgressOnTheWayToRecipient,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: _maxTextScale);
    final withMark = scaler.scale(10) <= 10 * _markTextScale;
    final title = this.title;
    return Column(
      key: const Key('shopping-steps-header'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          label: done
              ? l.shoppingJourneyDone
              : l.shoppingJourneySemantics(step.index + 1, _name(l, step)),
          excludeSemantics: true,
          child: Row(
            spacing: DonySpacing.sm,
            children: [
              for (final s in ShoppingJourneyStep.values)
                Expanded(
                  flex: progress == null ? 1 : _segmentedFlex(s),
                  child: _Step(
                    index: s.index,
                    name: _name(l, s),
                    current: !done && s == step,
                    progress: !done && s == step ? progress : null,
                    done: done || s.index < step.index,
                    withMark: withMark,
                    scaler: scaler,
                  ),
                ),
            ],
          ),
        ),
        if (title != null) ...[
          const SizedBox(height: DonySpacing.sm),
          Text(
            _titleText(l, title),
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.name,
    required this.current,
    required this.done,
    required this.withMark,
    required this.scaler,
    this.progress,
  });

  final int index;
  final String name;
  final bool current;
  final bool done;
  final bool withMark;
  final TextScaler scaler;
  final ShoppingStepProgress? progress;

  static const double _barHeight = 5;

  static BoxDecoration _bar(ColorScheme cs, {required bool filled}) =>
      BoxDecoration(
        color: filled ? cs.primary : cs.outline,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final progress = this.progress;
    final color = current
        ? cs.onSurface
        : (done ? cs.primary : cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (progress == null)
          Container(
            key: Key('shopping-step-bar-$index'),
            height: _barHeight,
            decoration: _bar(cs, filled: current || done),
          )
        else
          Row(
            spacing: 3,
            children: [
              for (var i = 0; i < progress.total; i++)
                Expanded(
                  child: AnimatedContainer(
                    key: Key('shopping-step-segment-$i'),
                    duration: DonyDuration.micro,
                    height: _barHeight,
                    decoration: _bar(cs, filled: i < progress.filled),
                  ),
                ),
            ],
          ),
        const SizedBox(height: DonySpacing.xs),
        Row(
          children: [
            if (done && withMark) ...[
              DonyIcon('check', size: 13, color: color),
              const SizedBox(width: DonySpacing.xs),
            ],
            Expanded(
              child: Text(
                done || !withMark ? name : '${index + 1}. $name',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textScaler: scaler,
                style: tt.titleSmall?.copyWith(
                  fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// [ShoppingStepsHeader] en bandeau sous la barre du haut : accueil
/// Shopping, site du marchand, voyageurs, demande.
class ShoppingStepsBar extends StatelessWidget {
  const ShoppingStepsBar({
    super.key,
    required this.step,
    this.done = false,
    this.progress,
  });

  final ShoppingJourneyStep step;
  final bool done;
  final ShoppingStepProgress? progress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      key: const Key('shopping-steps-bar'),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: DonyLayout.hPadding(context),
          vertical: DonySpacing.sm,
        ),
        child: ShoppingStepsHeader(step: step, done: done, progress: progress),
      ),
    );
  }
}
