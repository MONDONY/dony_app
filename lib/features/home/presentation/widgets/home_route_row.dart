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
    this.priceBelow = false,
  });

  final AnnouncementModel trip;
  final VoidCallback onTap;
  final bool showRoute;

  /// Voir [homeRoutePriceBelow].
  final bool priceBelow;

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
      price: HomeRoutePrice.trip(l, trip),
      priceBelow: priceBelow,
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
    this.priceBelow = false,
  });

  final PackageRequestSearchItem parcel;
  final VoidCallback onTap;

  /// Voir [homeRoutePriceBelow].
  final bool priceBelow;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sender = parcel.sender;
    final rawName = sender.displayName;
    final name = rawName == null || rawName.isEmpty
        ? senderFallbackName(l)
        : rawName;
    final category = parcel.primaryCategory;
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
      price: HomeRoutePrice.parcel(l, parcel),
      priceBelow: priceBelow,
      onTap: onTap,
    );
  }
}

/// Place d'une ligne pendant le chargement, à la même hauteur.
class HomeRouteRowSkeleton extends StatelessWidget {
  const HomeRouteRowSkeleton({super.key, this.priceBelow = false});

  /// Voir [homeRoutePriceBelow].
  final bool priceBelow;

  static const _priceWidth = 56.0;

  /// Largeur supposée du prix à venir : un prix court, le plus courant.
  static double priceWidthOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(_priceWidth);

  @override
  Widget build(BuildContext context) {
    final tile = _DateTile.sizeOf(context);
    const price = DonySkeletonBox(width: _priceWidth, height: 14);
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DonySkeletonBox(width: 110, height: 14),
                const SizedBox(height: DonySpacing.sm),
                const DonySkeletonBox(width: 90),
                const SizedBox(height: DonySpacing.sm),
                const DonySkeletonBox(width: 80, height: 11),
                if (priceBelow) ...[
                  const SizedBox(height: DonySpacing.base),
                  price,
                ],
              ],
            ),
          ),
          if (!priceBelow) ...[const SizedBox(width: DonySpacing.md), price],
        ],
      ),
    );
  }
}

const _rowPadding = EdgeInsets.all(DonySpacing.md);

const _chevronSize = 18.0;

/// Place que le texte d'une ligne garde au minimum à côté du prix, à une échelle
/// de texte de 100 %.
///
/// Réglée loin des cas limites, car les polices ne s'arrondissent pas pareil
/// d'un système à l'autre. Départ : un prix au kilo à quatre chiffres en franc
/// CFA laisse 132 à 136 à 390 dp et passe dessous ; en euros, 153,9 à 360 dp
/// et le prix reste à droite.
const kHomeRouteTripMinText = 145.0;

/// Même règle pour un colis, dont les textes sont plus courts : en euros à
/// 360 dp, il lui reste 136,0 et le prix reste à droite.
const kHomeRouteParcelMinText = 130.0;

/// Vrai quand le prix doit passer sous le texte, pour toutes les lignes d'un
/// même bloc : la décision est prise une fois, d'après le plus large de ses
/// prix ([priceWidths]), pour que les lignes restent alignées.
///
/// [rowWidth] : largeur d'une ligne, marges comprises.
/// [minTextWidth] : [kHomeRouteTripMinText] ou [kHomeRouteParcelMinText].
bool homeRoutePriceBelow(
  BuildContext context, {
  required double rowWidth,
  required double minTextWidth,
  required Iterable<double> priceWidths,
}) {
  final textWidth =
      rowWidth -
      _rowPadding.horizontal -
      _DateTile.sizeOf(context).width -
      DonySpacing.md -
      DonySpacing.sm -
      priceWidths.fold(0.0, max) -
      DonySpacing.sm -
      _chevronSize;
  final fontSize = Theme.of(context).textTheme.titleLarge?.fontSize ?? 15;
  final scale = MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;
  return textWidth < minTextWidth * scale;
}

/// Prix d'une ligne, tel qu'il est affiché et mesuré.
class HomeRoutePrice {
  const HomeRoutePrice._({
    required this.amount,
    this.caption,
    this.muted = false,
  });

  /// Prix au kilo d'un départ.
  factory HomeRoutePrice.trip(AppLocalizations l, AnnouncementModel trip) =>
      HomeRoutePrice._(amount: tripPriceLabel(l, trip));

  /// Budget d'un colis, « Budget libre » sans montant.
  factory HomeRoutePrice.parcel(
    AppLocalizations l,
    PackageRequestSearchItem parcel,
  ) {
    final budget = requestBudget(l, parcel);
    return budget == null
        ? HomeRoutePrice._(amount: l.requestBudgetFreeLabel, muted: true)
        : HomeRoutePrice._(
            amount: formatPriceIn(budget.amount, parcel.currency),
            caption: budget.label,
          );
  }

  final String amount;

  /// Ce que représente [amount] (« Vous recevez », « Budget »).
  final String? caption;

  /// [amount] n'est pas un montant : écrit plus petit, en gris.
  final bool muted;

  String get semantics => [?caption, amount].join(' ');

  TextStyle? _amountStyle(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return muted
        ? tt.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          )
        : tt.titleLarge?.copyWith(
            color: cs.success,
            fontFeatures: const [FontFeature.tabularFigures()],
          );
  }

  TextStyle? _captionStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .labelMedium
      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

  /// Largeur du prix posé à droite, sur une ligne, libellé au-dessus.
  double widthIn(BuildContext context) => max(
    _measure(context, amount, _amountStyle(context)),
    caption == null ? 0 : _measure(context, caption!, _captionStyle(context)),
  );

  /// Mesure comme `Text` peint : style par défaut, échelle et texte en gras du
  /// téléphone compris.
  static double _measure(BuildContext context, String text, TextStyle? style) {
    var effective = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      effective = effective.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: effective),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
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
    required this.price,
    required this.priceBelow,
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
  final HomeRoutePrice price;
  final bool priceBelow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = this.date;
    void tap() {
      HapticFeedback.selectionClick();
      onTap();
    }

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
        price.semantics,
      ].join(', '),
      child: InkWell(
        onTap: tap,
        child: Padding(
          padding: _rowPadding,
          child: Row(
            children: [
              _DateTile(date: date),
              const SizedBox(width: DonySpacing.md),
              if (priceBelow)
                // Le chevron, centré, est plus haut que la ligne du prix : elle
                // prend toute la largeur, jusque sous lui.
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
                          _Price(price: price, below: true),
                        ],
                      ),
                      chevron,
                    ],
                  ),
                )
              else ...[
                Expanded(child: texts),
                const SizedBox(width: DonySpacing.sm),
                // Sa place est garantie par [homeRoutePriceBelow]. Une largeur
                // bornée suffit pour que le texte aligné à droite soit peint
                // au pixel près.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width,
                  ),
                  child: _Price(price: price, below: false),
                ),
                const SizedBox(width: DonySpacing.sm),
                chevron,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Prix d'une ligne et son libellé : l'un sur l'autre à droite du texte, ou à
/// la suite sous le texte ([below]).
class _Price extends StatelessWidget {
  const _Price({required this.price, required this.below});

  final HomeRoutePrice price;
  final bool below;

  @override
  Widget build(BuildContext context) {
    final align = below ? TextAlign.start : TextAlign.end;
    final amount = Text(
      price.amount,
      textAlign: align,
      style: price._amountStyle(context),
    );
    final caption = price.caption;
    if (caption == null) return amount;
    final label = Text(
      caption,
      textAlign: align,
      style: price._captionStyle(context),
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
