import 'package:dony/core/currency/converted_price.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/core/widgets/owner_views_label.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/matching/presentation/trip_domain_labels.dart';
import 'package:dony/features/matching/presentation/utils/city_flags.dart';
import 'package:dony/features/matching/presentation/utils/trip_capacity.dart';
import 'package:dony/features/matching/presentation/widgets/series_dates_strip.dart';
import 'package:dony/features/matching/presentation/widgets/series_departures.dart';
import 'package:dony/features/matching/presentation/widgets/trip_card_actions.dart';
import 'package:dony/features/matching/presentation/widgets/trip_stops_badge.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

/// Capacité d'un trajet telle que l'écrivent la carte de recherche et les
/// lignes de l'accueil. Valises : le restant en kilos n'est que dans le
/// détail, la card reste légère.
String tripCapacityLabel(AppLocalizations l, AnnouncementModel a) {
  if (a.capacityUnit == 'KG_FREE') return l.tripKgFree;
  final capacity = TripCapacity.fromAnnouncement(a);
  return capacity != null
      ? l.listingSuitcaseCapacityLabel(capacity.count, capacity.unitKg)
      : l.listingKgAvailableLabel(a.availableKg.toStringAsFixed(0));
}

/// Prix d'un trajet tel que l'écrivent la carte de recherche et les lignes de
/// l'accueil : celui du voyageur, sans frais de service.
///
/// Garde sur hasKgPrice (valeur > 0) : searchCardPricePerKg n'est en pratique
/// jamais null (pricePerKgDisplay est toujours servi, y compris à un invité),
/// c'est 0 la valeur trompeuse à écarter en mode MIXED. Le prix au kilo prime
/// dès qu'il est défini, même en mode MIXED (c'est lui qui attire l'œil) ; le
/// prix à l'article n'apparaît qu'au détail. Sans prix au kilo : grille si
/// elle existe, sinon « indispo ».
String tripPriceLabel(AppLocalizations l, AnnouncementModel a) => a.hasKgPrice
    ? '${formatPriceIn(a.searchCardPricePerKg!, a.currency)}/kg'
    : a.pricingMode == 'MIXED'
    ? l.listingPriceGridLabel
    : l.tripPosterPriceUnavailable;

class TravelerCard extends StatelessWidget {
  const TravelerCard({
    super.key,
    required this.announcement,
    required this.index,
    required this.isOwnAnnouncement,
    required this.onTap,
    this.distanceBadge,
    this.existingBidStatus,
    this.unmetReasons = const [],
    this.compact = false,
    this.showActions = false,
    this.hubStyle = false,
    this.fillHeight = false,
    this.onSeriesDateTap,
    this.onSeriesMoreTap,
  });

  final AnnouncementModel announcement;
  final VoidCallback? onTap;
  final int index;
  final bool isOwnAnnouncement;
  final String? distanceBadge;

  /// Statut d'un bid actif (PENDING ou ACCEPTED) déjà déposé par l'expéditeur
  /// courant sur cette annonce, ou `NEGOTIATING` pour une offre de prix encore
  /// ouverte. Si non null, la carte affiche un chip de statut + une bordure
  /// colorée pour rappeler à l'expéditeur qu'il a déjà sollicité ce trajet.
  final String? existingBidStatus;

  /// Critères de la recherche que ce trajet ne remplit pas, déjà traduits
  /// (bloc « Autres annonces sur ce trajet »). Une ligne d'avertissement par
  /// raison, en pied de carte ; rien quand la liste est vide (résultat exact).
  final List<String> unmetReasons;

  /// Version resserrée pour la liste de l'onglet Rechercher : mêmes éléments,
  /// même style, moins de hauteur. Marges réduites, kilos remontés sur la ligne
  /// de la date, pastilles (offre envoyée, GP Pro, Pro, Urgent, catégorie)
  /// réunies dans un seul `Wrap` qui passe à la ligne au lieu de déborder. Le
  /// carrousel « Près de moi », les feuilles et les alternatives gardent la
  /// carte d'origine.
  final bool compact;

