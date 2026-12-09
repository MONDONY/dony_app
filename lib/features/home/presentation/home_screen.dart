import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/di/pending_search_notifier.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/activation/bloc/activation_cubit.dart';
import 'package:dony/features/activation/presentation/widgets/first_action_card.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/presentation/widgets/auth_required_sheet.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/corridor_alerts/presentation/widgets/corridor_alert_form_sheet.dart';
import 'package:dony/features/favorites/bloc/favorite_ids_cubit.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/home/data/home_matching_default_store.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/home_sheet_session.dart';
import 'package:dony/features/home/presentation/sheet_controller_guard.dart';
import 'package:dony/features/home/presentation/widgets/home_filter_chips_row.dart';
import 'package:dony/features/home/presentation/widgets/home_publish_button.dart';
import 'package:dony/features/home/presentation/widgets/no_active_trip_sheet.dart';
import 'package:dony/features/home/presentation/widgets/search_mode_selector.dart';
import 'package:dony/features/home/presentation/widgets/search_period.dart';
import 'package:dony/features/likes/bloc/trip_likes_cubit.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/trips_summary_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/search_params.dart';
import 'package:dony/features/matching/data/models/similar_announcement.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/trip_domain_labels.dart';
import 'package:dony/features/matching/presentation/unmet_criterion_label.dart';
import 'package:dony/features/matching/presentation/widgets/announcement_map_view.dart';
import 'package:dony/features/matching/presentation/widgets/distance_badge.dart';
import 'package:dony/features/matching/presentation/widgets/location_permission.dart';
import 'package:dony/features/matching/presentation/widgets/marker_bitmap_factory.dart';
import 'package:dony/features/matching/presentation/widgets/near_me_radius_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/series_dates_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/similar_trips_section.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_announcement_bottom_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_state.dart';
import 'package:dony/features/notifications/presentation/notification_bottom_sheet.dart';
import 'package:dony/features/package_request/bloc/package_request_search_bloc.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/package_request/presentation/widgets/near_me_package_request_carousel.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_list_card.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_preview_bottom_sheet.dart';
import 'package:dony/features/receptions/bloc/receptions_prompt_cubit.dart';
import 'package:dony/features/receptions/presentation/widgets/receptions_prompt_banner.dart';
import 'package:dony/features/tour/bloc/tour_cubit.dart';
import 'package:dony/features/tour/presentation/tour_anchors.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

