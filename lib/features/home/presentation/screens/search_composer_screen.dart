// Écran plein de composition de recherche — point d'entrée « Filtrer » de
// l'écran Rechercher (il a remplacé l'ancienne `SearchFilterSheet`).
//
// Ordre d'après l'usage mesuré pendant le test du 27/09 au 12/10 : OÙ, QUAND,
// POIDS ET PRIX, FILTRES RAPIDES (urgent, valise 23 kg, GP Pro, identité
// vérifiée), puis « Plus de filtres », replié, pour les filtres rares (type de
// contenu, mode de transport, note, week-end, escales, moyens de paiement,
// urgence du départ), et AUTOUR DE MOI. Un filtre rare déjà actif ouvre
// « Plus de filtres » d'office : un filtre posé n'est jamais caché.
//
// La saisie « en une phrase » et son parseur serveur ont été retirés (2 % des
// recherches validées en venaient) ; les filtres au doigt sont l'unique
// parcours.
//
// La route (Task 5) fournira le `BlocProvider<SearchComposerBloc>` ancêtre :
// cet écran ne le crée pas lui-même, il le consomme via `context.read`.

import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/presentation/widgets/city_corridor_fields.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/content_categories/presentation/content_category_selector.dart';
import 'package:dony/features/home/bloc/composer_quick_search_cubit.dart';
import 'package:dony/features/home/bloc/search_composer_bloc.dart';
import 'package:dony/features/home/bloc/search_composer_event.dart';
import 'package:dony/features/home/bloc/search_composer_state.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/composer_quick_search.dart';
import 'package:dony/features/home/presentation/widgets/no_active_trip_sheet.dart';
import 'package:dony/features/home/presentation/widgets/search_filter_fields.dart';
import 'package:dony/features/home/presentation/widgets/search_section_label.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/matching/presentation/widgets/location_permission.dart';
import 'package:dony/features/matching/presentation/widgets/near_me_radius_sheet.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

class SearchComposerScreen extends StatefulWidget {
  const SearchComposerScreen({
    super.key,
    required this.mode,
    required this.initialFilters,
    this.activeTrips,
    this.onPublishTrip,
    this.hubStyle = false,
  });

  final SearchMode mode;
  final HomeSearchFilters initialFilters;

  /// Nombre de trajets actifs de l'utilisateur, transmis par la route
  /// `/recherche/composer` (`lib/app/router.dart`). `null` : nombre inconnu,
  /// la pastille « Pour mes trajets » reste utilisable, le serveur tranchera.
  final int? activeTrips;

  /// Publication d'un trajet demandée depuis le garde-fou « Pour mes trajets ».
  final VoidCallback? onPublishTrip;

  /// Écran ouvert depuis le nouvel accueil (groupe `test` du test A/B) :
  /// champ unique « Ville, voyageur ou n° de colis » en tête (et
  /// `ComposerQuickSearchCubit` fourni par la route), « Récemment »,
  /// destinations du moment sous les villes, et « Ce que j'envoie » sorti de
  /// « Plus de filtres ». Le groupe `control` garde l'écran d'avant.
  final bool hubStyle;

  @override
  State<SearchComposerScreen> createState() => _SearchComposerScreenState();
}

class _SearchComposerScreenState extends State<SearchComposerScreen> {
  static const _maxWeightPresets = <double>[5, 10, 20];

