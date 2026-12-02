import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/bloc/store_recipient_notify.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Passage au guichet d'un magasin (spec §6).
enum StorePassage {
  /// Passage 1 : l'expéditeur dépose le colis au magasin de départ.
  departureReceive('DEPART', 'departure_receive', 0),

  /// Passage 2 : le magasin de départ remet le colis au voyageur.
  handover('TRANSIT', 'handover', 1),

  /// Passage 3 : le voyageur dépose le colis au magasin d'arrivée.
  arrivalReceive('STORE_ARRIVAL', 'arrival_receive', 2),

  /// Passage 4 : le magasin d'arrivée livre le destinataire, avec son code
  /// (`confirm-delivery`, écran « Livrer le colis »). Jamais en file.
  deliver('ARRIVEE', 'deliver', 3);

  const StorePassage(this.step, this.analyticsName, this.stepIndex);

  /// Étape envoyée au back (`POST /tracking/events`).
  final String step;
  final String analyticsName;

  /// Étape en cours dans la frise « Au départ / En route / Arrivé / Livré ».
  final int stepIndex;
}

enum StoreScanStatus {
  idle,
  searching,

  /// Passage trouvé : écran « Colis reçu » ou « Remettre ce colis ».
  ready,

  /// Colis déjà au magasin (rejeu 200 d'une réception) : maquette 28.
  alreadyReceived,

  /// Rejeu 200 d'une remise au voyageur (TRANSIT) : « Déjà remis ».
  alreadyHandedOver,

  /// Colis déjà livré au destinataire (ARRIVEE lue) : rien à faire.
  alreadyDelivered,

  /// Colis reçu au magasin d'arrivée, destinataire sans compte : « Prévenir
  /// par WhatsApp » (maquette 18).
  notifyRecipient,

  /// 403 `wrong-store` : maquette 29.
  wrongStore,

  /// 403 `storekeeper-kyc-required` : vérifier son identité.
  kycRequired,
  notFound,

  /// Sans réseau, colis absent de la liste déjà lue.
  offline,
  failure,
}

class StoreScanState extends Equatable {
  const StoreScanState({
    this.status = StoreScanStatus.idle,
    this.bidId,
    this.number,
    this.parcel,
    this.passage,
    this.method,
    this.actorName,
    this.receivedAt,
    this.expectedStoreName,
    this.currentStoreName,
    this.error,
    this.noticeId = 0,
  });

  final StoreScanStatus status;
  final String? bidId;

  /// Numéro saisi (nettoyé) ou rendu par l'envoi.
  final String? number;

  /// Ligne de « Colis du magasin » quand le colis y figure.
  final StoreParcelModel? parcel;
  final StorePassage? passage;
  final ScanMethod? method;

  /// Auteur d'une arrivée au magasin, prénom et initiale (rejeu 200).
  final String? actorName;
  final DateTime? receivedAt;

  /// Magasin attendu d'un refus `wrong-store`.
  final String? expectedStoreName;

  /// Magasin du magasinier (« Vous êtes à », « Magasin »).
  final String? currentStoreName;
  final AppException? error;

  /// Incrémenté quand l'envoi d'un passage appelle un écran de plus
  /// (« Colis déjà reçu », « Mauvais magasin », identité) : l'onglet n'écoute
  /// que ce compteur.
  final int noticeId;

  /// Numéro à afficher : celui de la liste, sinon celui saisi ou envoyé.
  String get label => parcel?.trackingNumber.isNotEmpty == true
      ? parcel!.trackingNumber
      : (number ?? '');

  /// « Remettre les {n} colis » : le back a donné le trajet et le nombre de
  /// ses colis au magasin.
  bool get canBatch =>
      passage == StorePassage.handover &&
      (parcel?.announcementId?.isNotEmpty ?? false) &&
      batchCount > 1;

  int get batchCount => parcel?.tripParcelCount ?? 0;

