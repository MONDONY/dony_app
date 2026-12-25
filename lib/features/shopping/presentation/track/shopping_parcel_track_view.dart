import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Où est l'achat, en quelques mots : « En route vers Moussa », « Resté à
/// Paris »…
String shoppingTrackTitle(
  AppLocalizations l,
  BidModel bid,
  ShoppingTrack track,
) {
  final traveler = shoppingTravelerMid(l, bid);
  return switch (track.place) {
    ShoppingTrackPlace.toTraveler => l.shoppingTrackToTraveler(traveler),
    ShoppingTrackPlace.notArrived => l.shoppingTrackNotArrived,
    ShoppingTrackPlace.atTraveler => l.shoppingTrackAtTraveler(traveler),
    ShoppingTrackPlace.problem => l.shoppingStampProblem,
    ShoppingTrackPlace.leftBehind => l.shoppingTrackLeftBehind(
      bid.departureCity ?? '',
    ),
    ShoppingTrackPlace.toCity => l.shoppingTrackToCity(bid.arrivalCity ?? ''),
    ShoppingTrackPlace.atCity => l.shoppingTrackAtCity(bid.arrivalCity ?? ''),
    ShoppingTrackPlace.delivered => l.shoppingTrackDelivered,
  };
}

/// Orange quand l'achat manque le départ ou va le manquer, rouge pour un
/// problème signalé.
Color shoppingTrackColor(ColorScheme cs, ShoppingTrackPlace? place) =>
    switch (place) {
      ShoppingTrackPlace.leftBehind ||
      ShoppingTrackPlace.notArrived => cs.warning,
      ShoppingTrackPlace.problem => cs.error,
      _ => cs.onSurface,
    };

/// Suivi d'un achat commandé, en tête de la fiche de l'expéditeur : où est le
/// colis, en grand (« En route vers Moussa »), puis quatre dates : commandé,
/// reçu par le voyageur, départ, à retirer. Remplace le tampon, la frise en six
/// étapes et la ligne des villes du billet, qui disaient la même chose sans
/// date.
class ShoppingParcelTrackView extends StatelessWidget {
  const ShoppingParcelTrackView({
    super.key,
    required this.bid,
    required this.track,
  });

  final BidModel bid;
  final ShoppingTrack track;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final traveler = shoppingTravelerMid(l, bid);
    final days = track.daysToDeparture;
    return Column(
      key: const Key('shopping-track'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          track.place == ShoppingTrackPlace.problem
              ? l.shoppingReceptionTitle(traveler)
              : days == null
              ? l.parcelStatusLeadSender
              : l.shoppingTrackLeavesIn(shoppingTravelerStart(l, bid), days),
          style: tt.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Semantics(
          header: true,
          child: Text(
            shoppingTrackTitle(l, bid, track),
            key: const Key('shopping-track-title'),
            style: tt.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.12,
              color: shoppingTrackColor(cs, track.place),
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.lg),
        ShoppingTrackLines(bid: bid, track: track),
      ],
    );
  }
}

/// Les quatre dates du suivi, l'une sous l'autre.
class ShoppingTrackLines extends StatelessWidget {
  const ShoppingTrackLines({super.key, required this.bid, required this.track});

  final BidModel bid;
  final ShoppingTrack track;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final traveler = shoppingTravelerMid(l, bid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in track.lines)
          _Line(
            key: Key('shopping-track-${line.step.name}'),
            line: line,
            label: _label(l, line.step, traveler),
            date: _date(l, line),
            last: line == track.lines.last,
          ),
      ],
    );
  }

  String _label(AppLocalizations l, ShoppingTrackStep step, String traveler) {
    final merchant = bid.shopping?.merchantName.trim() ?? '';
    return switch (step) {
      ShoppingTrackStep.ordered when merchant.isEmpty =>
        l.shoppingTrackLineOrdered,
      ShoppingTrackStep.ordered => l.shoppingTrackLineOrderedAt(merchant),
      ShoppingTrackStep.received => l.shoppingReceptionTitle(traveler),
      ShoppingTrackStep.departure => l.shoppingTrackLineDeparture(
        bid.departureCity ?? '',
      ),
      ShoppingTrackStep.pickup => l.shoppingTrackLinePickup(
        bid.arrivalCity ?? '',
      ),
    };
  }

  /// Date de la ligne, vide pour une étape faite dont le jour n'est pas servi.
  static String _date(AppLocalizations l, ShoppingTrackLine line) {
    final date = line.date;
    if (date == null) return line.done ? '' : l.shoppingTrackDateUnknown;
    return switch (line.kind) {
      ShoppingTrackDateKind.exact => shoppingDayLabel(l, date),
      ShoppingTrackDateKind.around => l.shoppingTrackAround(
        shoppingEstimatedDayLabel(l, date),
      ),
      ShoppingTrackDateKind.from => l.shoppingTrackFrom(
        shoppingEstimatedDayLabel(l, date),
      ),
      ShoppingTrackDateKind.after => l.shoppingTrackAfter(
        shoppingEstimatedDayLabel(l, date),
      ),
      ShoppingTrackDateKind.unknown => l.shoppingTrackDateUnknown,
    };
  }
}

class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.line,
    required this.label,
    required this.date,
    required this.last,
  });

  final ShoppingTrackLine line;
  final String label;
  final String date;
  final bool last;

  static const double _dot = 26;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final color = line.done ? cs.success : cs.outline;
    return MergeSemantics(
      child: Semantics(
        value: line.done ? context.l10n.shoppingCartItemDone : null,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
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
                        ? DonyIcon('check', size: 15, color: cs.surface)
                        : null,
                  ),
                  if (!last) Expanded(child: Container(width: 2, color: color)),
                ],
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: 2,
                    bottom: last ? 0 : DonySpacing.lg,
                  ),
                  // Grand texte ou nom long : la date passe à la ligne, jamais
                  // un mot coupé.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: DonySpacing.sm,
                    children: [
                      Text(
                        label,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: line.done || line.current
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: line.done || line.current
                              ? cs.onSurface
                              : cs.onSurfaceVariant,
                        ),
                      ),
                      if (date.isNotEmpty)
                        Text(
                          date,
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Et si Zara livre en retard ? », « … le marchand … » sans nom connu.
String shoppingLateQuestion(AppLocalizations l, BidModel bid) {
  final merchant = bid.shopping?.merchantName.trim() ?? '';
  return l.shoppingLateTitle(
    merchant.isEmpty ? l.shoppingMerchantFallback : merchant,
  );
}

/// « Et si Zara livre en retard ? » : la question que se pose tout le monde
/// après avoir commandé, avec sa réponse, tant que l'achat n'est pas reçu.
class ShoppingLateCard extends StatelessWidget {
  const ShoppingLateCard({super.key, required this.bid});

  final BidModel bid;

  /// Seulement avec un back de ce lot (il sert la date d'enregistrement des
  /// commandes) : avant lui, ni l'attente ni l'annulation sans frais n'existent.
  static bool shows(BidModel bid, ShoppingTrack? track) =>
      (track?.place == ShoppingTrackPlace.toTraveler ||
          track?.place == ShoppingTrackPlace.notArrived) &&
      (bid.shopping?.orders.any((o) => o.orderedAt != null) ?? false);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DonyCard(
      key: const Key('shopping-late-card'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: DonyIcon('circle-help', size: 20, color: cs.primary),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shoppingLateQuestion(l, bid),
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: DonySpacing.xs),
                Text(
                  l.shoppingLateBody(shoppingTravelerMid(l, bid)),
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
