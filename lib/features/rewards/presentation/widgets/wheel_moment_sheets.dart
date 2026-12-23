import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/rewards/bloc/wheel_moment_offer.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_play_area.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Issue de la fenêtre de la roue ; `null` : fermée d'un geste ou par la croix.
sealed class WheelSheetResult {
  const WheelSheetResult();
}

final class WheelSheetLater extends WheelSheetResult {
  const WheelSheetLater();
}

/// Série jouée jusqu'au bout sans gagner.
final class WheelSheetFinished extends WheelSheetResult {
  const WheelSheetFinished();
}

/// L'action de l'objectif est choisie (partager, publier).
final class WheelSheetFollowed extends WheelSheetResult {
  const WheelSheetFollowed();
}

final class WheelSheetWon extends WheelSheetResult {
  const WheelSheetWon(this.spin, this.rules);

  final WheelSpin spin;
  final WheelRules? rules;
}

/// Ferme la feuille de [context], et elle seule : jamais la route du dessous
/// si elle se ferme déjà, ni celle posée par-dessus.
void _closeSheet(BuildContext context, [WheelSheetResult? result]) {
  final route = ModalRoute.of(context);
  if (route == null || !route.isActive) return;
  if (route.isCurrent) {
    Navigator.of(context).pop(result);
  } else {
    route.navigator?.removeRoute(route, result);
  }
}

/// Titre et texte d'une roue prête, selon l'origine de ses chances. Le nombre
/// gagné est celui de la série entière, jamais ce qu'il en reste.
(String title, String body) wheelPlayTexts(
  AppLocalizations l,
  WheelPlayOffer offer,
) {
  final wheel = offer.wheel;
  if (offer.kind == WheelKind.gold) {
    final hasWallet = wheel.segments.any(
      (s) => s.type == WheelPrizeType.wallet,
    );
    return (
      l.wheelGoldHeadline,
      hasWallet ? l.wheelGoldSubhead : l.wheelSubhead,
    );
  }
  final earned = switch (wheel.seriesSource) {
    'ACCOUNT_COMPLETED' => l.wheelModalAccountBody,
    'PARCEL_SENT' => l.wheelModalSenderBody,
    'TRIP_FIRST_PARCEL' => l.wheelModalTravelerBody,
    _ => null,
  };
  if (earned != null && wheel.chancesTotal > 0) {
    return (l.wheelModalEarnedTitle(wheel.chancesTotal), earned);
  }
  return (l.wheelModalReadyTitle, l.wheelModalReadyBody(wheel.chancesLeft));
}

/// Roue jouable sur place. [createSpin] : le tour appartient à la feuille.
/// [onPlayed] : premier tour lancé.
Future<WheelSheetResult?> showWheelPlaySheet(
  BuildContext context, {
  required WheelPlayOffer offer,
  required WheelsCubit wheels,
  required WheelSpinCubit Function(WheelKind kind) createSpin,
  required VoidCallback onPlayed,
}) {
  final (title, body) = wheelPlayTexts(context.l10n, offer);
  return DonyBottomSheet.show<WheelSheetResult>(
    context,
    analyticsName: 'wheel/play',
    wrapper: (child) => MultiBlocProvider(
      providers: [
        BlocProvider<WheelsCubit>.value(value: wheels),
        BlocProvider(create: (_) => createSpin(offer.kind)),
      ],
      child: child,
    ),
    stickyBottom: Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WheelSpinButton(
            onFinished: () => _closeSheet(sheet, const WheelSheetFinished()),
          ),
          const SizedBox(height: DonySpacing.sm),
          const _LaterButton(),
        ],
      ),
    ),
    child: _PlayContent(title: title, body: body, onPlayed: onPlayed),
  );
}

class _PlayContent extends StatefulWidget {
  const _PlayContent({
    required this.title,
    required this.body,
    required this.onPlayed,
  });

  final String title;
  final String body;
  final VoidCallback onPlayed;

  @override
  State<_PlayContent> createState() => _PlayContentState();
}

class _PlayContentState extends State<_PlayContent> {
  bool _played = false;

