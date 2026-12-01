import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Bloc des confirmations de l'app (singleton), `null` hors de l'app montée
/// (tests d'un écran isolé) : rien n'est alors proposé.
PendingConfirmationBloc? appPendingConfirmationBloc() =>
    getIt.isRegistered<PendingConfirmationBloc>()
    ? getIt<PendingConfirmationBloc>()
    : null;

/// Vrai quand le service des déclarations répond. Un back ancien ou
/// l'interrupteur éteint (404) masque tous les boutons de déclaration.
bool pendingConfirmationsAvailable() =>
    appPendingConfirmationBloc()?.state.availability ==
    PendingAvailability.available;

/// Carte de déclaration de la fiche du colis (« J'ai donné mon colis »).
class DeclarationCard extends StatelessWidget {
  const DeclarationCard({
    super.key,
    required this.bid,
    required this.isSender,
    this.pending,
  });

  final BidModel bid;
  final bool isSender;

  /// Bloc des confirmations (par défaut celui de l'app).
  final PendingConfirmationBloc? pending;

  /// La carte a quelque chose à proposer pour [bid].
  static bool shows(BidModel bid, {required bool isSender}) =>
      parcelDeclarationOfferFor(
        bid,
        isSender: isSender,
        available: pendingConfirmationsAvailable(),
      ) !=
      null;

  @override
  Widget build(BuildContext context) {
    final pending = this.pending ?? appPendingConfirmationBloc();
    if (pending == null) return const SizedBox.shrink();
    return BlocBuilder<PendingConfirmationBloc, PendingConfirmationState>(
      bloc: pending,
      buildWhen: (a, b) => a.availability != b.availability,
      builder: (context, state) {
        final offer = parcelDeclarationOfferFor(
          bid,
          isSender: isSender,
          available: state.availability == PendingAvailability.available,
        );
        if (offer == null) return const SizedBox.shrink();
        return BlocProvider<ParcelDeclarationCubit>(
          create: (_) => getIt<ParcelDeclarationCubit>(),
          child: _DeclarationCardBody(bid: bid, offer: offer),
        );
      },
    );
  }
}

class _DeclarationCardBody extends StatelessWidget {
  const _DeclarationCardBody({required this.bid, required this.offer});

  final BidModel bid;
  final ParcelDeclarationOffer offer;

  Future<void> _confirmHandedOver(BuildContext context, String name) async {
    final l = context.l10n;
    final cubit = context.read<ParcelDeclarationCubit>();
    final ok = await DonyDialog.show(
      context,
      title: l.parcelDeclarationHandoverConfirmTitle(name),
      confirmLabel: l.pendingAskHandoverYes,
      cancelLabel: l.commonCancel,
    );
    if (ok != true) return;
    await cubit.declareHandedOver(bid.id, surface: 'parcel');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = firstNameOf(bid.travelerName);
    return BlocConsumer<ParcelDeclarationCubit, ParcelDeclarationState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case ParcelDeclarationStatus.success:
            context.read<BidBloc>().add(BidDetailRequested(bid.id));
            DonySnackbar.show(
              context,
              message: l.parcelDeclarationSent(name),
              type: DonySnackbarType.success,
            );
          case ParcelDeclarationStatus.failure:
            ErrorPresenter.show(context, state.error);
          case ParcelDeclarationStatus.idle:
          case ParcelDeclarationStatus.submitting:
            break;
        }
      },
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.card),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DonySpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.parcelDeclarationHandoverTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: DonySpacing.xs),
              Text(
                l.parcelDeclarationHandoverBody(name),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: DonySpacing.md),
              DonyButton(
                label: l.parcelDeclarationHandoverButton,
                variant: DonyButtonVariant.secondary,
                isLoading: state.submitting,
                onPressed: () => _confirmHandedOver(context, name),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
