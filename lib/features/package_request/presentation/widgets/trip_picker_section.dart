import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:dony/features/package_request/presentation/_theme.dart';
import 'package:dony/features/package_request/presentation/widgets/traveler/trip_tile.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Reusable trip-picking section: loads the traveler's trips, filters them
/// by corridor + date window + capacity, and lets the caller decide what
/// happens on selection or on "create a new trip" — it never navigates
/// itself. Used by `LinkTripScreen` and (task 12) `MakeOfferBottomSheet`.
class TripPickerSection extends StatefulWidget {
  const TripPickerSection({
    required this.departureCity,
    required this.arrivalCity,
    this.departureCountryCode,
    this.arrivalCountryCode,
    required this.desiredDate,
    required this.dateToleranceDays,
    required this.weightKg,
    this.currency,
    required this.onSelected,
    required this.onCreateDedicated,
    this.selected,
    this.onModify,
    this.canModify,
    this.inset = false,
    super.key,
  });

  final String departureCity;
  final String arrivalCity;

  /// Pays des deux villes de la demande : avec eux, un trajet qui n'a qu'une
  /// ville en commun est aussi proposé si l'autre est dans le même pays. Null
  /// (ancien serveur) : seulement les trajets aux deux villes identiques.
  final String? departureCountryCode;
  final String? arrivalCountryCode;

  /// Null : demande « Date flexible », aucun filtre de dates.
  final DateTime? desiredDate;
  final int dateToleranceDays;
  final double weightKg;

  /// Devise de la demande. Le prix proposé est accepté dans cette devise et
  /// copié tel quel sur le fil : un trajet d'une autre devise (refusé par le
  /// serveur, `announcement/currency-mismatch`) n'est jamais proposé. Absente,
  /// aucun filtre : l'écran garde l'ancien comportement.
  final String? currency;
  final void Function(AnnouncementModel) onSelected;
  final VoidCallback onCreateDedicated;
  final AnnouncementModel? selected;

  /// Optional per-trip "Modifier" action. `null` hides the button entirely
  /// (used by callers, e.g. the offer sheet, that don't offer inline trip
  /// editing).
  final void Function(AnnouncementModel)? onModify;

  /// Optional gate deciding whether a given trip can be modified (e.g. it
  /// needs complete pickup/delivery addresses). Ignored when [onModify] is
  /// `null`. When [onModify] is set and this is omitted, every trip is
  /// considered modifiable.
  final bool Function(AnnouncementModel)? canModify;

  /// Section posée sur du blanc (feuille « Faire une offre ») : ses encarts
  /// (erreur, aucun trajet) prennent le fond gris clair, sans ombre. Sinon,
  /// sur la page : surface et ombre légère.
  final bool inset;

  @override
  State<TripPickerSection> createState() => TripPickerSectionState();
}

class TripPickerSectionState extends State<TripPickerSection> {
  final _loadingNotifier = ValueNotifier<bool>(true);
  final _errorNotifier = ValueNotifier<Object?>(null);
  final _matchingTripsNotifier = ValueNotifier<List<AnnouncementModel>>(
    const [],
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TripPickerSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Le voyageur peut choisir sa date de voyage APRÈS l'ouverture de ce
    // sélecteur (ex. dans la feuille d'offre) : sans rechargement, la liste
    // resterait calculée sur la fenêtre du premier build et masquerait ou
    // proposerait à tort des trajets.
    if (oldWidget.desiredDate != widget.desiredDate ||
        oldWidget.dateToleranceDays != widget.dateToleranceDays ||
        oldWidget.departureCity != widget.departureCity ||
        oldWidget.arrivalCity != widget.arrivalCity ||
        oldWidget.departureCountryCode != widget.departureCountryCode ||
        oldWidget.arrivalCountryCode != widget.arrivalCountryCode ||
        oldWidget.weightKg != widget.weightKg) {
      _load();
    }
  }

  @override
  void dispose() {
    _loadingNotifier.dispose();
    _errorNotifier.dispose();
    _matchingTripsNotifier.dispose();
    super.dispose();
  }

  /// Public: called by parents (e.g. `LinkTripScreen`) after a trip was
  /// created/modified elsewhere, to refresh the matching list.
  Future<void> reload() => _load();

  bool _sameCities(AnnouncementModel trip) =>
      cityKey(trip.departureCity) == cityKey(widget.departureCity) &&
      cityKey(trip.arrivalCity) == cityKey(widget.arrivalCity);

