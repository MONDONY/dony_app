import 'dart:async';

import 'package:dony/core/design/widgets/dony_success_screen.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/rewards/bloc/wheel_moment_offer.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/wheel_moment_memory.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_moment_sheets.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_win_sheet.dart';
import 'package:dony/features/video_modal/data/models/parcel_role.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:dony/features/video_modal/presentation/video_modal_host.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Attente avant de relire une seule fois l'état quand les chances d'un moment
/// ne sont pas encore accordées.
const kWheelGrantRetry = Duration(seconds: 2);

/// Ouvre la roue aux moments réglés dans l'admin (`GET /me/wheels`) : au
/// lancement, et sur les moments d'action que les écrans émettent déjà vers
/// [VideoModalMoments].
///
/// Posé sous `VideoModalHost` et sous le même verrou ([VideoModalPresenter]) :
/// une seule fenêtre à la fois. Campagnes, confirmations de remise et avis
/// passent avant ([isBusy], [canPresent]) ; la roue attend, puis renonce après
/// [kVideoModalMomentMaxAge]. Jamais pendant une saisie ni en arrière-plan.
class WheelMomentHost extends StatefulWidget {
  const WheelMomentHost({
    super.key,
    required this.cubit,
    required this.memory,
    required this.accountId,
    required this.canPresent,
    required this.isBusy,
    required this.child,
    @visibleForTesting this.createSpin,
    @visibleForTesting this.clock = DateTime.now,
  });

  /// `null` hors de l'app complète : l'hôte est inerte.
  final WheelsCubit? cubit;
  final WheelMomentMemory? memory;

  /// Compte connecté, `null` pour un visiteur (jamais de roue).
  final String? Function() accountId;

  /// Rien au-dessus de cet écran, ni appel, ni confirmation en attente.
  final bool Function(BuildContext context, {required bool onShell}) canPresent;

  /// Une autre fenêtre du shell se prépare.
  final bool Function() isBusy;
  final WheelSpinCubit Function(WheelKind kind)? createSpin;
  final DateTime Function() clock;
  final Widget child;

  @override
  State<WheelMomentHost> createState() => _WheelMomentHostState();
}

class _Request {
  _Request(
    this.moment,
    this.account,
    this.since, {
    this.origin,
    this.bidId,
    this.asTraveler = false,
  });

  final String moment;
  final String account;
  final DateTime since;
  final BuildContext? origin;
  final String? bidId;
  final bool asTraveler;

  /// Délai réglé dans l'admin, connu une fois l'état relu.
  Duration delay = Duration.zero;
}

class _WheelMomentHostState extends State<WheelMomentHost> {
  StreamSubscription<VideoModalMomentSignal>? _signals;

