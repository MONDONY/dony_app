import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/calls/bloc/active_call_holder.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_gate.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// La feuille « N avis à donner » du shell peut-elle s'ouvrir ? Jamais sous
/// la fenêtre des confirmations, sur un écran-porte (verrou PIN, connexion,
/// onboarding, mise à jour forcée), pendant un appel, ni par-dessus une autre
/// feuille, un écran poussé ou un modal vidéo.
bool ratingSheetAllowed({
  required bool frontmost,
  required bool modalPresenting,
  required bool callLive,
  required String topLocation,
  required bool gateVisible,
}) =>
    frontmost &&
    !modalPresenting &&
    !callLive &&
    !gateVisible &&
    !isDeepLinkGateLocation(topLocation) &&
    !topLocation.startsWith('/calls/');

/// [ratingSheetAllowed] lu depuis l'app montée (shell).
bool shellCanPresentRatingSheet(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  final top = router == null ? '' : topRouteLocation(router);
  final call = getIt.isRegistered<ActiveCallHolder>()
      ? getIt<ActiveCallHolder>().current.value
      : null;
  final gate = getIt.isRegistered<PendingConfirmationBloc>()
      ? getIt<PendingConfirmationBloc>().state
      : null;
  return ratingSheetAllowed(
    frontmost: isVideoModalFrontmost(context),
    modalPresenting: VideoModalPresenter.isPresenting,
    callLive: call != null && !call.isClosed && call.isLive,
    topLocation: top,
    gateVisible: gate != null && shouldShowPendingGate(gate, top),
  );
}