  /// Ligne d'icônes en pied de carte ([TripCardActions]) : cœur « j'aime »,
  /// partage, signet des favoris. Cartes de la recherche (liste et carte de
  /// l'accueil) ; les feuilles, alternatives et profils gardent la carte
  /// d'origine. Sur son propre trajet ([isOwnAnnouncement]) : même cœur et
  /// même compteur que les autres, et partage, sans signet.
  final bool showActions;

  /// Carte du nouvel accueil (groupe `test` du test A/B de l'accueil) : les
  /// autres départs du même voyageur s'annoncent par le bandeau « Aussi les
  /// … » ([SeriesBanner], qui appelle [onSeriesMoreTap]) au lieu des
  /// pastilles de dates, les objets acceptés ne sont pas listés (ils restent
  /// dans le détail du trajet), et la carte occupe toute la hauteur que lui
  /// donne le carrousel, ses actions en bas : toutes les cartes d'une rangée
  /// ont la même taille. Carte compacte seulement.
  final bool hubStyle;

  /// Sous une hauteur imposée (carrousel à hauteur commune du nouvel
  /// accueil), la carte la remplit et pousse ses actions en bas : les icônes
  /// de toutes les cartes de la rangée sont alignées. Sans hauteur imposée,
  /// la carte garde sa hauteur naturelle.
  final bool fillHeight;

  /// Série de trajets récurrents (recherche, carte compacte) : un toucher sur
  /// une autre date du bandeau ouvre ce trajet, identifiant en argument.
  final void Function(String announcementId)? onSeriesDateTap;

  /// Pastille « +N » du bandeau : ouvre la liste de toutes les dates.
  final VoidCallback? onSeriesMoreTap;

  /// Nombre de catégories affichées avant la pastille « +N ».
  ///
  /// Une seule : les libellés du catalogue sont longs (« Documents &
  /// administratif », « Médicaments traditionnels »), donc chacun occupait sa
  /// propre ligne et la carte s'étirait sur trois rangées de pastilles pour
  /// une information secondaire. Un libellé suivi de « +N » tient sur une
  /// ligne ; le détail complet reste sur l'écran du trajet.
  static const int _maxVisibleChips = 1;

  /// Opacité d'une carte déjà sollicitée ou complète : moins visible, mais
  /// encore lisible.
  static const double _dimmedOpacity = 0.55;

  /// Part maximale de la ligne voyageur + prix laissée à la colonne du prix :
  /// le reste garde le nom et la note du voyageur lisibles.
  static const double _priceMaxWidthFactor = 0.55;

  String _displayName(BuildContext context) =>
      announcement.traveler?.travelerName(context.l10n) ??
      context.l10n.tripTravelerFallbackName;