  /// Moments en cours de lecture ou en attente d'un écran libre.
  final Set<_Request> _loading = {};
  final List<_Request> _ready = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.cubit == null || widget.memory == null) return;
    _signals = VideoModalMoments.instance.signals.listen(_onSignal);
    unawaited(_onAppOpen());
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_signals?.cancel());
    super.dispose();
  }

  Future<void> _onAppOpen() async {
    final account = widget.accountId();
    final since = widget.clock();
    final claimed = await widget.memory!.claimAppOpen(account);
    if (!claimed || account == null || !mounted) return;
    await _prepare(_Request(WheelMomentName.appOpen, account, since));
  }

  void _onSignal(VideoModalMomentSignal signal) {
    final name = signal.moment.trigger.wire;
    final account = widget.accountId();
    if (account == null || !WheelMomentName.signals.contains(name)) return;
    final parcel = signal.moment.parcel;
    final asSender = parcel?.roles.contains(ParcelRole.sender) ?? true;
    final asTraveler = parcel?.roles.contains(ParcelRole.traveler) ?? false;
    // Le destinataire d'un colis n'y gagne pas de chance.
    if (!asSender && !asTraveler) return;
    if ([..._loading, ..._ready].any((r) => r.moment == name)) return;
    unawaited(
      _prepare(
        _Request(
          name,
          account,
          widget.clock(),
          origin: signal.origin,
          bidId: parcel?.bidId,
          asTraveler: !asSender,
        ),
      ),
    );
  }

  Future<void> _prepare(_Request request) async {
    final cubit = widget.cubit!;
    if (cubit.isClosed || cubit.state.status == WheelsStatus.unavailable) {
      return;
    }
    _loading.add(request);
    try {
      // Déjà montrée pour cette période, d'après le dernier état lu : une
      // recherche relancée n'interroge pas le serveur à chaque fois.
      final known = cubit.state.overview?.moments
          .where((m) => m.moment == request.moment)
          .firstOrNull;
      if (known != null && !await _isDue(request, known)) return;
      await cubit.load();
      var offer = _offer(request);
      if (offer == null && WheelMomentName.granting.contains(request.moment)) {
        await Future<void>.delayed(kWheelGrantRetry);
        if (!mounted || cubit.isClosed) return;
        await cubit.load();
        offer = _offer(request);
      }
      if (!mounted || offer == null || !await _isDue(request, offer.moment)) {
        return;
      }
      request.delay = Duration(seconds: offer.moment.delaySeconds);
    } finally {
      _loading.remove(request);
    }
    if (!mounted) return;
    _ready.add(request);
    _tick();
  }

  WheelOffer? _offer(_Request request) {
    if (!mounted || widget.accountId() != request.account) return null;
    return wheelOfferFor(widget.cubit!.state.overview, request.moment);
  }

  Future<bool> _isDue(_Request request, WheelMoment moment) => widget.memory!
      .isDue(request.account, moment, widget.clock(), bidId: request.bidId);

  void _tick() {
    _timer?.cancel();
    _timer = null;
    if (!mounted) return;
    final now = widget.clock();
    // Trop tard, compte changé, ou chances jouées entre-temps.
    _ready.removeWhere(
      (r) =>
          now.difference(r.since) > kVideoModalMomentMaxAge ||
          _offer(r) == null,
    );
    if (_ready.isEmpty) return;
    for (final request in _ready) {
      if (now.difference(request.since) < request.delay) continue;
      final target = _targetFor(request);
      if (target == null) continue;
      _ready.remove(request);
      unawaited(_present(request, _offer(request)!, target));
      break;
    }
    if (_ready.isNotEmpty) _timer = Timer(kVideoModalMomentRetry, _tick);
  }

  /// L'écran qui a émis le moment tant qu'il est monté, sinon le shell ;
  /// `null` si la fenêtre ne peut pas s'ouvrir maintenant.
  BuildContext? _targetFor(_Request request) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return null;
    }
    if (VideoModalPresenter.isPresenting ||
        isVideoModalUserTyping() ||
        widget.isBusy()) {
      return null;
    }
    final origin = request.origin;
    final onOrigin = origin != null && origin.mounted;
    final target = onOrigin ? origin : context;
    return widget.canPresent(target, onShell: !onOrigin) ? target : null;
  }

  Future<void> _present(
    _Request request,
    WheelOffer offer,
    BuildContext target,
  ) async {
    final screen = target is StatefulElement ? target.widget : null;
    final share = screen is DonySuccessScreen ? screen.momentShare : null;
    final next = await VideoModalPresenter.exclusive<VoidCallback?>(
      () => _show(request, offer, target, share),
    );
    // Une fois la fenêtre refermée et le verrou rendu.
    if (target.mounted) next?.call();
    _tick();
  }

  /// Montre la fenêtre et rend l'action à lancer ensuite, s'il y en a une.
  Future<VoidCallback?> _show(
    _Request request,
    WheelOffer offer,
    BuildContext target,
    VoidCallback? share,
  ) async {
    final cubit = widget.cubit!;
    final name = request.moment;
    final properties = {'moment': name, 'content': offer.moment.content};
    void report(String action) => unawaited(cubit.recordDisplay(name, action));

    unawaited(
      widget.memory!.markShown(
        request.account,
        name,
        widget.clock(),
        bidId: request.bidId,
      ),
    );
    report('SHOWN');
    cubit.track(AnalyticsEvents.wheelModalShown, properties);

    var played = false;
    final result = await switch (offer) {
      final WheelPlayOffer play => showWheelPlaySheet(
        target,
        offer: play,
        wheels: cubit,
        createSpin:
            widget.createSpin ??
            (kind) => getIt<WheelSpinCubit>(param1: kind, param2: 'modal'),
        onPlayed: () {
          played = true;
          report('PLAYED');
        },
        asTraveler: request.asTraveler,
      ),
      final WheelObjectiveOffer objective => showWheelObjectiveSheet(
        target,
        offer: objective,
        canShare: share != null,
      ),
    };

    switch (result) {
      case WheelSheetWon(:final spin, :final rules):
        if (!target.mounted) return null;
        final route = await showWheelWinSheet(target, spin: spin, rules: rules);
        return route == null ? null : () => _push(target, route);
      case WheelSheetFollowed():
        final objective = (offer as WheelObjectiveOffer).objective;
        cubit.track(AnalyticsEvents.wheelObjectiveTapped, {
          'objective': objective.type.wire,
          'source': 'modal',
        });
        return share ?? () => _push(target, '/parcels/send-intro');
      case WheelSheetFinished():
        return null;
      case WheelSheetLater() || null:
        if (played) return null;
        final later = result != null;
        report(later ? 'LATER' : 'CLOSED');
        cubit.track(AnalyticsEvents.wheelModalDismissed, {
          ...properties,
          'action': later ? 'later' : 'closed',
        });
        return null;
    }
  }

  void _push(BuildContext target, String route) {
    if (!target.mounted) return;
    unawaited(GoRouter.maybeOf(target)?.push<Object?>(route));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
