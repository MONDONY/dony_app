import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/matching/bloc/trip_capacity_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pas du compteur de capacité, en kilos.
const double kCapacityStep = 1;

/// Garde de la place, à appeler AVANT d'accepter [bid] : une demande ne prend
/// aucune place tant qu'elle n'est pas acceptée, donc elle peut peser plus que
/// les kilos restants du trajet. Dans ce cas, ouvre la feuille « Augmenter la
/// capacité » ; le voyageur ne peut accepter qu'après l'avoir fait, sinon il
/// ne peut que refuser.
///
/// Rend `true` tout de suite quand la demande tient (ou quand rien ne permet
/// de le dire : colis sans poids, trajet au volume, lecture en échec : le
/// serveur reste juge), `true` une fois la capacité augmentée, `false` si la
/// feuille est fermée sans l'avoir fait.
Future<bool> ensureTripCapacity(BuildContext context, BidModel bid) async {
  final kg = bid.weightKg;
  if (kg == null || kg <= 0 || bid.announcementId.isEmpty) return true;
  if (!getIt.isRegistered<TripCapacityCubit>()) return true;
  final cubit = getIt<TripCapacityCubit>();
  try {
    await cubit.check(announcementId: bid.announcementId, requestedKg: kg);
    if (cubit.state.status != TripCapacityStatus.insufficient ||
        !context.mounted) {
      return true;
    }
    return await showIncreaseCapacitySheet(
          context,
          cubit,
          announcementId: bid.announcementId,
        ) ??
        false;
  } finally {
    await cubit.close();
  }
}

/// Feuille « Augmenter la capacité » : le compteur part du plus petit total
/// qui permet d'accepter la demande. Se ferme sur `true` dès que le serveur a
/// enregistré la capacité.
Future<bool?> showIncreaseCapacitySheet(
  BuildContext context,
  TripCapacityCubit cubit, {
  required String announcementId,
}) {
  final minimum = cubit.state.minimumTotalKg.ceilToDouble();
  final newTotal = ValueNotifier<double>(minimum);
  return DonyBottomSheet.show<bool>(
    context,
    title: context.l10n.tripCapacityIncreaseTitle,
    analyticsName: 'trip/capacity-increase',
    wrapper: (child) => BlocProvider<TripCapacityCubit>.value(
      value: cubit,
      child: BlocListener<TripCapacityCubit, TripCapacityState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            curr.status == TripCapacityStatus.increased,
        listener: (ctx, _) => Navigator.of(ctx).pop(true),
        child: child,
      ),
    ),
    child: _IncreaseCapacityBody(newTotal: newTotal, minimum: minimum),
    stickyBottom: BlocBuilder<TripCapacityCubit, TripCapacityState>(
      builder: (context, state) => DonyButton(
        key: const Key('trip-capacity-increase-button'),
        label: context.l10n.tripCapacityIncreaseButton,
        isLoading: state.status == TripCapacityStatus.saving,
        onPressed: () => cubit.increase(
          announcementId: announcementId,
          newTotalKg: newTotal.value,
        ),
      ),
    ),
  );
}

class _IncreaseCapacityBody extends StatelessWidget {
  const _IncreaseCapacityBody({required this.newTotal, required this.minimum});

  final ValueNotifier<double> newTotal;
  final double minimum;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final state = context.watch<TripCapacityCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.tripCapacityIncreaseIntro(
            formatWeightKg(l, state.requestedKg),
            formatWeightKg(l, state.remainingKg),
          ),
          style: tt.bodyMedium?.copyWith(color: cs.onSurface),
        ),
        const SizedBox(height: DonySpacing.lg),
        Text(
          l.tripCapacityIncreaseNewTotal,
          style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        ValueListenableBuilder<double>(
          valueListenable: newTotal,
          builder: (context, value, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoundStepButton(
                key: const Key('trip-capacity-decrement'),
                iconAsset: 'minus',
                semanticLabel: l.bidWizardWeightLess,
                filled: false,
                onPressed: value - kCapacityStep >= minimum
                    ? () => newTotal.value = value - kCapacityStep
                    : null,
              ),
              const SizedBox(width: DonySpacing.lg),
              Text(
                formatWeightKg(l, value),
                key: const Key('trip-capacity-value'),
                style: tt.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(width: DonySpacing.lg),
              RoundStepButton(
                key: const Key('trip-capacity-increment'),
                iconAsset: 'plus',
                semanticLabel: l.bidWizardWeightMore,
                filled: true,
                onPressed: () => newTotal.value = value + kCapacityStep,
              ),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.md),
        Text(
          l.tripCapacityIncreaseHint,
          textAlign: TextAlign.center,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        if (state.status == TripCapacityStatus.failed &&
            state.error != null) ...[
          const SizedBox(height: DonySpacing.md),
          Text(
            ErrorPresenter.resolve(state.error, l10n: l).message,
            key: const Key('trip-capacity-error'),
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.error),
          ),
        ],
      ],
    );
  }
}
