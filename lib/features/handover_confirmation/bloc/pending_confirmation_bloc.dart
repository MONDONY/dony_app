import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Interrupteur de la fenêtre des confirmations. Éteint, rien n'est lu : lire
/// la liste pose `users.pending_confirmations_seen_at`, et le back valide alors
/// d'office une livraison à 48 h en supposant que l'app sait afficher chaque
/// écran. Recette : `--dart-define=HANDOVER_CONFIRMATIONS_LIVE=true`.
const kHandoverConfirmationsLive = bool.fromEnvironment(
  'HANDOVER_CONFIRMATIONS_LIVE',
);

/// Type de la notification qui annonce une confirmation à donner.
const kHandoverConfirmationPushType = 'HANDOVER_CONFIRMATION_PENDING';

/// Codes d'une réponse périmée (colis scanné ou livré par code entre-temps,
/// autre appareil, liste changée) : la fenêtre relit la liste et affiche « la
/// liste a changé », sans bandeau d'erreur.
const Set<String> kStaleDeclarationCodes = {
  'declaration-not-open',
  'declaration-list-stale',
  'declaration-not-found',
  'parcel-already-delivered',
  'bid-not-accepted',
  'bid-not-deliverable',
  // « J'ai tout reçu » parti avec une liste vide (yadony-back #811) : la
  // fenêtre n'en envoie jamais, la liste affichée était donc périmée.
  'declaration-list-empty',
  // Colis hors Yadony déjà livré, rendu ou annulé entre-temps.
  kExternalParcelInvalidTransitionCode,
};

/// Déclaration de livraison refusée (409, yadony-back #811) : l'équipe a déjà
/// tranché un litige sur cette livraison. Le message dit d'utiliser le code
/// de retrait ou le support ; le colis est retenu dans
/// `PendingConfirmationState.deliveryDecidedBidIds`.
const kDeliveryDisputeDecidedCode = 'delivery-dispute-decided';

/// Une réponse prête à partir : son appel, le nombre de colis concernés et
/// les propriétés d'analytics en plus.
class _AnswerPlan {
  const _AnswerPlan(
    this.run, {
    this.count = 1,
    this.extra = const {},
    this.bidId,
    this.receivedBidId,
  });

  /// Rend l'étape suivante (photos), ou `null` pour relire la liste.
  final Future<PendingStep?> Function() run;
  final int count;
  final Map<String, Object> extra;

  /// Colis d'une déclaration de livraison (écran 6), pour retenir un refus
  /// `delivery-dispute-decided`.
  final String? bidId;

  /// Colis dont la réception est confirmée (écran 7, « Reçu ») : la file des
  /// avis s'ouvre sur lui une fois la fenêtre vide.
  final String? receivedBidId;
}

/// Type de la notification « Avez-vous livré ce colis ? » d'un colis hors
/// Yadony (données `announcementId` et `count`, jamais de `bidId`).
const kExternalDeliveryQuestionPushType = 'EXTERNAL_DELIVERY_QUESTION';

/// Code de l'erreur posée quand la photo de la livraison ne part pas : rien
/// n'est déclaré, l'écran propose « Envoyer sans photo ».
const kDeliveryPhotoFailedCode = 'delivery-photo-failed';

