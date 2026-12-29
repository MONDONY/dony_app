import 'dart:math';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/trip_domain_labels.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/presentation/package_request_labels.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_list_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Un départ de la section « route » de l'accueil : date, voyageur, capacité,
/// note et prix au kilo.
///
/// [showRoute] : la route prend la place du nom, et le nom passe devant la
/// capacité (départs d'une autre ville vers la même arrivée).
class HomeRouteTripRow extends StatelessWidget {
  const HomeRouteTripRow({
    super.key,
    required this.trip,
    required this.onTap,
    this.showRoute = false,
  });

  final AnnouncementModel trip;
  final VoidCallback onTap;
  final bool showRoute;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final traveler = trip.traveler;
    final name = traveler?.travelerName(l) ?? l.tripTravelerFallbackName;
    final capacity = tripCapacityLabel(l, trip);
    final rating = traveler?.averageRating;
    final totalTrips = traveler?.totalTrips;
    return _HomeRouteRow(
      date: trip.departureDate,
      title: showRoute ? '${trip.departureCity} → ${trip.arrivalCity}' : name,
      titleSemantics: showRoute
          ? l.tripPosterCaptionCorridor(trip.departureCity, trip.arrivalCity)
          : null,
      titleMaxLines: showRoute ? 2 : 1,
      detail: showRoute ? '$name · $capacity' : capacity,
      rating: rating == null && totalTrips == null
          ? null
          : [
              rating?.toStringAsFixed(1) ?? '-',
              if (totalTrips != null) l.listingTravelerTrips(totalTrips),
            ].join(' '),
      price: tripPriceLabel(l, trip),
      onTap: onTap,
    );
  }
}

/// Un colis demandé sur la route du prochain départ : date souhaitée, poids et
/// contenu, expéditeur, note et budget.
class HomeRouteParcelRow extends StatelessWidget {
  const HomeRouteParcelRow({
    super.key,
    required this.parcel,
    required this.onTap,
  });

  final PackageRequestSearchItem parcel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sender = parcel.sender;
    final rawName = sender.displayName;
    final name = rawName == null || rawName.isEmpty
        ? senderFallbackName(l)
        : rawName;
    final category = parcel.primaryCategory;
    final budget = requestBudget(l, parcel);
    // Sans avis, la note du serveur vaut 0 : ce n'est pas une note.
    final rating = sender.totalRatings > 0
        ? sender.averageRating.toStringAsFixed(1)
        : '-';
    return _HomeRouteRow(
      date: parcel.desiredDate,
      title: [
        formatWeightKg(l, parcel.weightKg),
        if (category != null) contentCategoryDisplayName(l, category),
      ].join(' · '),
      titleMaxLines: 2,
      detail: [
        name,
        if (parcel.hasFlexibleDate) l.requestDateFlexible,
      ].join(' · '),
      rating: '$rating · ${reviewCountLabel(l, sender.totalRatings)}',
      priceCaption: budget?.label,
      price: budget == null
          ? null
          : formatPriceIn(budget.amount, parcel.currency),
      priceFallback: l.requestBudgetFreeLabel,
      onTap: onTap,
    );
  }
}

/// Place d'une ligne pendant le chargement, à la même hauteur.
class HomeRouteRowSkeleton extends StatelessWidget {
  const HomeRouteRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tile = _DateTile.sizeOf(context);
    return Padding(
      padding: _rowPadding,
      child: Row(
        children: [
          DonySkeletonBox(
            width: tile.width,
            height: tile.height,
            radius: DonyRadius.md,
          ),
          const SizedBox(width: DonySpacing.md),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DonySkeletonBox(width: 110, height: 14),
                SizedBox(height: DonySpacing.sm),
                DonySkeletonBox(width: 90),
                SizedBox(height: DonySpacing.sm),
                DonySkeletonBox(width: 80, height: 11),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          const DonySkeletonBox(width: 56, height: 14),
        ],
      ),
    );
  }
}

const _rowPadding = EdgeInsets.all(DonySpacing.md);

/// Part de la ligne laissée au prix : au-delà il passe sur deux lignes plutôt
/// que d'écraser le nom.
const _priceMaxWidthFactor = 0.34;

/// Mise en page commune aux départs et aux colis. Un seul bouton au lecteur
/// d'écran, qui lit toute la ligne.
class _HomeRouteRow extends StatelessWidget {
  const _HomeRouteRow({
    required this.date,
    required this.title,
    required this.detail,
    required this.onTap,
    this.titleSemantics,
    this.titleMaxLines = 1,
    this.rating,
    this.price,
    this.priceCaption,
    this.priceFallback,
  });

  /// `null` : date flexible, le pavé montre un calendrier.
  final DateTime? date;
  final String title;
  final String? titleSemantics;
  final int titleMaxLines;
  final String detail;
  final String? rating;
  final String? price;

  /// Ce que représente [price] (« Vous recevez », « Budget »).
  final String? priceCaption;

  /// Texte affiché sans [price].
  final String? priceFallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = this.date;
    final price = this.price;
    void tap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      onTap: tap,
      label: [
        if (date != null) DateFormat.MMMMEEEEd(l.localeName).format(date),
        titleSemantics ?? title,
        detail,
        ?rating,
        if (price != null) [?priceCaption, price].join(' ') else ?priceFallback,
      ].join(', '),
      child: InkWell(
        onTap: tap,
        child: Padding(
          padding: _rowPadding,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                _DateTile(date: date),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: titleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleLarge?.copyWith(color: cs.onSurface),
                      ),
                      const SizedBox(height: DonySpacing.xxs),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (rating != null) ...[
                        const SizedBox(height: DonySpacing.xxs),
                        _Rating(label: rating!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * _priceMaxWidthFactor,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (price != null && priceCaption != null)
                        Text(
                          priceCaption!,
                          textAlign: TextAlign.end,
                          style: tt.labelMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      if (price != null)
                        Text(
                          price,
                          textAlign: TextAlign.end,
                          style: tt.titleLarge?.copyWith(
                            color: cs.success,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        )
                      else if (priceFallback != null)
                        Text(
                          priceFallback!,
                          textAlign: TextAlign.end,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                DonyIcon('chevron-right', size: 18, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        DonyIcon('star-fill', size: 12, color: cs.warning),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pavé de date : jour, numéro, mois ; un calendrier sans date.
class _DateTile extends StatelessWidget {
  const _DateTile({required this.date});

  final DateTime? date;

  /// Même taille sur toutes les lignes, agrandie avec le texte.
  static Size sizeOf(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return Size(max(46, scaler.scale(38)), scaler.scale(50) + DonySpacing.md);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final locale = context.l10n.localeName;
    final size = sizeOf(context);
    final small = tt.labelMedium?.copyWith(color: cs.onSurfaceVariant);
    final date = this.date;
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      alignment: Alignment.center,
      child: date == null
          ? DonyIcon('calendar', size: 22, color: cs.primary)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat.E(locale).format(date),
                  maxLines: 1,
                  softWrap: false,
                  style: small,
                ),
                Text(
                  DateFormat.d(locale).format(date),
                  style: tt.headlineMedium?.copyWith(
                    color: cs.onSurface,
                    fontSize: 20,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  DateFormat.MMM(locale).format(date),
                  maxLines: 1,
                  softWrap: false,
                  style: small,
                ),
              ],
            ),
    );
  }
}