  Future<void> _load() async {
    _loadingNotifier.value = true;
    _errorNotifier.value = null;
    try {
      final myTrips = await getIt<AnnouncementRepository>()
          .getMyAnnouncements();
      final desired = widget.desiredDate;
      final tolerance = Duration(days: widget.dateToleranceDays);
      final dateFrom = desired?.subtract(tolerance);
      final dateTo = desired?.add(tolerance);
      final matching = myTrips.announcements.where((ann) {
        // Seuls les trajets encore ACTIFS avec assez de capacité disponible
        // peuvent porter ce colis. Un trajet COMPLETED / IN_PROGRESS / CANCELLED
        // ou sans place ne doit jamais être proposé.
        // « Kg libre » : `availableKg` est une valeur technique (environ 1), la
        // capacité n'est pas bornée. Même exemption que le serveur.
        final linkable =
            ann.status == 'ACTIVE' &&
            (ann.isKgFree || ann.availableKg >= widget.weightKg);
        final currencyMatch =
            widget.currency == null ||
            ann.currency.toUpperCase() == widget.currency!.toUpperCase();
        final corridorMatch =
            _sameCities(ann) ||
            isNearbyTrip(
              ann,
              departureCity: widget.departureCity,
              arrivalCity: widget.arrivalCity,
              departureCountryCode: widget.departureCountryCode,
              arrivalCountryCode: widget.arrivalCountryCode,
            );
        final d = ann.departureDate;
        // Demande sans date : tout trajet actif du corridor convient.
        final dateMatch =
            dateFrom == null ||
            dateTo == null ||
            !DateTime(d.year, d.month, d.day).isBefore(
                  DateTime(dateFrom.year, dateFrom.month, dateFrom.day),
                ) &&
                !DateTime(
                  d.year,
                  d.month,
                  d.day,
                ).isAfter(DateTime(dateTo.year, dateTo.month, dateTo.day));
        return linkable && currencyMatch && corridorMatch && dateMatch;
      }).toList();
      if (mounted) {
        // Les trajets aux deux villes identiques d'abord, l'ordre du serveur
        // gardé dans chaque groupe.
        _matchingTripsNotifier.value = [
          ...matching.where(_sameCities),
          ...matching.where((a) => !_sameCities(a)),
        ];
        _loadingNotifier.value = false;
      }
    } catch (e) {
      if (mounted) {
        _errorNotifier.value = unwrapDioError(e);
        _loadingNotifier.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<bool>(
      valueListenable: _loadingNotifier,
      builder: (context, loading, _) {
        if (loading) {
          return Center(child: CircularProgressIndicator(color: cs.primary));
        }
        return ValueListenableBuilder<Object?>(
          valueListenable: _errorNotifier,
          builder: (context, error, _) {
            if (error != null) {
              return Container(
                padding: const EdgeInsets.all(DonySpacing.lg),
                decoration: BoxDecoration(
                  color: widget.inset
                      ? donyInsetCardColor(context)
                      : cs.surface,
                  borderRadius: BorderRadius.circular(DonyRadius.md),
                  border: donyCardBorder(context),
                  boxShadow: widget.inset ? null : DonyShadow.sm,
                ),
                child: Column(
                  children: [
                    DonyIcon('circle-alert', size: 36, color: cs.error),
                    const SizedBox(height: DonySpacing.sm),
                    Text(
                      context.l10n.requestPickerLoadErrorMessage,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        fontSize: 14,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.sm),
                    OutlinedButton(
                      onPressed: _load,
                      child: Text(context.l10n.commonRetry),
                    ),
                  ],
                ),
              );
            }
            return _matchingTripsList(context, cs);
          },
        );
      },
    );
  }

  Widget _matchingTripsList(BuildContext context, ColorScheme cs) {
    return ValueListenableBuilder<List<AnnouncementModel>>(
      valueListenable: _matchingTripsNotifier,
      builder: (context, matchingTrips, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            matchingTrips.isEmpty
                ? context.l10n.requestPickerNoMatchTitle
                : context.l10n.requestPickerMatchingTitle,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: cs.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: DonySpacing.md),
          if (matchingTrips.isEmpty)
            Container(
              padding: const EdgeInsets.all(DonySpacing.lg),
              decoration: BoxDecoration(
                color: widget.inset ? donyInsetCardColor(context) : cs.surface,
                borderRadius: BorderRadius.circular(DonyRadius.md),
                border: donyCardBorder(context),
                boxShadow: widget.inset ? null : DonyShadow.sm,
              ),
              child: Column(
                children: [
                  const DonyIcon('plane', size: 36, color: kTextHint),
                  const SizedBox(height: DonySpacing.sm),
                  Text(
                    context.l10n.requestPickerEmptyCreateHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      fontSize: 14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ...matchingTrips.asMap().entries.map(
              (e) => TripTile(
                key: Key('trip-tile-${e.key}'),
                announcement: e.value,
                index: e.key,
                isSelected: widget.selected?.id == e.value.id,
                gap: TripCityGap.between(
                  tripDeparture: e.value.departureCity,
                  tripArrival: e.value.arrivalCity,
                  requestDeparture: widget.departureCity,
                  requestArrival: widget.arrivalCity,
                ),
                onTap: () => widget.onSelected(e.value),
                onModify:
                    widget.onModify != null &&
                        (widget.canModify?.call(e.value) ?? true)
                    ? () => widget.onModify!(e.value)
                    : null,
              ),
            ),
          const SizedBox(height: DonySpacing.base),
          OutlinedButton.icon(
            onPressed: widget.onCreateDedicated,
            icon: const DonyIcon('plus'),
            label: Text(context.l10n.requestPickerCreateTripCta),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ],
      ),
    );
  }
}
