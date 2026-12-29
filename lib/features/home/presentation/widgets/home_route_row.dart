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
      ratingSemantics: [
        if (rating != null)
          l.homeRouteRatingSemantics(formatOneDecimal(l, rating)),
        if (totalTrips != null) l.listingRouteTrips(totalTrips),
      ].join(', '),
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
    final reviews = reviewCountLabel(l, sender.totalRatings);
    // Sans avis, la note du serveur vaut 0 : ce n'est pas une note.
    final rating = sender.totalRatings > 0 ? sender.averageRating : null;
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
      rating: '${rating?.toStringAsFixed(1) ?? '-'} · $reviews',
      ratingSemantics: [
        if (rating != null)
          l.homeRouteRatingSemantics(formatOneDecimal(l, rating)),
        reviews,
      ].join(', '),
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final below = _priceBelow(context, constraints);
          const price = DonySkeletonBox(width: 56, height: 14);
          return Row(
            children: [
              DonySkeletonBox(
                width: tile.width,
                height: tile.height,
                radius: DonyRadius.md,
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DonySkeletonBox(width: 110, height: 14),
                    const SizedBox(height: DonySpacing.sm),
                    const DonySkeletonBox(width: 90),
                    const SizedBox(height: DonySpacing.sm),
                    const DonySkeletonBox(width: 80, height: 11),
                    if (below) ...[
                      const SizedBox(height: DonySpacing.base),
                      price,
                    ],
                  ],
                ),
              ),
              if (!below) ...[const SizedBox(width: DonySpacing.md), price],
            ],
          );
        },
      ),
    );
  }
}

const _rowPadding = EdgeInsets.all(DonySpacing.md);

const _chevronSize = 18.0;

/// Part de la ligne laissée à un prix posé à droite : un montant démesuré passe
/// sur deux lignes plutôt que d'écraser le nom.
const _priceMaxWidthFactor = 0.4;

/// Largeur de ligne, ramenée à un texte à 100 %, sous laquelle le prix passe
/// sous le texte. Un écran de 390 dp à 100 % donne 334 : prix à droite. Un
/// écran de 375 dp ou moins, ou un texte à 110 % sur 390 dp : prix dessous,
/// sans quoi un montant en F CFA ne laisse pas la place du nom et de la note.
///
/// Ne dépend pas du contenu : toutes les lignes d'une section restent alignées.
const _priceBesideMinWidth = 320.0;

bool _priceBelow(BuildContext context, BoxConstraints constraints) {
  final fontSize = Theme.of(context).textTheme.titleLarge?.fontSize ?? 15;
  final scale = MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;
  return constraints.maxWidth / scale < _priceBesideMinWidth;
}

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
    this.ratingSemantics = '',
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

  /// [rating] au lecteur d'écran (« Note 4,9 sur 5, 31 trajets »).
  final String ratingSemantics;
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
        if (ratingSemantics.isNotEmpty) ratingSemantics,
        if (price != null) [?priceCaption, price].join(' ') else ?priceFallback,
      ].join(', '),
      child: InkWell(
        onTap: tap,
        child: Padding(
          padding: _rowPadding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final below = _priceBelow(context, constraints);
              final priceLabel = _Price(
                price: price,
                caption: priceCaption,
                fallback: priceFallback,
                below: below,
              );
              final chevron = DonyIcon(
                'chevron-right',
                size: _chevronSize,
                color: cs.onSurfaceVariant,
              );
              final texts = Column(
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
              );
              return Row(
                children: [
                  _DateTile(date: date),
                  const SizedBox(width: DonySpacing.md),
                  if (below)
                    // Le chevron, centré, est plus haut que la ligne du prix :
                    // elle prend toute la largeur, jusque sous lui.
                    Expanded(
                      child: Stack(
                        alignment: AlignmentDirectional.centerEnd,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: DonySpacing.sm + _chevronSize,
                                ),
                                child: texts,
                              ),
                              const SizedBox(height: DonySpacing.xs),
                              priceLabel,
                            ],
                          ),
                          chevron,
                        ],
                      ),
                    )
                  else ...[
                    Expanded(child: texts),
                    const SizedBox(width: DonySpacing.sm),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * _priceMaxWidthFactor,
                      ),
                      child: priceLabel,
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    chevron,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Prix d'une ligne et son libellé : l'un sur l'autre à droite du texte, ou à
/// la suite sous le texte ([below]).
class _Price extends StatelessWidget {
  const _Price({
    required this.price,
    required this.caption,
    required this.fallback,
    required this.below,
  });

  final String? price;
  final String? caption;
  final String? fallback;
  final bool below;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final align = below ? TextAlign.start : TextAlign.end;
    final price = this.price;
    if (price == null) {
      return Text(
        fallback ?? '',
        textAlign: align,
        style: tt.bodySmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    final amount = Text(
      price,
      textAlign: align,
      style: tt.titleLarge?.copyWith(
        color: cs.success,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    if (caption == null) return amount;
    final label = Text(
      caption!,
      textAlign: align,
      style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
    );
    return below
        // Le montant passe sous son libellé plutôt que d'être coupé.
        ? Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: DonySpacing.xs,
            children: [label, amount],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [label, amount],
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
