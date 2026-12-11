import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/trip_arrival_events_service.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/announcement_payload.dart';
import 'package:dony/features/matching/data/models/announcement_search_page.dart';
import 'package:dony/features/matching/data/models/similar_announcement.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/traveler_status/data/publishing_eligibility.dart';
import 'package:dony/features/video_modal/data/models/video_modal_corridor.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnnouncementBloc extends Bloc<AnnouncementEvent, AnnouncementState> {
  final AnnouncementRepository _repository;
  final AnalyticsService _analytics;

  /// Prévient les écrans déjà ouverts qu'un trajet vient d'être marqué
  /// arrivé (FLUTTER-D6). Facultatif : absent dans les tests unitaires.
  final TripArrivalEventsService? _tripArrivalEvents;
  final ScanLocator? _locator;

  /// Consentement mémorisé du voyageur au partage de position. Par défaut
  /// refusé : sans réponse explicite, aucune position n'est jointe.
  final bool Function() _sharingGranted;

  static bool _neverShared() => false;

  AnnouncementBloc(
    this._repository,
    this._analytics, {
    TripArrivalEventsService? tripArrivalEvents,
    ScanLocator? locator,
    bool Function()? sharingGranted,
  }) : _tripArrivalEvents = tripArrivalEvents,
       _locator = locator,
       _sharingGranted = sharingGranted ?? _neverShared,
       super(AnnouncementInitial()) {
    on<AnnouncementCreateRequested>(_onCreateRequested);
    on<AnnouncementTripCreateRequested>(_onTripCreateRequested);
    on<AnnouncementPublishRequested>(_onPublishRequested);
    on<AnnouncementUnpublishRequested>(_onUnpublishRequested);
    on<AnnouncementHideRequested>(_onHideRequested);
    on<AnnouncementShowRequested>(_onShowRequested);
    on<AnnouncementListRequested>(_onListRequested);
    on<AnnouncementDetailRequested>(_onDetailRequested);
    on<AnnouncementUpdateRequested>(_onUpdateRequested);
    on<AnnouncementDeleteRequested>(_onDeleteRequested);
    on<AnnouncementSearchRequested>(_onSearchRequested);
    on<AnnouncementSearchMoreRequested>(_onSearchMoreRequested);
    on<AnnouncementTripMarkArrivedRequested>(_onTripMarkArrivedRequested);
    on<AnnouncementRescheduleRequested>(_onRescheduleRequested);
    on<AnnouncementArrivalInstructionsUpdateRequested>(
      _onArrivalInstructionsUpdateRequested,
    );
  }

  Future<void> _onCreateRequested(
    AnnouncementCreateRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    // Anti double-soumission : on ignore les events empilés tant qu'une création
    // est déjà en cours. Sans cette garde, taper « Publier » plusieurs fois avant
    // que le bouton ne se désactive (le state Loading n'arrive qu'à la frame
    // suivante) envoyait 2-3 POST /announcements en rafale.
    if (state is AnnouncementLoading) return;
    // Une création par formulaire : le bloc est créé par route, et une fois le
    // trajet créé le formulaire se ferme. Pendant la fermeture, le formulaire
    // reste visible un instant sous l'écran de succès, et un second envoi
    // retomberait sur le trajet déjà créé.
    if (state is AnnouncementCreated) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await _repository.createAnnouncement(
        idempotencyKey: event.idempotencyKey,
        departureCity: event.departureCity,
        arrivalCity: event.arrivalCity,
        departureCountryCode: event.departureCountryCode,
        arrivalCountryCode: event.arrivalCountryCode,
        departureDate: event.departureDate,
        departureTime: event.departureTime,
        arrivalTime: event.arrivalTime,
        arrivalDate: event.arrivalDate,
        pickupAddress: event.pickupAddress,
        deliveryAddress: event.deliveryAddress,
        availableKg: event.availableKg,
        pricePerKg: event.pricePerKg,
        transportMode: event.transportMode,
        stops: event.stops,
        description: event.description,
        acceptedContentTypes: event.acceptedContentTypes,
        refusedTypes: event.refusedTypes,
        acceptedPaymentMethods: event.acceptedPaymentMethods,
        capacityUnit: event.capacityUnit,
        pricingMode: event.pricingMode,
        handoverDeadline: event.handoverDeadline,
        negotiable: event.negotiable,
        saveAsDraft: event.saveAsDraft,
        currency: event.currency,
        departureStoreId: event.departureStoreId,
        arrivalStoreId: event.arrivalStoreId,
        carrierId: event.carrierId,
      );
      emit(AnnouncementCreated(announcement));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.announcementCreated,
          properties: {
            'corridor': '${event.departureCity}→${event.arrivalCity}',
            'available_kg': event.availableKg,
            'price_per_kg': event.pricePerKg,
            'is_draft': event.saveAsDraft,
            'from_ai': event.fromAi,
            if (event.analyticsFlow case final flow?) 'flow': flow,
            'currency': announcement.currency,
            'transport_mode': event.transportMode.name,
            'negotiable': event.negotiable,
            'payment_methods': event.acceptedPaymentMethods,
            'pricing_mode': event.pricingMode,
            if (event.stops != null) 'stops': event.stops!.name,
            // Trajet de société seulement : la mesure d'un trajet ordinaire
            // garde exactement ses propriétés d'avant.
            if (event.departureStoreId != null) 'departure_store': true,
            if (event.arrivalStoreId != null) 'arrival_store': true,
            if (event.carrierId != null) 'with_carrier': true,
          },
        ),
      );
    } catch (e) {
      // Le datasource laisse remonter le DioException brut (dont `.error` porte la
      // ForbiddenException posée par l'interceptor). On déballe AVANT de router :
      // sinon `pro-limit-reached` tombait dans le cas générique et l'utilisateur
      // ne voyait qu'un vague « Action non autorisée » au lieu de l'invite PRO.
      final error = unwrapDioError(e);
      _logTripFailed('create', error, isDraft: event.saveAsDraft);
      if (error is ForbiddenException && error.code == 'draft-limit-reached') {
        emit(AnnouncementDraftLimitReached(error));
      } else if (error is ForbiddenException &&
          error.code == 'pro-limit-reached') {
        emit(AnnouncementProLimitReached(error));
      } else if (_publishingBlock(error) case final reason?) {
        emit(AnnouncementPublishingBlocked(error, reason));
      } else {
        emit(AnnouncementError(error));
      }
    }
  }

  /// 403 d'une publication refusée par la limite mensuelle de trajets :
  /// `traveler-status-required` (limite atteinte, aucune réponse Particulier ou
  /// GP Pro), `monthly-limit-reached` (particulier) ou `gp-pro-pending`
  /// (demande GP Pro en cours d'examen). `null` pour toute autre erreur.
  static PublishingReason? _publishingBlock(AppException error) =>
      error is ForbiddenException
      ? PublishingReason.fromErrorCode(error.code)
      : null;

  /// Création, publication ou modification d'un trajet refusée : le tunnel
  /// « bloqué par la limite de brouillons, le KYC ou l'offre PRO » était
  /// invisible. Propriétés `action` (`create`, `create_group`, `publish`,
  /// `update`), `error_code` (`unknown` sans code métier) et `is_draft`
  /// quand il s'applique.
  void _logTripFailed(String action, AppException error, {bool? isDraft}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.announcementSubmitFailed,
        properties: {
          'action': action,
          'error_code': error.code ?? 'unknown',
          'is_draft': ?isDraft,
        },
      ),
    );
  }

  Future<void> _onPublishRequested(
    AnnouncementPublishRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    // Anti double-soumission (cf. _onCreateRequested).
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await _repository.publishAnnouncement(event.id);
      emit(AnnouncementPublished(announcement));
      // Brouillon → publié : seul `success_screen_viewed` le couvrait.
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.announcementPublished,
          properties: {
            'announcement_id': announcement.id,
            'currency': announcement.currency,
          },
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      _logTripFailed('publish', error);
      if (error is ForbiddenException && error.code == 'kyc-not-verified') {
        emit(AnnouncementKycRequired(error));
      } else if (error is ForbiddenException &&
          error.code == 'pro-limit-reached') {
        emit(AnnouncementProLimitReached(error));
      } else if (error.code == 'departure-date-passed') {
        emit(AnnouncementDepartureDatePassed(error));
      } else if (_publishingBlock(error) case final reason?) {
        emit(AnnouncementPublishingBlocked(error, reason));
      } else {
        emit(AnnouncementError(error));
      }
    }
  }

  Future<void> _onUnpublishRequested(
    AnnouncementUnpublishRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await _repository.unpublishAnnouncement(event.id);
      emit(AnnouncementUpdated(announcement));
    } catch (e) {
      emit(AnnouncementError(unwrapDioError(e)));
    }
  }

  Future<void> _onHideRequested(
    AnnouncementHideRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await _repository.hideAnnouncement(event.id);
      unawaited(_analytics.logEvent(AnalyticsEvents.tripHidden));
      emit(AnnouncementUpdated(announcement));
    } catch (e) {
      emit(AnnouncementError(unwrapDioError(e)));
    }
  }

  Future<void> _onShowRequested(
    AnnouncementShowRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await _repository.showAnnouncement(event.id);
      unawaited(_analytics.logEvent(AnalyticsEvents.tripShown));
      emit(AnnouncementUpdated(announcement));
    } catch (e) {
      emit(AnnouncementError(unwrapDioError(e)));
    }
  }

  Future<void> _onListRequested(
    AnnouncementListRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    // Anti-course : cet event a plusieurs déclencheurs (retour au premier
    // plan, changement d'onglet, pull-to-refresh, bouton « Réessayer »...).
    // Sans cette garde, deux appels concurrents émettaient chacun leur
    // résultat — celui qui répondait en DERNIER l'emportait, pas forcément
    // le plus récent déclenché, ce qui pouvait afficher une erreur périmée
    // par-dessus des données fraîches (ou l'inverse) selon la latence
    // réseau du moment. Même principe que _onCreateRequested ci-dessus.
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final result = await _repository.getMyAnnouncements();
      emit(
        AnnouncementListLoaded(
          result.announcements,
          totalElements: result.totalElements,
        ),
      );
    } catch (e) {
      emit(AnnouncementError(unwrapDioError(e)));
    }
  }

  Future<void> _onDetailRequested(
    AnnouncementDetailRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    if (!event.silent) emit(AnnouncementLoading());
    try {
      final announcement = await _repository.getAnnouncementDetail(event.id);
      emit(AnnouncementDetailLoaded(announcement));
    } catch (e) {
      // Relecture silencieuse en échec : le trajet affiché reste.
      if (event.silent) return;
      final wrapped = unwrapDioError(e);
      if (wrapped is NotFoundException) {
        emit(AnnouncementNotFound());
      } else {
        emit(AnnouncementError(wrapped));
      }
    }
  }

  Future<void> _onSearchRequested(
    AnnouncementSearchRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    final current = state;
    if (current is AnnouncementSearchLoaded) {
      emit(
        AnnouncementSearchLoaded(
          current.results,
          isReloading: true,
          similar: current.similar,
        ),
      );
    } else {
      emit(AnnouncementLoading());
    }
    try {
      _lastSearch = event;
      final result = await _fetchSearchPage(event, page: 0);
      final similar = _withoutExact(result.similar, result.content);
      emit(
        AnnouncementSearchLoaded(
          result.content,
          totalElements: result.totalElements,
          bookableElements: result.bookableElements,
          similar: similar,
        ),
      );
      _notifySearchMoment(event, count: _searchCount(result));
      if (similar.isNotEmpty) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.searchSimilarShown,
            properties: {
              'similar_count': similar.length,
              'exact_count': result.content.length,
            },
          ),
        );
      }
    } catch (e, stacktrace) {
      if (kDebugMode) debugPrint('=== SEARCH ERROR ===');
      if (kDebugMode) debugPrint(e.toString());
      if (kDebugMode) debugPrint(stacktrace.toString());
      emit(
        AnnouncementError(
          unwrapDioError(e),
          previousResults: current is AnnouncementSearchLoaded
              ? current.results
              : null,
        ),
      );
    }
  }

  /// Trajets réservables d'une première page, sinon le total serveur.
  static int _searchCount(AnnouncementSearchPage page) =>
      page.bookableElements ?? page.totalElements;

  /// Moment d'action « recherche sans résultat » ou « peu de résultats » :
  /// seulement pour une vraie recherche (au moins une ville saisie), jamais
  /// pour la liste par défaut de l'accueil. Un seul moment par recherche.
  void _notifySearchMoment(
    AnnouncementSearchRequested event, {
    required int count,
  }) {
    final from = event.departureCity?.trim() ?? '';
    final to = event.arrivalCity?.trim() ?? '';
    if (from.isEmpty && to.isEmpty) return;
    VideoModalMoments.notify(
      VideoModalMoment.search(
        kind: VideoModalSearchKind.trip,
        resultCount: count,
        corridor: VideoModalMomentCorridor(fromCity: from, toCity: to),
      ),
    );
  }

  /// Dernière recherche lancée : la page suivante reprend ses critères.
  AnnouncementSearchRequested? _lastSearch;

  Future<AnnouncementSearchPage> _fetchSearchPage(
    AnnouncementSearchRequested event, {
    required int page,
  }) {
    return _repository.searchAnnouncementsPage(
      departureCity: event.departureCity,
      arrivalCity: event.arrivalCity,
      departureDateFrom: event.departureDateFrom,
      departureDateTo: event.departureDateTo,
      minAvailableKg: event.minAvailableKg,
      maxAvailableKg: event.maxAvailableKg,
      maxPricePerKg: event.maxPricePerKg,
      gpProOnly: event.gpProOnly,
      minRating: event.minRating,
      weekendOnly: event.weekendOnly,
      transportMode: event.transportMode,
      kycVerifiedOnly: event.kycVerifiedOnly,
      contentType: event.contentType,
      userLat: event.userLat,
      userLng: event.userLng,
      radiusKm: event.radiusKm,
      sortBy: event.sortBy,
      sortDir: event.sortDir,
      urgent: event.urgent,
      maxStops: event.maxStops,
      paymentMethods: event.paymentMethods,
      page: page,
      // FLUTTER-JH : les trajets complets restent visibles, grisés, après
      // les réservables (« Me prévenir si de la place se libère »).
      includeFull: true,
    );
  }

  Future<void> _onSearchMoreRequested(
    AnnouncementSearchMoreRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    final current = state;
    final search = _lastSearch;
    if (search == null ||
        current is! AnnouncementSearchLoaded ||
        current.isLoadingMore ||
        current.isReloading ||
        !current.hasMore) {
      return;
    }
    emit(
      AnnouncementSearchLoaded(
        current.results,
        totalElements: current.totalElements,
        bookableElements: current.bookableElements,
        page: current.page,
        isLoadingMore: true,
        similar: current.similar,
      ),
    );
    try {
      final next = await _fetchSearchPage(search, page: current.page + 1);
      // Une recherche relancée entre-temps a remplacé la liste : on jette.
      if (!identical(search, _lastSearch)) return;
      final known = {for (final a in current.results) a.id};
      final fresh = next.content.where((a) => !known.contains(a.id)).toList();
      final merged = [...current.results, ...fresh];
      // Page sans aucune annonce nouvelle (le mode score du back sert des
      // pages vides au-delà de son plafond de candidats alors que
      // totalElements reste élevé) : on arrête de paginer.
      final exhausted = fresh.isEmpty;
      emit(
        AnnouncementSearchLoaded(
          merged,
          totalElements: exhausted ? merged.length : next.totalElements,
          bookableElements: next.bookableElements,
          page: next.page,
          // Le back n'envoie les autres annonces qu'à la page 0 : on garde
          // celles de la première page, sans les rejouer, en retirant ce qui
          // est devenu un résultat exact.
          similar: _withoutExact(current.similar, merged),
        ),
      );
    } catch (_) {
      // La liste déjà chargée reste ; le prochain défilement réessaiera.
      if (!identical(search, _lastSearch)) return;
      emit(
        AnnouncementSearchLoaded(
          current.results,
          totalElements: current.totalElements,
          bookableElements: current.bookableElements,
          page: current.page,
          similar: current.similar,
        ),
      );
    }
  }

  /// Un trajet exact l'emporte sur sa version « autre annonce ».
  List<SimilarAnnouncement> _withoutExact(
    List<SimilarAnnouncement> similar,
    List<AnnouncementModel> exact,
  ) {
    if (similar.isEmpty) return similar;
    final ids = {for (final a in exact) a.id};
    return similar.where((s) => !ids.contains(s.announcement.id)).toList();
  }

  Future<void> _onDeleteRequested(
    AnnouncementDeleteRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    emit(AnnouncementLoading());
    try {
      await _repository.deleteAnnouncement(event.id);
      // Étapes suivantes du voyage (FLUTTER-4D) : au mieux, sans annuler
      // l'étape principale déjà supprimée si l'une d'elles est refusée.
      var followingFailed = 0;
      for (final id in event.followingLegIds) {
        try {
          await _repository.deleteAnnouncement(id);
        } catch (_) {
          followingFailed++;
        }
      }
      emit(AnnouncementDeleted(followingFailed: followingFailed));
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 409) {
        emit(AnnouncementDeleteBlockedByAcceptedBid(event.id));
      } else {
        emit(AnnouncementError(unwrapDioError(e)));
      }
    }
  }

  Future<void> _onTripCreateRequested(
    AnnouncementTripCreateRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    // Mêmes gardes que la création simple (double soumission, formulaire
    // déjà créé).
    if (state is AnnouncementLoading || state is AnnouncementCreated) return;
    emit(AnnouncementLoading());
    try {
      final legs = await _repository.createTrip(
        buildTripPayloads(event.first, event.legs),
        idempotencyKey: event.idempotencyKey,
      );
      if (legs.isEmpty) {
        _logTripFailed(
          'create_group',
          const NetworkException('', code: 'unsupported'),
        );
        emit(AnnouncementTripUnsupported());
        return;
      }
      emit(AnnouncementTripCreated(legs));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripGroupCreated,
          properties: {
            'leg_count': legs.length,
            'corridor': [
              event.first.departureCity,
              ...legs.map((l) => l.arrivalCity),
            ].join('→'),
            'is_draft': event.first.saveAsDraft,
            'from_ai': event.first.fromAi,
            // Voyage publié dans plusieurs devises (FLUTTER-HP).
            'currency_count': {
              event.first.currency ?? '',
              ...event.legs.map(
                (l) => l.currency ?? event.first.currency ?? '',
              ),
            }.length,
          },
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      _logTripFailed('create_group', error, isDraft: event.first.saveAsDraft);
      // Backend antérieur à FLUTTER-4D : la route n'existe pas (404), ou
      // `/announcements/{id}` capte « trips » en identifiant (405).
      if (error is NotFoundException ||
          (error is NetworkException && error.code == '405')) {
        emit(AnnouncementTripUnsupported());
      } else if (error is ForbiddenException &&
          error.code == 'draft-limit-reached') {
        emit(AnnouncementDraftLimitReached(error));
      } else if (error is ForbiddenException &&
          error.code == 'pro-limit-reached') {
        emit(AnnouncementProLimitReached(error));
      } else if (_publishingBlock(error) case final reason?) {
        emit(AnnouncementPublishingBlocked(error, reason));
      } else {
        emit(AnnouncementError(error));
      }
    }
  }

  Future<void> _onUpdateRequested(
    AnnouncementUpdateRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    // Anti double-soumission (cf. _onCreateRequested) : même bouton, même risque.
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await _repository.updateAnnouncement(
        id: event.id,
        departureCity: event.departureCity,
        arrivalCity: event.arrivalCity,
        departureCountryCode: event.departureCountryCode,
        arrivalCountryCode: event.arrivalCountryCode,
        departureDate: event.departureDate,
        departureTime: event.departureTime,
        arrivalTime: event.arrivalTime,
        arrivalDate: event.arrivalDate,
        pickupAddress: event.pickupAddress,
        deliveryAddress: event.deliveryAddress,
        availableKg: event.availableKg,
        pricePerKg: event.pricePerKg,
        transportMode: event.transportMode,
        stops: event.stops,
        description: event.description,
        acceptedContentTypes: event.acceptedContentTypes,
        refusedTypes: event.refusedTypes,
        acceptedPaymentMethods: event.acceptedPaymentMethods,
        capacityUnit: event.capacityUnit,
        pricingMode: event.pricingMode,
        handoverDeadline: event.handoverDeadline,
        negotiable: event.negotiable,
        currency: event.currency,
        stores: event.stores,
      );
      emit(AnnouncementUpdated(announcement));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.announcementUpdated,
          properties: {
            'announcement_id': announcement.id,
            'currency': announcement.currency,
          },
        ),
      );
    } catch (e) {
      final unwrapped = unwrapDioError(e);
      _logTripFailed('update', unwrapped);
      if (unwrapped.code == 'currency-locked') {
        // Une demande est arrivée entre l'ouverture du formulaire et
        // l'enregistrement (FLUTTER-KV) : code propre au trajet, le
        // `currency-locked` du catalogue parle du portefeuille.
        emit(
          AnnouncementError(
            const ConflictException(
              'Trip currency locked', // i18n-ignore
              code: 'announcement/currency-locked',
            ),
          ),
        );
      } else if (_storeLockCodes.contains(unwrapped.code)) {
        // Magasin figé (un colis y est passé) : son propre message, et le
        // formulaire verrouille ce côté. Avant le 409 générique, qui le
        // masquerait sous « Modification impossible ».
        emit(AnnouncementError(unwrapped));
      } else if (e is DioException && e.response?.statusCode == 409) {
        emit(
          AnnouncementError(
            const ConflictException(
              // Message technique jamais affiché : ErrorCatalog.lookup résout
              // l'affichage sur le code announcement-update-blocked.
              'Modification impossible : des colis sont déjà acceptés pour ce trajet', // i18n-ignore
              code: 'announcement-update-blocked',
            ),
          ),
        );
      } else {
        emit(AnnouncementError(unwrapped));
      }
    }
  }

  /// Position approximative jointe à « Arrivé » : seulement si le voyageur a
  /// consenti, jamais de demande de permission, jamais bloquante (la demande
  /// d'arrivée part dans tous les cas, avec ou sans position).
  Future<({double lat, double lon})?> _arrivalPosition() async {
    final locator = _locator;
    if (locator == null || !_sharingGranted()) return null;
    final p = await quickPositionIfGranted(locator);
    return p == null ? null : (lat: p.lat, lon: p.lon);
  }

  Future<void> _onTripMarkArrivedRequested(
    AnnouncementTripMarkArrivedRequested event,
    Emitter<AnnouncementState> emit,
  ) => _runArrivalAction(
    emit,
    action: () async => _repository.markTripArrived(
      announcementId: event.announcementId,
      arrivalInstructions: event.arrivalInstructions,
      position: await _arrivalPosition(),
    ),
    onSuccess: (announcement) {
      _tripArrivalEvents?.notifyArrived(event.announcementId);
      return AnnouncementTripArrived(announcement);
    },
    analyticsEvent: AnalyticsEvents.tripMarkedArrived,
  );

  Future<void> _onArrivalInstructionsUpdateRequested(
    AnnouncementArrivalInstructionsUpdateRequested event,
    Emitter<AnnouncementState> emit,
  ) => _runArrivalAction(
    emit,
    action: () => _repository.updateArrivalInstructions(
      announcementId: event.announcementId,
      arrivalInstructions: event.arrivalInstructions,
    ),
    onSuccess: AnnouncementArrivalInstructionsUpdated.new,
    analyticsEvent: AnalyticsEvents.arrivalInstructionsUpdated,
  );

  Future<void> _runArrivalAction(
    Emitter<AnnouncementState> emit, {
    required Future<AnnouncementModel> Function() action,
    required AnnouncementState Function(AnnouncementModel) onSuccess,
    required String analyticsEvent,
  }) async {
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final announcement = await action();
      emit(onSuccess(announcement));
      unawaited(_analytics.logEvent(analyticsEvent));
    } catch (e) {
      emit(AnnouncementError(unwrapDioError(e)));
    }
  }

  Future<void> _onRescheduleRequested(
    AnnouncementRescheduleRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    if (state is AnnouncementLoading) return;
    emit(AnnouncementLoading());
    try {
      final result = await _repository.rescheduleTrip(
        announcementId: event.announcementId,
        departureDate: event.departureDate,
        departureTime: event.departureTime,
        arrivalDate: event.arrivalDate,
        arrivalTime: event.arrivalTime,
        handoverDeadline: event.handoverDeadline,
        reason: event.reason,
        note: event.note,
      );
      final announcement = await _repository.getAnnouncementDetail(
        event.announcementId,
      );
      emit(AnnouncementRescheduled(announcement, result));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripRescheduled,
          properties: {'reason': event.reason.wire},
        ),
      );
    } catch (e) {
      emit(AnnouncementError(unwrapDioError(e)));
    }
  }
}

