import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/declaration_card.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Conversation de l'expéditeur avec son voyageur, colis accepté : bandeau
/// d'une ligne « Colis remis à … ? » et lien « J'ai donné mon colis », même
/// dialogue et même message que la carte de la fiche du colis.
class ChatHandoverLink extends StatelessWidget {
  const ChatHandoverLink({super.key, required this.conversation, this.pending});

  final ConversationModel conversation;

  /// Bloc des confirmations (par défaut celui de l'app).
  final PendingConfirmationBloc? pending;

  /// Le lien a sa place dans [conversation] (hors disponibilité du service).
  static bool appliesTo(ConversationModel conversation) =>
      conversation.kind == ConversationModel.kindSenderTraveler &&
      conversation.parcelStatus == 'ACCEPTED' &&
      (conversation.bidId?.isNotEmpty ?? false) &&
      conversation.otherParticipant.isTravelerRole;

  @override
  Widget build(BuildContext context) {
    final pending = this.pending ?? appPendingConfirmationBloc();
    if (pending == null || !appliesTo(conversation)) {
      return const SizedBox.shrink();
    }
    return BlocBuilder<PendingConfirmationBloc, PendingConfirmationState>(
      bloc: pending,
      buildWhen: (a, b) => a.availability != b.availability,
      builder: (context, state) {
        if (state.availability != PendingAvailability.available) {
          return const SizedBox.shrink();
        }
        return BlocProvider<ParcelDeclarationCubit>(
          create: (_) => getIt<ParcelDeclarationCubit>(),
          child: _ChatHandoverBanner(conversation: conversation),
        );
      },
    );
  }
}

class _ChatHandoverBanner extends StatelessWidget {
  const _ChatHandoverBanner({required this.conversation});

  final ConversationModel conversation;

  Future<void> _declare(BuildContext context, String name) async {
    final l = context.l10n;
    final cubit = context.read<ParcelDeclarationCubit>();
    final ok = await DonyDialog.show(
      context,
      title: l.parcelDeclarationHandoverConfirmTitle(name),
      confirmLabel: l.pendingAskHandoverYes,
      cancelLabel: l.commonCancel,
    );
    if (ok != true) return;
    await cubit.declareHandedOver(conversation.bidId!, surface: 'chat');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = firstNameOf(conversation.otherParticipant.name);
    return BlocConsumer<ParcelDeclarationCubit, ParcelDeclarationState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case ParcelDeclarationStatus.success:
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
      builder: (context, state) {
        // Déclaration faite : le voyageur doit confirmer, le lien s'efface.
        if (state.status == ParcelDeclarationStatus.success) {
          return const SizedBox.shrink();
        }
        return ColoredBox(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: Row(
              children: [
                Icon(Icons.inventory_2_outlined, size: 18, color: cs.primary),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    l.chatHandoverPrompt(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  key: const ValueKey('chat-handover-link'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, kDonyMinTapTarget),
                  ),
                  onPressed: state.submitting
                      ? null
                      : () => _declare(context, name),
                  child: Text(
                    l.parcelDeclarationHandoverButton,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
