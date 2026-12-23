import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/app/rating_prompt_guard.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// La fenêtre de la roue peut-elle s'ouvrir sur [context] ? Mêmes refus que la
/// feuille des avis ([shellCanPresentRatingSheet] : autre fenêtre, page
/// poussée, appel, écran-porte), et jamais tant qu'une confirmation de remise
/// attend une réponse. Sur le shell ([onShell]), l'onglet Suivi est exclu : sa
/// caméra lit des QR.
bool shellCanPresentWheel(BuildContext context, {required bool onShell}) {
  if (!shellCanPresentRatingSheet(context)) return false;
  if (getIt.isRegistered<PendingConfirmationBloc>() &&
      getIt<PendingConfirmationBloc>().state.blocking) {
    return false;
  }
  final router = GoRouter.maybeOf(context);
  return !onShell ||
      router == null ||
      !topRouteLocation(router).startsWith('/tracking');
}