  StoreScanState _notice({
    required StoreScanStatus status,
    String? bidId,
    String? number,
    StoreParcelModel? parcel,
    String? actorName,
    DateTime? receivedAt,
    String? expectedStoreName,
    String? currentStoreName,
  }) => StoreScanState(
    status: status,
    bidId: bidId,
    number: number,
    parcel: parcel,
    actorName: actorName,
    receivedAt: receivedAt,
    expectedStoreName: expectedStoreName,
    currentStoreName: currentStoreName,
    noticeId: noticeId + 1,
  );

  @override
  List<Object?> get props => [
    status,
    bidId,
    number,
    parcel,
    passage,
    method,
    actorName,
    receivedAt,
    expectedStoreName,
    currentStoreName,
    error,
    noticeId,
  ];
}

/// Geste confirmé au guichet, prêt à être programmé dans la file de l'onglet
/// Suivi ([SuiviValidationCubit] : 10 s pour « Annuler », file Hive avec
/// `offlineTimestamp` sans réseau).
class StorePassageRequest {
  const StorePassageRequest({
    required this.bidId,
    required this.passage,
    required this.label,
    required this.method,
    this.trackingNumber,
    this.announcementId,
    this.batchCount = 0,
  });

  final String bidId;
  final StorePassage passage;
  final String label;
  final ScanMethod method;
  final String? trackingNumber;

  /// Lot du trajet (« Remettre les {n} colis ») quand non nul.
  final String? announcementId;
  final int batchCount;

  bool get isBatch => announcementId != null;

  /// Programme le geste. [batchLabel] : texte du bandeau d'un lot
  /// (« 5 colis »). Rend l'identifiant de la validation, `null` si elle
  /// attend déjà.
  int? scheduleOn(
    SuiviValidationCubit validations, {
    required String Function(int count) batchLabel,
  }) {
    final trip = announcementId;
    if (trip != null) {
      return validations.scheduleBatch(
        announcementId: trip,
        kind: QueueEntryKind.handoverBatch,
        label: batchLabel(batchCount),
      );
    }
    // Remise au magasin de départ saisie à la main : le back exige le
    // numéro (seul l'expéditeur l'a), comme pour le voyageur.
    final number =
        passage == StorePassage.departureReceive &&
            method == ScanMethod.manual &&
            (trackingNumber?.isNotEmpty ?? false)
        ? trackingNumber
        : null;
    return validations.schedule(
      bidId: bidId,
      step: passage.step,
      parcelLabel: label,
      method: method,
      trackingNumber: number,
      atStore: true,
    );
  }
}

/// Colis scanné ou saisi par un magasinier dans l'onglet Suivi de son
/// magasin : trouve le colis et le passage à faire, puis lit l'issue de
/// l'envoi (rejeu 200, `wrong-store`, identité).
///
/// L'app ne connaît pas `TrackingActorPolicy` : elle déduit le passage du
/// côté du magasin (liste « À recevoir » : colis accepté = passage 1, colis
/// remis côté départ = passage 2, remis ou en route côté arrivée = passage
/// 3), sinon des étapes du colis, et laisse le back refuser. Jamais de téléphone ni de nom complet ; analytics sans
/// numéro ni identifiant.
class StoreScanCubit extends Cubit<StoreScanState> {
  StoreScanCubit(
    this._stores,
    this._tracking,
    this._analytics,
    this.storeId, {
    ContactLinkLauncher? launcher,
  }) : _launcher = launcher ?? ContactLinkLauncher(),
       super(const StoreScanState());

  final StoreWorkRepository _stores;
  final TrackingRepository _tracking;
  final AnalyticsService _analytics;
  final ContactLinkLauncher _launcher;
  final String storeId;

  /// Colis lus d'un coup pour retrouver un QR hors de la page affichée.
  static const lookupPageSize = 100;

  int _call = 0;
  String? _storeName;

