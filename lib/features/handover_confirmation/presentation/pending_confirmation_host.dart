import 'package:dony/core/di/injection.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_gate.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/ask_delivery_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/ask_handover_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/certify_all_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/confirm_delivery_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/confirm_handover_list_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/confirm_handover_one_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/delivery_denied_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/deny_handover_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/external_delivery_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/handover_denied_notice_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/handover_photos_screen.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Les deux sorties de la fenêtre. Chacune est mesurée.
class PendingExits {
  PendingExits({
    required this.routing,
    required this.pending,
    required this.conversationOpen,
  });

  final GateRouting routing;
  final PendingConfirmationBloc pending;
  final ConversationOpenBloc conversationOpen;

  /// Conversation du colis avec l'autre partie ; introuvable, Messages.
  void writeTo(String bidId) {
    pending.add(const PendingExitTapped(PendingExit.conversation));
    conversationOpen.add(ConversationOpenRequested(bidId));
  }

  void openMessages() {
    pending.add(const PendingExitTapped(PendingExit.messages));
    routing.go('/messages');
  }

  void openSupport() {
    pending.add(const PendingExitTapped(PendingExit.support));
    routing.push('/support');
  }
}

/// Contenu de la fenêtre : l'écran qui correspond à l'état du bloc.
class PendingConfirmationHost extends StatelessWidget {
  const PendingConfirmationHost({
    super.key,
    required this.routing,
    this.conversationOpen,
  });

  final GateRouting routing;

  /// Bloc d'ouverture de conversation (par défaut celui de GetIt).
  final ConversationOpenBloc Function()? conversationOpen;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ConversationOpenBloc>(
      create: (_) => conversationOpen?.call() ?? getIt<ConversationOpenBloc>(),
      child: Builder(
        builder: (context) => RepositoryProvider<PendingExits>(
          create: (_) => PendingExits(
            routing: routing,
            pending: context.read<PendingConfirmationBloc>(),
            conversationOpen: context.read<ConversationOpenBloc>(),
          ),
          child: BlocListener<ConversationOpenBloc, ConversationOpenState>(
            listener: (context, state) {
              switch (state) {
                case ConversationOpenSuccess(:final conversation):
                  routing.push(
                    '/conversations/${conversation.id}',
                    extra: conversation,
                  );
                case ConversationOpenError():
                  routing.go('/messages');
                default:
                  break;
              }
            },
            child:
                BlocBuilder<PendingConfirmationBloc, PendingConfirmationState>(
                  builder: (context, state) => pendingScreenFor(state),
                ),
          ),
        ),
      ),
    );
  }
}

/// Écran de la fenêtre pour [state] : l'étape d'abord, puis le `kind`.
Widget pendingScreenFor(PendingConfirmationState state) {
  final screen = state.screen;
  switch (state.step) {
    case final PendingPhotos photos:
      return HandoverPhotosScreen(step: photos);
    case PendingConfirmOne(:final declarationId):
      final item = pendingItemOf(screen, declarationId);
      if (item != null) {
        return ConfirmHandoverOneScreen(
          item: item,
          submitting: state.submitting,
          error: state.error,
          listChanged: state.listChanged,
        );
      }
    case PendingDenyOne(:final declarationId):
      final item = pendingItemOf(screen, declarationId);
      if (item != null) {
        return DenyHandoverScreen(
          item: item,
          submitting: state.submitting,
          error: state.error,
          listChanged: state.listChanged,
        );
      }
    case PendingCertifyAll():
      if (screen is HandoverGroupScreen && screen.items.length > 1) {
        return CertifyAllScreen(
          screen: screen,
          submitting: state.submitting,
          error: state.error,
          listChanged: state.listChanged,
        );
      }
    case PendingOverview():
      break;
  }
  if (screen == null) return const SizedBox.shrink();
  return switch (screen.kind) {
    PendingConfirmationKind.askSenderHandover => AskHandoverScreen(
      item: screen.items.first,
      submitting: state.submitting,
      busyAnswer: state.busyAnswer,
      error: state.error,
      listChanged: state.listChanged,
    ),
    PendingConfirmationKind.confirmHandover => switch (screen) {
      HandoverGroupScreen() => ConfirmHandoverListScreen(
        screen: screen,
        error: state.error,
        listChanged: state.listChanged,
      ),
      SinglePendingScreen() => const SizedBox.shrink(),
    },
    PendingConfirmationKind.handoverDeniedNotice => HandoverDeniedNoticeScreen(
      item: screen.items.first,
      submitting: state.submitting,
      busyAnswer: state.busyAnswer,
      error: state.error,
      listChanged: state.listChanged,
    ),
    PendingConfirmationKind.askTravelerDelivery => AskDeliveryScreen(
      item: screen.items.first,
      photoPath: state.deliveryPhotoPath,
      submitting: state.submitting,
      busyAnswer: state.busyAnswer,
      error: state.error,
      listChanged: state.listChanged,
    ),
    PendingConfirmationKind.confirmDelivery => ConfirmDeliveryScreen(
      item: screen.items.first,
      now: DateTime.now(),
      submitting: state.submitting,
      busyAnswer: state.busyAnswer,
      error: state.error,
      listChanged: state.listChanged,
    ),
    PendingConfirmationKind.deliveryDenied => DeliveryDeniedScreen(
      item: screen.items.first,
      submitting: state.submitting,
      busyAnswer: state.busyAnswer,
      error: state.error,
      listChanged: state.listChanged,
    ),
    PendingConfirmationKind.askExternalDelivery => ExternalDeliveryScreen(
      item: screen.items.first,
      submitting: state.submitting,
      busyAnswer: state.busyAnswer,
      error: state.error,
      listChanged: state.listChanged,
    ),
  };
}

/// Ligne de [screen] désignée par [declarationId], sinon `null`.
PendingConfirmation? pendingItemOf(PendingScreen? screen, String id) {
  for (final item in screen?.items ?? const <PendingConfirmation>[]) {
    if (item.declarationId == id) return item;
  }
  return null;
}
