import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/tracking/data/models/batch_result.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/scan_send_guard.dart';

/// Étape validée dans l'onglet, pas encore envoyée : « Annuler » reste
/// possible jusqu'à [deadline].
class PendingValidation {
  const PendingValidation({
    required this.id,
    required this.bidId,
    required this.step,
    required this.parcelLabel,
    required this.method,
    required this.deadline,
    this.photoPath,
    this.kind = QueueEntryKind.scan,
    this.announcementId,
    this.undoDelay = const Duration(seconds: 5),
  });

  final int id;

  /// Colis de l'étape ; vide pour un lot du trajet.
  final String bidId;

  /// `DEPART`, `TRANSIT` ou `STORE_ARRIVAL` (l'arrivée passe par le code du
  /// destinataire) ; pour un lot, la valeur de [kind]
  /// (`handover_batch`, `arrived_batch`).
  final String step;

  /// Étape d'un colis, ou lot du trajet [announcementId].
  final QueueEntryKind kind;
  final String? announcementId;
  final String parcelLabel;

  /// Comment le colis a été identifié, envoyé au back avec l'étape.
  final ScanMethod method;
  final DateTime deadline;
  final String? photoPath;

  /// Durée d'« Annuler » de ce geste (5 s, ou 10 s au guichet et pour un
  /// lot) : le bandeau en tire sa durée et son décompte.
  final Duration undoDelay;
}

/// Issue d'un envoi, jouée une fois par l'écran (message, rechargement).
sealed class SuiviValidationOutcome {
  const SuiviValidationOutcome(this.step, this.parcelLabel, {this.bidId});
  final String step;
  final String parcelLabel;

  /// Colis de l'étape, `null` pour un lot du trajet.
  final String? bidId;
}

final class SuiviValidationSent extends SuiviValidationOutcome {
  const SuiviValidationSent(
    super.step,
    super.parcelLabel, {
    super.bidId,
    this.photoDropped = false,
    this.batch,
    this.event,
  });

  /// Photo refusée par le serveur : l'étape est enregistrée sans elle.
  final bool photoDropped;

  /// Réponse d'un lot (colis traités, déjà faits), `null` pour un colis.
  final BatchResult? batch;

  /// Étape rendue par le back pour un colis (rejeu 200 compris :
  /// [TrackingEventModel.replayed]), `null` pour un lot.
  final TrackingEventModel? event;
}

/// Sans réseau : l'étape attend dans la file hors ligne.
final class SuiviValidationQueued extends SuiviValidationOutcome {
  const SuiviValidationQueued(super.step, super.parcelLabel, {super.bidId});
}

/// Lot déjà en file pour ce trajet et ce geste : rien n'est programmé et
/// rien n'est annulable, la première entrée part seule.
final class SuiviValidationAlreadyQueued extends SuiviValidationOutcome {
  const SuiviValidationAlreadyQueued(super.step, super.parcelLabel);
}

final class SuiviValidationFailed extends SuiviValidationOutcome {
  const SuiviValidationFailed(
    super.step,
    super.parcelLabel,
    this.error, {
    super.bidId,
  });
  final AppException error;
}

class SuiviValidationState {
  const SuiviValidationState({
    this.pending = const [],
    this.outcome,
    this.outcomeId = 0,
  });

  /// Du plus ancien au plus récent.
  final List<PendingValidation> pending;
  final SuiviValidationOutcome? outcome;

  /// Incrémenté à chaque [outcome] : l'écran n'écoute que ce compteur.
  final int outcomeId;

  Set<String> get pendingBidIds => {
    for (final p in pending)
      if (p.kind == QueueEntryKind.scan) p.bidId,
  };
}

