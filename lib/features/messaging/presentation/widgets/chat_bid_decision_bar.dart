import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart';
import 'package:dony/features/matching/presentation/widgets/action_bars/bid_detail_action_bars.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:dony/features/tracking/presentation/tracking_consent_prompt.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Barre « Refuser / Accepter » du chat d'un colis, côté voyageur, tant qu'il
/// n'a pas répondu à la demande : il a pu poser ses questions à l'expéditeur
/// (« Poser une question » de la fiche de la demande) et décide ici, sans
/// quitter la conversation.
///
/// Ce widget possède ses propres [BidBloc] et [BidAcceptanceBloc] : le chat n'en
/// fournit pas. Il charge le colis par [bidId], n'affiche la barre que pour une
/// demande en attente (`PENDING`, `PAYMENT_ESCROWED`) et la retire dès que le
/// colis change d'état. L'acceptation et le refus passent par les mêmes
/// gestes que la fiche de la demande ([TravelerPendingBar],
/// `confirmBidAccept`, `dispatchBidAccept`).
///
/// Ce que la fiche fait de plus lourd (feuille « solde insuffisant » des frais
/// de service en espèces) n'est pas recopié : la fiche de la demande prend le
/// relais (`/bids/:bidId`). Un refus laisse le voyageur dans le chat, qui
/// devient lisible seulement (côté back).
class ChatBidDecisionBar extends StatelessWidget {
  const ChatBidDecisionBar({
    super.key,
    required this.bidId,
    this.createBidBloc,
    this.createAcceptanceBloc,
    this.afterAccept,
    this.onDecided,
  });

  final String bidId;

  /// Fabriques des blocs, pour les tests ; `getIt` sinon.
  final BidBloc Function()? createBidBloc;
  final BidAcceptanceBloc Function()? createAcceptanceBloc;

  /// Suite d'une acceptation réussie ; par défaut la proposition de partager
  /// l'avancée du trajet (`askTrackingConsentAfterAccept`).
  final void Function(BuildContext context)? afterAccept;

  /// Le voyageur a accepté ou refusé : le chat relit sa conversation.
  final VoidCallback? onDecided;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<BidBloc>(
          create: (_) =>
              (createBidBloc?.call() ?? getIt<BidBloc>())
                ..add(BidDetailRequested(bidId)),
        ),
        BlocProvider<BidAcceptanceBloc>(
          create: (_) =>
              createAcceptanceBloc?.call() ?? getIt<BidAcceptanceBloc>(),
        ),
      ],
      child: _DecisionBody(
        bidId: bidId,
        afterAccept: afterAccept,
        onDecided: onDecided,
      ),
    );
  }
}

/// Statuts d'une demande qui attend encore la réponse du voyageur.
bool _awaitsDecision(BidModel bid) =>
    bid.status == 'PENDING' || bid.status == 'PAYMENT_ESCROWED';

class _DecisionBody extends StatelessWidget {
  const _DecisionBody({
    required this.bidId,
    required this.afterAccept,
    required this.onDecided,
  });

  final String bidId;
  final void Function(BuildContext context)? afterAccept;
  final VoidCallback? onDecided;

  void _reload(BuildContext context) =>
      context.read<BidBloc>().add(BidDetailRequested(bidId));

  void _acceptedFollowUp(BuildContext context) {
    DonySnackbar.show(
      context,
      message: context.l10n.bidListAcceptedSnackbar,
      type: DonySnackbarType.success,
    );
    (afterAccept ?? askTrackingConsentAfterAccept)(context);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<BidAcceptanceBloc, acs.BidAcceptanceState>(
          listener: (context, state) {
            if (state is acs.BidAccepted) {
              _acceptedFollowUp(context);
              _reload(context);
              onDecided?.call();
            } else if (state is acs.BidWalletInsufficient) {
              // Frais de service en espèces : la fiche porte les feuilles
              // « Recharger » / « Payer par carte ».
              context.push('/bids/$bidId');
            } else if (state is acs.BidFailed) {
              // Achat en ligne sans accord de réception : la feuille d'accord
              // se rouvre seule (`dispatchBidAccept`), sans message.
              if (isShoppingConsentRequired(state.error)) return;
              DonySnackbar.show(
                context,
                message: state.displayMessage(context.l10n),
                type: DonySnackbarType.error,
              );
              // Refus qui se répéterait à l'identique : la demande a changé.
              if (state.definitive) _reload(context);
            }
          },
        ),
        BlocListener<BidBloc, BidState>(
          listener: (context, state) {
            if (state is BidAccepted) {
              _acceptedFollowUp(context);
              onDecided?.call();
            } else if (state is BidRejected) {
              DonySnackbar.show(
                context,
                message: context.l10n.bidListRejectedSnackbar,
              );
              onDecided?.call();
            } else if (state is BidError) {
              if (isShoppingConsentRequired(state.error)) return;
              ErrorPresenter.show(context, state.error);
              // Demande déjà expirée, annulée ou tranchée (409) : on relit le
              // colis, la barre disparaît. Les autres erreurs ne relisent pas,
              // sous peine de boucler sur une panne réseau.
              if (state.error is ConflictException) _reload(context);
            }
          },
        ),
      ],
      child: BlocBuilder<BidBloc, BidState>(
        buildWhen: (_, s) =>
            s is BidDetailLoaded ||
            s is BidAccepted ||
            s is BidRejected ||
            s is BidCancelled ||
            s is BidCancelledBeforePayment ||
            s is BidNotFound,
        builder: (context, state) {
          final bid = switch (state) {
            BidDetailLoaded(:final bid) ||
            BidAccepted(:final bid) ||
            BidRejected(:final bid) ||
            BidCancelled(:final bid) => bid,
            _ => null,
          };
          if (bid == null || !_awaitsDecision(bid)) {
            return const SizedBox.shrink();
          }
          final loading =
              context.select<BidBloc, bool>((b) => b.state is BidLoading) ||
              context.select<BidAcceptanceBloc, bool>(
                (b) => b.state is acs.BidAccepting,
              );
          // La barre porte déjà la marge de la zone sûre du bas : le
          // compositeur du chat est dessous, elle ne doit pas la doubler.
          return MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
              ),
              child: TravelerPendingBar(
                bid: bid,
                isLoading: loading,
                showAskQuestion: false,
              ),
            ),
          );
        },
      ),
    );
  }
}