/// Refus d'un changement de magasin sur un côté déjà figé (409 du back,
/// `TripStoreSelection.forUpdate`).
const _storeLockCodes = {'departure-store-locked', 'arrival-store-locked'};

/// Corps des étapes d'un voyage (FLUTTER-4D), dans l'ordre du voyage.
///
/// Chaque étape ajoutée part de la ville et de l'adresse d'arrivée de la
/// précédente, et reprend du premier trajet ce qu'elle ne redéfinit pas. Sa
/// date limite de dépôt garde le même délai avant le départ que celle du
/// premier trajet.
@visibleForTesting
List<AnnouncementPayload> buildTripPayloads(
  AnnouncementCreateRequested first,
  List<TripLegDraft> legs,
) {
  final firstDeparture = _departureAt(first.departureDate, first.departureTime);
  var lead = firstDeparture.difference(first.handoverDeadline);
  if (lead.isNegative) lead = Duration.zero;

  final payloads = <AnnouncementPayload>[
    AnnouncementPayload(
      departureCity: first.departureCity,
      arrivalCity: first.arrivalCity,
      departureCountryCode: first.departureCountryCode,
      arrivalCountryCode: first.arrivalCountryCode,
      departureDate: first.departureDate,
      departureTime: first.departureTime,
      arrivalTime: first.arrivalTime,
      arrivalDate: first.arrivalDate,
      pickupAddress: first.pickupAddress,
      deliveryAddress: first.deliveryAddress,
      availableKg: first.availableKg,
      pricePerKg: first.pricePerKg,
      transportMode: first.transportMode,
      stops: first.stops,
      description: first.description,
      acceptedContentTypes: first.acceptedContentTypes,
      refusedTypes: first.refusedTypes,
      acceptedPaymentMethods: first.acceptedPaymentMethods,
      capacityUnit: first.capacityUnit,
      pricingMode: first.pricingMode,
      handoverDeadline: first.handoverDeadline,
      negotiable: first.negotiable,
      saveAsDraft: first.saveAsDraft,
      currency: first.currency,
      // Magasins : ceux des adresses de ce premier trajet seulement. Le
      // voyageur du trajet vaut pour toutes les étapes (le back le recopie).
      departureStoreId: first.departureStoreId,
      arrivalStoreId: first.arrivalStoreId,
      carrierId: first.carrierId,
    ),
  ];
  var fromCity = first.arrivalCity;
  var fromCountry = first.arrivalCountryCode;
  var fromAddress = first.deliveryAddress;
  final firstCurrency = SupportedCurrency.fromCodeOrDefault(first.currency);
  for (final leg in legs) {
    final legCurrency = TripLegCurrency.of(leg, firstCurrency);
    payloads.add(
      AnnouncementPayload(
        departureCity: fromCity,
        arrivalCity: leg.arrivalCity,
        departureCountryCode: fromCountry,
        arrivalCountryCode: leg.arrivalCountryCode,
        departureDate: leg.departureDate,
        departureTime: leg.departureTime,
        pickupAddress: fromAddress,
        deliveryAddress: leg.deliveryAddress,
        availableKg: leg.availableKg,
        // Grille seule (MIXED) : l'étape garde le prix au kilo du premier
        // trajet, seulement dans la même devise. Jamais de conversion
        // silencieuse : 8 €/kg ne deviennent pas 8 F CFA/kg (FLUTTER-HP).
        pricePerKg:
            leg.pricePerKg ??
            (legCurrency.code == firstCurrency.code ? first.pricePerKg : 0),
        transportMode: first.transportMode,
        // Escales propres à chaque étape (FLUTTER-GE) : une correspondance
        // directe peut suivre un vol avec escale.
        stops: leg.stops,
        description: first.description,
        acceptedContentTypes: first.acceptedContentTypes,
        refusedTypes: first.refusedTypes,
        // Moyens de paiement cohérents avec la devise de l'étape : pas de
        // carte en zone CFA, pas de mobile money ailleurs (FLUTTER-HP).
        acceptedPaymentMethods:
            leg.acceptedPaymentMethods ??
            TripLegCurrency.restrictPaymentMethods(
              first.acceptedPaymentMethods,
              legCurrency,
            ),
        capacityUnit: first.capacityUnit,
        pricingMode: first.pricingMode,
        handoverDeadline: leg.departureAt.subtract(lead),
        negotiable: first.negotiable,
        saveAsDraft: first.saveAsDraft,
        // Devise propre à l'étape (FLUTTER-HP), celle du premier trajet à
        // défaut.
        currency: leg.currency ?? first.currency,
      ),
    );
    fromCity = leg.arrivalCity;
    fromCountry = leg.arrivalCountryCode;
    fromAddress = leg.deliveryAddress;
  }
  return payloads;
}

DateTime _departureAt(DateTime date, String? time) {
  final parts = (time ?? '00:00').split(':');
  return DateTime(
    date.year,
    date.month,
    date.day,
    int.tryParse(parts[0]) ?? 0,
    parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
  );
}