/// Validation rapide de l'onglet Suivi : l'étape est affichée comme validée
/// tout de suite, mais ne part qu'au bout de [delay] pour laisser le temps
/// d'« Annuler » (le back n'a pas d'annulation d'événement).
///
/// Chaque validation est écrite dans la file hors ligne Hive dès [schedule],
/// avec une échéance (`notBefore`) : « Annuler » l'en retire, l'envoi
/// ([OfflineSyncService.sendScheduled]) la retire au succès ou au refus du
/// back, et la laisse en file sinon. Quitter l'onglet ou l'app l'envoie
/// aussitôt ([flush]), fermer le cubit aussi ([close]).
///
/// Garantie : une validation qui n'a pas été annulée part au moins une fois,
/// même si le process meurt pendant le délai ou pendant l'envoi : l'entrée
/// restée en file est rejouée par [OfflineSyncService.syncAll] (démarrage,
/// retour du réseau) une fois l'échéance passée. Dans un même process, elle
/// ne part qu'une fois : l'entrée est réservée avant l'appel réseau, et la
/// même étape d'un colis n'a qu'un envoi en cours toutes sources confondues
/// ([ScanSendGuard]). Seul un arrêt entre l'acceptation
/// par le back et le retrait de l'entrée la fait rejouer : un départ déjà
/// enregistré est alors un succès (200 idempotent ou 409 « déjà
/// enregistré »), un transit peut être enregistré deux fois. Une panne réseau, un 5xx ou
/// une session expirée laissent l'entrée en file (issue « en attente »).
class SuiviValidationCubit extends Cubit<SuiviValidationState> {
  SuiviValidationCubit(
    this._queue,
    this._locator,
    this._analytics, {
    this.delay = const Duration(seconds: 5),
    DateTime Function()? now,
    ScanSendGuard? guard,
  }) : _now = now ?? DateTime.now,
       _guard = guard ?? ScanSendGuard.shared,
       super(const SuiviValidationState());

  final OfflineSyncService _queue;
  final ScanLocator _locator;
  final AnalyticsService _analytics;
  final DateTime Function() _now;
  final ScanSendGuard _guard;

  /// Délai pendant lequel « Annuler » est possible.
  final Duration delay;

  /// Délai d'« Annuler » des gestes au guichet d'un magasin : « Colis reçu »
  /// (`STORE_ARRIVAL`), « Remettre ce colis » (DEPART par un magasinier) et
  /// les lots. Les autres étapes gardent [delay] (5 s).
  static const storeUndoDelay = Duration(seconds: 10);

  /// Position attendue au plus ce temps à l'envoi : au-delà, l'étape part
  /// sans elle.
  static const positionTimeout = Duration(seconds: 10);

  /// Ajoutée à l'échéance de l'entrée en file : à la fin du délai, c'est ce
  /// cubit qui l'envoie (avec la position), pas un `syncAll` concurrent.
  static const replayGrace = Duration(seconds: 2);

  final _timers = <int, Timer>{};
  final _positions = <int, Future<ScanPosition?>>{};

  /// Clé Hive de chaque validation, disponible une fois l'écriture faite.
  final _keys = <int, Future<int>>{};
  int _lastId = 0;

  /// Colis dont la validation part en ce moment (position, envoi).
  final _sendingBids = <String>{};

  /// Programme l'envoi de [step] pour [bidId]. Sans [position] (validation
  /// sans photo), elle est relevée pendant le délai. Rend l'identifiant de
  /// la validation, `null` si ce colis en a déjà une en attente ou si
  /// l'étape est la livraison au destinataire (jamais en file).
  /// [atStore] : geste d'un magasinier (DEPART au guichet), annulable
  /// [storeUndoDelay] comme `STORE_ARRIVAL`.
  int? schedule({
    required String bidId,
    required String step,
    required String parcelLabel,
    required ScanMethod method,
    String? photoPath,
    ScanPosition? position,
    String? trackingNumber,
    bool atStore = false,
  }) {
    if (step == OfflineSyncService.arrivalStep) return null;
    // Une étape en cours d'envoi (délai écoulé, réponse pas encore reçue) ne
    // se reprogramme pas : sa ligne n'est plus « en attente » mais le back
    // ne l'a pas encore confirmée, et un second envoi partait en parallèle
    // (FLUTTER-JV).
    if (isClosed ||
        state.pendingBidIds.contains(bidId) ||
        _sendingBids.contains(bidId) ||
        _guard.isSending(bidId, step)) {
      return null;
    }
    final id = ++_lastId;
    final undoDelay = atStore || step == OfflineSyncService.storeArrivalStep
        ? storeUndoDelay
        : delay;
    final deadline = _now().add(undoDelay);
    // Écrite tout de suite : un arrêt brutal du process ne la perd plus.
    // Une erreur d'écriture remonte à l'envoi (issue en échec).
    _keys[id] = _queue.queueScan(
      bidId: bidId,
      eventType: step,
      photoPath: photoPath,
      gpsLat: position?.lat,
      gpsLon: position?.lon,
      gpsLabel: position?.label,
      scanMethod: method,
      trackingNumber: trackingNumber,
      notBefore: deadline.add(replayGrace),
    )..ignore();
    _positions[id] = position != null
        ? Future.value(position)
        : _locator.capture();
    _timers[id] = Timer(
      undoDelay,
      () => unawaited(_send(id, canShowRefusal: true)),
    );
    emit(
      _copy(
        pending: [
          ...state.pending,
          PendingValidation(
            id: id,
            bidId: bidId,
            step: step,
            parcelLabel: parcelLabel,
            method: method,
            deadline: deadline,
            photoPath: photoPath,
            undoDelay: undoDelay,
          ),
        ],
      ),
    );
    return id;
  }