  /// Cherche le colis [bidId] (QR) ou [number] (saisi), d'abord dans [known]
  /// (liste déjà lue, utile hors ligne), puis dans la liste du magasin, puis
  /// dans ses étapes.
  Future<void> lookUp({
    String? bidId,
    String? number,
    required ScanMethod method,
    List<StoreParcelModel> known = const [],
  }) async {
    final wanted = number == null ? null : normalizeNumber(number);
    final id = bidId?.trim() ?? '';
    if (id.isEmpty && (wanted?.isEmpty ?? true)) return;
    final call = ++_call;
    emit(
      StoreScanState(
        status: StoreScanStatus.searching,
        bidId: id.isEmpty ? null : id,
        number: wanted,
        method: method,
        currentStoreName: state.currentStoreName,
        noticeId: state.noticeId,
      ),
    );

    var parcel = _match(known, id, wanted);
    var offline = false;
    if (parcel == null) {
      try {
        parcel = await _findInList(id, wanted);
      } on StoresUnavailableException {
        parcel = null;
      } catch (e) {
        final error = unwrapDioError(e);
        if (!_isNetwork(error)) {
          if (call != _call) return;
          return _failed(error, method);
        }
        offline = true;
      }
    }
    if (call != _call || isClosed) return;

    final parcelId = parcel?.bidId ?? (id.isEmpty ? null : id);
    if (parcelId == null || parcelId.isEmpty) {
      return _unknown(
        offline ? StoreScanStatus.offline : StoreScanStatus.notFound,
        method,
        wanted,
      );
    }

    final fromList = parcel == null ? null : passageOf(parcel);
    if (fromList != null) {
      return _ready(parcel!, parcelId, fromList, method, source: 'list');
    }

    List<TrackingEventModel> events;
    try {
      events = await _tracking.getEvents(parcelId);
    } catch (e) {
      if (call != _call || isClosed) return;
      final error = unwrapDioError(e);
      if (_isNetwork(error)) {
        return _unknown(StoreScanStatus.offline, method, wanted);
      }
      return _failed(error, method);
    }
    if (call != _call || isClosed) return;

    StoreScanState base() => StoreScanState(
      status: StoreScanStatus.ready,
      bidId: parcelId,
      number: wanted ?? parcel?.trackingNumber,
      parcel: parcel,
      method: method,
      currentStoreName: state.currentStoreName,
      noticeId: state.noticeId,
    );
    // Déjà livré : rien à faire. Reçu au magasin d'arrivée (ou colis
    // arrivé) sans livraison : le passage 4 attend, jamais « Colis déjà
    // reçu » pour un colis à livrer.
    final delivered = _last(events, 'ARRIVEE');
    if (delivered != null) {
      _log(AnalyticsEvents.storeParcelIdentified, {
        'method': method.name,
        'passage': 'already_delivered',
        'source': 'steps',
      });
      final storeName = await _currentStoreName();
      if (call != _call || isClosed) return;
      final b = base();
      emit(
        StoreScanState(
          status: StoreScanStatus.alreadyDelivered,
          bidId: b.bidId,
          number: b.number,
          parcel: parcel,
          method: method,
          actorName: delivered.actorName,
          receivedAt: delivered.scannedAt,
          currentStoreName: storeName,
          noticeId: state.noticeId,
        ),
      );
      return;
    }
    final passage =
        _last(events, 'STORE_ARRIVAL') != null || parcel?.status == 'ARRIVED'
        ? StorePassage.deliver
        : _last(events, 'TRANSIT') != null
        ? StorePassage.arrivalReceive
        : _last(events, 'DEPART') != null
        ? StorePassage.handover
        : StorePassage.departureReceive;
    _identified(passage, method, source: 'steps');
    final b = base();
    emit(
      StoreScanState(
        status: StoreScanStatus.ready,
        bidId: b.bidId,
        number: b.number,
        parcel: parcel,
        passage: passage,
        method: method,
        currentStoreName: state.currentStoreName,
        noticeId: state.noticeId,
      ),
    );
  }

  /// Passage d'une ligne de la liste du magasin, `null` s'il faut lire les
  /// étapes (colis arrivé, côté inconnu).
  static StorePassage? passageOf(StoreParcelModel parcel) {
    if (parcel.status == 'ACCEPTED') return StorePassage.departureReceive;
    // Reçu au départ, à remettre au voyageur : sans lire les étapes.
    if (parcel.isToHandOver) return StorePassage.handover;
    if (parcel.isArrivalSide &&
        (parcel.status == 'HANDED_OVER' || parcel.status == 'IN_TRANSIT')) {
      return StorePassage.arrivalReceive;
    }
    // Ligne « À livrer » : le destinataire vient chercher son colis.
    if (parcel.isArrivalSide && parcel.status == 'ARRIVED') {
      return StorePassage.deliver;
    }
    return null;
  }