  @override
  void initState() {
    super.initState();
    // Événement de vue/intention à l'ouverture — pattern accepté par le
    // projet (voir CLAUDE.md) : mesure l'ouverture et déclenche le premier
    // comptage sur les filtres hérités de l'onglet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SearchComposerBloc>().add(const SearchComposerStarted());
      }
    });
  }

  void _update(HomeSearchFilters filters) {
    context.read<SearchComposerBloc>().add(
      SearchComposerFiltersChanged(filters),
    );
  }

  // Vider un champ de ville DOIT vider le filtre correspondant : sans ça le
  // champ paraît vide alors que la recherche applique toujours l'ancienne
  // ville. `copyWith` n'expose qu'un seul drapeau d'effacement pour le
  // corridor (`clearCorridor`), qui efface les deux villes d'un coup : on
  // l'applique puis on réinjecte celle qu'on garde.
  void _clearDeparture(HomeSearchFilters f) => _update(
    f.copyWith(clearCorridor: true).copyWith(arrivalCity: f.arrivalCity),
  );

  void _clearArrival(HomeSearchFilters f) => _update(
    f.copyWith(clearCorridor: true).copyWith(departureCity: f.departureCity),
  );

  bool get _canFilterOnMyTrips {
    final trips = widget.activeTrips;
    return trips == null || trips > 0;
  }

  /// Toute recherche validée est mémorisée : l'accueil en tire la route
  /// habituelle. Seul le nouvel accueil les réaffiche (« Récemment »).
  void _rememberSearch(BuildContext context, HomeSearchFilters filters) {
    final departure = filters.departureCity;
    final arrival = filters.arrivalCity;
    if (widget.hubStyle) {
      // Le cubit du champ unique écrit et rafraîchit sa liste.
      unawaited(
        context.read<ComposerQuickSearchCubit>().rememberCorridor(
          departure: departure,
          arrival: arrival,
        ),
      );
      return;
    }
    if (departure == null && arrival == null) return;
    if (!getIt.isRegistered<HiveService>()) return;
    unawaited(
      SearchRecentsStore(getIt<HiveService>().userPrefs).add(
        SearchRecent.corridor(
          mode: widget.mode,
          departureCity: departure,
          arrivalCity: arrival,
        ),
      ),
    );
  }

  Future<void> _showNoActiveTripSheet(BuildContext context) =>
      showNoActiveTripSheet(
        context,
        sheetsToPop: 1,
        onPublishTrip: widget.onPublishTrip,
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const DonyAppBarBackButton(),
        title: Text(
          widget.mode.isTrips
              ? l.homeComposerTitleTrips
              : l.homeComposerTitleParcels,
        ),
        actions: const [DonyFeedbackButton()],
      ),
      body: BlocConsumer<SearchComposerBloc, SearchComposerState>(
        // `error` persiste dans l'état tant qu'aucune nouvelle valeur ne le
        // remplace : sans ce garde, chaque changement de filtre (isCounting,
        // resultCount…) redéclencherait la même snackbar.
        listenWhen: (previous, current) => current.error != previous.error,
        listener: (context, state) {
          if (state.error != null) {
            unawaited(ErrorPresenter.show(context, state.error));
          }
        },
        builder: (context, state) {
          final f = state.filters;
          final quickActive =
              widget.hubStyle &&
              context.select((ComposerQuickSearchCubit c) => c.state.active);
          return ListView(
            // Pas de titre au-dessus des villes : la carte départ/arrivée ouvre
            // l'écran, ses deux champs portent déjà leur libellé.
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              if (widget.hubStyle) ...[
                const SizedBox(height: DonySpacing.sm),
                const ComposerQuickSearchField(),
                ComposerRecents(
                  onCorridor: (r) => _update(
                    f
                        .copyWith(clearCorridor: true)
                        .copyWith(
                          departureCity: r.departureCity,
                          arrivalCity: r.arrivalCity,
                        ),
                  ),
                ),
              ],
              if (quickActive)
                ComposerQuickResults(onCity: (c) => _onQuickCity(f, c))
              else ...[
                // « Tout effacer » vit dans le corps et non dans la barre : à
                // 360 dp il ne laissait pas la place au titre, qui se coupait
                // alors que c'est lui qui distingue Trajets de Colis.
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    onPressed: () => context.read<SearchComposerBloc>().add(
                      const SearchComposerCleared(),
                    ),
                    child: Text(l.homeComposerClearAll),
                  ),
                ),
                CityCorridorFields(
                  departureValue: f.departureCity,
                  arrivalValue: f.arrivalCity,
                  departureFieldKey: const Key('composer-departure-city'),
                  arrivalFieldKey: const Key('composer-arrival-city'),
                  onDepartureSelected: (CityModel city) =>
                      _update(f.copyWith(departureCity: city.name)),
                  onArrivalSelected: (CityModel city) =>
                      _update(f.copyWith(arrivalCity: city.name)),
                  onDepartureCleared: () => _clearDeparture(f),
                  onArrivalCleared: () => _clearArrival(f),
                  onSwap: () => _update(f.swapCorridor()),
                  allowFreeText: true,
                ).animate().fadeIn(duration: 250.ms),
                if (widget.hubStyle)
                  ComposerDestinations(
                    selected: f.arrivalCity,
                    onSelected: (city) =>
                        _update(f.copyWith(arrivalCity: city)),
                  ),

                SearchSectionLabel(l.homeComposerSectionWhen),
                DatePresetsField(
                  value: f,
                  onChanged: _update,
                ).animate().fadeIn(delay: 20.ms),

                if (widget.hubStyle && widget.mode.isTrips) ...[
                  SearchSectionLabel(l.composerSectionWhatISend),
                  _contentSelector(f),
                ],

                if (widget.mode.isTrips)
                  ..._tripsBlocks(context, f)
                else
                  ..._parcelsBlocks(context, f),

                SearchSectionLabel(l.homeComposerSectionAroundMe),
                _AroundMeBlock(filters: f).animate().fadeIn(delay: 120.ms),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: DonyActionBar(
        child: BlocBuilder<SearchComposerBloc, SearchComposerState>(
          buildWhen: (previous, current) =>
              current.resultCount != previous.resultCount,
          builder: (context, state) {
            // Le compteur remplace la liste absente de cet écran. Il ne
            // conditionne jamais l'activation du bouton : chercher sans
            // compteur (comptage en échec) reste possible.
            final label = state.resultCount == null
                ? l.homeComposerSearch
                : l.homeComposerSearchWithCount(state.resultCount!);
            return DonyButton(
              label: label,
              // `context.read` et non le `state` capturé par ce
              // `BlocBuilder` : son `buildWhen` ne rebuild que sur
              // `resultCount`, qui peut ne jamais changer (comptage en
              // échec, resté `null` du début à la fin) alors que les
              // filtres, eux, ont bougé. Lire l'état au tap plutôt que celui
              // du dernier rebuild garantit que ce sont les VRAIS derniers
              // filtres qui reviennent, pas une capture périmée.
              onPressed: () {
                final latest = context.read<SearchComposerBloc>().state;
                _rememberSearch(context, latest.filters);
                context.pop(latest.filters);
              },
            );
          },
        ),
      ),
    );
  }

  // ── Trajets ──────────────────────────────────────────────────────────────

  List<Widget> _tripsBlocks(BuildContext context, HomeSearchFilters f) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return [
      SearchSectionLabel(l.homeComposerSectionWeightPrice),
      Row(
        children: [
          Expanded(
            child: WeightField(
              weightKg: f.weightMin,
              // `null` = curseur au minimum : on retire le seul minimum, un
              // maximum posé par la feuille Capacité de l'accueil reste.
              onChanged: (v) => _update(
                v == null
                    ? f
                          .copyWith(clearWeight: true)
                          .copyWith(weightMax: f.weightMax)
                    : f.copyWith(weightMin: v),
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: PriceField(
              maxPrice: f.maxPricePerKg,
              onTap: () => unawaited(
                showPricePicker(
                  context,
                  maxPrice: f.maxPricePerKg,
                  onApply: (v) => _update(
                    v == null
                        ? f.copyWith(clearMaxPricePerKg: true)
                        : f.copyWith(maxPricePerKg: v),
                  ),
                ),
              ),
            ),
          ),
        ],
      ).animate().fadeIn(delay: 40.ms),

      // Les filtres les plus posés pendant le test, en un toucher.
      SearchSectionLabel(l.homeComposerSectionQuickFilters),
      Wrap(
        spacing: DonySpacing.sm,
        runSpacing: DonySpacing.sm,
        children: [
          QuickChip(
            key: const Key('composer-urgent'),
            label: l.homeFilterChipsUrgent,
            active: f.urgentOnly,
            onChanged: (v) => _update(f.copyWith(urgentOnly: v)),
          ),
          QuickChip(
            key: const Key('composer-suitcase-23'),
            label: l.homeFilterChipsSuitcase23,
            active: f.suitcase23Only,
            onChanged: (v) => _update(f.copyWith(suitcase23Only: v)),
          ),
          QuickChip(
            label: l.gpProBadgeLabel,
            iconAsset: 'award',
            active: f.gpProOnly,
            onChanged: (v) => _update(f.copyWith(gpProOnly: v)),
          ),
          QuickChip(
            label: l.homeComposerVerifiedIdentity,
            iconAsset: 'shield-check',
            active: f.kycVerifiedOnly,
            onChanged: (v) => _update(f.copyWith(kycVerifiedOnly: v)),
          ),
        ],
      ).animate().fadeIn(delay: 60.ms),

      const SizedBox(height: DonySpacing.base),
      // Les filtres rares, repliés. Un filtre de ce bloc déjà actif l'ouvre
      // d'office (voir `_MoreFiltersSection`).
      _MoreFiltersSection(
        activeCount: _moreFiltersActiveCount(f, hubStyle: widget.hubStyle),
        children: [
          Row(
            children: [
              Expanded(
                child: TransportModeField(
                  mode: f.transportMode,
                  onTap: () => unawaited(
                    showTransportPicker(
                      context,
                      mode: f.transportMode,
                      onApply: (v) => _update(
                        v == null
                            ? f.copyWith(clearTransportMode: true)
                            : f.copyWith(transportMode: v),
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),

          if (!widget.hubStyle) ...[
            SearchSectionLabel(l.homeComposerSectionContents),
            _contentSelector(f),
          ],

          const SizedBox(height: DonySpacing.base),
          Wrap(
            spacing: DonySpacing.sm,
            runSpacing: DonySpacing.sm,
            children: [
              QuickChip(
                label: l.homeComposerMinRating,
                iconAsset: 'star',
                active: f.minRating != null,
                onChanged: (v) => _update(
                  v
                      ? f.copyWith(minRating: 4.5)
                      : f.copyWith(clearMinRating: true),
                ),
              ),
              QuickChip(
                label: l.homeComposerWeekend,
                iconAsset: 'sofa',
                active: f.weekendOnly,
                onChanged: (v) => _update(f.copyWith(weekendOnly: v)),
              ),
            ],
          ),

          // ── Escales (FLUTTER-GD) ── choix unique, « Peu importe » = aucun
          // filtre.
          SearchSectionLabel(l.homeComposerSectionStops),
          Wrap(
            spacing: DonySpacing.sm,
            runSpacing: DonySpacing.sm,
            children: [
              for (final (filter, label) in <(StopsFilter?, String)>[
                (StopsFilter.directOnly, l.homeComposerStopsDirectOnly),
                (StopsFilter.maxOne, l.homeComposerStopsMaxOne),
                (null, l.homeComposerStopsAny),
              ])
                QuickChip(
                  key: Key('chip-stops-${filter?.name ?? 'any'}'),
                  label: label,
                  iconAsset: 'plane',
                  active: f.stopsFilter == filter,
                  onChanged: (_) => _update(
                    filter == null
                        ? f.copyWith(clearStopsFilter: true)
                        : f.copyWith(stopsFilter: filter),
                  ),
                ),
            ],
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.homeComposerStopsHint,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),

          // ── Moyens de paiement (FLUTTER-G0) ── choix multiple, filtré
          // serveur.
          SearchSectionLabel(l.homeComposerSectionPaymentMethods),
          Wrap(
            spacing: DonySpacing.sm,
            runSpacing: DonySpacing.sm,
            children: [
              for (final (method, label, icon)
                  in <(BidPaymentMethod, String, String)>[
                    (
                      BidPaymentMethod.stripe,
                      l.homeComposerPaymentCard,
                      'credit-card',
                    ),
                    (
                      BidPaymentMethod.cash,
                      l.homeComposerPaymentCash,
                      'banknote',
                    ),
                    (
                      BidPaymentMethod.mobileMoney,
                      l.homeComposerPaymentMobileMoney,
                      'smartphone',
                    ),
                  ])
                QuickChip(
                  key: Key('chip-payment-${method.name}'),
                  label: label,
                  iconAsset: icon,
                  active: f.paymentMethods.contains(method),
                  onChanged: (v) => _update(
                    f.copyWith(
                      paymentMethods: v
                          ? {...f.paymentMethods, method}
                          : ({...f.paymentMethods}..remove(method)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.homeComposerPaymentMethodsHint,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),

          SearchSectionLabel(l.homeComposerSectionUrgency),
          Text(
            l.homeComposerUrgencyHint,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.md),
          UrgencyFilterChips(
            selected: f.urgencyFilter,
            onChanged: (v) => _update(
              v == null
                  ? f.copyWith(clearUrgencyFilter: true)
                  : f.copyWith(urgencyFilter: v),
            ),
          ),
        ],
      ),
    ];
  }

  /// Nombre de filtres actifs rangés sous « Plus de filtres ». Il s'affiche en
  /// pastille sur l'en-tête replié et ouvre le bloc d'office s'il n'est pas nul.
  // Autocomplétion plutôt que les onze types dépliés : la liste occuperait
  // l'écran entier. `singleSelection` conserve la sémantique du filtre.
  Widget _contentSelector(HomeSearchFilters f) => ContentCategorySelector(
    repository: getIt<IContentCategoryRepository>(),
    keyPrefix: 'filter-content',
    singleSelection: true,
    hint: context.l10n.homeComposerContentHint,
    selected: f.contentType == null ? const [] : [f.contentType!],
    onChanged: (sel) => _update(
      sel.isEmpty
          ? f.copyWith(clearContentType: true)
          : f.copyWith(contentType: sel.last),
    ),
  );

  /// Ville touchée parmi les suggestions : posée en arrivée, ou en départ
  /// quand seule l'arrivée est déjà choisie. Le champ se vide et l'écran
  /// revient à ses blocs.
  void _onQuickCity(HomeSearchFilters f, CityModel city) {
    final asDeparture = f.departureCity == null && f.arrivalCity != null;
    _update(
      asDeparture
          ? f.copyWith(departureCity: city.name)
          : f.copyWith(arrivalCity: city.name),
    );
    context.read<ComposerQuickSearchCubit>().queryChanged('');
  }

  /// « Contenus » compte dans « Plus de filtres » sauf pour le groupe test,
  /// où il est sorti du bloc (« Ce que j'envoie »).
  static int _moreFiltersActiveCount(
    HomeSearchFilters f, {
    required bool hubStyle,
  }) =>
      (f.transportMode != null ? 1 : 0) +
      (!hubStyle && f.contentType != null ? 1 : 0) +
      (f.minRating != null ? 1 : 0) +
      (f.weekendOnly ? 1 : 0) +
      (f.stopsFilter != null ? 1 : 0) +
      (f.paymentMethods.isNotEmpty ? 1 : 0) +
      (f.urgencyFilter != null ? 1 : 0);

  // ── Colis ────────────────────────────────────────────────────────────────

  List<Widget> _parcelsBlocks(BuildContext context, HomeSearchFilters f) {
    final l = context.l10n;
    return [
      SearchSectionLabel(l.homeComposerSectionMaxWeight),
      Wrap(
        spacing: DonySpacing.sm,
        runSpacing: DonySpacing.sm,
        children: [
          for (final kg in _maxWeightPresets)
            QuickChip(
              label: '≤ ${kg.toInt()} kg',
              iconAsset: 'scale',
              active: f.maxWeight == kg,
              onChanged: (v) => _update(
                v
                    ? f.copyWith(maxWeight: kg)
                    : f.copyWith(clearMaxWeight: true),
              ),
            ),
        ],
      ).animate().fadeIn(delay: 40.ms),

      SearchSectionLabel(l.homeComposerSectionParcelSize),
      Wrap(
        spacing: DonySpacing.sm,
        runSpacing: DonySpacing.sm,
        children: [
          for (final size in ParcelSize.values)
            ContentTypeChip(
              label: _parcelSizeLabel(l, size),
              emoji: _parcelSizeEmoji(size),
              selected: f.parcelSize == size,
              onTap: () => _update(
                f.parcelSize == size
                    ? f.copyWith(clearParcelSize: true)
                    : f.copyWith(parcelSize: size),
              ),
            ),
        ],
      ).animate().fadeIn(delay: 60.ms),

      SearchSectionLabel(l.homeComposerSectionQuickFilters),
      Wrap(
        spacing: DonySpacing.sm,
        runSpacing: DonySpacing.sm,
        children: [
          Opacity(
            opacity: _canFilterOnMyTrips ? 1 : 0.4,
            child: QuickChip(
              key: const Key('chip-matching-my-trips'),
              label: l.homeComposerForMyTrips,
              iconAsset: 'plane',
              active: f.matchingMyTrips,
              onChanged: _canFilterOnMyTrips
                  ? (v) => _update(f.copyWith(matchingMyTrips: v))
                  : (_) => unawaited(_showNoActiveTripSheet(context)),
            ),
          ),
        ],
      ).animate().fadeIn(delay: 80.ms),
      const SizedBox(height: DonySpacing.md),
      Text(
        l.homeComposerAlertTip,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ).animate().fadeIn(delay: 100.ms),
    ];
  }

  static String _parcelSizeLabel(AppLocalizations l, ParcelSize s) =>
      switch (s) {
        ParcelSize.small => l.parcelSizeSmall,
        ParcelSize.medium => l.parcelSizeMedium,
        ParcelSize.large => l.parcelSizeLarge,
      };

  static String _parcelSizeEmoji(ParcelSize s) => switch (s) {
    ParcelSize.small => '📦',
    ParcelSize.medium => '📫',
    ParcelSize.large => '🧳',
  };
}

// ── PLUS DE FILTRES ──────────────────────────────────────────────────────────

/// Bloc replié des filtres rares. L'en-tête dit ce qu'il contient et combien de
/// filtres y sont actifs ; il s'ouvre d'office quand l'un d'eux l'est déjà, pour
/// qu'un filtre posé ne soit jamais caché derrière un repli. Pas de `setState` :
/// l'état ouvert/fermé vit dans un `ValueNotifier`, comme les autres états
/// locaux de cet écran.
class _MoreFiltersSection extends StatefulWidget {
  const _MoreFiltersSection({
    required this.activeCount,
    required this.children,
  });

  final int activeCount;
  final List<Widget> children;

  @override
  State<_MoreFiltersSection> createState() => _MoreFiltersSectionState();
}

class _MoreFiltersSectionState extends State<_MoreFiltersSection> {
  late final ValueNotifier<bool> _expanded = ValueNotifier<bool>(
    widget.activeCount > 0,
  );

  @override
  void dispose() {
    _expanded.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _MoreFiltersSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Un filtre de ce bloc devient actif alors qu'il est replié (ex. posé par
    // une autre voie) : on l'ouvre pour qu'il se voie.
    if (widget.activeCount > oldWidget.activeCount) {
      _expanded.value = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return ValueListenableBuilder<bool>(
      valueListenable: _expanded,
      builder: (context, expanded, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: l.homeComposerMoreFilters,
            excludeSemantics: true,
            child: InkWell(
              key: const Key('composer-more-filters'),
              onTap: () => _expanded.value = !expanded,
              borderRadius: BorderRadius.circular(DonyRadius.field),
              child: Container(
                constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                  vertical: DonySpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(DonyRadius.field),
                  border: Border.all(color: cs.outline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.homeComposerMoreFilters,
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l.homeComposerMoreFiltersHint,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.activeCount > 0) ...[
                      Container(
                        key: const Key('composer-more-filters-count'),
                        constraints: const BoxConstraints(minWidth: 20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: DonySpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(DonyRadius.full),
                        ),
                        child: Text(
                          '${widget.activeCount}',
                          textAlign: TextAlign.center,
                          style: tt.labelSmall?.copyWith(
                            color: cs.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: DonySpacing.sm),
                    ],
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Column(
                    key: const Key('composer-more-filters-body'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: DonySpacing.base),
                      ...widget.children,
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

// ── AUTOUR DE MOI ────────────────────────────────────────────────────────────

/// Interrupteur de proximité + rayon.
///
/// Contrepartie, pour l'écran de composition, du FAB « Près de moi » de la
/// carte (`home_screen.dart`) : même filtre serveur (`nearMeActive`,
/// `nearMeRadiusKm`, `userLat`/`userLng`), même service de localisation,
/// exposés ici comme un bloc de filtre ordinaire plutôt que comme une action
/// flottante — cet écran n'a pas de carte sous les yeux.
///
/// Pas de `setState` : le seul état local (`_isLocating`, le temps de
/// récupérer la position) vit dans un `ValueNotifier`, sur le même principe
/// que les sheets de sélection de cet écran (poids, prix, rayon).
class _AroundMeBlock extends StatefulWidget {
  const _AroundMeBlock({required this.filters});

  final HomeSearchFilters filters;

  @override
  State<_AroundMeBlock> createState() => _AroundMeBlockState();
}

class _AroundMeBlockState extends State<_AroundMeBlock> {
  final _isLocating = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _isLocating.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    const service = GeolocatorLocationService();
    final access = await requestLocationAccess(service);
    if (!mounted) return;
    if (access != LocationAccess.granted) {
      await LocationDeniedSheet.show(context, access: access);
      return;
    }

    _isLocating.value = true;
    Position? position;
    try {
      position = await service.getCurrentPosition();
    } catch (_) {
      // `position` reste `null` : voir la vérification juste après.
    }

    // Un seul point de vérification `mounted`, après le dernier `await` : on
    // ne touche ni `_isLocating` (peut avoir été disposé) ni `context` avant.
    if (!mounted) return;
    _isLocating.value = false;
    if (position == null) return;

    context.read<SearchComposerBloc>().add(
      SearchComposerFiltersChanged(
        widget.filters.copyWith(
          nearMeActive: true,
          nearMeRadiusKm: widget.filters.nearMeRadiusKm ?? 25,
          userLat: position.latitude,
          userLng: position.longitude,
        ),
      ),
    );
  }

  void _deactivate() {
    context.read<SearchComposerBloc>().add(
      SearchComposerFiltersChanged(widget.filters.copyWith(clearNearMe: true)),
    );
  }

  Future<void> _changeRadius() async {
    final radiusKm = await NearMeRadiusSheet.show(
      context,
      initialRadiusKm: widget.filters.nearMeRadiusKm ?? 25,
      confirmLabel: context.l10n.commonApply,
    );
    if (radiusKm == null || !mounted) return;
    context.read<SearchComposerBloc>().add(
      SearchComposerFiltersChanged(
        widget.filters.copyWith(nearMeRadiusKm: radiusKm),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final active = widget.filters.nearMeActive;
    final l = context.l10n;

    return ValueListenableBuilder<bool>(
      valueListenable: _isLocating,
      builder: (context, isLocating, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuickChip(
            label: l.homeComposerAroundMe,
            iconAsset: 'circle-dot',
            active: active,
            onChanged: (v) {
              if (isLocating) return;
              if (v) {
                unawaited(_activate());
              } else {
                _deactivate();
              }
            },
          ),
          if (isLocating) ...[
            const SizedBox(height: DonySpacing.sm),
            Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Text(
                  l.homeComposerLocating,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ],
          if (active && !isLocating) ...[
            const SizedBox(height: DonySpacing.sm),
            GestureDetector(
              onTap: _changeRadius,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.md,
                  vertical: DonySpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.full),
                  border: Border.all(color: cs.primary),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.homeRadiusKm(
                        (widget.filters.nearMeRadiusKm ?? 25).round(),
                      ),
                      style: tt.labelMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
