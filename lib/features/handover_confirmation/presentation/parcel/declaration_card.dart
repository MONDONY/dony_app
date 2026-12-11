import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/data/models/bid_declaration.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/delivered_declaration_sheet.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/ratings/presentation/open_rating.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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

/// Vrai quand la déclaration de livraison de [bidId] a été refusée en 409
/// `delivery-dispute-decided` pendant la session.
bool _deliveryDecidedNoted(PendingConfirmationState? state, String bidId) =>
    state?.deliveryDecidedBidIds.contains(bidId) ?? false;

/// Carte de déclaration de la fiche du colis : « J'ai donné mon colis »
/// (expéditeur, colis accepté), « Reçu » (expéditeur) et « J'ai livré »
/// (voyageur) une fois le trajet parti. Livraison déjà tranchée par
/// l'équipe : un bandeau remplace « J'ai livré ».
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
        deliveryDecided: _deliveryDecidedNoted(
          appPendingConfirmationBloc()?.state,
          bid.id,
        ),
      ) !=
      null;

  @override
  Widget build(BuildContext context) {
    final pending = this.pending ?? appPendingConfirmationBloc();
    if (pending == null) return const SizedBox.shrink();
    return BlocBuilder<PendingConfirmationBloc, PendingConfirmationState>(
      bloc: pending,
      buildWhen: (a, b) =>
          a.availability != b.availability ||
          _deliveryDecidedNoted(a, bid.id) != _deliveryDecidedNoted(b, bid.id),
      builder: (context, state) {
        final offer = parcelDeclarationOfferFor(
          bid,
          isSender: isSender,
          available: state.availability == PendingAvailability.available,
          deliveryDecided: _deliveryDecidedNoted(state, bid.id),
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

  /// Colis payé en espèces : le voyageur est payé en main propre, Yadony ne
  /// verse rien à la livraison. Les textes ne parlent alors pas de paiement.
  static bool _paidInCash(BidModel bid) =>
      bid.paymentMethod == BidPaymentMethod.cash;

  Future<void> _onPressed(BuildContext context) async {
    final l = context.l10n;
    final cubit = context.read<ParcelDeclarationCubit>();
    final traveler = firstNameOf(bid.travelerName);
    switch (offer) {
      case ParcelDeclarationOffer.handedOver:
        final ok = await DonyDialog.show(
          context,
          title: l.parcelDeclarationHandoverConfirmTitle(traveler),
          confirmLabel: l.pendingAskHandoverYes,
          cancelLabel: l.commonCancel,
        );
        if (ok == true) {
          await cubit.declareHandedOver(bid.id, surface: 'parcel');
        }
      case ParcelDeclarationOffer.received:
        // Livraison close (et, hors espèces, versement au voyageur) :
        // irréversible, toujours confirmé.
        final ok = await DonyDialog.show(
          context,
          title: l.parcelDeclarationReceivedConfirmTitle,
          message: _paidInCash(bid)
              ? l.parcelDeclarationReceivedConfirmBodyCash
              : l.parcelDeclarationReceivedConfirmBody(traveler),
          confirmLabel: l.parcelDeclarationReceivedConfirm,
          cancelLabel: l.commonCancel,
          variant: DonyDialogVariant.destructive,
        );
        if (ok == true) await cubit.declareReceived(bid.id);
      case ParcelDeclarationOffer.delivered:
        await DeliveredDeclarationSheet.show(context, bid);
      case ParcelDeclarationOffer.withdrawHandover:
        final id = currentDeclaration(bid, BidDeclaration.stageHandover)?.id;
        if (id != null) {
          await cubit.respond(id, RespondAction.withdraw, surface: 'parcel');
        }
      case ParcelDeclarationOffer.correctToReceived:
        final id = currentDeclaration(bid, BidDeclaration.stageHandover)?.id;
        if (id != null) {
          await cubit.respond(
            id,
            RespondAction.correctToReceived,
            surface: 'parcel',
          );
        }
      case ParcelDeclarationOffer.waitingTraveler:
      case ParcelDeclarationOffer.waitingSender:
      case ParcelDeclarationOffer.deliveryDecided:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final traveler = firstNameOf(bid.travelerName);
    final sender = firstNameOf(bid.senderName);
    final autoAt = currentDeclaration(
      bid,
      BidDeclaration.stageDelivery,
    )?.autoConfirmAt;
    // Attente de l'autre partie : une ligne, sans bouton.
    final String? waiting = switch (offer) {
      ParcelDeclarationOffer.waitingTraveler =>
        l.parcelDeclarationWaitingTraveler(traveler),
      ParcelDeclarationOffer.waitingSender =>
        autoAt == null
            ? l.parcelDeclarationWaitingSenderNoAuto(sender)
            : l.parcelDeclarationWaitingSender(
                sender,
                formatDeclarationMoment(l.localeName, autoAt),
              ),
      _ => null,
    };
    if (waiting != null) {
      return DonyStatusBanner(
        type: DonyStatusBannerType.info,
        message: waiting,
      );
    }
    if (offer == ParcelDeclarationOffer.deliveryDecided) {
      return const DeliveryDecidedBanner();
    }
    final (title, body, label) = switch (offer) {
      ParcelDeclarationOffer.handedOver => (
        l.parcelDeclarationHandoverTitle,
        l.parcelDeclarationHandoverBody(traveler),
        l.parcelDeclarationHandoverButton,
      ),
      ParcelDeclarationOffer.received => (
        l.parcelDeclarationReceivedTitle,
        _paidInCash(bid)
            ? l.parcelDeclarationReceivedBodyCash
            : l.parcelDeclarationReceivedBody(traveler),
        l.pendingReceived,
      ),
      ParcelDeclarationOffer.delivered => (
        l.parcelDeclarationDeliveredTitle,
        l.parcelDeclarationDeliveredBody,
        l.parcelDeclarationDeliveredButton,
      ),
      ParcelDeclarationOffer.withdrawHandover => (
        l.pendingDeniedNoticeTitle(traveler),
        l.pendingDeniedNoticeBodyNoMoment,
        l.pendingDeniedNoticeMistake,
      ),
      ParcelDeclarationOffer.correctToReceived => (
        l.parcelDeclarationCorrectTitle,
        l.parcelDeclarationCorrectBody,
        l.parcelDeclarationCorrectButton,
      ),
      ParcelDeclarationOffer.waitingTraveler ||
      ParcelDeclarationOffer.waitingSender ||
      ParcelDeclarationOffer.deliveryDecided => ('', '', ''),
    };
    return BlocConsumer<ParcelDeclarationCubit, ParcelDeclarationState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case ParcelDeclarationStatus.success:
            context.read<BidBloc>().add(BidDetailRequested(bid.id));
            // « Reçu » : la livraison est close, l'expéditeur arrive sur la
            // file des avis placée sur ce colis (si le back la sert).
            final router = GoRouter.maybeOf(context);
            if (router != null &&
                state.lastResponse == null &&
                state.lastAction == DeclareAction.received) {
              unawaited(
                openRatingQueueAfterReceived(
                  (location) => unawaited(router.push<void>(location)),
                  bid.id,
                ),
              );
            }
            DonySnackbar.show(
              context,
              message: switch ((state.lastResponse, state.lastAction)) {
                (RespondAction.correctToReceived, _) =>
                  l.parcelDeclarationCorrected,
                (RespondAction.withdraw, _) => l.parcelDeclarationWithdrawn,
                (_, DeclareAction.received) => l.parcelDeclarationReceivedDone,
                (_, DeclareAction.delivered) => l.parcelDeclarationSent(sender),
                _ => l.parcelDeclarationSent(traveler),
              },
              type: DonySnackbarType.success,
            );
          case ParcelDeclarationStatus.failure:
            // Livraison déjà tranchée : le message invite à contacter le
            // support, le bouton y mène. Routeur lu tout de suite : la carte
            // se change en bandeau juste après.
            final router = state.error?.code == kDeliveryDisputeDecidedCode
                ? GoRouter.maybeOf(context)
                : null;
            ErrorPresenter.show(
              context,
              state.error,
              actionLabel: router == null ? null : l.supportContactCta,
              onAction: router == null
                  ? null
                  : () => unawaited(router.push<void>('/support')),
            );
          case ParcelDeclarationStatus.idle:
          case ParcelDeclarationStatus.submitting:
            break;
        }
      },
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.card),
          border: donyCardBorder(context),
          boxShadow: DonyShadow.sm,
        ),
        child: Padding(
          padding: const EdgeInsets.all(DonySpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: DonySpacing.xs),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: DonySpacing.md),
              DonyButton(
                label: label,
                variant: DonyButtonVariant.secondary,
                isLoading: state.submitting,
                onPressed: () => _onPressed(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// À la place de « J'ai livré » quand l'équipe a déjà tranché un litige sur
/// la livraison (yadony-back #811) : la livraison passe par le code de
/// retrait du destinataire ou par le support, que le lien ouvre.
class DeliveryDecidedBanner extends StatelessWidget {
  const DeliveryDecidedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyStatusBanner(
      type: DonyStatusBannerType.warning,
      icon: Icons.gavel_rounded,
      message: l.parcelDeclarationDeliveryDecided,
      action: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          key: const ValueKey('delivery-decided-support'),
          onPressed: () => unawaited(context.push<void>('/support')),
          child: Text(l.supportContactCta, maxLines: 1, softWrap: false),
        ),
      ),
    );
  }
}
