import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Interrupteur de la fenêtre des confirmations. Éteint, rien n'est lu : lire
/// la liste pose `users.pending_confirmations_seen_at`, et le back valide alors
/// d'office une livraison à 48 h en supposant que l'app sait afficher chaque
/// écran. Recette : `--dart-define=HANDOVER_CONFIRMATIONS_LIVE=true`.
const kHandoverConfirmationsLive = bool.fromEnvironment(
  'HANDOVER_CONFIRMATIONS_LIVE',
);

/// Type de la notification qui annonce une confirmation à donner.
const kHandoverConfirmationPushType = 'HANDOVER_CONFIRMATION_PENDING';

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
    this._analytics, {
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
    _pushSub = foregroundPushes.listen(_onPush);
  }

  final HandoverDeclarationRepository _repository;
  // ignore: unused_field
  final DonyMediaService _media;
  final AnalyticsService _analytics;
  final bool _live;
  final Set<PendingConfirmationKind> _supported;
  final DateTime Function() _now;

  StreamSubscription<Map<String, dynamic>>? _pushSub;
  bool _sessionActive = false;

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
          const PendingConfirmationState(
            availability: PendingAvailability.unavailable,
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
      final ids = {for (final i in screen?.items ?? const []) i.declarationId};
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

  static String? _keyOf(PendingScreen? screen) => screen == null
      ? null
      : '${screen.kind.wire}:${screen.declarationIds.join(',')}';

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

  // Les réponses arrivent avec les écrans (lots 2 à 4).
  void _onAnswer(
    PendingAnswerSubmitted event,
    Emitter<PendingConfirmationState> emit,
  ) {}

  void _onPhoto(
    PendingPhotoRequested event,
    Emitter<PendingConfirmationState> emit,
  ) {}

  void _onDeliveryPhotoRemoved(
    PendingDeliveryPhotoRemoved event,
    Emitter<PendingConfirmationState> emit,
  ) {}

  void _onPhotosFinished(
    PendingPhotosFinished event,
    Emitter<PendingConfirmationState> emit,
  ) {}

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

  @override
  Future<void> close() async {
    await _pushSub?.cancel();
    return super.close();
  }
}