  ({Color border, Color chipBg, Color chipFg, String label}) _bidStyle(
    ColorScheme cs,
    AppLocalizations l,
  ) {
    switch (existingBidStatus) {
      case 'ACCEPTED':
        return (
          border: cs.success,
          chipBg: cs.successLight,
          chipFg: cs.success,
          label: l.listingBidStatusAccepted,
        );
      // Colis déjà en cours sur ce trajet (remis / en route / livré).
      case 'HANDED_OVER':
      case 'IN_TRANSIT':
      case 'COMPLETED':
        return (
          border: cs.primary,
          chipBg: cs.primaryContainer,
          chipFg: cs.primary,
          label: l.listingBidStatusOnTrip,
        );
      // Voyageur arrivé à destination, colis pas encore retiré. Même
      // libellé/couleur que le _StatusDot de bid_card.dart.
      case 'ARRIVED':
        return (
          border: cs.info,
          chipBg: cs.infoLight,
          chipFg: cs.info,
          label: l.listingBidStatusArrived,
        );
      // Offre de prix envoyée, discussion encore ouverte (FLUTTER-GC) : pas
      // encore une demande, mais l'expéditeur a déjà sollicité ce voyageur.
      case kNegotiatingBidStatus:
        return (
          border: cs.info,
          chipBg: cs.infoLight,
          chipFg: cs.info,
          label: l.listingBidStatusOfferSent,
        );
      case 'PENDING':
      case 'AWAITING_PAYMENT':
      // Paiement séquestré : l'expéditeur a payé mais le voyageur n'a pas encore
      // accepté → toujours « en attente » (cohérent avec le détail et la liste).
      case 'PAYMENT_ESCROWED':
      default:
        return (
          border: cs.warning,
          chipBg: cs.warningLight,
          // Ambre foncé illisible sur warningLight sombre.
          chipFg: cs.brightness == Brightness.light
              ? DonyColors.amberDark
              : cs.warning,
          label: l.listingBidStatusPending,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final traveler = announcement.traveler;
    final rating = traveler?.averageRating;
    final totalTrips = traveler?.totalTrips;
    final isGpPro = traveler?.gpPro ?? false;
    final isProAccount = traveler?.isProAccount ?? false;
    final dateStr = DateFormat.MMMEd(
      l.localeName,
    ).format(announcement.departureDate);
    // Nouvel accueil : les objets acceptés ne chargent pas la carte.
    final categories = hubStyle
        ? const <String>[]
        : announcement.acceptedContentTypes ?? [];
    final capacity = TripCapacity.fromAnnouncement(announcement);
    final capacityLabel = tripCapacityLabel(l, announcement);
    final hasExistingBid = existingBidStatus != null;
    final bidStyle = _bidStyle(cs, l);
    // Trajet déjà sollicité ou complet : la carte s'efface pour laisser voir
    // les voyageurs encore disponibles, mais reste cliquable (FLUTTER-BG). Un
    // trajet complet affiche sa pastille « Complet » ; on peut quand même lui
    // faire une demande, le voyageur augmente sa capacité pour l'accepter.
    final isFull = announcement.isFull && !hasExistingBid && !isOwnAnnouncement;
    final dimmed = (hasExistingBid || isFull) && !isOwnAnnouncement;

    // Bordure : un bid existant prime ; sinon, une annonce dont l'expéditeur
    // courant est le voyageur (« Votre trajet ») est surlignée en primaire pour
    // signaler qu'elle est cliquable (ouvre l'écran détail propriétaire).
    final Color borderColor = hasExistingBid
        ? bidStyle.border
        : (isOwnAnnouncement ? cs.primary : cs.outline);
    final double borderWidth = (hasExistingBid || isOwnAnnouncement) ? 1.5 : 1;

    // Préfère le drapeau résolu par le backend (n'importe quel pays), retombe
    // sur la map hardcodée locale, puis null (point bleu via _FlagEndpoint).
    final depFlag =
        announcement.departureFlag ?? cityFlag(announcement.departureCity);
    final arrFlag =
        announcement.arrivalFlag ?? cityFlag(announcement.arrivalCity);

    final priceLabel = tripPriceLabel(l, announcement);
    // YADONY-FLUTTER-PROD-1J : la mention « + frais de service Yadony
    // (min. 650 F CFA) » élargissait la colonne du prix au point d'écraser la
    // note et le nom du voyageur, rendus un caractère par ligne. La carte
    // montre un seul prix frais inclus ; le détail des frais n'apparaît qu'au
    // récapitulatif de l'offre.

    return _PressableCard(
      onTap: onTap,
      child: Opacity(
        key: const Key('traveler-card-opacity'),
        opacity: dimmed ? _dimmedOpacity : 1,
        child: Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(DonyRadius.tripCard),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: const [
              BoxShadow(
                color: DonyColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(
            compact ? DonySpacing.md : DonySpacing.base,
            compact ? DonySpacing.md : DonySpacing.base,
            compact ? DonySpacing.md : DonySpacing.base,
            showActions
                ? TripCardActions.cardBottomPadding
                : (compact ? DonySpacing.md : DonySpacing.base),
          ),
          // Sous une hauteur imposée (fillHeight), l'espace libre va entre le
          // contenu et les actions : elles restent en bas de la carte.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: fillHeight
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Version compacte : ces pastilles rejoignent celles du bas.
                  if (!compact) ...[
                    if (hasExistingBid) ...[
                      _ExistingBidChip(
                        label: bidStyle.label,
                        bg: bidStyle.chipBg,
                        fg: bidStyle.chipFg,
                      ),
                      const SizedBox(height: DonySpacing.sm),
                    ] else if (isFull) ...[
                      _FullTripChip(label: l.listingStatusFull),
                      const SizedBox(height: DonySpacing.sm),
                    ],
                    if (distanceBadge != null) ...[
                      _DistanceBadge(label: distanceBadge!),
                      const SizedBox(height: DonySpacing.sm),
                    ],
                  ],

                  // ── Zone 1 : trajet (hero) ──
                  _RouteHeader(
                    departureCity: announcement.departureCity,
                    arrivalCity: announcement.arrivalCity,
                    depFlag: depFlag,
                    arrFlag: arrFlag,
                    showChevron: isOwnAnnouncement,
                    stops: announcement.stops,
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  if (compact)
                    // Date, audience, kilos et « Votre trajet » sur une ligne qui
                    // passe à la suivante quand elle manque de place : rien n'est
                    // coupé ni ne déborde.
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: DonySpacing.sm,
                      runSpacing: DonySpacing.xxs,
                      children: [
                        _MetaItem(
                          icon: DonyIcon(
                            'calendar',
                            size: 13,
                            color: cs.onSurfaceVariant,
                          ),
                          text: dateStr,
                        ),
                        if (OwnerViewsLabel.isVisible(
                          count: announcement.uniqueViewerCount,
                          isOwner: isOwnAnnouncement,
                        ))
                          OwnerViewsLabel(
                            count: announcement.uniqueViewerCount,
                            isOwner: isOwnAnnouncement,
                          ),
                        _MetaItem(
                          icon: capacity != null
                              ? Icon(
                                  DonyIcons.suitcase,
                                  size: 14,
                                  color: cs.primary,
                                )
                              : const DonyEmoji.parcel(size: 13),
                          text: capacityLabel,
                        ),
                        if (isOwnAnnouncement) const _OwnTripPill(),
                      ],
                    )
                  else
                    Row(
                      children: [
                        DonyIcon(
                          'calendar',
                          size: 13,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: DonySpacing.xs),
                        Text(
                          dateStr,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        // Audience de mon trajet : visible de moi seul.
                        if (OwnerViewsLabel.isVisible(
                          count: announcement.uniqueViewerCount,
                          isOwner: isOwnAnnouncement,
                        )) ...[
                          Text(
                            '  ·  ',
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          OwnerViewsLabel(
                            count: announcement.uniqueViewerCount,
                            isOwner: isOwnAnnouncement,
                          ),
                        ],
                      ],
                    ),

                  // Série de trajets récurrents : une seule carte, les autres dates
                  // en bandeau. Carte compacte de la recherche seulement.
                  if (compact && announcement.hasOtherDates) ...[
                    const SizedBox(height: DonySpacing.sm),
                    if (hubStyle)
                      SeriesBanner(
                        announcement: announcement,
                        onTap: onSeriesMoreTap,
                      )
                    else
                      SeriesDatesStrip(
                        announcement: announcement,
                        onOwnDateTap: onTap,
                        onDateTap: onSeriesDateTap,
                        onMoreTap: onSeriesMoreTap,
                      ),
                  ],

                  SizedBox(height: compact ? DonySpacing.sm : DonySpacing.md),
                  Divider(height: 1, thickness: 1, color: cs.outline),
                  SizedBox(height: compact ? DonySpacing.sm : DonySpacing.md),

                  // ── Zone 2 : voyageur + prix ──
                  // La colonne du prix prend sa largeur naturelle, bornée à 55 %
                  // de la ligne : au-delà, ses textes passent en points de
                  // suspension plutôt que d'écraser la colonne du voyageur
                  // (YADONY-FLUTTER-PROD-1J).
                  LayoutBuilder(
                    builder: (context, constraints) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DonyAvatar(
                          name: _displayName(context),
                          imageUrl: traveler?.avatarUrl,
                          size: compact ? DonyAvatarSize.sm : DonyAvatarSize.md,
                          verified: traveler?.kycVerified ?? false,
                          pro: isProAccount,
                          gpPro: isGpPro,
                        ),
                        SizedBox(
                          width: compact ? DonySpacing.sm : DonySpacing.md,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _displayName(context),
                                style: compact
                                    ? tt.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      )
                                    : tt.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: DonySpacing.xxs),
                              // Note et trajets seuls ici ; les badges sont en dessous,
                              // pleine largeur (voir plus bas). Wrap et non Row : ne
                              // déborde jamais si l'espace manque.
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: DonySpacing.xxs,
                                children: [
                                  DonyIcon(
                                    'star-fill',
                                    size: 13,
                                    color: cs.warning,
                                  ),
                                  Text(
                                    rating != null
                                        ? rating.toStringAsFixed(1)
                                        : '-',
                                    style: tt.titleSmall?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (totalTrips != null)
                                    Text(
                                      l.listingTravelerTrips(totalTrips),
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: DonySpacing.sm),
                        ConstrainedBox(
                          key: const Key('traveler-card-price-column'),
                          constraints: BoxConstraints(
                            maxWidth:
                                constraints.maxWidth * _priceMaxWidthFactor,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                priceLabel,
                                style: tt.titleLarge?.copyWith(
                                  color: cs.success,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              // Mode MIXED : le prix est une grille, pas un montant
                              // unique au kilo, donc pas d'équivalent converti ici.
                              if (announcement.pricingMode != 'MIXED')
                                ConvertedPriceLabel(
                                  originalCurrency: announcement.currency,
                                  // Le prix d'origine affiché ci-dessus
                                  // (priceLabel) est le BRUT expéditeur
                                  // (senderPricePerKg) : l'estimation doit être sur
                                  // la même base, pas le net voyageur converti tel
                                  // quel par le serveur.
                                  convertedPricePerKg: announcement
                                      .convertedSearchCardPricePerKg,
                                  convertedCurrency:
                                      announcement.convertedCurrency,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Version compacte : offre envoyée, complet, distance, GP Pro, Pro,
                  // Urgent et catégorie dans UN Wrap. Tout reste visible : ce qui ne
                  // tient pas passe à la ligne, jamais coupé ni débordant.
                  if (compact &&
                      (hasExistingBid ||
                          isFull ||
                          distanceBadge != null ||
                          isGpPro ||
                          isProAccount ||
                          announcement.isUrgent ||
                          categories.isNotEmpty)) ...[
                    const SizedBox(height: DonySpacing.sm),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: DonySpacing.xs,
                      runSpacing: DonySpacing.xs,
                      children: [
                        if (hasExistingBid)
                          _ExistingBidChip(
                            label: bidStyle.label,
                            bg: bidStyle.chipBg,
                            fg: bidStyle.chipFg,
                          )
                        else if (isFull)
                          _FullTripChip(label: l.listingStatusFull),
                        if (distanceBadge != null)
                          _DistanceBadge(label: distanceBadge!),
                        if (isGpPro)
                          const GpProBadge(
                            surface: 'trip_card',
                            interactive: false,
                          ),
                        if (isProAccount) const _ProBadge(),
                        if (announcement.isUrgent) const DonyUrgentBadge(),
                        if (categories.isNotEmpty)
                          _CategoryChips(
                            categories: categories,
                            maxVisible: _maxVisibleChips,
                          ),
                      ],
                    ),
                  ],
                  if (!compact) ...[
                    // Badges pleine largeur, hors de la colonne du voyageur : sinon ils
                    // partageaient l'espace avec le prix et débordaient différemment
                    // selon la largeur (liste vs carousel), donnant deux hauteurs. Ici
                    // ils disposent de toute la largeur de la carte et s'alignent de
                    // façon identique dans les deux vues.
                    if (isGpPro || isProAccount || announcement.isUrgent) ...[
                      const SizedBox(height: DonySpacing.sm),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: DonySpacing.xxs,
                        runSpacing: DonySpacing.xxs,
                        children: [
                          if (isGpPro)
                            const GpProBadge(
                              surface: 'trip_card',
                              interactive: false,
                            ),
                          if (isProAccount) const _ProBadge(),
                          if (announcement.isUrgent) const DonyUrgentBadge(),
                        ],
                      ),
                    ],
                    const SizedBox(height: DonySpacing.sm),
                    Row(
                      children: [
                        if (capacity != null)
                          Icon(DonyIcons.suitcase, size: 15, color: cs.primary)
                        else
                          const DonyEmoji.parcel(size: 13),
                        const SizedBox(width: DonySpacing.xxs),
                        Flexible(
                          child: Text(
                            capacityLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (isOwnAnnouncement) ...[
                          const Spacer(),
                          const _OwnTripPill(),
                        ],
                      ],
                    ),
                    if (categories.isNotEmpty) ...[
                      const SizedBox(height: DonySpacing.sm),
                      _CategoryChips(
                        categories: categories,
                        maxVisible: _maxVisibleChips,
                      ),
                    ],
                  ],
                  if (unmetReasons.isNotEmpty) ...[
                    const SizedBox(height: DonySpacing.md),
                    for (var i = 0; i < unmetReasons.length; i++) ...[
                      if (i > 0) const SizedBox(height: DonySpacing.xxs),
                      _UnmetReasonLine(
                        key: ValueKey('traveler-card-unmet-$i'),
                        reason: unmetReasons[i],
                      ),
                    ],
                  ],
                ],
              ),
              if (showActions)
                TripCardActions(
                  announcement: announcement,
                  isOwn: isOwnAnnouncement,
                  gap: compact ? DonySpacing.sm : DonySpacing.md,
                  cardPadding: compact ? DonySpacing.md : DonySpacing.base,
                ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 60 * index)).slideY(begin: 0.04, curve: Curves.easeOutCubic);
  }
}

/// Un élément de la ligne de méta de la carte compacte : icône et texte, le
/// texte s'abrège avec des points de suspension plutôt que de déborder.
class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final Widget icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: DonySpacing.xs),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Une raison pour laquelle un trajet proche ne correspond pas à la recherche.
/// Le texte passe à la ligne plutôt que d'être coupé : la phrase porte une
/// information (date, kilos, note) qui ne doit jamais perdre son sens.
class _UnmetReasonLine extends StatelessWidget {
  const _UnmetReasonLine({super.key, required this.reason});

  final String reason;

  /// Hauteur de ligne du texte (bodySmall) moins la taille de l'icône, divisée
  /// par deux : l'icône reste centrée sur la première ligne, même quand la
  /// phrase passe sur deux lignes.
  static const double _iconTopInset = 2;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      label: reason,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _iconTopInset),
            child: DonyIcon('triangle-alert', size: 13, color: cs.warning),
          ),
          const SizedBox(width: DonySpacing.xs),
          Expanded(
            child: Text(
              reason,
              style: tt.bodySmall?.copyWith(
                color: cs.warning,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte tactile : applique un léger scale 0.97 pendant l'appui (feedback
/// premium). N'active le retour visuel que si [onTap] est fourni — les cartes
/// non cliquables (« Votre trajet ») restent statiques.
class _PressableCard extends StatefulWidget {
  const _PressableCard({required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (widget.onTap == null) {
      return;
    }
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// En-tête trajet : `drapeau · ville  ──✈──  ville · drapeau`.
/// Les villes sont non-flexibles (toujours affichées en entier) et le
/// connecteur occupe l'espace restant — la ligne s'étire entre les deux villes.
class _RouteHeader extends StatelessWidget {
  const _RouteHeader({
    required this.departureCity,
    required this.arrivalCity,
    required this.depFlag,
    required this.arrFlag,
    this.showChevron = false,
    this.stops,
  });

  final String departureCity;
  final String arrivalCity;
  final String? depFlag;
  final String? arrFlag;

  /// Affiche un chevron `>` après le drapeau d'arrivée pour signaler que la
  /// carte est cliquable (cas « Votre trajet »).
  final bool showChevron;

  /// Escales du vol (FLUTTER-GE) : portées par la ligne elle-même, un cercle
  /// par escale et le libellé dessous. `null` = non renseigné, la ligne reste
  /// celle d'avant.
  final TripStops? stops;

  /// Largeur que la ligne garde au minimum entre les deux villes.
  static const double _minConnectorWidth = 48;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cityStyle = tt.headlineMedium?.copyWith(color: cs.onSurface);

    // Les villes gardent leur largeur naturelle et la ligne prend tout le reste.
    // Avec des `Flexible`, l'espace libre était partagé en parts égales et ce
    // que les villes n'utilisaient pas restait vide à droite. Quand les deux
    // noms ne tiennent pas, ils se partagent la place au prorata de leur
    // longueur (points de suspension), en laissant [_minConnectorWidth] à la
    // ligne.
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        double measure(String text, TextStyle? style) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width.ceilToDouble() + 1;
        }

        const flagStyle = TextStyle(fontSize: 18);
        final fixed =
            (depFlag != null ? measure(depFlag!, flagStyle) : 8) +
            (arrFlag != null ? measure(arrFlag!, flagStyle) : 8) +
            DonySpacing.xs * 2 +
            DonySpacing.sm * 2 +
            (showChevron ? DonySpacing.xs + 18 : 0) +
            _minConnectorWidth;
        final depNatural = measure(departureCity, cityStyle);
        final arrNatural = measure(arrivalCity, cityStyle);
        final available = (constraints.maxWidth - fixed).clamp(0.0, 1e6);
        final total = depNatural + arrNatural;
        final fits = total <= available;
        final maxDep = fits ? depNatural : available * depNatural / total;
        final maxArr = fits ? arrNatural : available * arrNatural / total;
        return Row(
          key: const Key('route-header'),
          children: [
            _FlagEndpoint(flag: depFlag),
            const SizedBox(width: DonySpacing.xs),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxDep),
              child: Text(
                departureCity,
                style: cityStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              key: const Key('route-connector'),
              child: stops == null
                  ? const _RouteConnector()
                  : _RouteConnectorWithStops(stops: stops!),
            ),
            const SizedBox(width: DonySpacing.sm),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxArr),
              child: Text(
                arrivalCity,
                style: cityStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(width: DonySpacing.xs),
            _FlagEndpoint(flag: arrFlag),
            if (showChevron) ...[
              const SizedBox(width: DonySpacing.xs),
              DonyIcon('chevron-right', size: 18, color: cs.primary),
            ],
          ],
        );
      },
    );
  }
}

/// Connecteur avec escales : l'avion au milieu d'un vol direct, un cercle par
/// escale sinon, et le libellé sous la ligne. Un espace de même hauteur au-dessus
/// garde la ligne centrée sur les villes.
class _RouteConnectorWithStops extends StatelessWidget {
  const _RouteConnectorWithStops({required this.stops});

  final TripStops stops;

  static const double _labelHeight = 16;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fractions = switch (stops) {
      TripStops.direct => const <double>[],
      TripStops.one => const [0.5],
      TripStops.twoOrMore => const [1 / 3, 2 / 3],
    };

    // `stretch` : sans lui, la colonne donne à la ligne une largeur libre et elle
    // se réduit à la taille de l'avion (ou des cercles).
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: _labelHeight),
        if (fractions.isEmpty)
          const _RouteConnector()
        else
          SizedBox(
            key: const Key('route-stop-markers'),
            height: 18,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 1.5,
                    decoration: BoxDecoration(
                      color: DonyColors.blue200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  for (final f in fractions)
                    Positioned(
                      left: constraints.maxWidth * f - 6,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: cs.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.primary, width: 2.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        SizedBox(
          height: _labelHeight,
          child: Text(
            tripStopsBadgeLabel(context.l10n, stops),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: tt.labelSmall?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ligne pleine fine surmontée d'une icône avion (le fond surface « coupe » la
/// ligne autour de l'avion pour un rendu net).
class _RouteConnector extends StatelessWidget {
  const _RouteConnector();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SizedBox(
      height: 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Center(
              child: Container(
                height: 1.5,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: DonyColors.blue200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          // Lucide 'plane' pointe en haut-à-gauche par défaut → quart de tour
          // pour le faire pointer vers la droite (sens du trajet).
          Container(
            color: cs.surface,
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
            child: RotatedBox(
              quarterTurns: 1,
              child: DonyIcon('plane', size: 16, color: cs.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Drapeau emoji du trajet, ou point bleu de repli si la ville est inconnue.
class _FlagEndpoint extends StatelessWidget {
  const _FlagEndpoint({required this.flag});

  final String? flag;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (flag != null) {
      return Text(flag!, style: const TextStyle(fontSize: 18));
    }
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
    );
  }
}

class _ExistingBidChip extends StatelessWidget {
  const _ExistingBidChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      key: const Key('traveler-card-existing-bid-chip'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon('circle-check', size: 13, color: fg),
          const SizedBox(width: DonySpacing.xs),
          Flexible(
            child: Text(
              label,
              style: tt.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille « Complet » d'un trajet qui n'accepte plus de demande.
class _FullTripChip extends StatelessWidget {
  const _FullTripChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: const Key('traveler-card-full-chip'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: cs.warningLight,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.brightness == Brightness.light
              ? DonyColors.amberDark
              : cs.warning,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Pill « Votre trajet » : badge primaire plein affiché à droite de la ligne
/// capacité (kg) sur les annonces dont l'expéditeur courant est le voyageur.
class _OwnTripPill extends StatelessWidget {
  const _OwnTripPill();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: const Key('own-trip-pill'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: cs.onPrimary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: DonySpacing.xxs),
          Text(
            context.l10n.listingYourTripPill,
            style: tt.labelSmall?.copyWith(
              color: cs.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DistanceBadge extends StatelessWidget {
  const _DistanceBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: cs.onSurface,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon('map-pin', size: 11, color: cs.surface),
          const SizedBox(width: DonySpacing.xxs),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: cs.surface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: cs.warningLight,
        borderRadius: BorderRadius.circular(DonyRadius.full),
        border: Border.all(color: cs.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon('star-fill', size: 10, color: cs.warning),
          const SizedBox(width: DonySpacing.xxs),
          Text(
            context.l10n.listingProBadge,
            style: tt.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.warning,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.categories, required this.maxVisible});
  final List<String> categories;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final visible = categories.take(maxVisible).toList();
    final overflow = categories.length - maxVisible;
    return Wrap(
      spacing: DonySpacing.xs,
      runSpacing: DonySpacing.xs,
      children: [
        for (final label in visible)
          _CategoryChip(label: contentCategoryDisplayName(l, label)),
        if (overflow > 0) _CategoryChip(label: '+$overflow'),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
        border: Border.all(color: cs.outline),
      ),
      child: Text(
        label,
        style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
      ),
    );
  }
}
