import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/rewards_routes.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_blocked_view.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_notifications_sheet.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_play_area.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_win_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Roue des récompenses ou roue en or, selon le [WheelSpinCubit] fourni.
class WheelScreen extends StatefulWidget {
  const WheelScreen({super.key, required this.requestNotifications});

  /// Demande l'autorisation du système ; faux si elle est refusée.
  final Future<bool> Function() requestNotifications;

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen> {
  late final WheelsCubit _wheels = context.read<WheelsCubit>();
  late final AppLifecycleListener _lifecycle;

  WheelKind get _kind => context.read<WheelSpinCubit>().kind;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_open()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (!mounted) return;
    final kind = _kind;
    await _wheels.load();
    final status = _wheels.state.overview?.wheel(kind).status;
    if (!mounted || status == null) return;
    _wheels.track(AnalyticsEvents.wheelOpened, {
      'kind': kind.wire,
      'status': status.wire,
    });
  }

  void _refresh() {
    if (!mounted) return;
    unawaited(_wheels.load());
    // Un tour coupé se redemande dès que l'app revient ou que le réseau suit.
    unawaited(context.read<WheelSpinCubit>().resolvePending());
  }

  /// Ouvre un écran qui peut donner des chances, puis relit la roue.
  Future<void> _push(String location) async {
    await context.push<Object?>(location);
    _refresh();
  }

  Future<void> _onObjective(WheelObjectiveType type) {
    _wheels.track(AnalyticsEvents.wheelObjectiveTapped, {
      'objective': type.wire,
      'source': 'screen',
    });
    final verified =
        context.read<AuthBloc>().state.currentUser?.isKycVerified ?? false;
    return _push(switch (type) {
      WheelObjectiveType.parcelSent => '/parcels/send-intro',
      WheelObjectiveType.tripFirstParcel => '/trips/publish-intro',
      WheelObjectiveType.paymentMethodAdded => '/payments/commission-method',
      // Compte terminé : identité vérifiée et profil complet.
      WheelObjectiveType.accountCompleted =>
        verified ? '/profile/edit' : kycVerifyLocation(back: true),
    });
  }

  Future<void> _onAdult() async {
    final failure = await _wheels.confirmAdult();
    if (failure != null && mounted) {
      await ErrorPresenter.show(context, failure);
    }
  }

  Future<void> _onReminder(bool enabled) async {
    final failure = await _wheels.setReminder(enabled: enabled);
    if (!mounted) return;
    if (failure != null) {
      await ErrorPresenter.show(context, failure);
      return;
    }
    if (!enabled) return;
    final allowed = await widget.requestNotifications();
    if (!allowed && mounted) await showWheelNotificationsSheet(context);
  }

  Future<void> _onWon(WheelSpin spin, WheelRules? rules) async {
    final cubit = context.read<WheelSpinCubit>();
    final route = await showWheelWinSheet(context, spin: spin, rules: rules);
    if (!mounted) return;
    cubit.acknowledge();
    if (route != null) await _push(route);
  }

  @override
  Widget build(BuildContext context) {
    final gold = _kind == WheelKind.gold;
    final screen = Builder(
      builder: (context) => Scaffold(
        appBar: DonyAppBar(
          title: gold ? context.l10n.wheelGoldTitle : context.l10n.wheelTitle,
          bottom: const PreferredSize(
            preferredSize: Size.zero,
            child: SizedBox.shrink(),
          ),
        ),
        body: WheelSurface(
          onWon: (spin, rules) => unawaited(_onWon(spin, rules)),
          child: BlocBuilder<WheelsCubit, WheelsState>(
            builder: (context, state) =>
                BlocSelector<WheelSpinCubit, WheelSpinState, bool>(
                  selector: (spin) => spin.isOnWheel,
                  builder: (context, spinning) =>
                      _body(context, state, spinning),
                ),
          ),
        ),
      ),
    );
    return gold ? _GoldTheme(child: screen) : screen;
  }

  Widget _body(BuildContext context, WheelsState state, bool spinning) {
    final l = context.l10n;
    final overview = state.overview;
    if (overview == null) {
      return switch (state.status) {
        WheelsStatus.failure => _Message(
          title: l.commonSomethingWentWrong,
          body: ErrorPresenter.resolve(state.error, l10n: l).message,
          actionLabel: l.commonRetry,
          onAction: _refresh,
        ),
        WheelsStatus.unavailable => _Message(
          title: l.wheelClosedTitle,
          body: l.wheelClosedBody,
        ),
        _ => Center(
          child: CircularProgressIndicator(
            semanticsLabel: l.dsLoading,
            strokeWidth: 2,
          ),
        ),
      };
    }
    final wheel = overview.wheel(_kind);
    if (spinning || wheel.isReady) return _play(context, overview, wheel);
    return switch (wheel.status) {
      WheelStatus.closed => _Message(
        title: l.wheelClosedTitle,
        body: l.wheelClosedBody,
      ),
      WheelStatus.ageRequired => _AgeConfirmation(
        busy: state.ageBusy,
        onConfirm: () => unawaited(_onAdult()),
        onDecline: () =>
            context.canPop() ? context.pop() : context.go('/profile'),
      ),
      WheelStatus.suspended => _Message(
        title: l.wheelSuspendedTitle,
        body: l.wheelSuspendedBody,
        footer: _RulesLink(kind: _kind),
      ),
      // Prête sans chance ni case : rien à jouer, comme une série finie.
      WheelStatus.locked ||
      WheelStatus.ready when _kind == WheelKind.gold => _Message(
        title: l.wheelGoldLockedTitle,
        body: l.wheelGoldLockedBody,
        footer: _RulesLink(kind: _kind),
      ),
      _ => _waiting(context, state, overview, wheel),
    };
  }