  /// « DON-4X7K2 » : majuscules, sans espaces.
  static String normalizeNumber(String raw) =>
      raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  /// Geste confirmé : rend la demande à programmer, `null` sans passage
  /// prêt. [batch] : « Remettre les {n} colis ». Jamais pour la livraison
  /// (passage 4), qui part de son écran avec le réseau et n'entre jamais
  /// dans la file.
  StorePassageRequest? confirm({bool batch = false}) {
    final passage = state.passage;
    final bidId = state.bidId;
    final method = state.method;
    if (state.status != StoreScanStatus.ready ||
        passage == null ||
        passage == StorePassage.deliver ||
        bidId == null ||
        method == null) {
      return null;
    }
    final asBatch = batch && state.canBatch;
    _log(AnalyticsEvents.storePassageConfirmed, {
      'passage': passage.analyticsName,
      'batch': asBatch,
    });
    return StorePassageRequest(
      bidId: bidId,
      passage: passage,
      label: state.label,
      method: method,
      trackingNumber: state.parcel?.trackingNumber ?? state.number,
      announcementId: asBatch ? state.parcel!.announcementId : null,
      batchCount: asBatch ? state.batchCount : 0,
    );
  }

  /// Issue de l'envoi d'un passage par l'onglet : rejeu 200 d'une étape déjà
  /// faite, refus `wrong-store` ou `storekeeper-kyc-required`. Les autres
  /// issues gardent le message habituel de l'onglet.
  Future<void> onOutcome(SuiviValidationOutcome outcome) async {
    switch (outcome) {
      case SuiviValidationSent(:final event?)
          when event.replayed &&
              (event.stepType == StorePassage.arrivalReceive.step ||
                  event.stepType == StorePassage.departureReceive.step):
        _log(AnalyticsEvents.storePassageAlreadyDone, {
          'passage': event.stepType == StorePassage.arrivalReceive.step
              ? StorePassage.arrivalReceive.analyticsName
              : StorePassage.departureReceive.analyticsName,
        });
        final storeName = await _currentStoreName();
        if (isClosed) return;
        emit(
          state._notice(
            status: StoreScanStatus.alreadyReceived,
            bidId: outcome.bidId ?? event.bidId,
            number: outcome.parcelLabel,
            actorName: event.actorName,
            receivedAt: event.scannedAt,
            currentStoreName: storeName,
          ),
        );
      case SuiviValidationSent(:final event?)
          when event.replayed && event.stepType == StorePassage.handover.step:
        _log(AnalyticsEvents.storePassageAlreadyDone, {
          'passage': StorePassage.handover.analyticsName,
        });
        final storeName = await _currentStoreName();
        if (isClosed) return;
        emit(
          state._notice(
            status: StoreScanStatus.alreadyHandedOver,
            bidId: outcome.bidId ?? event.bidId,
            number: outcome.parcelLabel,
            actorName: event.actorName,
            receivedAt: event.scannedAt,
            currentStoreName: storeName,
          ),
        );
      case SuiviValidationSent(:final event?)
          when !event.replayed &&
              event.stepType == StorePassage.arrivalReceive.step:
        await _offerNotify(outcome.bidId ?? event.bidId, outcome.parcelLabel);
      case SuiviValidationFailed(:final ForbiddenException error)
          when _storeRefusal(error.code) != null:
        _log(AnalyticsEvents.storePassageRefused, {
          'error_code': error.code ?? 'unknown',
        });
        final status = _storeRefusal(error.code)!;
        final storeName = status == StoreScanStatus.wrongStore
            ? await _currentStoreName()
            : null;
        if (isClosed) return;
        emit(
          state._notice(
            status: status,
            bidId: outcome.bidId,
            number: outcome.parcelLabel,
            expectedStoreName: _expectedStore(error),
            currentStoreName: storeName,
          ),
        );
      default:
        return;
    }
  }