  /// Programme un lot du trajet (« Remettre les N colis », « Je suis
  /// arrivé ») : une seule entrée en file, annulable [storeUndoDelay], puis
  /// envoyée par [OfflineSyncService.sendScheduledBatch]. [label] : texte
  /// du bandeau (« 3 colis »). Rend `null` si ce lot est déjà en attente ou
  /// en cours d'envoi.
  int? scheduleBatch({
    required String announcementId,
    required QueueEntryKind kind,
    required String label,
  }) {
    if (isClosed ||
        !kind.isBatch ||
        state.pending.any(
          (p) => p.kind == kind && p.announcementId == announcementId,
        ) ||
        _sendingBatches.contains('$announcementId|${kind.wire}') ||
        _guard.isBatchSending(announcementId, kind)) {
      return null;
    }
    // Déjà en file (geste fait hors ligne, ou programmé puis app relancée) :
    // ni seconde entrée, ni « Annuler » qui effacerait la première.
    if (_queue.hasQueuedBatch(announcementId, kind)) {
      emit(
        SuiviValidationState(
          pending: state.pending,
          outcome: SuiviValidationAlreadyQueued(kind.wire, label),
          outcomeId: state.outcomeId + 1,
        ),
      );
      return null;
    }
    final id = ++_lastId;
    final deadline = _now().add(storeUndoDelay);
    _keys[id] = _queue.queueBatch(
      announcementId: announcementId,
      kind: kind,
      notBefore: deadline.add(replayGrace),
    )..ignore();
    _timers[id] = Timer(
      storeUndoDelay,
      () => unawaited(_send(id, canShowRefusal: true)),
    );
    emit(
      _copy(
        pending: [
          ...state.pending,
          PendingValidation(
            id: id,
            bidId: '',
            step: kind.wire,
            parcelLabel: label,
            method: ScanMethod.manual,
            deadline: deadline,
            kind: kind,
            announcementId: announcementId,
            undoDelay: storeUndoDelay,
          ),
        ],
      ),
    );
    return id;
  }

  /// Lots en cours d'envoi (`trajet|geste`).
  final _sendingBatches = <String>{};