// ── HomeScreen ───────────────────────────────────────────────────────────────

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isGuest = !getIt<FirebaseSessionProbe>().hasRealSession;
    return MultiBlocProvider(
      providers: [
        BlocProvider<PackageRequestSearchBloc>(
          create: (_) => getIt<PackageRequestSearchBloc>(),
        ),
        // Résumé d'activité : seul son `activeTrips` sert ici, il pilote le
        // filtre « Pour mes trajets » (pastille et en-tête de liste).
        BlocProvider<TripsSummaryCubit>(
          create: (_) {
            final cubit = getIt<TripsSummaryCubit>();
            if (!isGuest) {
              cubit.load();
            }
            return cubit;
          },
        ),
      ],
      child: const _MapSenderView(),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// MAP SENDER VIEW
// ══════════════════════════════════════════════════════════════════════════════

/// Marge basse réservée sous les listes pour que le dernier item dépasse la
/// bottom nav flottante (île ~62 + marge ~28) au lieu d'être caché dessous.
const double _kFloatingNavClearance = 96;

/// Largeur de la rangée du haut de l'accueil sous laquelle ses boutons ronds
/// se resserrent (44 dp, écarts de 4) : quatre éléments y tiennent depuis
/// l'ajout du bouton « + Publier » (FLUTTER-B8). 380 dp de rangée, soit un
/// écran de moins de 404 dp (iPhone SE, mini, 14/15 standard).
const double kHomeTopRowCompactWidth = 380;

/// Largeur de rangée sous laquelle la barre de recherche perd sa loupe
/// (écran de 320 dp, iPhone SE 1re génération).
const double kHomeTopRowTinyWidth = 320;

// ── Libellés reconstruits ────────────────────────────────────────────────────
//
// Fonctions de premier niveau : un test les appelle sans monter l'écran
// (`home_screen_messages_test.dart`).

/// Libellé de la barre corridor : le corridor posé, ou son absence.
@visibleForTesting
String homeCorridorLabel(AppLocalizations l, HomeSearchFilters filters) {
  final dep = filters.departureCity;
  final arr = filters.arrivalCity;
  if (dep != null && arr != null) {
    return '$dep → $arr';
  }
  if (dep != null) {
    return l.homeCorridorFrom(dep);
  }
  if (arr != null) {
    return l.homeCorridorTo(arr);
  }
  return l.homeCorridorAll;
}

/// Nomme le corridor courant : « 5 colis cherchent un voyageur sur Lyon →
/// Bamako » en mode trajets, son symétrique « 12 voyageurs passent sur Lyon →
/// Bamako » en mode colis. Jamais de tiret cadratin ici, c'est un texte
/// affiché.
///
/// Le compteur peut être significatif sans corridor (date seule, ou « près de
/// moi ») : dans ce cas le libellé se passe simplement de suffixe. Décision
/// assumée, plutôt que d'afficher une flèche orpheline ou un « Tous les
/// corridors » qui ne veut rien dire dans cette phrase.
@visibleForTesting
String homeCrossDiscoveryLabel(
  AppLocalizations l, {
  required SearchMode mode,
  required HomeSearchFilters filters,
  required int count,
}) {
  final dep = filters.departureCity;
  final arr = filters.arrivalCity;
  if (mode.isTrips) {
    if (dep != null && arr != null) {
      return l.homeCrossParcelsRoute(count, dep, arr);
    }
    if (dep != null) {
      return l.homeCrossParcelsFrom(count, dep);
    }
    if (arr != null) {
      return l.homeCrossParcelsTo(count, arr);
    }
    return l.homeCrossParcels(count);
  }
  if (dep != null && arr != null) {
    return l.homeCrossTravelersRoute(count, dep, arr);
  }
  if (dep != null) {
    return l.homeCrossTravelersFrom(count, dep);
  }
  if (arr != null) {
    return l.homeCrossTravelersTo(count, arr);
  }
  return l.homeCrossTravelers(count);
}

/// Libellé de la tuile d'alerte proposée sous un état vide, corridor complet.
@visibleForTesting
String homeAlertForSearchLabel(
  AppLocalizations l, {
  required SearchMode mode,
  required String departureCity,
  required String arrivalCity,
}) {
  return mode.isTrips
      ? l.homeAlertTrip(departureCity, arrivalCity)
      : l.homeAlertParcel(departureCity, arrivalCity);
}

/// Titre de la liste : le nombre, ce que la liste contient et le corridor.
/// Il répète l'intention du sélecteur de mode (« voyageurs » / « colis à
/// transporter ») pour que le contenu de la liste ne soit jamais à deviner.
///
/// Le corridor s'écrit « pour Abidjan → Paris » quand les deux villes sont
/// posées, sinon c'est le libellé de corridor tel quel (« Départ de Lyon »,
/// « Tous les corridors ») derrière un point médian.
///
/// Le mot « compatibles » est essentiel : le filtre « Pour mes trajets »
/// liste les demandes encore libres qu'on POURRAIT prendre, pas les colis
/// déjà embarqués sur ses trajets, qui se consultent depuis le détail du
/// trajet. Un titre du genre « colis sur tes trajets » se lit à l'envers.
@visibleForTesting
String homeListTitle(
  AppLocalizations l, {
  required SearchMode mode,
  required HomeSearchFilters filters,
  required int trips,
  required int parcels,
  required bool matching,
}) {
  final dep = filters.departureCity;
  final arr = filters.arrivalCity;
  final hasRoute = dep != null && arr != null;
  if (mode.isTrips) {
    if (filters.nearMeActive) {
      return l.homeListTravelersNearby(trips);
    }
    return hasRoute
        ? l.homeListTravelersRoute(trips, dep, arr)
        : l.homeListTravelersCorridor(trips, homeCorridorLabel(l, filters));
  }
  if (matching) {
    return l.homeListParcelsMatching(parcels);
  }
  return hasRoute
      ? l.homeListParcelsRoute(parcels, dep, arr)
      : l.homeListParcelsCorridor(parcels, homeCorridorLabel(l, filters));
}

/// Sous-titre de la liste : ce que l'utilisateur peut en faire, ou pourquoi
/// elle est vide. En mode « Pour mes trajets », l'accord porte sur le
/// nombre de trajets actifs, connu ou non (voir `knownActiveTrips`) :
/// [activeTrips] à `null` annonce les résultats sans inventer un « 0 trajet
/// actif » que rien ne prouve.
///
/// [hasSimilar] : le bloc « Autres annonces sur ce trajet » est affiché. Sans
/// trajet exact, le sous-titre dit alors qu'aucun trajet ne correspond
/// exactement, au lieu d'un « personne ne propose ce trajet » démenti par
/// les cartes juste en dessous.
@visibleForTesting
/// Phrase d'aide sous le titre de la liste, ou `null` quand elle ne dit rien de
/// plus que le titre. « Ils peuvent emporter votre colis » et « Vous pouvez les
/// transporter » répétaient ce que la liste montre déjà et prenaient une ligne
/// à la place des annonces : elles ne sont plus affichées. Restent les phrases
/// qui expliquent un état (aucun résultat, trajets actifs, trajets proches).
String? homeListSubtitle(
  AppLocalizations l, {
  required SearchMode mode,
  required int trips,
  required int parcels,
  required bool matching,
  required int? activeTrips,
  bool hasSimilar = false,
}) {
  if (mode.isTrips) {
    if (trips > 0) return null;
    return hasSimilar
        ? l.similarTripsNoExactMatch
        : l.homeListSubtitleNoTraveler;
  }
  if (matching) {
    if (activeTrips == null) {
      return l.homeListSubtitleActiveTripsUnknown;
    }
    return l.homeListSubtitleActiveTrips(activeTrips);
  }
  return parcels == 0 ? l.homeListSubtitleNoRequest : null;
}

class _MapSenderView extends StatefulWidget {
  const _MapSenderView();

  @override
  State<_MapSenderView> createState() => _MapSenderViewState();
}

class _MapSenderViewState extends State<_MapSenderView> {
  /// Statut d'activation (guidage après KYC) ; `null` hors DI complète.
  final ActivationCubit? _activationCubit = getItSafe<ActivationCubit>();

  /// Bandeau « Un colis vous attend » (YADONY-FLUTTER-PROD-12) ; `null` hors
  /// DI complète.
  final ReceptionsPromptCubit? _receptionsPrompt =
      getItSafe<ReceptionsPromptCubit>();

  /// Colis à recevoir lus une fois par compte, à l'arrivée sur l'accueil
  /// après la connexion ou l'inscription. Un visiteur n'en a pas.
  void _loadReceptionsPrompt(AuthState auth) {
    final cubit = _receptionsPrompt;
    if (cubit == null) return;
    final realSession = getIt<FirebaseSessionProbe>().hasRealSession;
    unawaited(cubit.loadFor(realSession ? auth.currentUserId : null));
  }

  /// Retour au premier plan : la carte « première action » disparaît dès que
  /// la personne a publié, réservé ou créé une alerte ailleurs.
  late final AppLifecycleListener _activationLifecycle;
  GoRouter? _router;

  void _onRouteChanged() {
    final cubit = _activationCubit;
    final router = _router;
    if (cubit == null || router == null || !mounted) return;
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (shouldRefreshActivationOnHome(path, cubit.state)) {
      unawaited(cubit.load());
    }
  }

  final _sheetController = DraggableScrollableController();

  /// Taille de la feuille de résultats : 0 = carte plein écran (aucun panneau
  /// sous la carte), 1 = liste plein écran. Il n'existe pas de cran
  /// intermédiaire : la bascule se fait par la pastille « Liste » / « Carte ».
  double _sheetSize = 0;

  /// Liste plein écran affichée (la carte est alors masquée).
  bool get _isMapHidden => _sheetSize > 0.92;

  /// La feuille a une hauteur : en dessous, elle reste construite mais hors
  /// affichage (voir le `Offstage` du build).
  bool get _isSheetShown => _sheetSize > 0.001;

  /// Première arrivée sur l'onglet depuis l'ouverture de l'app : la feuille se
  /// pose à 100 % (voir [HomeSheetSession]). Reste vrai tant que la feuille
  /// existe : `DraggableScrollableSheet` remplace sa taille quand
  /// `initialChildSize` change d'un rendu à l'autre, il ne doit donc pas
  /// varier. Une feuille recréée plus tard (« Près de moi ») repart repliée :
  /// [_activateNearMe] le remet à faux avant de la détruire.
  bool _sheetStartsFull = false;

  /// Dernier cran de la feuille signalé à l'analytics, et temporisation qui
  /// attend qu'elle se soit posée avant de le mesurer.
  String? _lastSheetBucket;
  Timer? _sheetSettleTimer;

  /// Vrai pendant l'ouverture automatique en liste : distingue ce cran de
  /// celui d'un geste de l'utilisateur.
  bool _autoRaising = false;

  // Cached markers for package_requests (rebuilt when search results change).
  Set<Marker> _packageRequestMarkers = {};
  List<PackageRequestSearchItem> _lastBuiltRequests = const [];

  PendingSearchNotifier? _pendingSearchNotifier;

  StreamSubscription<BlockChange>? _blockSub;

  // True between the FAB tap and the position being acquired (FAB spinner).
  bool _isLocatingNearMe = false;

  /// Cercle d'aperçu tracé derrière la feuille « Près de moi » pendant que
  /// l'utilisateur glisse le curseur de rayon, avant d'activer le filtre.
  LatLng? _previewCenter;
  double? _previewRadiusKm;

  /// La zone visible de la carte ne contient aucun trajet chargé : la carte
  /// « Aucun trajet dans cette zone » propose de tout afficher.
  bool _isZoneEmpty = false;

  /// Hauteur mesurée de la carte du bas (résumé d'un trajet ou état vide) : le
  /// bouton de localisation se pose au-dessus.
  final _bottomCardKey = GlobalKey();
  double _bottomCardHeight = 0;

  void _measureBottomCard() {
    if (!mounted) return;
    final ro = _bottomCardKey.currentContext?.findRenderObject();
    final h = ro is RenderBox && ro.hasSize ? ro.size.height : 0.0;
    if ((h - _bottomCardHeight).abs() > 0.5) {
      setState(() => _bottomCardHeight = h);
    }
  }

  /// Incrémenté par « Voir tous les trajets » : la carte se recadre sur
  /// l'ensemble des trajets chargés.
  int _fitAllSignal = 0;

  String? _selectedAnnouncementId;

  /// Mode de recherche courant. Deux valeurs exclusives : il n'existe plus de
  /// vue mixte. Le mode pilote la liste, les marqueurs de carte, les chips
  /// spécifiques et la feuille de filtres.
  late SearchMode _mode;

  /// Mode dicté par la dernière intention connue : sert à ne réagir qu'à un
  /// vrai changement d'intention, pas à un rechargement qui rend la même.
  late SearchMode _intentMode;

  /// Filtres de recherche, communs et spécifiques réunis. Un seul porteur pour
  /// les deux modes : c'est ce qui fait survivre le corridor et la date à la
  /// bascule, là où deux jeux de champs parallèles les perdaient.
  HomeSearchFilters _filters = const HomeSearchFilters();

  /// Nombre de résultats de l'autre mode, pour le compteur du segment inactif.
  /// Null tant qu'aucun filtre commun n'est posé, le total serait alors un
  /// nombre plateforme sans valeur informative.
  int? _otherModeCount;

  // « Près de moi » vit dans [_filters] (il neutralise le corridor et fournit
  // lat/lng/rayon aux deux recherches). Ces accesseurs évitent de disperser
  // `_filters.` dans tout le rendu de la carte.
  bool get _isNearMeActive => _filters.nearMeActive;
  double? get _nearMeRadiusKm => _filters.nearMeRadiusKm;
  LatLng? get _userPosition =>
      (_filters.userLat != null && _filters.userLng != null)
      ? LatLng(_filters.userLat!, _filters.userLng!)
      : null;

  int get _activeFilterCount => _filters.activeCountFor(_mode);

  String get _corridorLabel => homeCorridorLabel(context.l10n, _filters);

  @override
  void initState() {
    super.initState();
    // Groupe du test A/B de l'accueil, lu une fois par session (lot 1 :
    // mesure seulement, l'écran est le même pour les deux groupes).
    final experience = _experienceCubit;
    if (experience != null) unawaited(experience.resolve());
    // Mode par défaut identique pour tout le monde : la recherche de trajets
    // fonctionne désormais pour un visiteur (Task 7), il n'y a plus de raison
    // de le distinguer d'un inscrit à l'ouverture de l'écran.
    // Seule exception : l'intention déclarée. Un voyageur ouvre l'accueil sur
    // les colis, tous les autres sur les trajets.
    final activationState = _activationCubit?.state;
    _intentMode = searchModeForIntent(
      activationState is ActivationLoaded
          ? activationState.status.intent
          : null,
    );
    _mode = _intentMode;
    if (HomeSheetSession.takeFullOpening()) {
      _sheetStartsFull = true;
      _sheetSize = 1.0;
      // Le cran n'est pas un changement de taille : aucun écouteur ne le
      // verrait. On le mesure une fois, comme une montée automatique.
      _autoRaising = true;
      _sheetSettleTimer = Timer(
        const Duration(milliseconds: 400),
        _reportSheetSettled,
      );
    }
    if (getIt.isRegistered<PendingSearchNotifier>()) {
      _pendingSearchNotifier = getIt<PendingSearchNotifier>();
      _pendingSearchNotifier!.addListener(_consumePendingSearch);
    }
    _sheetController.addListener(_onSheetSizeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Retour sur l'accueil : relire le statut tant que la carte « première
      // action » est affichée.
      _router = GoRouter.maybeOf(context);
      _router?.routerDelegate.addListener(_onRouteChanged);
      _loadReceptionsPrompt(context.read<AuthBloc>().state);
    });
    _activationLifecycle = AppLifecycleListener(
      onResume: () {
        if (_activationCubit?.state is ActivationLoaded) {
          unawaited(_activationCubit!.load());
        }
      },
    );
    // Blocage ou déblocage : le serveur ne renvoie plus (ou renvoie de nouveau)
    // les trajets et demandes de cette personne. On relance la recherche du mode
    // affiché plutôt que de laisser une liste que le serveur désavoue.
    //
    // Abonnement côté widget : les filtres courants vivent ici (`_filters`), le
    // BLoC de recherche ne les mémorise pas et ne saurait pas quoi rejouer.
    _blockSub = _blockEvents()?.changes.listen((_) {
      if (!mounted) return;
      _dispatchForMode();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Si l'utilisateur arrive depuis Envoyer avec des params en attente,
      // les appliquer au lieu de la recherche par défaut.
      final pending = _pendingSearchNotifier;
      if (pending != null &&
          (pending.params != null || pending.hasParcelsForMyTrips)) {
        _consumePendingSearch();
      } else {
        _dispatchForMode();
      }
      // Charger la liste des bids de l'expéditeur pour pouvoir indiquer sur
      // chaque carte de trajet s'il a déjà une demande active dessus.
      // AutoRefresh (non forcé) : silencieux si la liste est déjà en cache et
      // fraîche — BidMyListRequested émettrait BidLoading et écraserait l'état
      // partagé à chaque retour sur l'accueil.
      final isGuest = !getIt<FirebaseSessionProbe>().hasRealSession;
      if (!isGuest) {
        context.read<BidBloc>().add(const BidMyListAutoRefreshRequested());
      }
    });
  }

  void _consumePendingSearch() {
    if (!mounted) return;
    final notifier = _pendingSearchNotifier;
    if (notifier == null) return;
    final pending = notifier.consume();
    if (pending != null) {
      _applySearchParams(pending);
    }
    if (notifier.consumeParcelsForMyTrips()) {
      _openParcelsForMyTrips();
    }
  }

  /// Écran de succès d'un trajet publié : l'accueil s'ouvre sur les colis
  /// compatibles avec les trajets du voyageur, feuille de résultats à fond.
  ///
  /// Demande explicite de la personne, pas une valeur par défaut : on pose le
  /// filtre même si elle l'avait retiré un jour, sans toucher à ce choix. Le
  /// résumé des trajets est relu, le trajet vient d'être publié.
  void _openParcelsForMyTrips() {
    if (!mounted) return;
    final summary = context.read<TripsSummaryCubit>();
    final analytics = getIt<AnalyticsService>();
    final modeChanged = !_mode.isParcels;
    final filterAdded = !_filters.matchingMyTrips;
    setState(() {
      _mode = SearchMode.parcels;
      _filters = _filters.copyWith(matchingMyTrips: true);
      _otherModeCount = null;
      _selectedAnnouncementId = null;
    });
    if (modeChanged) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.homeSearchModeChanged,
          properties: {'mode': SearchMode.parcels.name},
        ),
      );
    }
    unawaited(
      analytics.logEvent(
        AnalyticsEvents.homeMatchingTripsFilterToggled,
        properties: {'active': true, 'source': 'success_screen'},
      ),
    );
    if (filterAdded) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.searchFilterApplied,
          properties: {
            'filter': 'matching_my_trips',
            'mode': SearchMode.parcels.name,
          },
        ),
      );
    }
    unawaited(summary.load());
    _dispatchForMode();
    unawaited(_dispatchOtherModeCount());
    _raiseSheetToList();
  }

  /// Monte la feuille de résultats à 100 %. Si elle n'est pas encore rattachée
  /// (accueil construit à l'instant), on attend la frame suivante.
  void _raiseSheetToList() {
    void raise() {
      if (!mounted || !_sheetController.isAttached) return;
      unawaited(
        _sheetController.animateTo(
          1,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        ),
      );
    }

    if (_sheetController.isAttached) {
      raise();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => raise());
    }
  }

  void _onSheetSizeChanged() {
    if (!_sheetController.isAttached) return;
    final newSize = _sheetController.size;
    final wasHidden = _isMapHidden;
    final wasShown = _isSheetShown;
    _sheetSize = newSize;
    _sheetSettleTimer?.cancel();
    _sheetSettleTimer = Timer(
      const Duration(milliseconds: 400),
      _reportSheetSettled,
    );
    // Rebuild quand on passe de la carte à la liste (en-tête, pastille).
    if (wasHidden != _isMapHidden || wasShown != _isSheetShown) {
      setState(() {});
    }
  }

  String get _sheetBucket => _isMapHidden ? 'full' : 'map';

  /// Un event quand l'écran s'est posé sur l'autre vue (`map` / `full`), pour
  /// savoir si les testeurs restent sur la carte ou sur la liste. Les crans traversés en glissant ne
  /// comptent pas : la temporisation attend la fin du mouvement.
  void _reportSheetSettled() {
    if (!mounted) return;
    final bucket = _sheetBucket;
    final from = _lastSheetBucket;
    if (bucket == from) return;
    _lastSheetBucket = bucket;
    final auto = _autoRaising;
    _autoRaising = false;
    _trackHome(AnalyticsEvents.homeSheetSnapped, {
      'size': bucket,
      'from': ?from,
      'auto': auto,
    });
  }

  /// Groupe du test A/B de l'accueil, absent des montages qui ne
  /// l'enregistrent pas (tests d'écran) : l'accueil reste alors en `control`.
  HomeExperienceCubit? get _experienceCubit =>
      getIt.isRegistered<HomeExperienceCubit>()
      ? getIt<HomeExperienceCubit>()
      : null;

  /// Chaque événement de l'accueil porte le groupe du test A/B de l'accueil
  /// (`experience` : `control` / `test`) pour comparer les deux versions.
  void _trackHome(String event, Map<String, Object> properties) {
    unawaited(
      getIt<AnalyticsService>().logEvent(
        event,
        properties: {
          ...properties,
          'experience':
              (_experienceCubit?.state ?? HomeExperience.control).name,
        },
      ),
    );
  }

  /// Trajets à autres départs déjà mesurés sur cet écran (`home_series_card_shown`).
  final Set<String> _seriesCardsTracked = {};

  /// Une fois par trajet et par écran, après l'image : le build ne doit pas
  /// émettre lui-même.
  void _trackSeriesCardShown(AnnouncementModel a) {
    if (!a.hasOtherDates || !_seriesCardsTracked.add(a.id)) return;
    final count = a.otherDates.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _trackHome(AnalyticsEvents.homeSeriesCardShown, {
        'count': count,
        'mode': _mode.name,
      });
    });
  }

  /// Tap sur un point de la carte (`home_map_marker_tapped`), et ouverture de
  /// la fiche (`home_card_opened`, `source: map`) quand le tap en ouvre une.
  void _trackMapMarker(String kind, {required bool opensCard}) {
    _trackHome(AnalyticsEvents.homeMapMarkerTapped, {
      'mode': _mode.name,
      'kind': kind,
    });
    if (opensCard) _trackCardOpened('map', kind);
  }

  void _trackCardOpened(String source, String kind) {
    _trackHome(AnalyticsEvents.homeCardOpened, {
      'source': source,
      'mode': _mode.name,
      'kind': kind,
    });
  }

  void _trackCarouselSwiped(int position) {
    _trackHome(AnalyticsEvents.homeCarouselSwiped, {
      'mode': _mode.name,
      'position': position,
    });
  }

  /// Drag manuel de la poignée → pilote directement la taille du sheet (un
  /// DraggableScrollableSheet seul ne réagit qu'au scroll de sa liste interne,
  /// pas au drag sur le header).
  void _onHandleDrag(BuildContext context, DragUpdateDetails d) {
    if (!_sheetController.isAttached) return;
    final h = MediaQuery.of(context).size.height;
    final next = (_sheetController.size - d.primaryDelta! / h).clamp(0.0, 1.0);
    _sheetController.jumpTo(next);
  }

  /// Aimante le sheet sur la carte ou sur la liste au relâcher de la poignée.
  void _snapSheet() {
    if (!_sheetController.isAttached) return;
    _sheetController.animateTo(
      _sheetController.size > 0.5 ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  BlockEventsService? _blockEvents() {
    try {
      return getIt.isRegistered<BlockEventsService>()
          ? getIt<BlockEventsService>()
          : null;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    _activationLifecycle.dispose();
    unawaited(_receptionsPrompt?.close());
    _blockSub?.cancel();
    _pendingSearchNotifier?.removeListener(_consumePendingSearch);
    _sheetSettleTimer?.cancel();
    _sheetController.removeListener(_onSheetSizeChanged);
    _sheetController.dispose();
    super.dispose();
  }

  void _dispatchSearch() {
    if (!mounted) return;
    // `toAnnouncementQuery` (et non `toSearchParams`) : c'est elle qui porte le
    // vrai payload serveur — corridor neutralisé par « près de moi », booléens
    // jamais envoyés à false.
    final q = _filters.toAnnouncementQuery();
    context.read<AnnouncementBloc>().add(
      AnnouncementSearchRequested(
        departureCity: q.departureCity,
        arrivalCity: q.arrivalCity,
        departureDateFrom: q.departureDateFrom,
        departureDateTo: q.departureDateTo,
        minAvailableKg: q.minAvailableKg,
        maxAvailableKg: q.maxAvailableKg,
        maxPricePerKg: q.maxPricePerKg,
        gpProOnly: q.gpProOnly,
        minRating: q.minRating,
        weekendOnly: q.weekendOnly,
        transportMode: q.transportMode,
        kycVerifiedOnly: q.kycVerifiedOnly,
        contentType: q.contentType,
        userLat: q.userLat,
        userLng: q.userLng,
        radiusKm: q.radiusKm,
        urgent: q.urgent,
        maxStops: q.maxStops,
        paymentMethods: q.paymentMethods,
      ),
    );
  }

  void _dispatchPackageRequestSearch() {
    if (!mounted) return;
    final q = _filters.toPackageRequestQuery();
    context.read<PackageRequestSearchBloc>().add(
      SearchFiltersChanged(
        departure: q.departure,
        arrival: q.arrival,
        dateFrom: q.dateFrom,
        dateTo: q.dateTo,
        maxWeight: q.maxWeight,
        parcelSize: q.parcelSize,
        userLat: q.userLat,
        userLng: q.userLng,
        radiusKm: q.radiusKm,
        urgent: q.urgent,
        matchingMyTrips: q.matchingMyTrips,
      ),
    );
  }

  /// Une recherche par mode : la liste affichée est celle du mode courant,
  /// dispatcher l'autre chargerait des résultats que personne ne regarde.
  void _dispatchForMode() {
    if (_mode.isTrips) {
      _dispatchSearch();
    } else {
      _dispatchPackageRequestSearch();
    }
  }

  /// Compteur de l'autre mode, sans charger les résultats : on ne lit que le
  /// total de la page. Une requête légère, pas une seconde recherche.
  ///
  /// Appel direct au repository plutôt qu'au BLoC de recherche : l'état de ce
  /// dernier porte les résultats affichés, et y injecter une page de taille 1
  /// écraserait la liste à l'écran.
  ///
  /// Les deux branches passent par les mêmes `toXxxQuery()` que les dispatchs
  /// réels : c'est la seule façon que le nombre annoncé soit celui que la
  /// bascule produira. Lire `_filters` directement laisserait tomber la
  /// neutralisation du corridor par « près de moi », la position et le rayon.
  Future<void> _dispatchOtherModeCount() async {
    if (context.read<AuthBloc>().state.currentUser == null) {
      if (mounted) {
        setState(() => _otherModeCount = null);
      }
      return;
    }
    if (!_filters.otherModeCountIsMeaningful) {
      if (mounted) {
        setState(() => _otherModeCount = null);
      }
      return;
    }
    try {
      final int total;
      if (_mode.isTrips) {
        // Mode courant trajets : on compte les colis.
        final q = _filters.toPackageRequestQuery();
        final page = await getIt<PackageRequestRepository>().search(
          departure: q.departure,
          arrival: q.arrival,
          dateFrom: q.dateFrom,
          dateTo: q.dateTo,
          maxWeight: q.maxWeight,
          parcelSize: q.parcelSize,
          lat: q.userLat,
          lng: q.userLng,
          radiusKm: q.radiusKm,
          urgent: q.urgent,
          matchingMyTrips: q.matchingMyTrips,
          size: 1,
        );
        total = page.totalElements;
      } else {
        // Mode courant colis : on compte les trajets.
        final q = _filters.toAnnouncementQuery();
        total = await getIt<AnnouncementRepository>().countAnnouncements(
          departureCity: q.departureCity,
          arrivalCity: q.arrivalCity,
          departureDateFrom: q.departureDateFrom,
          departureDateTo: q.departureDateTo,
          minAvailableKg: q.minAvailableKg,
          maxAvailableKg: q.maxAvailableKg,
          maxPricePerKg: q.maxPricePerKg,
          gpProOnly: q.gpProOnly,
          minRating: q.minRating,
          weekendOnly: q.weekendOnly,
          transportMode: q.transportMode,
          kycVerifiedOnly: q.kycVerifiedOnly,
          contentType: q.contentType,
          userLat: q.userLat,
          userLng: q.userLng,
          radiusKm: q.radiusKm,
          urgent: q.urgent,
          maxStops: q.maxStops,
          paymentMethods: q.paymentMethods,
        );
      }
      if (mounted) {
        setState(() => _otherModeCount = total);
      }
    } catch (_) {
      // Le compteur est une aide à la découverte, jamais un bloquant :
      // en cas d'échec on le masque au lieu de remonter une erreur.
      if (mounted) {
        setState(() => _otherModeCount = null);
      }
    }
  }

  /// Applique un changement de filtres : relance la recherche du mode courant
  /// et rafraîchit le compteur de l'autre mode.
  ///
  /// Ne trace PAS `search_submitted` : ce n'est pas ici qu'une recherche est
  /// réellement « soumise », c'est le seul point de sortie de TOUT réglage de
  /// filtre (chips, sheets de date/prix/poids/note, bascule « Pour mes
  /// trajets », retour de l'écran de composition…). Le tracking vit dans
  /// [_openComposer], seul endroit où l'utilisateur valide vraiment une
  /// recherche via le bouton « Rechercher ».
  void _onFiltersChanged(HomeSearchFilters next) {
    // Première fois qu'on touche à un filtre : la bulle du filtre Urgent
    // pourra l'expliquer.
    getItSafe<TourCubit>()?.trigger(TourStep.urgent);
    _trackFilterDiff(_filters, next);
    setState(() => _filters = next);
    _dispatchForMode();
    unawaited(_dispatchOtherModeCount());
  }

  /// Un event par filtre posé (`search_filter_applied`) ou retiré
  /// (`search_filter_cleared`), pour savoir lesquels servent le plus. Seule la
  /// clé du filtre part (`filter`) avec le mode : jamais la valeur choisie
  /// (ville, poids, prix).
  void _trackFilterDiff(HomeSearchFilters before, HomeSearchFilters after) {
    final was = before.activeKeys;
    final now = after.activeKeys;
    final analytics = getIt<AnalyticsService>();
    for (final key in now.difference(was)) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.searchFilterApplied,
          properties: {'filter': key, 'mode': _mode.name},
        ),
      );
    }
    for (final key in was.difference(now)) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.searchFilterCleared,
          properties: {'filter': key, 'mode': _mode.name},
        ),
      );
    }
  }

  /// Nombre de trajets actifs, source unique du filtre « Pour mes trajets ».
  ///
  /// `null` = inconnu (résumé pas encore chargé, ou échec réseau), et ce n'est
  /// PAS zéro : sur un échec, prétendre « Aucun trajet actif » à un voyageur
  /// qui en a cinq serait un mensonge durable (le résumé n'est rechargé qu'à la
  /// création de l'écran). Inconnu laisse donc la pastille utilisable et confie
  /// l'arbitrage au serveur, qui connaît la vérité.
  int? get _activeTrips =>
      context.read<TripsSummaryCubit>().state.knownActiveTrips;

  /// Mémoire du refus de la valeur par défaut « Pour mes trajets ». Absente
  /// (tests de rendu isolé) : aucun refus connu.
  HomeMatchingDefaultStore? get _matchingDefaultStore =>
      getIt.isRegistered<HomeMatchingDefaultStore>()
      ? getIt<HomeMatchingDefaultStore>()
      : null;

  /// Un voyageur qui a au moins un trajet actif ouvre le mode Colis sur les
  /// colis compatibles avec ses trajets, sauf s'il a déjà retiré ce filtre
  /// lui-même. Nombre de trajets inconnu (résumé pas encore chargé) : on ne
  /// devine pas, le filtre reste à poser à la main.
  bool get _shouldDefaultToMatchingTrips {
    if (_filters.matchingMyTrips) {
      return false;
    }
    final trips = _activeTrips;
    if (trips == null || trips <= 0) {
      return false;
    }
    return !(_matchingDefaultStore?.optedOut ?? false);
  }

  /// Retient le choix explicite de la personne : filtre retiré = refus de la
  /// valeur par défaut, filtre reposé = refus levé.
  void _rememberMatchingChoice({required bool active}) {
    final store = _matchingDefaultStore;
    if (store == null) {
      return;
    }
    unawaited(store.setOptedOut(value: !active));
  }

  /// [automatic] : mode posé par l'intention déclarée, pas par un geste de la
  /// personne, donc pas d'événement `home_search_mode_changed`.
  void _onModeChanged(SearchMode mode, {bool automatic = false}) {
    if (mode == _mode) {
      return;
    }
    final defaultToMatching = mode.isParcels && _shouldDefaultToMatchingTrips;
    final trips = _activeTrips;
    setState(() {
      _mode = mode;
      if (defaultToMatching) {
        _filters = _filters.copyWith(matchingMyTrips: true);
      }
      // Le compteur affiché portait sur l'ancien « autre mode » : il devient
      // faux à l'instant de la bascule, on l'efface avant de le recalculer.
      _otherModeCount = null;
      _selectedAnnouncementId = null;
    });
    final analytics = getIt<AnalyticsService>();
    if (!automatic) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.homeSearchModeChanged,
          properties: {'mode': mode.name},
        ),
      );
    }
    if (defaultToMatching) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.homeMatchingTripsFilterToggled,
          properties: {
            'active': true,
            'active_trips': ?trips,
            'source': 'default',
          },
        ),
      );
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.searchFilterApplied,
          properties: {'filter': 'matching_my_trips', 'mode': mode.name},
        ),
      );
    }
    _dispatchForMode();
    unawaited(_dispatchOtherModeCount());
  }

  /// L'état vide propose la bascule plutôt qu'un effacement de filtres quand
  /// l'autre mode, lui, a des résultats sur les mêmes critères.
  bool get _showCrossDiscovery => (_otherModeCount ?? 0) > 0;

  String get _crossDiscoveryLabel => homeCrossDiscoveryLabel(
    context.l10n,
    mode: _mode,
    filters: _filters,
    count: _otherModeCount ?? 0,
  );

  /// Empile l'état vide et, quand l'autre mode a des résultats sur les mêmes
  /// critères, la tuile de bascule. Zéro résultat sur un corridor est le moment
  /// où l'autre mode a le plus de valeur.
  Widget _emptyWithCrossDiscovery(Widget emptyState) {
    final showAlert = _showAlertForSearch;
    final l = context.l10n;
    // Mode Trajets : l'expéditeur n'a trouvé personne, il publie sa demande.
    // Mode Colis : le voyageur n'a trouvé aucun colis, il publie son trajet.
    final publishLabel = _mode.isTrips
        ? l.homeEmptyPublishRequest
        : l.homeEmptyPublishTrip;
    final publishHint = _mode.isTrips
        ? l.homeEmptyPublishRequestHint
        : l.homeEmptyPublishTripHint;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        emptyState,
        // Première sortie d'une liste vide : publier plutôt que repartir.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.lg,
            0,
            DonySpacing.lg,
            DonySpacing.lg,
          ),
          child: Column(
            children: [
              DonyButton(
                key: const Key('empty-publish'),
                label: publishLabel,
                variant: _mode.isTrips
                    ? DonyButtonVariant.accent
                    : DonyButtonVariant.primary,
                onPressed: _onEmptyPublishTap,
              ),
              const SizedBox(height: DonySpacing.sm),
              Text(
                publishHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (_showCrossDiscovery)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.lg,
              0,
              DonySpacing.lg,
              DonySpacing.lg,
            ),
            child: _CrossDiscoveryTile(
              key: const Key('cross-discovery'),
              label: _crossDiscoveryLabel,
              onTap: _onCrossDiscoveryTap,
            ),
          ),
        // Zéro résultat sur un corridor précis : le meilleur moment pour
        // proposer d'être prévenu quand quelque chose y apparaîtra.
        if (showAlert)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.lg,
              0,
              DonySpacing.lg,
              DonySpacing.lg,
            ),
            child: _CrossDiscoveryTile(
              key: const Key('alert-for-search'),
              label: homeAlertForSearchLabel(
                context.l10n,
                mode: _mode,
                departureCity: _filters.departureCity!,
                arrivalCity: _filters.arrivalCity!,
              ),
              onTap: _onAlertForSearchTap,
            ),
          ),
      ],
    );
  }

  /// Publie depuis l'état vide : une demande d'envoi (mode Trajets) ou un
  /// trajet (mode Colis). Même parcours que la feuille « + » : un invité tombe
  /// sur la feuille de connexion, le modal vidéo de l'admin passe devant le
  /// formulaire, puis l'intro (conditions et engagements) s'ouvre.
  Future<void> _onEmptyPublishTap() async {
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.homeEmptyPublishTapped,
        properties: {'mode': _mode.name},
      ),
    );
    if (!getIt<FirebaseSessionProbe>().hasRealSession) {
      unawaited(AuthRequiredSheet.show(context));
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      return;
    }
    final choice = _mode.isTrips
        ? HomePublishChoice.parcel
        : HomePublishChoice.trip;
    final proceed = await VideoModalGate.before(
      context,
      choice.videoModalTrigger,
    );
    if (!proceed || !mounted) {
      return;
    }
    unawaited(router.push<Object?>(choice.route));
  }

  /// Une alerte exige un corridor complet et un compte connecté : un invité
  /// n'a pas d'alertes, et le formulaire ne sait pas partir d'une seule ville.
  bool get _showAlertForSearch {
    if (_filters.departureCity == null || _filters.arrivalCity == null) {
      return false;
    }
    final s = context.read<AuthBloc>().state;
    return s is AuthAuthenticated || s is AuthProfileUpdated;
  }

  /// Ouvre le formulaire d'alerte prérempli avec le corridor et la fenêtre
  /// de dates de la recherche, dans la direction du mode courant.
  Future<void> _onAlertForSearchTap() async {
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.homeAlertForSearchTapped,
        properties: {'mode': _mode.name},
      ),
    );
    final direction = _mode.isTrips
        ? AlertDirection.senderWantsTrips
        : AlertDirection.travelerWantsPackages;
    final s = context.read<AuthBloc>().state;
    final user = switch (s) {
      final AuthAuthenticated a => a.user,
      final AuthProfileUpdated a => a.user,
      _ => null,
    };
    await CorridorAlertFormSheet.show(
      context,
      prefill: CorridorAlertDraft(
        departureCity: _filters.departureCity!,
        arrivalCity: _filters.arrivalCity!,
        dateFrom: _filters.dateFrom,
        dateTo: _filters.dateTo,
        direction: direction,
      ),
      isTraveler: user?.isTraveler ?? false,
      isSender: user?.isSender ?? false,
    );
  }

  /// Bascule proposée depuis l'état vide : l'autre mode a des résultats là où
  /// le mode courant n'en a aucun.
  void _onCrossDiscoveryTap() {
    final count = _otherModeCount ?? 0;
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.homeCrossDiscoveryTapped,
        properties: {'from_mode': _mode.name, 'count': count},
      ),
    );
    _onModeChanged(_mode.other);
  }

  /// Capacité réelle de l'utilisateur (pas le rôle actif sélectionné). Tout
  /// compte porte les deux rôles dès l'inscription et ne peut jamais les
  /// perdre.
  ///
  /// Sert aussi, de facto, de garde anti-invité pour un usage précis :
  /// `showFavorite` sur `PackageRequestListCard` plus bas, qui ferme la mise
  /// en favori d'une demande de colis à qui n'a ni `AuthAuthenticated` ni
  /// `AuthProfileUpdated` — donc toujours `false` pour un visiteur. C'est
  /// assumé : contrairement à `canUseSearchMode` (tautologie supprimée en
  /// Task 7), ce gate a été posé à la revue produit et tranché « on garde
  /// fermé ». Ne pas le retirer au prétexte qu'il ressemble à un garde-fou
  /// invité oublié.
  bool get _isTraveler {
    final s = context.read<AuthBloc>().state;
    return switch (s) {
      final AuthAuthenticated a => a.user.isTraveler,
      final AuthProfileUpdated a => a.user.isTraveler,
      _ => false,
    };
  }

  // Chip « 🔥 Urgent » : filtre serveur commun aux deux modes, appliqué à la
  // recherche du mode courant.
  void _onUrgentToggle() {
    final next = !_filters.urgentOnly;
    // Il vient de s'en servir : inutile de lui expliquer ce filtre.
    unawaited(getItSafe<TourCubit>()?.markSeen(TourStep.urgent));
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.urgentFilterToggled,
        properties: {'active': next},
      ),
    );
    _onFiltersChanged(_filters.copyWith(urgentOnly: next));
  }

  void _deactivateNearMe() {
    setState(() => _selectedAnnouncementId = null);
    _onFiltersChanged(_filters.copyWith(clearNearMe: true));
  }

  // Ajuste le rayon SANS couper le filtre : rouvre le slider pré-rempli au rayon
  // courant, puis met à jour et relance la recherche. `_isNearMeActive` et
  // `_userPosition` restent intacts ; la carte se recadre via didUpdateWidget.
  Future<void> _changeNearMeRadius() async {
    final radiusKm = await NearMeRadiusSheet.show(
      context,
      initialRadiusKm: _nearMeRadiusKm ?? 25,
      confirmLabel: context.l10n.commonApply,
    );
    if (radiusKm == null || !mounted) return;
    _onFiltersChanged(_filters.copyWith(nearMeRadiusKm: radiusKm));
  }

  /// Rayons proposés par « Élargir » : on prend le premier palier au-dessus
  /// du rayon courant (5 km → 25, 25 → 50, 50 → 100, 100 → 200).
  static const _nearMeRadiusSteps = <int>[25, 50, 100, 200];

  /// Prochain rayon proposé quand rien n'est trouvé, ou null au maximum.
  int? get _nextNearMeRadiusKm {
    final current = _nearMeRadiusKm ?? 25;
    for (final step in _nearMeRadiusSteps) {
      if (step > current) return step;
    }
    return null;
  }

  void _widenNearMeRadius() {
    final next = _nextNearMeRadiusKm;
    if (next == null) return;
    _onFiltersChanged(_filters.copyWith(nearMeRadiusKm: next.toDouble()));
  }

  Future<void> _activateNearMe() async {
    const locationService = GeolocatorLocationService();
    final access = await requestLocationAccess(locationService);
    if (!mounted) return;
    if (access != LocationAccess.granted) {
      await LocationDeniedSheet.show(context, access: access);
      return;
    }

    setState(() => _isLocatingNearMe = true);
    final Position pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isLocatingNearMe = false);
        DonySnackbar.show(context, message: context.l10n.homeLocateError);
      }
      return;
    }
    if (!mounted) return;

    // La feuille « Près de moi » s'ouvre avant d'activer le filtre : le cercle
    // se redessine sur la carte pendant que l'utilisateur règle le rayon.
    final initialKm = _filters.nearMeRadiusKm ?? 25;
    setState(() {
      _isLocatingNearMe = false;
      _previewCenter = LatLng(pos.latitude, pos.longitude);
      _previewRadiusKm = initialKm;
    });
    final radiusKm = await NearMeRadiusSheet.show(
      context,
      initialRadiusKm: initialKm,
      onPreview: (km) {
        if (mounted) setState(() => _previewRadiusKm = km);
      },
    );
    if (!mounted) return;
    setState(() {
      _previewCenter = null;
      _previewRadiusKm = null;
    });
    if (radiusKm == null) return;
    _onFiltersChanged(
      _filters.copyWith(
        nearMeActive: true,
        nearMeRadiusKm: radiusKm,
        userLat: pos.latitude,
        userLng: pos.longitude,
      ),
    );
  }

  Future<void> _showDatePresetSheet() async {
    final result =
        await showModalBottomSheet<
          ({DonyDatePreset preset, DateTime? start, DateTime? end})
        >(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _DatePresetSheet(
            currentPreset: _filters.datePreset,
            customStart: _filters.customDate,
            customEnd: _filters.customDateTo,
          ),
        );
    if (result != null && mounted) {
      final start = result.start;
      _onFiltersChanged(
        result.preset == DonyDatePreset.custom && start != null
            ? _filters.withCustomPeriod(start, result.end)
            : _filters.copyWith(
                datePreset: result.preset,
                clearCustomDate: true,
              ),
      );
    }
  }

  Future<void> _showRatingSheet() async {
    final result = await showModalBottomSheet<double>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RatingFilterSheet(currentRating: _filters.minRating),
    );
    if (result == null || !mounted) return;
    _onFiltersChanged(
      result < 0
          ? _filters.copyWith(clearMinRating: true)
          : _filters.copyWith(minRating: result),
    );
  }

  Future<void> _showWeightSheet() async {
    final result = await showModalBottomSheet<({double? min, double? max})>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WeightRangeSheet(
        currentMin: _filters.weightMin,
        currentMax: _filters.weightMax,
      ),
    );
    if (result == null || !mounted) return;
    // Bornes `null` = poignée laissée au bout du curseur : aucune borne
    // envoyée, la puce Capacité reste inactive (voir capacityBoundsFromSlider).
    _onFiltersChanged(
      _filters
          .copyWith(clearWeight: true)
          .copyWith(weightMin: result.min, weightMax: result.max),
    );
  }

  Future<void> _showPriceSheet() async {
    final result = await showModalBottomSheet<double>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _PriceFilterSheet(currentMaxPrice: _filters.maxPricePerKg),
    );
    if (result == null || !mounted) return;
    _onFiltersChanged(
      result < 0
          ? _filters.copyWith(clearMaxPricePerKg: true)
          : _filters.copyWith(maxPricePerKg: result),
    );
  }

  /// Bouton « Carte » de la liste : la carte reprend tout l'écran. Feuille
  /// détachée (Sentry 155532570) : voir [moveSheetWhenAttached].
  void _showMap() {
    moveSheetWhenAttached(
      _sheetController,
      0,
      isMounted: () => mounted,
      duration: const Duration(milliseconds: 350),
    );
  }

  /// Bouton « Liste » de la carte : la liste prend tout l'écran. Les filtres,
  /// « Près de moi » compris, restent actifs.
  void _showList() {
    setState(() => _selectedAnnouncementId = null);
    moveSheetWhenAttached(
      _sheetController,
      1,
      isMounted: () => mounted,
      duration: const Duration(milliseconds: 350),
    );
  }

  /// Ouvre l'écran de composition et applique ce qui en revient.
  ///
  /// L'écran remplace la feuille de filtres : la hauteur d'une feuille ne
  /// permettait pas de faire tenir la barre de recherche, le micro et les
  /// dix-huit filtres. Conserve intégralement le bloc analytics de la
  /// pastille « Pour mes trajets », qui compare l'avant et l'après : sa
  /// bascule ne se constate qu'au retour.
  Future<void> _openComposer(BuildContext ctx) async {
    final activeTrips = _activeTrips;
    final result = await ctx.push<HomeSearchFilters>(
      '/recherche/composer',
      extra: {
        'mode': _mode,
        'filters': _filters,
        'activeTrips': activeTrips,
        'onPublishTrip': _onPublishTripRequested,
      },
    );
    if (result == null || !mounted) return;

    if (result.matchingMyTrips != _filters.matchingMyTrips) {
      unawaited(
        getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.homeMatchingTripsFilterToggled,
          properties: {
            'active': result.matchingMyTrips,
            // Nombre inconnu : la propriété est absente plutôt que remplie
            // d'un zéro qui fausserait l'analyse.
            'active_trips': ?activeTrips,
            'source': 'user',
          },
        ),
      );
      _rememberMatchingChoice(active: result.matchingMyTrips);
    }
    _onFiltersChanged(result);
    // Seul point de sortie de `search_submitted` : c'est ici, et nulle part
    // ailleurs (voir `_onFiltersChanged`), qu'une recherche est réellement
    // « soumise ».
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.searchSubmitted,
        properties: {'mode': _mode.name, 'filter_count': result.activeCount},
      ),
    );
  }

  /// « Publier un trajet » depuis le garde-fou de la pastille « Pour mes
  /// trajets ». La feuille de filtres est déjà fermée quand on arrive ici :
  /// c'est l'écran, qui lui survit, qui attend le retour de la création puis
  /// recharge le résumé. Sans ce rechargement, l'utilisateur publierait son
  /// trajet et retrouverait la pastille grisée avec « Aucun trajet actif »,
  /// c'est-à-dire le scénario nominal du garde-fou pris en défaut.
  Future<void> _onPublishTripRequested() async {
    // `maybeOf` : hors routeur (tests de rendu isolé) il n'y a rien à ouvrir.
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      return;
    }
    final summary = context.read<TripsSummaryCubit>();
    final proceed = await VideoModalGate.before(
      context,
      VideoModalTrigger.publishTrip,
    );
    if (!proceed || !mounted) {
      return;
    }
    await router.push<void>('/trips/create');
    if (!mounted) {
      return;
    }
    await summary.load();
  }

  /// Applique une recherche préparée ailleurs (onglet Envoyer via
  /// [PendingSearchNotifier]), qui parle encore en [SearchParams]. Seule
  /// passerelle restante entre ce porteur historique et [HomeSearchFilters] :
  /// une recherche venue d'ailleurs porte sur des trajets, on force le mode.
  void _applySearchParams(SearchParams result) {
    if (!mounted) return;
    var next = _filters;
    final dep = result.departureCity;
    final arr = result.arrivalCity;
    if (dep != null && arr != null) {
      next = next.copyWith(departureCity: dep, arrivalCity: arr);
    }
    // Les deux villes nulles = l'utilisateur les a vidées : on garde le corridor.
    final date = result.date;
    if (date != null) next = next.withCustomPeriod(date);
    next = next.copyWith(
      gpProOnly: result.gpProOnly,
      weekendOnly: result.weekendFilter,
      kycVerifiedOnly: result.kycVerifiedOnly,
    );
    next = result.ratingFilter
        ? next.copyWith(minRating: 4.5)
        : next.copyWith(clearMinRating: true);
    next = result.priceFilter
        ? next.copyWith(maxPricePerKg: result.maxPricePerKg)
        : next.copyWith(clearMaxPricePerKg: true);
    next = result.transportMode != null
        ? next.copyWith(transportMode: result.transportMode)
        : next.copyWith(clearTransportMode: true);
    next = result.contentType != null
        ? next.copyWith(contentType: result.contentType)
        : next.copyWith(clearContentType: true);
    next = result.urgencyFilter != null
        ? next.copyWith(urgencyFilter: result.urgencyFilter)
        : next.copyWith(clearUrgencyFilter: true);
    if (result.weightKg > 0) {
      next = next
          .copyWith(clearWeight: true)
          .copyWith(weightMin: result.weightKg);
    }

    setState(() {
      _mode = SearchMode.trips;
      _filters = next;
      _otherModeCount = null;
    });
    _dispatchForMode();
    unawaited(_dispatchOtherModeCount());
  }

  Future<void> _rebuildPackageRequestMarkers(
    List<PackageRequestSearchItem> items,
  ) async {
    if (identical(items, _lastBuiltRequests)) return;
    _lastBuiltRequests = items;

    final markers = <Marker>{};
    // Ses propres demandes restent sur la carte, comme ses trajets
    // (FLUTTER-58) : il voit qu'elles sont publiées et visibles des voyageurs.
    for (final item in items) {
      if (item.departureLat == null || item.departureLng == null) continue;
      // grossPriceEur (PR #219) est le brut réellement payé ; targetPriceEur
      // seul est un NET. Les marqueurs de trajets affichent déjà le brut
      // (senderPricePerKg) : sans ce repli, un invité voyait deux bases de
      // prix différentes selon qu'il regardait un trajet ou une demande.
      final price = item.grossPriceEur ?? item.targetPriceEur ?? 0;
      final icon = await MarkerBitmapFactory.pricePill(
        pricePerKg: price,
        gridLabel: context.l10n.listingPriceGridShort,
        dotColor: DonyColors.terra500,
        brightness: Theme.of(context).brightness,
        prefix: '📦',
        currencyCode: item.currency,
      );
      markers.add(
        Marker(
          markerId: MarkerId('pkg-${item.id}'),
          position: LatLng(item.departureLat!, item.departureLng!),
          icon: icon,
          onTap: () {
            _trackMapMarker('package_request', opensCard: true);
            final uid = context.read<AuthBloc>().state.currentUserId;
            PackageRequestPreviewBottomSheet.show(
              context,
              item: item,
              isOwnRequest: uid != null && item.sender.id == uid,
            );
          },
        ),
      );
    }
    if (mounted) {
      setState(() => _packageRequestMarkers = markers);
    }
  }

  /// Page suivante du fil en approchant du bas de la liste : trajets ou
  /// colis selon le mode. Les blocs ignorent l'appel s'il n'y a plus rien à
  /// charger ou si une page est déjà en route.
  void _loadMoreResults() {
    if (_mode.isParcels) {
      final pr = context.read<PackageRequestSearchBloc>();
      if (pr.state.status == SearchStatus.loaded && pr.state.hasMore) {
        pr.add(const SearchLoadMore());
      }
      return;
    }
    final trips = context.read<AnnouncementBloc>().state;
    if (trips is AnnouncementSearchLoaded &&
        trips.hasMore &&
        !trips.isLoadingMore) {
      context.read<AnnouncementBloc>().add(AnnouncementSearchMoreRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final currentUserId = authState.currentUserId;
    final isKycVerified = authState.currentUser?.isKycVerified ?? false;
    final activation = _activationCubit;
    final scaffold = Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocConsumer<AnnouncementBloc, AnnouncementState>(
        // J'aime des cartes : chaque liste reçue (pages suivantes et bloc
        // « Autres annonces » compris) rafraîchit les trajets jamais
        // basculés ici (`TripLikesCubit.seed`).
        listenWhen: (_, curr) => curr is AnnouncementSearchLoaded,
        listener: (context, state) {
          if (state is! AnnouncementSearchLoaded) return;
          maybeRead<TripLikesCubit>(context)?.seed([
            ...state.results,
            for (final s in state.similar) s.announcement,
          ]);
        },
        builder: (context, state) {
          final raw = state is AnnouncementSearchLoaded
              ? state.results
              : <AnnouncementModel>[];
          // Les trajets de l'utilisateur restent dans le fil et sur la carte,
          // marqués « Ton trajet » (TravelerCard.isOwnAnnouncement) et sans
          // réservation : il voit qu'ils sont bien publiés et comment les
          // expéditeurs les voient (FLUTTER-43). Ils étaient masqués.
          // Le filtre d'urgence part au serveur avec la fenêtre de départ
          // (HomeSearchFilters.toAnnouncementQuery) : la liste reçue est déjà
          // filtrée et le total serveur la compte (FLUTTER-MH, FLUTTER-JG).
          final announcements = raw;

          return BlocConsumer<
            PackageRequestSearchBloc,
            PackageRequestSearchState
          >(
            listener: (ctx, prState) {
              if (prState.status == SearchStatus.loaded) {
                _rebuildPackageRequestMarkers(prState.results);
              }
            },
            builder: (ctx, prState) {
              final parcelsCarousel =
                  _isNearMeActive && _mode.isParcels && !_isMapHidden;
              final bottomCard = _buildBottomCard(
                ctx,
                announcements,
                searchLoaded: state is AnnouncementSearchLoaded,
              );
              if (bottomCard != null) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _measureBottomCard(),
                );
              }
              return Stack(
                children: [
                  Positioned.fill(
                    child: AnnouncementMapView(
                      announcements: _mode.isTrips ? announcements : const [],
                      extraMarkers: _mode.isParcels
                          ? _packageRequestMarkers
                          : const {},
                      isNearMeActive: _isNearMeActive,
                      activeRadiusKm: _nearMeRadiusKm,
                      userPosition: _userPosition,
                      currentUserId: currentUserId,
                      previewCenter: _previewCenter,
                      previewRadiusKm: _previewRadiusKm,
                      isLocating: _isLocatingNearMe,
                      onNearMeToggle: () => _isNearMeActive
                          ? _deactivateNearMe()
                          : _activateNearMe(),
                      // Le bouton de localisation se pose juste au-dessus de la
                      // pastille « Liste », et au-dessus de la carte-résumé
                      // quand elle est affichée. En mode Colis « Près de moi »,
                      // le carrousel (min 384 px) recouvre le bas : le bouton
                      // le surmonte pour rester tappable.
                      fabBottomPadding: parcelsCarousel
                          ? (MediaQuery.of(context).size.height * 0.40).clamp(
                                  384.0,
                                  470.0,
                                ) +
                                MediaQuery.of(context).padding.bottom +
                                DonySpacing.base
                          : MediaQuery.of(context).padding.bottom +
                                _kViewPillHeight +
                                DonySpacing.md +
                                (bottomCard != null
                                    ? _bottomCardHeight + DonySpacing.md
                                    : 0),
                      selectedAnnouncementId: _selectedAnnouncementId,
                      onAnnouncementSelected: (id) {
                        // Un tap sélectionne le trajet : la carte-résumé
                        // s'ouvre au-dessus de la pastille « Liste », et c'est
                        // elle qui ouvre la fiche (même pour ses propres
                        // trajets : « Votre trajet »).
                        _trackMapMarker('trip', opensCard: false);
                        setState(() => _selectedAnnouncementId = id);
                      },
                      onMapTapped: () {
                        if (_selectedAnnouncementId != null) {
                          setState(() => _selectedAnnouncementId = null);
                        }
                      },
                      fitAllSignal: _fitAllSignal,
                      onZoneEmptyChanged: (empty) {
                        if (empty != _isZoneEmpty && mounted) {
                          setState(() => _isZoneEmpty = empty);
                        }
                      },
                      onClusterTapped: (size) =>
                          _trackHome(AnalyticsEvents.homeMapMarkerTapped, {
                            'mode': _mode.name,
                            'kind': 'cluster',
                            'cluster_size': size,
                          }),
                    ),
                  ),

                  // ── Top overlay : disparaît en liste plein écran ──────────────
                  Positioned(
                    top: MediaQuery.of(context).padding.top + DonySpacing.sm,
                    left: DonySpacing.md,
                    right: DonySpacing.md,
                    child: IgnorePointer(
                      ignoring: _isMapHidden,
                      child: AnimatedOpacity(
                        opacity: _isMapHidden ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeInOut,
                        // Plein écran : la rangée favoris, recherche, « + » et
                        // cloche vit dans l'en-tête de la feuille. Elle quitte
                        // l'arbre ici pour ne pas exister deux fois (boutons,
                        // clés, lecteur d'écran).
                        child: _isMapHidden
                            ? const SizedBox.shrink()
                            : ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight:
                                      MediaQuery.sizeOf(context).height * 0.45,
                                ),
                                child: SingleChildScrollView(
                                  primary: false,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _topRow(context),
                                      const SizedBox(height: DonySpacing.sm),
                                      _modeSelector(),
                                      const SizedBox(height: DonySpacing.sm),
                                      _filterChipsRow(),
                                      // « Près de moi » actif : la puce du
                                      // rayon se pose sous les filtres, tap =
                                      // changer le rayon, croix = couper.
                                      if (_isNearMeActive) ...[
                                        const SizedBox(height: DonySpacing.sm),
                                        Center(
                                          child: _NearMeRadiusPill(
                                            key: const Key(
                                              'near-me-radius-pill',
                                            ),
                                            radiusKm: _nearMeRadiusKm ?? 25,
                                            onTap: _changeNearMeRadius,
                                            onClear: _deactivateNearMe,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),

                  // ── Liste plein écran (hors écran en vue carte) ───────────────
                  Builder(
                    builder: (sheetCtx) {
                      return DraggableScrollableSheet(
                        controller: _sheetController,
                        initialChildSize: _sheetStartsFull ? 1.0 : 0.0,
                        minChildSize: 0,
                        snap: true,
                        // Vue carte : la feuille est à hauteur 0. Elle reste
                        // construite (le contrôleur exige un défilant monté),
                        // mais hors affichage : rien n'est peint, donc aucun
                        // débordement d'une hauteur nulle.
                        builder: (ctx, scrollCtrl) => LayoutBuilder(
                          builder: (_, box) {
                            // Une hauteur nulle ferait déborder le contenu
                            // pendant la mise en page : il garde au moins
                            // [_kSheetMinContentHeight], rogné par le clip.
                            final contentHeight = math.max(
                              box.maxHeight,
                              _kSheetMinContentHeight,
                            );
                            return Offstage(
                              offstage: !_isSheetShown,
                              child: ClipRect(
                                child: OverflowBox(
                                  alignment: Alignment.topCenter,
                                  minHeight: contentHeight,
                                  maxHeight: contentHeight,
                                  child: _buildSheet(
                                    ctx,
                                    scrollCtrl,
                                    announcements,
                                    MediaQuery.of(context).padding.bottom,
                                    currentUserId: currentUserId,
                                    isKycVerified: isKycVerified,
                                    tripsFailed: state is AnnouncementError,
                                    tripsLoading: state is AnnouncementLoading,
                                    // Total serveur, toutes pages, filtre
                                    // d'urgence compris.
                                    tripsTotal:
                                        state is AnnouncementSearchLoaded
                                        ? state.displayCount
                                        : null,
                                    // Seul un chargement réussi porte le bloc :
                                    // une erreur n'en invente jamais.
                                    similarTrips:
                                        state is AnnouncementSearchLoaded
                                        ? state.similar
                                        : const [],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),

                  // ── Carte « Colis » près de moi : carrousel d'origine ─────────
                  if (parcelsCarousel)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        child: SizedBox(
                          height: (MediaQuery.of(context).size.height * 0.40)
                              .clamp(384.0, 470.0),
                          child:
                              NearMePackageRequestCarousel(
                                    items: prState.results,
                                    userPosition: _userPosition != null
                                        ? (
                                            lat: _userPosition!.latitude,
                                            lng: _userPosition!.longitude,
                                          )
                                        : null,
                                    currentUserId: currentUserId,
                                    selectedRequestId: _selectedAnnouncementId,
                                    onCardChanged: (id) => setState(
                                      () => _selectedAnnouncementId = id,
                                    ),
                                    onSwiped: _trackCarouselSwiped,
                                    onSeeAll: _showList,
                                    onTapCard: (it) {
                                      _trackCardOpened(
                                        'carousel',
                                        'package_request',
                                      );
                                      unawaited(
                                        PackageRequestPreviewBottomSheet.show(
                                          context,
                                          item: it,
                                          isOwnRequest:
                                              currentUserId != null &&
                                              it.sender.id == currentUserId,
                                        ),
                                      );
                                    },
                                    onMakeOffer: (it) =>
                                        currentUserId == null ||
                                            it.sender.id != currentUserId
                                        ? PackageRequestPreviewBottomSheet.show(
                                            context,
                                            item: it,
                                          )
                                        : null,
                                  )
                                  .animate()
                                  .fadeIn(duration: 250.ms)
                                  .slideY(
                                    begin: 0.1,
                                    curve: Curves.easeOutCubic,
                                  ),
                        ),
                      ),
                    ),

                  // ── Carte du bas : résumé du trajet touché, ou état vide ─────
                  if (bottomCard != null)
                    Positioned(
                      left: DonySpacing.md,
                      right: DonySpacing.md,
                      bottom:
                          MediaQuery.of(context).padding.bottom +
                          DonySpacing.lg +
                          _kViewPillHeight +
                          DonySpacing.md,
                      child:
                          NotificationListener<SizeChangedLayoutNotification>(
                            onNotification: (_) {
                              _measureBottomCard();
                              return true;
                            },
                            child: SizeChangedLayoutNotifier(
                              child: KeyedSubtree(
                                key: _bottomCardKey,
                                child: bottomCard,
                              ),
                            ),
                          ),
                    ),

                  // ── Scarabée de signalement (vue carte) ──────────────────────
                  //    Il vivait dans l'en-tête de la feuille repliée, qui
                  //    n'existe plus : il se pose à gauche, à la hauteur de la
                  //    pastille « Liste ».
                  if (!_isMapHidden && !parcelsCarousel)
                    Positioned(
                      left: DonySpacing.lg,
                      bottom:
                          MediaQuery.of(context).padding.bottom +
                          DonySpacing.lg,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const SizedBox.square(
                          dimension: _kViewPillHeight,
                          child: DonyFeedbackButton(key: Key('feedback-map')),
                        ),
                      ),
                    ),

                  // ── Pastille « Liste » (vue carte) ───────────────────────────
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    bottom: (!_isMapHidden && !parcelsCarousel)
                        ? MediaQuery.of(context).padding.bottom + DonySpacing.lg
                        : -80,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _HomeViewPill(
                        key: const Key('home-list-pill'),
                        iconName: 'list',
                        label: context.l10n.homeListButton,
                        onTap: _showList,
                      ),
                    ),
                  ),

                  // ── Pastille « Carte » (liste plein écran) ───────────────────
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    bottom: _isMapHidden
                        ? MediaQuery.of(context).padding.bottom + DonySpacing.lg
                        : -80,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _HomeViewPill(
                        key: const Key('home-map-pill'),
                        iconName: 'map',
                        label: context.l10n.homeMapButton,
                        onTap: _showMap,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
    if (activation == null) return scaffold;
    // Bloc passé explicitement : même instance que le provider global de
    // l'app, et l'accueil reste montable sans lui (tests, aperçus).
    return MultiBlocListener(
      listeners: [
        BlocListener<ActivationCubit, ActivationState>(
          bloc: activation,
          listenWhen: (p, c) =>
              c is ActivationLoaded &&
              searchModeForIntent(c.status.intent) != _intentMode,
          listener: (_, state) {
            final mode = searchModeForIntent(
              (state as ActivationLoaded).status.intent,
            );
            _intentMode = mode;
            _onModeChanged(mode, automatic: true);
          },
        ),
      ],
      child: scaffold,
    );
  }

  Future<double?> _showMaxWeightSheet(BuildContext ctx) async {
    double? selected = _filters.maxWeight;
    return await showModalBottomSheet<double>(
      context: ctx,
      useRootNavigator: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx2, setSt) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(DonySpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ctx2.l10n.homeMaxWeightTitle,
                  style: Theme.of(ctx2).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: DonySpacing.md),
                Wrap(
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.sm,
                  children: [5.0, 10.0, 15.0, 20.0, 30.0].map((v) {
                    final active = selected == v;
                    return ChoiceChip(
                      label: Text('≤ ${v.toInt()} kg'),
                      selected: active,
                      onSelected: (_) =>
                          setSt(() => selected = active ? null : v),
                    );
                  }).toList(),
                ),
                const SizedBox(height: DonySpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx2, selected),
                    child: Text(ctx2.l10n.commonApply),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<ParcelSize?> _showParcelSizeSheet(BuildContext ctx) async {
    return await showModalBottomSheet<ParcelSize>(
      context: ctx,
      useRootNavigator: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DonySpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sheetCtx.l10n.homeParcelSizeTitle,
                style: Theme.of(
                  sheetCtx,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: DonySpacing.md),
              ...ParcelSize.values.map(
                (s) => ListTile(
                  title: Text(s.wireName),
                  onTap: () => Navigator.pop(sheetCtx, s),
                ),
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
          ),
        ),
      ),
    );
  }

  /// Efface les filtres communs et ceux du mode courant. Ceux de l'autre mode
  /// sont préservés : ils ne sont pas comptés par `activeCountFor(_mode)`, les
  /// effacer serait une surprise invisible. Même règle que « Tout effacer »
  /// dans la feuille de filtres.
  void _resetFilters() {
    final common = _filters.copyWith(
      clearCorridor: true,
      datePreset: DonyDatePreset.none,
      clearCustomDate: true,
      urgentOnly: false,
      clearNearMe: true,
    );
    _onFiltersChanged(
      _mode.isTrips
          ? common.copyWith(
              clearMaxPricePerKg: true,
              clearWeight: true,
              gpProOnly: false,
              suitcase23Only: false,
              clearMinRating: true,
              weekendOnly: false,
              clearTransportMode: true,
              kycVerifiedOnly: false,
              clearContentType: true,
              clearUrgencyFilter: true,
            )
          : common.copyWith(
              clearMaxWeight: true,
              clearParcelSize: true,
              matchingMyTrips: false,
            ),
    );
  }

  /// Une seule rangée de chips, pilotée par le mode. Le sélecteur de mode en
  /// est le premier enfant : il défile avec elle plutôt que d'occuper une
  /// bande propre au-dessus de la carte.
  /// Sélecteur d'intention, sur sa propre ligne sous la barre de recherche,
  /// à l'écart des chips de filtre. Clé STABLE : elle ne doit pas encoder la
  /// présence du compteur, sinon l'arrivée du nombre démonte le sélecteur et
  /// emporte l'animation de 200 ms du segment actif. La clé du compteur vit
  /// dans `SearchModeSelector`, sur le compteur lui-même.
  /// Rangée du haut : favoris, recherche, « + Publier » (FLUTTER-B8), cloche.
  /// La pastille « Mon argent » vit dans l'en-tête d'Activités (FLUTTER-J3).
  ///
  /// Quatre éléments sur une ligne : sous [kHomeTopRowCompactWidth] les
  /// boutons ronds passent à 44 et les écarts à 4, et sous
  /// [kHomeTopRowTinyWidth] (iPhone SE 1re génération, 320 dp) la barre
  /// laisse tomber sa loupe pour garder de la place au trajet recherché.
  /// Rangée favoris, barre de recherche, « + » et cloche. Posée sur la carte
  /// quand la feuille n'est pas à 100 %, et en tête de la feuille quand elle y
  /// est : une seule rangée, deux emplacements, [barKey] distingue les deux
  /// barres de recherche présentes en même temps dans l'arbre.
  Widget _topRow(
    BuildContext context, {
    Key barKey = const Key('corridor-bar'),
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < kHomeTopRowCompactWidth;
        final buttonSize = compact ? 44.0 : 48.0;
        final gap = compact ? DonySpacing.xs : DonySpacing.sm;
        return Row(
          children: [
            _FavoritesButton(size: buttonSize),
            SizedBox(width: gap),
            Expanded(
              child: _CorridorBar(
                key: barKey,
                label: _corridorLabel,
                activeFilterCount: _activeFilterCount,
                onTap: () => _openComposer(context),
                compact: compact,
                showSearchIcon: width >= kHomeTopRowTinyWidth,
              ),
            ),
            SizedBox(width: gap),
            HomePublishButton(size: buttonSize),
            SizedBox(width: gap),
            _NotificationBell(size: buttonSize),
          ],
        );
      },
    );
  }

  Widget _modeSelector() {
    return SearchModeSelector(
      key: const Key('search-mode-selector'),
      mode: _mode,
      onChanged: _onModeChanged,
      otherModeCount: _otherModeCount,
    );
  }

  Widget _filterChipsRow() {
    return HomeFilterChipsRow(
      mode: _mode,
      filters: _filters,
      onNearMeClear: _deactivateNearMe,
      onUrgentToggle: _onUrgentToggle,
      onDateTap: _showDatePresetSheet,
      onDateClear: () => _onFiltersChanged(
        _filters.copyWith(
          datePreset: DonyDatePreset.none,
          clearCustomDate: true,
        ),
      ),
      onRatingTap: _showRatingSheet,
      onRatingClear: () =>
          _onFiltersChanged(_filters.copyWith(clearMinRating: true)),
      onCapacityTap: _showWeightSheet,
      onCapacityClear: () =>
          _onFiltersChanged(_filters.copyWith(clearWeight: true)),
      onPriceTap: _showPriceSheet,
      onPriceClear: () =>
          _onFiltersChanged(_filters.copyWith(clearMaxPricePerKg: true)),
      onGpProToggle: () =>
          _onFiltersChanged(_filters.copyWith(gpProOnly: !_filters.gpProOnly)),
      onSuitcase23Toggle: () => _onFiltersChanged(
        _filters.copyWith(suitcase23Only: !_filters.suitcase23Only),
      ),
      onMaxWeightTap: () async {
        final result = await _showMaxWeightSheet(context);
        if (result == null || !mounted) return;
        _onFiltersChanged(_filters.copyWith(maxWeight: result));
      },
      onMaxWeightClear: () =>
          _onFiltersChanged(_filters.copyWith(clearMaxWeight: true)),
      onParcelSizeTap: () async {
        final result = await _showParcelSizeSheet(context);
        if (result == null || !mounted) return;
        _onFiltersChanged(
          result == _filters.parcelSize
              ? _filters.copyWith(clearParcelSize: true)
              : _filters.copyWith(parcelSize: result),
        );
      },
      onParcelSizeClear: () =>
          _onFiltersChanged(_filters.copyWith(clearParcelSize: true)),
      activeTrips: _activeTrips,
      onMatchingMyTripsToggle: () =>
          _onMatchingMyTripsChanged(!_filters.matchingMyTrips, _activeTrips),
      // Une seule feuille ouverte ici, contrairement au même garde-fou déclenché
      // depuis la feuille de filtres, qui en a deux empilées.
      onMatchingMyTripsBlocked: () => unawaited(
        showNoActiveTripSheet(
          context,
          sheetsToPop: 1,
          onPublishTrip: _onPublishTripRequested,
        ),
      ),
    );
  }

  /// Bascule du filtre « Pour mes trajets » depuis la rangée de chips.
  ///
  /// La feuille de filtres a son propre chemin : elle renvoie un état complet
  /// dont la bascule se constate au retour. Ici l'action est immédiate, donc
  /// l'événement analytique est tiré sur place, avec les mêmes propriétés.
  void _onMatchingMyTripsChanged(bool active, int? trips) {
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.homeMatchingTripsFilterToggled,
        properties: {
          'active': active,
          // Nombre inconnu : propriété absente plutôt que remplie d'un zéro
          // que rien ne prouve.
          'active_trips': ?trips,
          'source': 'user',
        },
      ),
    );
    _rememberMatchingChoice(active: active);
    _onFiltersChanged(_filters.copyWith(matchingMyTrips: active));
  }

  /// Les états vides remplissent le reste de la feuille et se centrent. Comme
  /// les listes, ils s'arrêtent au-dessus de la pastille « Carte » (feuille
  /// plein écran) et de la barre flottante : sans cette marge, le bouton
  /// « Effacer les filtres » passait sous la pastille sur un téléphone.
  Widget _aboveFloatingControls(double bottomPad, Widget sliver) =>
      SliverPadding(
        padding: EdgeInsets.only(
          bottom: bottomPad + _kFloatingNavClearance + DonySpacing.xl,
        ),
        sliver: sliver,
      );

  Widget _buildSheet(
    BuildContext ctx,
    ScrollController scrollCtrl,
    List<AnnouncementModel> announcements,
    double bottomPad, {
    String? currentUserId,
    required bool isKycVerified,
    required bool tripsFailed,
    required bool tripsLoading,
    int? tripsTotal,
    List<SimilarAnnouncement> similarTrips = const [],
  }) {
    final tt = Theme.of(ctx).textTheme;
    final cs = Theme.of(ctx).colorScheme;
    final count = announcements.length;
    // Un seul nombre partout (titre, sous-titre, indication, recherche) : le
    // total serveur, ses propres trajets compris puisqu'ils sont listés avec
    // leur pastille. Le titre les retirait et la liste s'arrêtait à 20 : le
    // testeur lisait 19, 20 et 22 pour la même recherche (Sentry FLUTTER-6P,
    // FLUTTER-6Q).
    // Trajets complets listés (grisés) mais jamais comptés (FLUTTER-JH).
    final tripCount =
        tripsTotal ?? announcements.where((a) => !a.isFull).length;

    final statusBarHeight = MediaQuery.of(ctx).padding.top;

    return Container(
      key: const Key('home-sheet'),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: _isMapHidden
            ? BorderRadius.zero
            : const BorderRadius.vertical(
                top: Radius.circular(DonyRadius.sheet),
              ),
      ),
      child: Column(
        children: [
          // Padding status bar quand le sheet est en plein écran
          if (_isMapHidden) SizedBox(height: statusBarHeight),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (d) => _onHandleDrag(ctx, d),
            onVerticalDragEnd: (_) => _snapSheet(),
            child: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: DonySpacing.md),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: cs.outline,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          if (_isMapHidden) ...[
            // Plein écran : favoris, recherche, « + » et cloche passent dans
            // l'en-tête de la liste (la rangée de la carte est masquée), sans
            // le scarabée, et sans phrase « Tirer vers le bas » : le bouton
            // « Carte » flottant ramène à la carte.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                0,
                DonySpacing.lg,
                DonySpacing.sm,
              ),
              child: _topRow(ctx, barKey: const Key('corridor-bar-sheet')),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: DonySpacing.lg,
                right: DonySpacing.lg,
                bottom: DonySpacing.sm,
              ),
              child: _modeSelector(),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: DonySpacing.lg,
                right: DonySpacing.lg,
                bottom: DonySpacing.sm,
              ),
              child: _filterChipsRow(),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.lg,
              DonySpacing.xs,
              DonySpacing.lg,
              DonySpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  // L'en-tête colis suit ce qui a RÉELLEMENT été demandé au
                  // serveur (l'état du bloc), pas les filtres en cours
                  // d'édition : sinon il annoncerait « sur tes trajets » avant
                  // que la recherche filtrée soit partie.
                  child: BlocBuilder<TripsSummaryCubit, TripsSummaryState>(
                    builder: (summaryCtx, summaryState) =>
                        BlocBuilder<
                          PackageRequestSearchBloc,
                          PackageRequestSearchState
                        >(
                          builder: (headerCtx, prState) {
                            final matching = prState.matchingMyTrips == true;
                            // Inconnu reste inconnu : voir `knownActiveTrips`.
                            final trips = summaryState.knownActiveTrips;
                            // Total serveur (pas les lignes chargées : le
                            // compteur grimperait à chaque page), voir
                            // `displayCount`.
                            final parcels = prState.displayCount;
                            final subtitle = homeListSubtitle(
                              context.l10n,
                              mode: _mode,
                              trips: tripCount,
                              parcels: parcels,
                              matching: matching,
                              activeTrips: trips,
                              hasSimilar:
                                  _mode.isTrips && similarTrips.isNotEmpty,
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  key: const Key('results-header-title'),
                                  homeListTitle(
                                    context.l10n,
                                    mode: _mode,
                                    filters: _filters,
                                    trips: tripCount,
                                    parcels: parcels,
                                    matching: matching,
                                  ),
                                  style: tt.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    key: const Key('results-header-subtitle'),
                                    subtitle,
                                    // Une ligne : la feuille repliée a une
                                    // hauteur fixe, un sous-titre qui passerait
                                    // sur deux lignes à 200 % de taille de
                                    // texte ferait déborder sa colonne.
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                  ),
                ),
                if (_mode.isTrips && count > 0)
                  // Cible élargie : seul le texte (≈ 15 px de haut) captait le
                  // tap. La ligne tient déjà la hauteur du bouton de feedback
                  // voisin (kDonyMinTapTarget), le padding ne la change pas.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openComposer(ctx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DonySpacing.sm,
                        vertical: DonySpacing.sm,
                      ),
                      child: Text(
                        ctx.l10n.homeSort,
                        style: tt.labelMedium?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (!_isMapHidden) ...[
                  const SizedBox(width: DonySpacing.xs),
                  const SizedBox.square(
                    dimension: kDonyMinTapTarget,
                    child: DonyFeedbackButton(
                      key: Key('feedback-sheet-collapsed'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: cs.outline),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 600) _loadMoreResults();
                return false;
              },
              child: CustomScrollView(
                controller: scrollCtrl,
                slivers: [
                  // Guidage après KYC : rappel fixe tant qu'aucune première
                  // action n'est faite (sans croix).
                  if (_activationCubit != null)
                    BlocBuilder<ActivationCubit, ActivationState>(
                      bloc: _activationCubit,
                      builder: (context, activation) => SliverToBoxAdapter(
                        child:
                            shouldShowFirstActionCard(
                              activation,
                              isKycVerified: isKycVerified,
                            )
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  DonySpacing.base,
                                  DonySpacing.sm,
                                  DonySpacing.base,
                                  0,
                                ),
                                child: FirstActionCard(
                                  status:
                                      (activation as ActivationLoaded).status,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  if (_receptionsPrompt case final prompt?)
                    SliverToBoxAdapter(
                      child: BlocListener<AuthBloc, AuthState>(
                        listenWhen: (a, b) =>
                            a.currentUserId != b.currentUserId,
                        listener: (_, auth) => _loadReceptionsPrompt(auth),
                        child: ReceptionsPromptBanner(cubit: prompt),
                      ),
                    ),
                  if (_mode.isParcels)
                    BlocBuilder<
                      PackageRequestSearchBloc,
                      PackageRequestSearchState
                    >(
                      builder: (ctx, prState) {
                        if (prState.status == SearchStatus.loading) {
                          return SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              DonySpacing.base,
                              DonySpacing.sm,
                              DonySpacing.base,
                              DonySpacing.huge,
                            ),
                            sliver: SliverList.separated(
                              itemCount: 4,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: DonySpacing.md),
                              itemBuilder: (_, _) =>
                                  const DonyTicketCardSkeleton(),
                            ),
                          );
                        }
                        // Backend injoignable : surtout ne pas afficher « aucun
                        // résultat », qui laisserait croire que le corridor est
                        // vide. On propose un réessai explicite.
                        if (prState.status == SearchStatus.error) {
                          return _aboveFloatingControls(
                            bottomPad,
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: DonyEmptyState(
                                type: DonyEmptyStateType.error,
                                title: ctx.l10n.homeConnectionErrorTitle,
                                description: ctx.l10n.homeRequestsLoadError,
                                mascotte: DonyMascotteType.erreurLegere,
                                actionLabel: ctx.l10n.commonRetry,
                                onAction: () => ctx
                                    .read<PackageRequestSearchBloc>()
                                    .add(const SearchRefresh()),
                              ),
                            ),
                          );
                        }
                        final visibleResults = prState.results;
                        if (visibleResults.isEmpty) {
                          final hasFilters = _activeFilterCount > 0;
                          return _aboveFloatingControls(
                            bottomPad,
                            SliverFillRemaining(
                              hasScrollBody: false,
                              // L'autre mode a des résultats sur les mêmes filtres :
                              // la bascule est proposée sous le message.
                              child: _emptyWithCrossDiscovery(
                                DonyEmptyState(
                                  title: hasFilters
                                      ? ctx.l10n.homeEmptyParcelsFiltered
                                      : ctx.l10n.homeEmptyParcelsSoon,
                                  description: hasFilters
                                      ? ctx.l10n.homeEmptyParcelsFilteredHint
                                      : ctx.l10n.homeEmptyParcelsSoonHint,
                                  mascotte: DonyMascotteType.aucunResultat,
                                  mascotteSize: DonyMascotteSize.md,
                                  padding: const EdgeInsets.all(DonySpacing.lg),
                                  actionLabel: hasFilters
                                      ? ctx.l10n.commonClearFilters
                                      : null,
                                  onAction: hasFilters ? _resetFilters : null,
                                ),
                              ),
                            ),
                          );
                        }
                        return SliverMainAxisGroup(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                DonySpacing.base,
                                DonySpacing.sm,
                                DonySpacing.base,
                                bottomPad +
                                    DonySpacing.huge +
                                    _kFloatingNavClearance,
                              ),
                              sliver: SliverList.separated(
                                itemCount: visibleResults.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: DonySpacing.md),
                                itemBuilder: (_, i) {
                                  final pr = visibleResults[i];
                                  final isOwn =
                                      currentUserId != null &&
                                      pr.sender.id == currentUserId;
                                  return PackageRequestListCard(
                                    item: pr,
                                    index: i,
                                    compact: true,
                                    isOwnRequest: isOwn,
                                    showFavorite: _isTraveler && !isOwn,
                                    onTap: () async {
                                      _trackCardOpened(
                                        'list',
                                        'package_request',
                                      );
                                      await PackageRequestPreviewBottomSheet.show(
                                        ctx,
                                        item: pr,
                                        isOwnRequest: isOwn,
                                      );
                                      if (ctx.mounted) {
                                        ctx
                                            .read<PackageRequestSearchBloc>()
                                            .add(const SearchRefresh());
                                      }
                                    },
                                    onMakeOffer: isOwn
                                        ? null
                                        : () =>
                                              PackageRequestPreviewBottomSheet.show(
                                                ctx,
                                                item: pr,
                                              ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    )
                  else if (tripsLoading && count == 0)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        DonySpacing.base,
                        DonySpacing.sm,
                        DonySpacing.base,
                        DonySpacing.huge,
                      ),
                      sliver: SliverList.separated(
                        itemCount: 4,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: DonySpacing.md),
                        itemBuilder: (_, _) => const DonyTripCardSkeleton(),
                      ),
                    )
                  // Backend injoignable : « aucun voyageur » serait un mensonge.
                  else if (tripsFailed && count == 0)
                    _aboveFloatingControls(
                      bottomPad,
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: DonyEmptyState(
                          type: DonyEmptyStateType.error,
                          title: ctx.l10n.homeConnectionErrorTitle,
                          description: ctx.l10n.homeTripsLoadError,
                          mascotte: DonyMascotteType.erreurLegere,
                          actionLabel: ctx.l10n.commonRetry,
                          onAction: _dispatchSearch,
                        ),
                      ),
                    )
                  // Zéro trajet exact mais des trajets proches : le bloc
                  // « Autres annonces » remplace l'état vide pleine page, qui
                  // dirait à tort qu'il n'y a rien sur ce trajet.
                  else if (count == 0 && similarTrips.isEmpty)
                    _aboveFloatingControls(
                      bottomPad,
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _emptyWithCrossDiscovery(
                          DonyEmptyState(
                            title: _isNearMeActive
                                ? ctx.l10n.homeEmptyTravelersNearby
                                : _activeFilterCount > 0
                                ? ctx.l10n.homeEmptyTravelersFiltered
                                : ctx.l10n.homeEmptyTravelersRoute,
                            description: _isNearMeActive
                                ? ctx.l10n.homeEmptyNearbyHint
                                : _activeFilterCount > 0
                                ? ctx.l10n.homeEmptyTravelersFilteredHint
                                : ctx.l10n.homeEmptyTravelersRouteHint,
                            mascotte: DonyMascotteType.aucunResultat,
                            mascotteSize: DonyMascotteSize.md,
                            padding: const EdgeInsets.all(DonySpacing.lg),
                            actionLabel:
                                !_isNearMeActive && _activeFilterCount > 0
                                ? ctx.l10n.commonClearFilters
                                : null,
                            onAction: !_isNearMeActive && _activeFilterCount > 0
                                ? _resetFilters
                                : null,
                          ),
                        ),
                      ),
                    )
                  else
                    BlocBuilder<BidBloc, BidState>(
                      buildWhen: (prev, curr) =>
                          curr is BidListLoaded || prev is BidListLoaded,
                      builder: (context, bidState) {
                        final myActiveBidsByAnnouncement = bidState
                            .existingTripBidsByAnnouncement();
                        final listBottom =
                            bottomPad +
                            DonySpacing.huge +
                            _kFloatingNavClearance;
                        final l = context.l10n;
                        return SliverMainAxisGroup(
                          slivers: [
                            if (count > 0)
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  DonySpacing.base,
                                  DonySpacing.sm,
                                  DonySpacing.base,
                                  // Le bloc suivant porte la marge du bas.
                                  similarTrips.isEmpty ? listBottom : 0,
                                ),
                                sliver: SliverList.separated(
                                  itemCount: count,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: DonySpacing.md),
                                  itemBuilder: (context, i) => _buildTripCard(
                                    context,
                                    announcements[i],
                                    i,
                                    myActiveBidsByAnnouncement,
                                  ),
                                ),
                              ),
                            SimilarTripsSection(
                              items: similarTrips,
                              onClearFilters:
                                  count == 0 &&
                                      !_isNearMeActive &&
                                      _activeFilterCount > 0
                                  ? _resetFilters
                                  : null,
                              padding: EdgeInsets.fromLTRB(
                                DonySpacing.base,
                                count > 0 ? DonySpacing.xl : DonySpacing.base,
                                DonySpacing.base,
                                listBottom,
                              ),
                              cardBuilder: (item, i) => _buildTripCard(
                                context,
                                item.announcement,
                                i,
                                myActiveBidsByAnnouncement,
                                // Jamais de carte sans explication.
                                unmetReasons: item.unmet.isEmpty
                                    ? [l.unmetGeneric]
                                    : [
                                        for (final c in item.unmet)
                                          unmetCriterionLabel(
                                            l,
                                            c,
                                            localeName: l.localeName,
                                          ),
                                      ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Carte d'un trajet de la liste des résultats, exact ou proche : mêmes
  /// actions dans les deux cas (ouverture, favori, offre déjà déposée). Seules
  /// les [unmetReasons] distinguent une carte du bloc « Autres annonces ».
  /// Carte posée au-dessus de la pastille « Liste » : résumé du trajet touché
  /// sur la carte, ou message quand « Près de moi » ou la zone visible ne
  /// contient rien. Null quand il n'y a rien à dire.
  Widget? _buildBottomCard(
    BuildContext ctx,
    List<AnnouncementModel> announcements, {
    required bool searchLoaded,
  }) {
    if (_isMapHidden || !_mode.isTrips) return null;
    final selectedId = _selectedAnnouncementId;
    final selected = selectedId == null
        ? null
        : announcements.where((a) => a.id == selectedId).firstOrNull;
    if (selected != null) {
      final bids = ctx.read<BidBloc>().state.existingTripBidsByAnnouncement();
      return _MapBottomCard(
        key: const Key('map-trip-summary'),
        onClose: () => setState(() => _selectedAnnouncementId = null),
        child: _buildTripCard(ctx, selected, 0, bids, source: 'map'),
      );
    }
    if (_isNearMeActive && searchLoaded && announcements.isEmpty) {
      final l = ctx.l10n;
      final next = _nextNearMeRadiusKm;
      return _MapBottomCard(
        key: const Key('map-near-me-empty'),
        title: l.listingNoTravelersNearbyTitle,
        message: l.listingNoTravelersNearbyDesc,
        primaryLabel: next == null ? null : l.homeNearMeWiden(next),
        onPrimary: _widenNearMeRadius,
        secondaryLabel: l.homeNearMeDisable,
        onSecondary: _deactivateNearMe,
      );
    }
    if (_isZoneEmpty && announcements.isNotEmpty) {
      final l = ctx.l10n;
      return _MapBottomCard(
        key: const Key('map-zone-empty'),
        title: l.homeMapNoTripsInZoneTitle,
        message: l.homeMapNoTripsInZoneHint,
        primaryLabel: l.homeMapSeeAllTrips,
        onPrimary: () => setState(() {
          _isZoneEmpty = false;
          _fitAllSignal++;
        }),
      );
    }
    return null;
  }

  Widget _buildTripCard(
    BuildContext context,
    AnnouncementModel a,
    int index,
    Map<String, BidModel> myActiveBidsByAnnouncement, {
    List<String> unmetReasons = const [],
    String source = 'list',
  }) {
    final currentUserId = context.read<AuthBloc>().state.currentUserId;
    final isOwn = currentUserId != null && a.travelerId == currentUserId;
    final badge = _isNearMeActive
        ? buildDistanceBadge(
            a,
            _userPosition != null
                ? (lat: _userPosition!.latitude, lng: _userPosition!.longitude)
                : null,
          )
        : null;
    final existingBid = myActiveBidsByAnnouncement[a.id];
    // Ouverture du trajet de la carte : un voyageur sur son trajet, une offre déjà
    // déposée, ou la feuille du trajet. Partagée par un toucher sur la carte et sur
    // sa propre date dans le bandeau d'une série.
    void openThisTrip() {
      _trackCardOpened(source, 'trip');
      if (isOwn) {
        unawaited(() async {
          final changed = await context.push<bool>(
            '/announcements/${a.id}/trip',
            extra: a,
          );
          if ((changed ?? false) && context.mounted) {
            _dispatchSearch();
          }
        }());
      } else if (existingBid != null) {
        unawaited(() async {
          await context.push(
            existingTripBidRoute(existingBid),
            extra: existingBid,
          );
          if (!context.mounted) {
            return;
          }
          context.read<BidBloc>().add(
            const BidMyListAutoRefreshRequested(force: true),
          );
        }());
      } else {
        showTravelerAnnouncementSheet(context, announcement: a);
      }
    }

    _trackSeriesCardShown(a);
    return TravelerCard(
      announcement: a,
      index: index,
      // Liste de l'onglet Rechercher : carte compacte, plus d'annonces à
      // l'écran. Le carrousel « Près de moi » garde la carte d'origine.
      compact: true,
      isOwnAnnouncement: isOwn,
      distanceBadge: badge,
      existingBidStatus: existingBid?.status,
      unmetReasons: unmetReasons,
      // cœur, partage et signet en pied de carte, liste comme carte.
      showActions: true,
      onTap: openThisTrip,
      onSeriesDateTap: (id) => unawaited(
        _openSeriesDate(
          context,
          id,
          isOwn: isOwn,
          bids: myActiveBidsByAnnouncement,
        ),
      ),
      onSeriesMoreTap: () => unawaited(
        _openSeriesDatesSheet(
          context,
          a,
          onOwnDate: openThisTrip,
          isOwn: isOwn,
          bids: myActiveBidsByAnnouncement,
        ),
      ),
    );
  }

  /// Autre date d'une série de trajets récurrents : le détail se charge au
  /// toucher (la carte ne porte que son identifiant), puis la feuille du trajet
  /// s'ouvre comme pour la carte. Une offre déjà déposée sur cette date ouvre
  /// l'offre, un trajet à soi ouvre son écran.
  Future<void> _openSeriesDate(
    BuildContext context,
    String announcementId, {
    required bool isOwn,
    required Map<String, BidModel> bids,
  }) async {
    _trackCardOpened('list', 'trip_series_date');
    final existingBid = bids[announcementId];
    if (existingBid != null && !isOwn) {
      await context.push(existingTripBidRoute(existingBid), extra: existingBid);
      if (context.mounted) {
        context.read<BidBloc>().add(
          const BidMyListAutoRefreshRequested(force: true),
        );
      }
      return;
    }
    try {
      final detail = await getIt<AnnouncementRepository>()
          .getAnnouncementDetail(announcementId);
      if (!context.mounted) return;
      if (isOwn) {
        final changed = await context.push<bool>(
          '/announcements/$announcementId/trip',
          extra: detail,
        );
        if ((changed ?? false) && context.mounted) {
          _dispatchSearch();
        }
        return;
      }
      await showTravelerAnnouncementSheet(
        context,
        announcement: detail,
        fromDetail: true,
      );
    } on Object {
      if (context.mounted) {
        DonySnackbar.show(context, message: context.l10n.seriesDateOpenError);
      }
    }
  }

  /// Pastille « +N » : feuille de toutes les dates de la série. Choisir la date
  /// de la carte rouvre la carte, une autre date ouvre ce trajet.
  Future<void> _openSeriesDatesSheet(
    BuildContext context,
    AnnouncementModel a, {
    required VoidCallback onOwnDate,
    required bool isOwn,
    required Map<String, BidModel> bids,
  }) async {
    _trackHome(AnalyticsEvents.homeSeriesDatesOpened, {
      'count': a.otherDates.length,
      'source': 'more_chip',
      'mode': _mode.name,
    });
    final name =
        a.traveler?.travelerName(context.l10n) ??
        context.l10n.tripTravelerFallbackName;
    final picked = await showSeriesDatesSheet(
      context,
      announcement: a,
      travelerName: name,
    );
    if (picked == null || !context.mounted) return;
    if (picked == a.id) {
      onOwnDate();
      return;
    }
    await _openSeriesDate(context, picked, isOwn: isOwn, bids: bids);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// MAP SENDER — sub-widgets
// ══════════════════════════════════════════════════════════════════════════════

// ── _CorridorBar ──────────────────────────────────────────────────────────────

class _CorridorBar extends StatelessWidget {
  const _CorridorBar({
    super.key,
    required this.label,
    required this.activeFilterCount,
    required this.onTap,
    this.compact = false,
    this.showSearchIcon = true,
  });

  final String label;
  final int activeFilterCount;
  final VoidCallback onTap;

  /// Rangée du haut serrée (petit écran) : marges intérieures réduites.
  final bool compact;

  /// Loupe en tête de barre, retirée sur les écrans les plus étroits.
  final bool showSearchIcon;

  bool get _hasActive => activeFilterCount > 0;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.full),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: EdgeInsets.only(
          left: compact ? DonySpacing.md : DonySpacing.base,
          // Compact : 6 = (48 - 36) / 2, la pastille des filtres devient
          // concentrique à la pilule au lieu de flotter à 16 du bord.
          right: compact ? 6 : DonySpacing.base,
        ),
        child: Row(
          children: [
            if (showSearchIcon) ...[
              DonyIcon('search', size: 18, color: cs.onSurfaceVariant),
              const SizedBox(width: DonySpacing.sm),
            ],
            Expanded(
              child: Text(
                label,
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _hasActive
                        ? cs.primary
                        : Theme.of(context).scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: DonyIcon(
                    'sliders-horizontal',
                    size: 18,
                    color: _hasActive ? cs.surface : cs.onSurface,
                  ),
                ),
                if (_hasActive)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: DonySpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: cs.error,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(DonyRadius.sm),
                        ),
                      ),
                      child: Text(
                        '$activeFilterCount',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DonyColors.white,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── _CrossDiscoveryTile ───────────────────────────────────────────────────────

/// Tuile de découverte croisée affichée sous l'état vide : elle nomme ce que
/// l'autre mode contient sur le corridor courant, et un tap y bascule en
/// conservant corridor et date.
///
/// Reprend le style des cartes de l'écran : bordure `cs.primary`, fond
/// `cs.primaryContainer`, chevron à droite.
class _CrossDiscoveryTile extends StatelessWidget {
  const _CrossDiscoveryTile({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(DonyRadius.card);

    return Material(
      color: cs.primaryContainer,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: cs.primary),
          ),
          child: Container(
            // Cible tactile confortable : jamais sous 44 pt (HIG).
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.base,
              vertical: DonySpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Icon(Icons.chevron_right_rounded, size: 20, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── _HomeCarteFab ─────────────────────────────────────────────────────────────

/// Hauteur minimale donnée au contenu de la feuille de résultats, même quand
/// la feuille est repliée à 0 (vue carte).
const double _kSheetMinContentHeight = 420;

/// Hauteur de la pastille « Liste » / « Carte » : le bouton de localisation et
/// la carte du bas se calent dessus.
const double _kViewPillHeight = 44;

/// Pastille sombre qui fait passer de la carte à la liste, et inversement,
/// toujours au même endroit.
class _HomeViewPill extends StatelessWidget {
  const _HomeViewPill({
    super.key,
    required this.iconName,
    required this.label,
    required this.onTap,
  });

  final String iconName;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: _kViewPillHeight,
        padding: const EdgeInsets.symmetric(horizontal: DonySpacing.lg),
        decoration: BoxDecoration(
          color: cs.onSurface,
          borderRadius: BorderRadius.circular(DonyRadius.full),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon(iconName, size: 16, color: cs.surface),
            const SizedBox(width: DonySpacing.xs),
            Text(
              label,
              style: tt.labelMedium?.copyWith(
                color: cs.surface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte posée sur la carte, au-dessus de la pastille « Liste » : résumé d'un
/// trajet (avec une croix pour le refermer) ou message d'état vide avec ses
/// boutons.
class _MapBottomCard extends StatelessWidget {
  const _MapBottomCard({
    super.key,
    this.child,
    this.onClose,
    this.title,
    this.message,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  /// Contenu d'un résumé de trajet ; sinon le message d'état vide.
  final Widget? child;
  final VoidCallback? onClose;
  final String? title;
  final String? message;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final body =
        child ??
        Padding(
          padding: const EdgeInsets.all(DonySpacing.base),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title ?? '',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: DonySpacing.xxs),
              Text(
                message ?? '',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              if (primaryLabel != null && onPrimary != null) ...[
                const SizedBox(height: DonySpacing.md),
                DonyButton(label: primaryLabel!, onPressed: onPrimary),
              ],
              if (secondaryLabel != null && onSecondary != null)
                TextButton(
                  onPressed: onSecondary,
                  child: Text(secondaryLabel!),
                ),
            ],
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          body,
          if (onClose != null)
            Positioned(
              top: 0,
              right: 0,
              child: Semantics(
                button: true,
                label: context.l10n.homeMapSummaryClose,
                child: GestureDetector(
                  key: const Key('map-summary-close'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: SizedBox.square(
                    dimension: kDonyMinTapTarget,
                    child: Center(
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest,
                          shape: BoxShape.circle,
                        ),
                        child: DonyIcon('x', size: 12, color: cs.onSurface),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── _NearMeRadiusPill ─────────────────────────────────────────────────────────

/// Affichée quand « Près de moi » est actif. Montre le rayon courant et rouvre
/// le slider au tap — pour ajuster le rayon sans désactiver le filtre.
class _NearMeRadiusPill extends StatelessWidget {
  const _NearMeRadiusPill({
    super.key,
    required this.radiusKm,
    required this.onTap,
    required this.onClear,
  });

  final double radiusKm;
  final VoidCallback onTap;

  /// Croix de la puce : coupe le filtre « Près de moi ».
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.full),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(DonyRadius.full),
            ),
            child: Padding(
              padding: const EdgeInsets.only(
                left: DonySpacing.base,
                right: DonySpacing.xs,
              ),
              child: SizedBox(
                height: 36,
                child: Center(
                  child: Text(
                    context.l10n.homeRadiusKm(radiusKm.round()),
                    style: tt.labelLarge?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: context.l10n.homeNearMeDisable,
            child: InkWell(
              key: const Key('near-me-radius-clear'),
              onTap: onClear,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(DonyRadius.full),
              ),
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: ExcludeSemantics(
                    child: DonyIcon('x', size: 14, color: cs.primary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _DatePresetSheet ──────────────────────────────────────────────────────────

class _DatePresetSheet extends StatefulWidget {
  const _DatePresetSheet({
    required this.currentPreset,
    required this.customStart,
    required this.customEnd,
  });

  final DonyDatePreset currentPreset;

  /// Période choisie au calendrier : début, et fin incluse (`null` = un jour).
  final DateTime? customStart;
  final DateTime? customEnd;

  @override
  State<_DatePresetSheet> createState() => _DatePresetSheetState();
}

class _DatePresetSheetState extends State<_DatePresetSheet> {
  late DonyDatePreset _selected;
  late DateTime? _customStart;
  late DateTime? _customEnd;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentPreset;
    _customStart = widget.customStart;
    _customEnd = widget.customEnd;
  }

  Future<void> _pickCustomPeriod() async {
    final picked = await showSearchPeriodPicker(
      context,
      start: _customStart,
      end: _customEnd,
    );
    if (picked != null && mounted) {
      setState(() {
        _selected = DonyDatePreset.custom;
        _customStart = picked.start;
        _customEnd = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        0,
        DonySpacing.lg,
        bottomPad + DonySpacing.base,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: DonySpacing.md),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(
            context.l10n.homeDepartureDateTitle,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.md),
          _PresetOption(
            label: context.l10n.commonDateToday,
            isSelected: _selected == DonyDatePreset.today,
            onTap: () => setState(() => _selected = DonyDatePreset.today),
          ),
          _PresetOption(
            label: context.l10n.commonDateThisWeek,
            isSelected: _selected == DonyDatePreset.thisWeek,
            onTap: () => setState(() => _selected = DonyDatePreset.thisWeek),
          ),
          _PresetOption(
            label: context.l10n.commonDateThisMonthLong,
            isSelected: _selected == DonyDatePreset.thisMonth,
            onTap: () => setState(() => _selected = DonyDatePreset.thisMonth),
          ),
          _PresetOption(
            label: _selected == DonyDatePreset.custom && _customStart != null
                ? formatSearchPeriod(
                    _customStart!,
                    _customEnd,
                    context.l10n.localeName,
                    withWeekday: true,
                  )
                : context.l10n.homeChoosePeriod,
            isSelected: _selected == DonyDatePreset.custom,
            onTap: _pickCustomPeriod,
          ),
          const SizedBox(height: DonySpacing.lg),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop((
                    preset: DonyDatePreset.none,
                    start: null as DateTime?,
                    end: null as DateTime?,
                  )),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(DonyRadius.button),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n.commonClear,
                        style: tt.labelLarge?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: DonyButton(
                  label: context.l10n.commonApply,
                  onPressed: () => Navigator.of(context).pop((
                    preset: _selected,
                    start: _customStart,
                    end: _customEnd,
                  )),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── _PresetOption ─────────────────────────────────────────────────────────────

class _PresetOption extends StatelessWidget {
  const _PresetOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.base,
          vertical: DonySpacing.md,
        ),
        margin: const EdgeInsets.only(bottom: DonySpacing.xs),
        decoration: BoxDecoration(
          color: isSelected ? cs.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(DonyRadius.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: tt.bodyMedium?.copyWith(
                  color: isSelected ? cs.primary : cs.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (isSelected) DonyIcon('check', size: 18, color: cs.primary),
          ],
        ),
      ),
    );
  }
}

// ── _RatingFilterSheet ────────────────────────────────────────────────────────

class _RatingFilterSheet extends StatefulWidget {
  const _RatingFilterSheet({this.currentRating});
  final double? currentRating;

  @override
  State<_RatingFilterSheet> createState() => _RatingFilterSheetState();
}

class _RatingFilterSheetState extends State<_RatingFilterSheet> {
  double? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentRating;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    const ratings = [4.0, 4.5, 4.7, 5.0];
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        0,
        DonySpacing.lg,
        bottomPad + DonySpacing.base,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: DonySpacing.md),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(
            context.l10n.homeMinRatingTitle,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.md),
          for (final r in ratings)
            _PresetOption(
              label: r == 5.0
                  ? context.l10n.homeRatingOnlyFive
                  : context.l10n.homeRatingAndUp(r.toStringAsFixed(1)),
              isSelected: _selected == r,
              onTap: () => setState(() => _selected = r),
            ),
          const SizedBox(height: DonySpacing.lg),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(-1.0),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(DonyRadius.button),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n.commonClear,
                        style: tt.labelLarge?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: DonyButton(
                  label: context.l10n.commonApply,
                  onPressed: () => Navigator.of(context).pop(_selected ?? -1.0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── _WeightRangeSheet ─────────────────────────────────────────────────────────

class _WeightRangeSheet extends StatefulWidget {
  const _WeightRangeSheet({this.currentMin, this.currentMax});
  final double? currentMin;
  final double? currentMax;

  @override
  State<_WeightRangeSheet> createState() => _WeightRangeSheetState();
}

class _WeightRangeSheetState extends State<_WeightRangeSheet> {
  static const double _kMin = kCapacitySliderMinKg;
  static const double _kMax = kCapacitySliderMaxKg;

  late double _min;
  late double _max;

  @override
  void initState() {
    super.initState();
    // Une borne posée ailleurs (phrase du composeur) peut sortir du curseur :
    // on la ramène dans ses bornes, un RangeSlider hors bornes plante.
    _min = (widget.currentMin ?? _kMin).clamp(_kMin, _kMax).toDouble();
    _max = (widget.currentMax ?? _kMax).clamp(_min, _kMax).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        0,
        DonySpacing.lg,
        bottomPad + DonySpacing.base,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: DonySpacing.md),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(
            context.l10n.homeWeightCapacityTitle,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.xl),
          Center(
            child: Text(
              _max >= _kMax
                  ? '${_min.toInt()} – '
                        '${context.l10n.homeWeightSliderMaxOpen(_kMax.toInt())}'
                  : '${_min.toInt()} – ${_max.toInt()} kg',
              style: tt.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.primary,
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: cs.primary,
              thumbColor: cs.primary,
              overlayColor: cs.primaryContainer,
              inactiveTrackColor: cs.outline,
            ),
            child: RangeSlider(
              values: RangeValues(_min, _max),
              min: _kMin,
              max: _kMax,
              divisions: (_kMax - _kMin).toInt(),
              onChanged: (v) => setState(() {
                _min = v.start;
                _max = v.end;
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '1 kg',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  context.l10n.homeWeightSliderMaxOpen(_kMax.toInt()),
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.lg),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      Navigator.of(context).pop((min: null, max: null)),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(DonyRadius.button),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n.commonClear,
                        style: tt.labelLarge?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: DonyButton(
                  label: context.l10n.commonApply,
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(capacityBoundsFromSlider(_min, _max)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── _PriceFilterSheet ─────────────────────────────────────────────────────────

class _PriceFilterSheet extends StatefulWidget {
  const _PriceFilterSheet({this.currentMaxPrice});
  final double? currentMaxPrice;

  @override
  State<_PriceFilterSheet> createState() => _PriceFilterSheetState();
}

class _PriceFilterSheetState extends State<_PriceFilterSheet> {
  static const double _kMin = 3.0;
  static const double _kMax = 25.0;

  late double _maxPrice;

  @override
  void initState() {
    super.initState();
    _maxPrice = widget.currentMaxPrice ?? _kMax;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final isAtMax = _maxPrice >= _kMax;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        0,
        DonySpacing.lg,
        bottomPad + DonySpacing.base,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: DonySpacing.md),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(
            context.l10n.homeMaxPriceTitle,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.xl),
          Center(
            child: Text(
              isAtMax
                  ? context.l10n.homeAnyPrice
                  : '≤ ${formatPriceActive(_maxPrice)}/kg',
              style: tt.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: isAtMax ? cs.onSurfaceVariant : cs.primary,
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: cs.primary,
              thumbColor: cs.primary,
              overlayColor: cs.primaryContainer,
              inactiveTrackColor: cs.outline,
            ),
            child: Slider(
              value: _maxPrice,
              min: _kMin,
              max: _kMax,
              divisions: (_kMax - _kMin).toInt(),
              onChanged: (v) => setState(() => _maxPrice = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${formatPriceActive(3)}/kg',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  '${formatPriceActive(25)}/kg',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.lg),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(-1.0),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(DonyRadius.button),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n.commonClear,
                        style: tt.labelLarge?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: DonyButton(
                  label: context.l10n.commonApply,
                  onPressed: () =>
                      Navigator.of(context).pop(isAtMax ? -1.0 : _maxPrice),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── _FavoritesButton ──────────────────────────────────────────────────────────

/// Bouton cœur en haut à gauche de l'overlay accueil (à gauche de la barre de
/// recherche). Même style que [_NotificationBell] : cercle 48×48, fond
/// [ColorScheme.surface], shadow `Colors.black @10% blur 12 offset(0,3)`.
/// Icône signet, remplie [DonyColors.primary] si des favoris existent.
/// Pastille de comptage rouge conservée (convention de badge).
/// Navigue vers `/favoris` au tap via GoRouter.
class _FavoritesButton extends StatelessWidget {
  const _FavoritesButton({this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavoriteIdsCubit, FavoriteIdsState>(
      buildWhen: (prev, next) => prev.count != next.count,
      builder: (context, state) {
        final cs = Theme.of(context).colorScheme;
        final count = state.count;
        return TourAnchor(
          step: TourStep.favorites,
          child: GestureDetector(
            key: const Key('favorites-button'),
            // Les favoris sont accessibles à un visiteur : c'est le seul
            // contenu qu'une session invitée peut conserver (backend et
            // routeur les autorisent déjà — `GuestAccessGuard.isPublicGuestPath`).
            onTap: () => context.push('/favoris'),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    count > 0 ? Icons.bookmark : Icons.bookmark_border,
                    size: 22,
                    color: count > 0 ? DonyColors.primary : cs.onSurfaceVariant,
                  ),
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      key: const Key('favorites-badge'),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: DonyColors.favorite,
                        borderRadius: BorderRadius.circular(DonyRadius.full),
                      ),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DonyColors.white,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── _NotificationBell ─────────────────────────────────────────────────────────

class _NotificationBell extends StatelessWidget {
  const _NotificationBell({this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationBloc, NotificationState>(
      buildWhen: (prev, next) {
        final prevCount = prev is NotificationLoaded ? prev.unreadCount : 0;
        final nextCount = next is NotificationLoaded ? next.unreadCount : 0;
        return prevCount != nextCount;
      },
      builder: (context, state) {
        final cs = Theme.of(context).colorScheme;
        final unreadCount = state is NotificationLoaded ? state.unreadCount : 0;
        return GestureDetector(
          onTap: () {
            // Session Firebase, pas AuthBloc : le profil peut ne pas être
            // chargé (AuthLoading, AuthError) chez un utilisateur bien
            // connecté, qui voyait alors « Connexion requise » (FLUTTER-7X).
            if (!getIt<FirebaseSessionProbe>().hasRealSession) {
              AuthRequiredSheet.show(context);
              return;
            }
            showNotificationBottomSheet(context);
          },
          behavior: HitTestBehavior.opaque,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: cs.surface,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: DonyIcon(
                  'bell',
                  size: 22,
                  color: unreadCount > 0 ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    key: const Key('notification-badge'),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: DonyColors.error,
                      borderRadius: BorderRadius.circular(DonyRadius.full),
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: DonyColors.white,
                        height: 1.6,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
