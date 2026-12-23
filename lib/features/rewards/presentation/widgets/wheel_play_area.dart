import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Entoure toute surface qui montre la roue (écran, feuille), jouable ou en
/// attente : à l'ouverture, redemande un tour resté sans résultat montré, puis
/// annonce chaque résultat. L'appelant montre le gain dans [onWon] et appelle
/// [WheelSpinCubit.acknowledge].
class WheelSurface extends StatefulWidget {
  const WheelSurface({super.key, required this.onWon, required this.child});

  final void Function(WheelSpin spin, WheelRules? rules) onWon;
  final Widget child;

  @override
  State<WheelSurface> createState() => _WheelSurfaceState();
}

class _WheelSurfaceState extends State<WheelSurface> {
  ModalRoute<Object?>? _route;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<WheelSpinCubit>()
      ..attach(() => _route?.isActive ?? true);
    unawaited(cubit.resolvePending());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  void _onState(BuildContext context, WheelSpinState state) {
    final l = context.l10n;
    final spin = state.spin;
    switch (state.phase) {
      case WheelSpinPhase.settled || WheelSpinPhase.revealed when spin != null:
        final late = state.phase == WheelSpinPhase.revealed;
        if (spin.won) {
          unawaited(HapticFeedback.mediumImpact());
          _announce(context, wheelWinTitle(l, spin.prize));
          widget.onWon(spin, state.rules);
        } else if (late) {
          DonySnackbar.show(context, message: l.wheelLateLost);
          context.read<WheelSpinCubit>().acknowledge();
        } else {
          unawaited(HapticFeedback.lightImpact());
          _announce(
            context,
            '${l.wheelLostTitle}. ${l.wheelLostMore(spin.wheel.chancesLeft)}', // i18n-ignore : format, valeurs déjà localisées
          );
        }
      case WheelSpinPhase.failed:
        _announce(context, l.wheelSpinFailed);
      case WheelSpinPhase.idle when state.error != null:
        unawaited(ErrorPresenter.show(context, state.error));
      default:
        break;
    }
  }

  void _announce(BuildContext context, String message) => unawaited(
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      BlocListener<WheelSpinCubit, WheelSpinState>(
        listener: _onState,
        child: widget.child,
      );
}

/// La roue, ses chances et le résultat d'un tour, sans bouton : celui-ci est
/// un [WheelSpinButton] posé à part, dans la barre du bas d'un écran ou dans
/// le `stickyBottom` d'une feuille. Les deux lisent le même [WheelSpinCubit],
/// sous une [WheelSurface].
class WheelPlayArea extends StatelessWidget {
  const WheelPlayArea({super.key, this.maxSize = 320});

  /// Côté maximal de la roue.
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WheelSpinCubit>();
    final kind = cubit.kind;
    final wheel = context.select<WheelsCubit, Wheel?>(
      (c) => c.state.overview?.wheel(kind),
    );
    return BlocBuilder<WheelSpinCubit, WheelSpinState>(
      builder: (context, state) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxSize),
            child: WheelView(
              segments: state.segments.isEmpty
                  ? wheel?.segments ?? const []
                  : state.segments,
              phase: state.phase,
              targetIndex: state.spin?.segmentIndex,
              gold: kind == WheelKind.gold,
              onLanded: cubit.landed,
            ),
          ),
          const SizedBox(height: DonySpacing.base),
          if ((wheel?.chancesTotal ?? 0) > 0) ...[
            _ChanceDots(left: wheel!.chancesLeft, total: wheel.chancesTotal),
            const SizedBox(height: DonySpacing.sm),
          ],
          _Caption(state: state, chancesLeft: wheel?.chancesLeft ?? 0),
        ],
      ),
    );
  }
}

/// Une pastille par chance de la série : pleine si elle reste à jouer.
class _ChanceDots extends StatelessWidget {
  const _ChanceDots({required this.left, required this.total});

  final int left;
  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: DonyDuration.base,
              margin: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < left ? cs.primary : cs.surfaceContainerHighest,
              ),
            ),
        ],
      ),
    );
  }
}

/// Texte sous la roue : chances, résultat perdu ou absence de réponse. Garde
/// deux lignes de haut pour que la roue ne bouge pas d'un état à l'autre.
class _Caption extends StatelessWidget {
  const _Caption({required this.state, required this.chancesLeft});

  final WheelSpinState state;
  final int chancesLeft;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final spin = state.spin;
    final settled = state.phase == WheelSpinPhase.settled && spin != null;
    final (String title, String? detail) = switch (state.phase) {
      WheelSpinPhase.settled when settled && spin.won => (
        wheelWinTitle(l, spin.prize),
        null,
      ),
      WheelSpinPhase.settled => (
        l.wheelLostTitle,
        l.wheelLostMore(spin?.wheel.chancesLeft ?? chancesLeft),
      ),
      WheelSpinPhase.failed => (l.wheelSpinFailed, null),
      _ => (l.wheelChancesLeft(chancesLeft), null),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: AnimatedSwitcher(
        duration: DonyDuration.base,
        child: Column(
          key: ValueKey(title),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              key: const Key('wheel-caption'),
              textAlign: TextAlign.center,
              style: tt.titleLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: DonySpacing.xxs),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bouton de la roue : tourner, réessayer le même tour, ou passer à la suite
/// quand la série est finie.
class WheelSpinButton extends StatelessWidget {
  const WheelSpinButton({super.key, this.onFinished});

  /// Série finie sur un tour perdu. Par défaut, la roue rend la main à son
  /// état d'attente ; une feuille peut se fermer.
  final VoidCallback? onFinished;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<WheelSpinCubit>();
    final gold = cubit.kind == WheelKind.gold;
    final ready = context.select<WheelsCubit, bool>(
      (c) => c.state.overview?.wheel(cubit.kind).isReady ?? false,
    );
    return BlocBuilder<WheelSpinCubit, WheelSpinState>(
      builder: (context, state) {
        final failed = state.phase == WheelSpinPhase.failed;
        // Plus rien à jouer, même si la roue s'est vidée sans tour ici : le
        // bouton ne reste jamais sans effet.
        final finished =
            !ready &&
            (state.phase == WheelSpinPhase.settled ||
                state.phase == WheelSpinPhase.idle);
        return DonyButton(
          key: const Key('wheel-spin-button'),
          label: failed
              ? l.commonRetry
              : finished
              ? l.commonContinue
              : l.wheelSpinAction,
          variant: gold ? DonyButtonVariant.accent : DonyButtonVariant.primary,
          isLoading: state.isBusy,
          onPressed: finished
              ? onFinished ?? cubit.acknowledge
              : () => unawaited(cubit.spin()),
        );
      },
    );
  }
}