  Widget _play(BuildContext context, WheelsOverview overview, Wheel wheel) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final gold = _kind == WheelKind.gold;
    final hasWallet = wheel.segments.any(
      (s) => s.type == WheelPrizeType.wallet,
    );
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  DonySpacing.lg,
                  DonySpacing.sm,
                  DonySpacing.lg,
                  DonySpacing.base,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      gold ? l.wheelGoldHeadline : l.wheelHeadline,
                      textAlign: TextAlign.center,
                      style: tt.displaySmall,
                    ),
                    const SizedBox(height: DonySpacing.xs),
                    Text(
                      gold && hasWallet ? l.wheelGoldSubhead : l.wheelSubhead,
                      textAlign: TextAlign.center,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.lg),
                    Center(
                      child: WheelPlayArea(
                        // Un petit écran garde les chances visibles.
                        maxSize: math.max(
                          220,
                          math.min(320, box.maxHeight * 0.5),
                        ),
                      ),
                    ),
                    if (!gold && overview.gold.isReady) ...[
                      const SizedBox(height: DonySpacing.lg),
                      _goldCard(overview.gold),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.sm,
                DonySpacing.lg,
                DonySpacing.sm,
              ),
              child: gold
                  // Terracotta et blanc, comme la maquette : le thème sombre
                  // donnerait un texte noir.
                  ? Theme(
                      data: _goldButtonTheme,
                      child: const WheelSpinButton(),
                    )
                  : const WheelSpinButton(),
            ),
            _RulesLink(kind: _kind),
          ],
        ),
      ),
    );
  }

  Widget _goldCard(Wheel gold) => WheelGoldCard(
    gold: gold,
    onTap: () => unawaited(_push(wheelLocation(WheelKind.gold))),
  );

  Widget _waiting(
    BuildContext context,
    WheelsState state,
    WheelsOverview overview,
    Wheel wheel,
  ) {
    final l = context.l10n;
    // Plafond du mois : une chance de plus ne se jouerait pas avant le mois
    // prochain, « rejouez tout de suite » serait faux.
    final canReplay =
        wheel.status != WheelStatus.monthlyCap && wheel.objectives.isNotEmpty;
    return RefreshIndicator(
      onRefresh: _wheels.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.base,
          DonySpacing.sm,
          DonySpacing.base,
          DonySpacing.xxl,
        ),
        children: [
          WheelWaitingCard(
            wheel: wheel,
            serverNow: _wheels.serverNow,
            onElapsed: _refresh,
            reminderEnabled: overview.reminderEnabled,
            onReminderChanged: state.reminderBusy
                ? null
                : (value) => unawaited(_onReminder(value)),
          ),
          if (canReplay) ...[
            const SizedBox(height: DonySpacing.xl),
            Text(
              l.wheelReplayTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: DonySpacing.md),
            WheelObjectivesCard(
              objectives: wheel.objectives,
              onTap: (type) => unawaited(_onObjective(type)),
            ),
          ],
          if (_kind == WheelKind.normal && !overview.gold.isClosed) ...[
            const SizedBox(height: DonySpacing.base),
            _goldCard(overview.gold),
          ],
          const SizedBox(height: DonySpacing.base),
          Center(child: _RulesLink(kind: _kind)),
        ],
      ),
    );
  }
}

final ThemeData _goldButtonTheme = AppTheme.light();

/// Écran de la roue en or : bleu nuit dans les deux thèmes.
class _GoldTheme extends StatelessWidget {
  const _GoldTheme({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = AppTheme.dark(
      a11y: A11yThemeOptions(
        highContrast: context.a11y.highContrast,
        reduceMotion: MediaQuery.disableAnimationsOf(context),
        underlineLinks: context.a11y.underlineLinks,
      ),
    );
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: DonyColors.ink800,
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: DonyColors.ink800,
        ),
        // Pastilles des chances : blanches sur le bleu nuit.
        colorScheme: base.colorScheme.copyWith(
          primary: DonyColors.neutral0,
          surfaceContainerHighest: DonyColors.ink500,
        ),
      ),
      child: child,
    );
  }
}

class _RulesLink extends StatelessWidget {
  const _RulesLink({required this.kind});

  final WheelKind kind;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const Key('wheel-rules-link'),
    style: TextButton.styleFrom(
      minimumSize: const Size(44, kDonyMinTapTarget),
      foregroundColor: Theme.of(context).colorScheme.primary,
    ),
    onPressed: () => unawaited(context.push(wheelRulesLocation(kind))),
    child: Text(context.l10n.wheelRulesLink, maxLines: 1, softWrap: false),
  );
}

/// Majorité jamais confirmée : une question, aucune date demandée.
class _AgeConfirmation extends StatelessWidget {
  const _AgeConfirmation({
    required this.busy,
    required this.onConfirm,
    required this.onDecline,
  });

  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: _Message(title: l.wheelAgeTitle, body: l.wheelAgeBody),
          ),
          Padding(
            padding: const EdgeInsets.all(DonySpacing.lg),
            child: Column(
              children: [
                DonyButton(
                  key: const Key('wheel-age-confirm'),
                  label: l.wheelAgeConfirm,
                  isLoading: busy,
                  onPressed: onConfirm,
                ),
                const SizedBox(height: DonySpacing.sm),
                DonyButton(
                  key: const Key('wheel-age-decline'),
                  label: l.wheelAgeDecline,
                  variant: DonyButtonVariant.ghost,
                  onPressed: onDecline,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// État sans roue à jouer : un titre, une explication, une action au plus.
class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.footer,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyEmptyState(
            title: title,
            description: body,
            iconAsset: 'wheel',
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          ?footer,
        ],
      ),
    ),
  );
}