/// Fenêtre bloquante des confirmations de remise et de livraison (singleton).
///
/// Lit `GET /me/pending-confirmations` au lancement, à chaque reprise, à la
/// réception d'un push concerné et après chaque réponse ; calcule l'écran à
/// montrer et porte les étapes internes (3, 3b, 2a, photos). Une lecture qui
/// échoue garde la dernière liste connue : couper le réseau ne fait pas
/// sortir de la fenêtre.
class PendingConfirmationBloc
    extends Bloc<PendingConfirmationEvent, PendingConfirmationState> {
  PendingConfirmationBloc(
    this._repository,
    this._media,
    this._analytics,
    this._external, {
    required Stream<Map<String, dynamic>> foregroundPushes,
    bool live = kHandoverConfirmationsLive,
    Set<PendingConfirmationKind> supported = kSupportedPendingKinds,
    DateTime Function() now = DateTime.now,
  }) : _live = live,
       _supported = supported,
       _now = now,
       super(const PendingConfirmationState()) {
    on<PendingConfirmationsSessionStarted>(_onSessionStarted);
    on<PendingConfirmationsResetRequested>(_onReset);
    on<PendingConfirmationsRefreshRequested>(_onRefresh);
    on<PendingStepRequested>(_onStep);
    on<PendingAnswerSubmitted>(_onAnswer);
    on<PendingPhotoRequested>(_onPhoto);
    on<PendingDeliveryPhotoRemoved>(_onDeliveryPhotoRemoved);
    on<PendingPhotosFinished>(_onPhotosFinished);
    on<PendingExitTapped>(_onExit);
    on<PendingDeliveryDecidedNoted>(_onDeliveryDecided);
    on<PendingRatingPromptConsumed>(
      (_, emit) => emit(state.copyWith(receivedBidId: () => null)),
    );
    _pushSub = foregroundPushes.listen(_onPush);
  }

  final HandoverDeclarationRepository _repository;
  final DonyMediaService _media;
  final AnalyticsService _analytics;
  final ExternalParcelRepository _external;
  final bool _live;
  final Set<PendingConfirmationKind> _supported;
  final DateTime Function() _now;

  StreamSubscription<Map<String, dynamic>>? _pushSub;
  bool _sessionActive = false;
  bool _answering = false;

  /// Incrémenté à chaque réinitialisation : une lecture partie avant ne
  /// s'applique pas au compte suivant.
  int _generation = 0;
  Future<void>? _inFlight;
  bool _readAgain = false;
  String? _shownKey;

  bool get _enabled => _live && _sessionActive;

  Future<void> _onSessionStarted(
    PendingConfirmationsSessionStarted event,
    Emitter<PendingConfirmationState> emit,
  ) async {
    if (!_live) return;
    _sessionActive = true;
    await _load(emit, PendingRefreshTrigger.launch);
  }

  void _onReset(
    PendingConfirmationsResetRequested event,
    Emitter<PendingConfirmationState> emit,
  ) {
    _sessionActive = false;
    _generation++;
    _shownKey = null;
    _readAgain = false;
    _inFlight = null;
    emit(const PendingConfirmationState());
  }

  Future<void> _onRefresh(
    PendingConfirmationsRefreshRequested event,
    Emitter<PendingConfirmationState> emit,
  ) => _load(emit, event.trigger);

  void _onPush(Map<String, dynamic> data) {
    if (!_enabled || isClosed) return;
    final bidId = data['bidId'];
    final concerned =
        data['type'] == kHandoverConfirmationPushType ||
        data['type'] == kExternalDeliveryQuestionPushType ||
        (bidId is String && state.items.any((i) => i.bidId == bidId));
    if (concerned) {
      add(
        const PendingConfirmationsRefreshRequested(PendingRefreshTrigger.push),
      );
    }
  }

  /// Une seule lecture à la fois. Une relecture demandée pendant une lecture
  /// après une réponse en relance une autre : la première pouvait précéder la
  /// réponse et rendre une liste périmée.
  Future<void> _load(
    Emitter<PendingConfirmationState> emit,
    PendingRefreshTrigger trigger,
  ) async {
    if (!_enabled) return;
    final running = _inFlight;
    if (running != null) {
      if (trigger == PendingRefreshTrigger.action) _readAgain = true;
      return running;
    }
    final completer = Completer<void>();
    final current = completer.future;
    _inFlight = current;
    try {
      do {
        _readAgain = false;
        await _readOnce(emit);
      } while (_readAgain && _enabled && !emit.isDone);
    } finally {
      // Une réinitialisation a pu libérer la place pendant la lecture.
      if (identical(_inFlight, current)) _inFlight = null;
      completer.complete();
    }
  }

  Future<void> _readOnce(Emitter<PendingConfirmationState> emit) async {
    final generation = _generation;
    final PendingFetch result;
    try {
      result = await _repository.fetchPending();
    } catch (e) {
      AppLog.warn('pending_confirmations_read_failed', data: {'error': '$e'});
      return;
    }
    if (generation != _generation || emit.isDone || !_enabled) return;
    switch (result) {
      case PendingFetchUnavailable():
        _shownKey = null;
        emit(
          PendingConfirmationState(
            availability: PendingAvailability.unavailable,
            deliveryDecidedBidIds: state.deliveryDecidedBidIds,
          ),
        );
      case PendingFetchLoaded(:final items):
        _apply(emit, items);
    }
  }

  void _apply(
    Emitter<PendingConfirmationState> emit,
    List<PendingConfirmation> items,
  ) {
    final screen = resolvePendingScreen(
      items,
      supported: _supported,
      now: _now().toUtc(),
    );
    var step = state.step;
    var listChanged = state.listChanged;
    if (step is! PendingPhotos && step is! PendingOverview) {
      final ids = {for (final i in screen?.items ?? const []) i.rowKey};
      final stillThere = switch (step) {
        PendingConfirmOne(:final declarationId) => ids.contains(declarationId),
        PendingDenyOne(:final declarationId) => ids.contains(declarationId),
        PendingCertifyAll() =>
          screen is HandoverGroupScreen && screen.items.length > 1,
        _ => true,
      };
      if (!stillThere) {
        step = const PendingOverview();
        listChanged = true;
      }
    }
    final key = _keyOf(screen);
    final changed = key != _shownKey;
    emit(
      state.copyWith(
        availability: PendingAvailability.available,
        items: items,
        screen: () => screen,
        step: step,
        listChanged: listChanged,
        // Une erreur ne reste affichée que sur l'écran qui l'a vue naître.
        error: changed ? () => null : null,
      ),
    );
    if (changed) {
      _shownKey = key;
      if (screen != null) _logShown(screen);
    }
  }

  static String? _keyOf(PendingScreen? screen) =>
      screen == null ? null : '${screen.kind.wire}:${screen.rowKeys.join(',')}';

  void _logShown(PendingScreen screen) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.pendingConfirmationShown,
        properties: {
          'kind': screen.kind.analytics,
          'count': screen.items.length,
        },
      ),
    );
    unawaited(_analytics.logScreen('confirmations/${screenName(screen.kind)}'));
  }

  /// Nom d'écran mesuré par `logScreen('confirmations/<nom>')`.
  static String screenName(PendingConfirmationKind kind) => switch (kind) {
    PendingConfirmationKind.askSenderHandover => 'ask-handover',
    PendingConfirmationKind.confirmHandover => 'confirm-handover',
    PendingConfirmationKind.handoverDeniedNotice => 'handover-denied',
    PendingConfirmationKind.askTravelerDelivery => 'ask-delivery',
    PendingConfirmationKind.confirmDelivery => 'confirm-delivery',
    PendingConfirmationKind.deliveryDenied => 'delivery-denied',
    PendingConfirmationKind.askExternalDelivery => 'external-delivery',
  };

  void _onStep(
    PendingStepRequested event,
    Emitter<PendingConfirmationState> emit,
  ) {
    emit(
      state.copyWith(step: event.step, error: () => null, listChanged: false),
    );
    final name = switch (event.step) {
      PendingConfirmOne() => 'confirm-handover/one',
      PendingDenyOne() => 'confirm-handover/deny',
      PendingCertifyAll() => 'confirm-handover/certify-all',
      PendingPhotos() => 'photos',
      PendingOverview() => null,
    };
    if (name != null) {
      unawaited(_analytics.logScreen('confirmations/$name'));
    }
  }

  Future<void> _onAnswer(
    PendingAnswerSubmitted event,
    Emitter<PendingConfirmationState> emit,
  ) async {
    // Second appui pendant l'envoi ou la relecture qui suit : ignoré.
    if (_answering || state.submitting) return;
    final screen = state.screen;
    if (screen == null) return;
    final id = event.declarationId;
    final target = id == null
        ? (screen is SinglePendingScreen ? screen.item : null)
        : _itemOf(screen, id);
    final kind = target?.kind ?? screen.kind;
    final plan = _planFor(event.answer, kind, target, screen);
    if (plan == null) return;
    _answering = true;
    try {
      await _answer(emit, event.answer, kind, plan);
    } finally {
      _answering = false;
    }
  }

  Future<void> _answer(
    Emitter<PendingConfirmationState> emit,
    PendingAnswer answer,
    PendingConfirmationKind kind,
    _AnswerPlan plan,
  ) async {
    emit(
      state.copyWith(
        submitting: true,
        busyAnswer: () => answer,
        error: () => null,
        listChanged: false,
      ),
    );
    try {
      final next = await plan.run();
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.pendingConfirmationAnswered,
          properties: {
            'kind': kind.analytics,
            'answer': answer.analytics,
            'count': plan.count,
            ...plan.extra,
          },
        ),
      );
      if (next is PendingPhotos) {
        emit(
          state.copyWith(submitting: false, busyAnswer: () => null, step: next),
        );
        unawaited(_analytics.logScreen('confirmations/photos'));
        return;
      }
      emit(
        state.copyWith(
          submitting: false,
          busyAnswer: () => null,
          step: const PendingOverview(),
          // La photo n'existe que pour « J'ai livré » du voyageur ; un colis
          // hors Yadony n'en a pas.
          deliveryPhotoPath:
              answer == PendingAnswer.delivered &&
                  kind == PendingConfirmationKind.askTravelerDelivery
              ? () => null
              : null,
          receivedBidId: plan.receivedBidId == null
              ? null
              : () => plan.receivedBidId,
        ),
      );
    } on AppException catch (e) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.pendingConfirmationFailed,
          properties: {
            'kind': kind.analytics,
            'answer': answer.analytics,
            'error_code': e.code ?? 'unknown',
          },
        ),
      );
      // Livraison déjà tranchée par l'équipe : le message reste sur l'écran
      // (code de retrait, support) et le colis est retenu pour la fiche.
      final decidedBid = e.code == kDeliveryDisputeDecidedCode
          ? plan.bidId
          : null;
      if (kStaleDeclarationCodes.contains(e.code)) {
        // Réponse périmée : la liste a changé, rien d'autre à dire.
        emit(
          state.copyWith(
            submitting: false,
            busyAnswer: () => null,
            step: const PendingOverview(),
            listChanged: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            submitting: false,
            busyAnswer: () => null,
            error: () => e,
            deliveryDecidedBidIds: decidedBid == null
                ? null
                : {...state.deliveryDecidedBidIds, decidedBid},
          ),
        );
      }
    }
    await _load(emit, PendingRefreshTrigger.action);
  }

  /// Ce que fait [answer] sur [kind] (table des réponses du plan), `null`
  /// pour une combinaison sans effet.
  _AnswerPlan? _planFor(
    PendingAnswer answer,
    PendingConfirmationKind kind,
    PendingConfirmation? target,
    PendingScreen screen,
  ) {
    PendingStep? done(Object? _) => null;
    switch ((answer, kind)) {
      case (
        PendingAnswer.handedOver,
        PendingConfirmationKind.askSenderHandover,
      ):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .declare(target.bidId!, DeclareAction.handedOver)
              .then(done),
        );
      case (PendingAnswer.received, PendingConfirmationKind.confirmHandover):
        if (target == null) return null;
        return _AnswerPlan(() async {
          await _repository.respond(
            target.declarationId!,
            RespondAction.confirm,
          );
          return PendingPhotos([PhotoTarget.of(target)]);
        });
      case (PendingAnswer.notReceived, PendingConfirmationKind.confirmHandover):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.deny)
              .then(done),
        );
      case (PendingAnswer.certifyAll, PendingConfirmationKind.confirmHandover):
        // « J'ai tout reçu » : la liste exacte affichée, tout ou rien.
        if (screen is! HandoverGroupScreen || screen.items.length < 2) {
          return null;
        }
        final shown = screen.items;
        return _AnswerPlan(() async {
          await _repository.confirmAll(screen.announcementId, [
            for (final i in shown) i.declarationId!,
          ]);
          return PendingPhotos([for (final i in shown) PhotoTarget.of(i)]);
        }, count: shown.length);
      case (
        PendingAnswer.delivered,
        PendingConfirmationKind.askTravelerDelivery,
      ):
        if (target == null) return null;
        final photo = state.deliveryPhotoPath;
        return _AnswerPlan(
          () async {
            final key = photo == null
                ? null
                : await _uploadDeliveryPhoto(target.bidId!, photo);
            await _repository.declare(
              target.bidId!,
              DeclareAction.delivered,
              photoKey: key,
            );
            return null;
          },
          extra: {'with_photo': photo != null},
          bidId: target.bidId,
        );
      case (PendingAnswer.received, PendingConfirmationKind.confirmDelivery):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.confirm)
              .then(done),
          receivedBidId: target.bidId,
        );
      case (PendingAnswer.notReceived, PendingConfirmationKind.confirmDelivery):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.deny)
              .then(done),
        );
      case (
        PendingAnswer.acknowledge,
        PendingConfirmationKind.handoverDeniedNotice,
      ):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.acknowledge)
              .then(done),
        );
      case (
            PendingAnswer.withdraw,
            PendingConfirmationKind.handoverDeniedNotice,
          ) ||
          (PendingAnswer.withdraw, PendingConfirmationKind.deliveryDenied):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.withdraw)
              .then(done),
        );
      case (PendingAnswer.contest, PendingConfirmationKind.deliveryDenied):
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.contest)
              .then(done),
        );
      case (
            PendingAnswer.delivered,
            PendingConfirmationKind.askExternalDelivery,
          ) ||
          (PendingAnswer.notYet, PendingConfirmationKind.askExternalDelivery) ||
          (PendingAnswer.returned, PendingConfirmationKind.askExternalDelivery):
        // Colis hors Yadony : aucune déclaration, la réponse part sur le
        // colis lui-même. « Pas encore » est reporté par le back
        // (`snoozedUntil`).
        final parcelId = target?.externalParcelId;
        if (parcelId == null) return null;
        final reply = switch (answer) {
          PendingAnswer.delivered => ExternalDeliveryAnswer.delivered,
          PendingAnswer.returned => ExternalDeliveryAnswer.returned,
          _ => ExternalDeliveryAnswer.notYet,
        };
        return _AnswerPlan(
          () => _external.answerDelivery(parcelId, reply).then(done),
        );
      case (PendingAnswer.notYet, _) when kind.isQuestion:
        if (target == null) return null;
        return _AnswerPlan(
          () => _repository
              .respond(target.declarationId!, RespondAction.notYet)
              .then(done),
        );
      default:
        return null;
    }
  }

  /// Envoie la photo de la livraison. Un échec ne déclare rien.
  Future<String> _uploadDeliveryPhoto(String bidId, String path) async {
    try {
      final key = await _repository.uploadPhoto(bidId, path);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.declarationPhotoAdded,
          properties: {'stage': 'delivery', 'surface': 'window'},
        ),
      );
      return key;
    } on AppException catch (e) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.declarationPhotoFailed,
          properties: {'stage': 'delivery', 'error_code': e.code ?? 'unknown'},
        ),
      );
      throw const StorageException(
        'Delivery photo not sent', // i18n-ignore : jamais affiché, code catalogué
        code: kDeliveryPhotoFailedCode,
      );
    }
  }

  static PendingConfirmation? _itemOf(PendingScreen screen, String id) {
    for (final item in screen.items) {
      if (item.rowKey == id) return item;
    }
    return null;
  }

  Future<void> _onPhoto(
    PendingPhotoRequested event,
    Emitter<PendingConfirmationState> emit,
  ) async {
    final id = event.declarationId;
    if (id == null) {
      // Photo de la livraison (écran 6) : gardée jusqu'à « Oui, je l'ai
      // livré ».
      if (state.submitting) return;
      final path = await _takePhoto();
      if (path != null && !emit.isDone) {
        emit(state.copyWith(deliveryPhotoPath: () => path, error: () => null));
      }
      return;
    }
    final step = state.step;
    if (step is! PendingPhotos) return;
    PhotoTarget? target;
    for (final t in step.targets) {
      if (t.declarationId == id) target = t;
    }
    if (target == null || target.status == PhotoSlotStatus.uploading) return;
    final path = await _takePhoto();
    if (path == null) return;
    final surface = step.targets.length > 1 ? 'all' : 'single';
    _setTarget(
      emit,
      id,
      (t) => t.copyWith(status: PhotoSlotStatus.uploading, localPath: path),
    );
    try {
      final key = await _repository.uploadPhoto(target.bidId, path);
      await _repository.attachPhoto(id, key);
      _setTarget(emit, id, (t) => t.copyWith(status: PhotoSlotStatus.done));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.declarationPhotoAdded,
          properties: {'stage': 'handover', 'surface': surface},
        ),
      );
    } on AppException catch (e) {
      _setTarget(emit, id, (t) => t.copyWith(status: PhotoSlotStatus.failed));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.declarationPhotoFailed,
          properties: {'stage': 'handover', 'error_code': e.code ?? 'unknown'},
        ),
      );
    }
  }

  /// Appareil photo du système ; `null` si la prise est annulée ou refusée.
  Future<String?> _takePhoto() async {
    try {
      final file = await _media.pick(source: ImageSource.camera);
      return file?.path;
    } catch (e) {
      AppLog.warn(
        'pending_confirmation_photo_unavailable',
        data: {'error': '$e'},
      );
      return null;
    }
  }

  void _setTarget(
    Emitter<PendingConfirmationState> emit,
    String id,
    PhotoTarget Function(PhotoTarget) change,
  ) {
    final step = state.step;
    if (step is! PendingPhotos || emit.isDone) return;
    emit(
      state.copyWith(
        step: PendingPhotos([
          for (final t in step.targets) t.declarationId == id ? change(t) : t,
        ]),
      ),
    );
  }

  void _onDeliveryPhotoRemoved(
    PendingDeliveryPhotoRemoved event,
    Emitter<PendingConfirmationState> emit,
  ) {
    if (state.submitting) return;
    emit(state.copyWith(deliveryPhotoPath: () => null, error: () => null));
  }

  Future<void> _onPhotosFinished(
    PendingPhotosFinished event,
    Emitter<PendingConfirmationState> emit,
  ) async {
    final step = state.step;
    // Une photo part encore : la fenêtre attend.
    if (step is! PendingPhotos || step.busy) return;
    emit(state.copyWith(step: const PendingOverview()));
    await _load(emit, PendingRefreshTrigger.action);
  }

  void _onExit(PendingExitTapped event, Emitter<PendingConfirmationState> _) {
    final kind = state.screen?.kind;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.pendingConfirmationExitTapped,
        properties: {
          'kind': kind?.analytics ?? 'none',
          'exit': event.exit.name,
        },
      ),
    );
  }

  /// Refus `delivery-dispute-decided` reçu hors de la fenêtre (fiche du
  /// colis) : le colis est retenu pour la session.
  void _onDeliveryDecided(
    PendingDeliveryDecidedNoted event,
    Emitter<PendingConfirmationState> emit,
  ) {
    if (state.deliveryDecidedBidIds.contains(event.bidId)) return;
    emit(
      state.copyWith(
        deliveryDecidedBidIds: {...state.deliveryDecidedBidIds, event.bidId},
      ),
    );
  }

  @override
  Future<void> close() async {
    await _pushSub?.cancel();
    return super.close();
  }
}