  /// Colis reçu au magasin d'arrivée : si son destinataire n'a pas de compte
  /// (`canNotifyRecipient` de la ligne « À livrer », relue maintenant que le
  /// colis est arrivé), l'écran 18 propose « Prévenir par WhatsApp ». Lecture
  /// en échec ou destinataire avec compte : rien de plus.
  ///
  /// Jamais par-dessus une autre feuille de l'onglet ([sheetOpened]) : le
  /// magasinier est déjà sur le colis suivant, la proposition est abandonnée
  /// (« Prévenir » reste dans « À livrer »).
  Future<void> _offerNotify(String bidId, String number) async {
    if (_openSheets > 0) return;
    StoreParcelModel? found;
    try {
      final page = await _stores.listStoreParcels(
        storeId,
        tab: StoreParcelTab.toDeliver,
        query: number,
      );
      for (final p in page.content) {
        if (p.bidId == bidId) found = p;
      }
    } catch (_) {
      return;
    }
    final parcel = found;
    if (parcel == null ||
        !parcel.canNotifyRecipient ||
        isClosed ||
        _openSheets > 0) {
      return;
    }
    emit(
      state._notice(
        status: StoreScanStatus.notifyRecipient,
        bidId: bidId,
        number: parcel.trackingNumber.isEmpty ? number : parcel.trackingNumber,
        parcel: parcel,
        currentStoreName: state.currentStoreName,
      ),
    );
  }

  /// Feuilles de l'onglet ouvertes (écran d'un colis au guichet).
  int _openSheets = 0;

  /// Une feuille de l'onglet s'ouvre : pas de « Prévenir » par-dessus.
  void sheetOpened() => _openSheets++;

  /// La feuille ouverte par [sheetOpened] se referme.
  void sheetClosed() {
    if (_openSheets > 0) _openSheets--;
  }

  /// « Prévenir par WhatsApp » de l'écran 18 : l'URL n'est demandée qu'au
  /// toucher, puis ouverte sur le téléphone du magasinier.
  Future<StoreNotifyOutcome> notifyRecipient(String bidId) =>
      notifyStoreRecipient(
        tracking: _tracking,
        launcher: _launcher,
        analytics: _analytics,
        storeId: storeId,
        bidId: bidId,
      );

  /// « Chercher par nom » : « Colis du magasin » s'ouvre sur la recherche.
  void nameSearchOpened() =>
      _log(AnalyticsEvents.storeScanNameSearchOpened, const {});

  static StoreScanStatus? _storeRefusal(String? code) => switch (code) {
    'wrong-store' => StoreScanStatus.wrongStore,
    'storekeeper-kyc-required' => StoreScanStatus.kycRequired,
    _ => null,
  };

  static String? _expectedStore(ForbiddenException error) {
    final raw = error.extensions?['expectedStoreName'];
    return raw is String && raw.trim().isNotEmpty ? raw.trim() : null;
  }

  StoreParcelModel? _match(
    List<StoreParcelModel> items,
    String bidId,
    String? number,
  ) {
    for (final p in items) {
      if (bidId.isNotEmpty && p.bidId == bidId) return p;
      if (number != null &&
          number.isNotEmpty &&
          normalizeNumber(p.trackingNumber) == number) {
        return p;
      }
    }
    return null;
  }

  /// Le numéro dans les deux onglets, sinon par la recherche du suivi
  /// (`GET /tracking/search`, lisible par un magasinier) : un ancien back ne
  /// met pas dans « À recevoir » le colis remis au magasin de départ
  /// (passage 2). Le QR dans « À recevoir ».
  Future<StoreParcelModel?> _findInList(String bidId, String? number) async {
    if (number != null && number.isNotEmpty) {
      for (final tab in StoreParcelTab.values) {
        final page = await _stores.listStoreParcels(
          storeId,
          tab: tab,
          query: number,
        );
        final found = _match(page.content, '', number);
        if (found != null) return found;
      }
      // Ligne sans statut : le passage se lit dans les étapes du colis.
      final found = await _tracking.searchByTrackingNumber(number);
      return StoreParcelModel(
        bidId: found.bidId,
        trackingNumber: found.trackingNumber,
      );
    }
    // QR : « À recevoir », puis « À livrer » (colis arrivé, passage 4).
    for (final tab in StoreParcelTab.values) {
      final page = await _stores.listStoreParcels(
        storeId,
        tab: tab,
        size: lookupPageSize,
      );
      final found = _match(page.content, bidId, null);
      if (found != null) return found;
    }
    return null;
  }