  void _onSpin(BuildContext context, WheelSpinState state) {
    if (state.phase == WheelSpinPhase.spinning && !_played) {
      _played = true;
      widget.onPlayed();
    }
    // Refus du serveur : plus rien à jouer ici, le message est déjà affiché.
    // Seule une clé rejetée laisse retenter un tour.
    final error = state.error;
    if (state.phase == WheelSpinPhase.idle &&
        error is AppException &&
        error.code != 'wheel-key-conflict') {
      _closeSheet(context, const WheelSheetFinished());
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<WheelSpinCubit, WheelSpinState>(
        listener: _onSpin,
        child: WheelSurface(
          onWon: (spin, rules) =>
              _closeSheet(context, WheelSheetWon(spin, rules)),
          child: Column(
            children: [
              _Header(title: widget.title, body: widget.body),
              const SizedBox(height: DonySpacing.lg),
              const WheelPlayArea(maxSize: 248),
            ],
          ),
        ),
      );
}

/// Objectif qui ouvrira la roue, en trois étapes. [canShare] : l'écran sait
/// partager ce qui vient d'être publié ; sans lui, seul « Plus tard » reste.
Future<WheelSheetResult?> showWheelObjectiveSheet(
  BuildContext context, {
  required WheelObjectiveOffer offer,
  required bool canShare,
}) {
  final l = context.l10n;
  final chances = offer.objective.chances;
  final (
    String title,
    String body,
    List<String> steps,
    bool published,
    String action,
  ) = switch (offer.moment.moment) {
    WheelMomentName.tripPublished => (
      l.wheelModalTripTitle,
      l.wheelModalTripBody(chances),
      [l.wheelStepTripPublished, l.wheelStepFirstParcel],
      true,
      l.wheelModalShareTrip,
    ),
    WheelMomentName.requestPublished => (
      l.wheelModalRequestTitle,
      l.wheelModalRequestBody(chances),
      [l.wheelStepRequestPublished, l.wheelStepParcelConfirmed],
      true,
      l.wheelModalShareRequest,
    ),
    _ => (
      l.wheelModalSearchTitle,
      l.wheelModalSearchBody(chances),
      [l.wheelStepRequestPublished, l.wheelStepParcelConfirmed],
      false,
      l.wheelModalPublishRequest,
    ),
  };
  return DonyBottomSheet.show<WheelSheetResult>(
    context,
    analyticsName: 'wheel/objective',
    stickyBottom: Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canShare || !published) ...[
            DonyButton(
              key: const Key('wheel-objective-action'),
              label: action,
              onPressed: () => _closeSheet(sheet, const WheelSheetFollowed()),
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
          const _LaterButton(),
        ],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(title: title, body: body, icon: 'wheel'),
        const SizedBox(height: DonySpacing.base),
        _Steps(
          labels: [...steps, l.wheelStepChances(chances)],
          firstDone: published,
        ),
      ],
    ),
  );
}

class _LaterButton extends StatelessWidget {
  const _LaterButton();

  @override
  Widget build(BuildContext context) => DonyButton(
    key: const Key('wheel-modal-later'),
    label: context.l10n.commonLater,
    variant: DonyButtonVariant.secondary,
    onPressed: () => _closeSheet(context, const WheelSheetLater()),
  );
}

/// Titre centré, croix à droite.
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.body, this.icon});

  final String title;
  final String body;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: kDonyMinTapTarget + DonySpacing.xs,
            vertical: DonySpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (icon case final name?) ...[
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: DonyIcon(name, color: cs.primary),
                  ),
                ),
                const SizedBox(height: DonySpacing.base),
              ],
              Text(
                title,
                key: const Key('wheel-modal-title'),
                textAlign: TextAlign.center,
                style: tt.displaySmall?.copyWith(height: 1.2),
              ),
              const SizedBox(height: DonySpacing.sm),
              Text(
                body,
                textAlign: TextAlign.center,
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: IconButton(
            key: const Key('wheel-modal-close'),
            tooltip: context.l10n.commonClose,
            style: IconButton.styleFrom(
              backgroundColor: cs.surfaceContainerHighest,
              fixedSize: const Size.square(kDonyMinTapTarget),
            ),
            onPressed: () => _closeSheet(context),
            icon: DonyIcon('x', size: 18, color: cs.onSurface),
          ),
        ),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.labels, required this.firstDone});

  final List<String> labels;

  /// La première étape vient d'être franchie.
  final bool firstDone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: donyInsetCardColor(context),
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
      ),
      child: Column(
        spacing: DonySpacing.md,
        children: [
          for (final (i, label) in labels.indexed)
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: firstDone && i == 0
                        ? cs.successLight
                        : cs.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: firstDone && i == 0
                      ? DonyIcon('check', size: 16, color: cs.success)
                      : Text(
                          '${i + 1}',
                          style: tt.labelLarge?.copyWith(color: cs.primary),
                        ),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(child: Text(label, style: tt.titleMedium)),
              ],
            ),
        ],
      ),
    );
  }
}