  /// « Annuler » : rien n'est envoyé.
  void undo(int id) {
    final pending = _find(id);
    if (pending == null) return;
    _timers.remove(id)?.cancel();
    final position = _positions.remove(id);
    if (position != null) unawaited(position);
    unawaited(_keys.remove(id)!.then(_queue.discard, onError: (Object _) {}));
    emit(_copy(pending: _without(id)));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.suiviStepUndone,
        properties: {'step': pending.step},
      ),
    );
  }

  /// Envoie tout de suite les validations en attente (onglet quitté, app
  /// en arrière-plan).
  /// L'issue n'est pas toujours visible (onglet quitté, app en
  /// arrière-plan) : une étape refusée pour l'instant reste en file.
  Future<void> flush() =>
      Future.wait([for (final p in state.pending) _send(p.id)]);

  /// [canShowRefusal] : l'onglet est affiché et montrera le motif d'un
  /// refus « pour l'instant » (supplément en attente). Sinon la file garde
  /// l'étape et la renvoie plus tard : un départ ne se perd jamais en silence.
  Future<void> _send(int id, {bool canShowRefusal = false}) async {
    final pending = _find(id);
    if (pending == null) return;
    if (pending.kind.isBatch) {
      return _sendBatch(pending, canShowRefusal: canShowRefusal);
    }
    _timers.remove(id)?.cancel();
    final position = _positions.remove(id)!;
    final key = _keys.remove(id)!;
    _sendingBids.add(pending.bidId);
    if (!isClosed) emit(_copy(pending: _without(id)));

    SuiviValidationOutcome outcome;
    try {
      final sent = await _queue.sendScheduled(
        await key,
        position: _positionOrNull(position),
        canShowRefusal: canShowRefusal,
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.suiviStepValidated,
          properties: {'step': pending.step, 'method': pending.method.name},
        ),
      );
      outcome = sent != null
          ? SuiviValidationSent(
              pending.step,
              pending.parcelLabel,
              bidId: pending.bidId,
              photoDropped: sent.photoDropped,
              event: sent.event,
            )
          : SuiviValidationQueued(
              pending.step,
              pending.parcelLabel,
              bidId: pending.bidId,
            );
    } catch (e) {
      outcome = SuiviValidationFailed(
        pending.step,
        pending.parcelLabel,
        unwrapDioError(e),
        bidId: pending.bidId,
      );
    } finally {
      _sendingBids.remove(pending.bidId);
    }
    if (!isClosed) {
      emit(
        SuiviValidationState(
          pending: state.pending,
          outcome: outcome,
          outcomeId: state.outcomeId + 1,
        ),
      );
    }
  }

  /// Envoi d'un lot programmé par [scheduleBatch] (pas de position).
  Future<void> _sendBatch(
    PendingValidation pending, {
    required bool canShowRefusal,
  }) async {
    final id = pending.id;
    _timers.remove(id)?.cancel();
    final key = _keys.remove(id)!;
    final batchKey = '${pending.announcementId}|${pending.kind.wire}';
    _sendingBatches.add(batchKey);
    if (!isClosed) emit(_copy(pending: _without(id)));

    SuiviValidationOutcome outcome;
    try {
      final result = await _queue.sendScheduledBatch(
        await key,
        canShowRefusal: canShowRefusal,
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.suiviStepValidated,
          properties: {'step': pending.step, 'method': 'batch'},
        ),
      );
      outcome = result != null
          ? SuiviValidationSent(
              pending.step,
              pending.parcelLabel,
              batch: result,
            )
          : SuiviValidationQueued(pending.step, pending.parcelLabel);
    } catch (e) {
      outcome = SuiviValidationFailed(
        pending.step,
        pending.parcelLabel,
        unwrapDioError(e),
      );
    } finally {
      _sendingBatches.remove(batchKey);
    }
    if (!isClosed) {
      emit(
        SuiviValidationState(
          pending: state.pending,
          outcome: outcome,
          outcomeId: state.outcomeId + 1,
        ),
      );
    }
  }

  /// Position relevée, ou `null` si elle échoue ou tarde plus que
  /// [positionTimeout].
  Future<ScanPosition?> _positionOrNull(Future<ScanPosition?> position) async {
    try {
      return await position.timeout(positionTimeout);
    } catch (_) {
      return null;
    }
  }

  PendingValidation? _find(int id) {
    for (final p in state.pending) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<PendingValidation> _without(int id) =>
      state.pending.where((p) => p.id != id).toList(growable: false);

  SuiviValidationState _copy({required List<PendingValidation> pending}) =>
      SuiviValidationState(
        pending: pending,
        outcome: state.outcome,
        outcomeId: state.outcomeId,
      );

  /// Fermé avec des validations en attente (onglet démonté) : elles partent
  /// quand même, sans message à l'écran.
  @override
  Future<void> close() {
    for (final p in state.pending) {
      unawaited(_send(p.id));
    }
    return super.close();
  }
}