  void _ready(
    StoreParcelModel parcel,
    String bidId,
    StorePassage passage,
    ScanMethod method, {
    required String source,
  }) {
    _identified(passage, method, source: source);
    emit(
      StoreScanState(
        status: StoreScanStatus.ready,
        bidId: bidId,
        number: parcel.trackingNumber,
        parcel: parcel,
        passage: passage,
        method: method,
        currentStoreName: state.currentStoreName,
        noticeId: state.noticeId,
      ),
    );
  }

  void _identified(
    StorePassage passage,
    ScanMethod method, {
    required String source,
  }) => _log(AnalyticsEvents.storeParcelIdentified, {
    'method': method.name,
    'passage': passage.analyticsName,
    'source': source,
  });

  void _unknown(StoreScanStatus status, ScanMethod method, String? number) {
    _log(AnalyticsEvents.storeParcelIdentifyFailed, {
      'method': method.name,
      'reason': status == StoreScanStatus.offline ? 'offline' : 'not_found',
      'error_code': 'none',
    });
    emit(
      StoreScanState(
        status: status,
        bidId: state.bidId,
        number: number,
        method: method,
        currentStoreName: state.currentStoreName,
        noticeId: state.noticeId,
      ),
    );
  }

  Future<void> _failed(AppException error, ScanMethod method) async {
    // Tout 403 de lecture (étapes, recherche) hors identité : le colis n'est
    // pas pour ce magasin, même sans `wrong-store` ni nom du magasin attendu
    // (le back répond `forbidden` sur ces lectures).
    final status = switch (error) {
      ForbiddenException(:final code) when code == 'storekeeper-kyc-required' =>
        StoreScanStatus.kycRequired,
      ForbiddenException() => StoreScanStatus.wrongStore,
      NotFoundException() => StoreScanStatus.notFound,
      _ => StoreScanStatus.failure,
    };
    _log(AnalyticsEvents.storeParcelIdentifyFailed, {
      'method': method.name,
      'reason': switch (status) {
        StoreScanStatus.wrongStore => 'wrong_store',
        StoreScanStatus.kycRequired => 'kyc_required',
        StoreScanStatus.notFound => 'not_found',
        _ => 'error',
      },
      'error_code': error.code ?? 'unknown',
    });
    final storeName = status == StoreScanStatus.wrongStore
        ? await _currentStoreName()
        : state.currentStoreName;
    if (isClosed) return;
    emit(
      StoreScanState(
        status: status,
        bidId: state.bidId,
        number: state.number,
        method: method,
        expectedStoreName: error is ForbiddenException
            ? _expectedStore(error)
            : null,
        currentStoreName: storeName,
        error: error,
        noticeId: state.noticeId,
      ),
    );
  }

  /// Nom du magasin du magasinier, lu une fois dans ses appartenances ;
  /// `null` en échec (la ligne ne s'affiche pas).
  Future<String?> _currentStoreName() async {
    if (_storeName != null) return _storeName;
    try {
      final memberships = await _stores.myMemberships();
      for (final m in memberships) {
        if (m.storeId == storeId && (m.storeName?.isNotEmpty ?? false)) {
          return _storeName = m.storeName;
        }
      }
    } catch (_) {
      // Ligne « Magasin » absente, l'écran reste lisible.
    }
    return null;
  }

  static TrackingEventModel? _last(
    List<TrackingEventModel> events,
    String step,
  ) {
    TrackingEventModel? found;
    for (final e in events) {
      if (e.stepType == step) found = e;
    }
    return found;
  }

  static bool _isNetwork(AppException error) =>
      error is OfflineException ||
      error is TimeoutException ||
      error is NetworkException;

  void _log(String event, Map<String, Object> properties) =>
      unawaited(_analytics.logEvent(event, properties: properties));
}
