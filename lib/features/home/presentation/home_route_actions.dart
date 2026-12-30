import 'dart:async';

import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/presentation/widgets/auth_required_sheet.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/corridor_alerts/presentation/widgets/corridor_alert_form_sheet.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/home_publish_button.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// Gestes communs à la section « route » de l'accueil et à l'état vide de la
// recherche. Aucune mesure ici : chaque appelant envoie la sienne.

/// Alerte sur la route affichée, sans dates. `true` seulement si l'alerte est
/// enregistrée ; un visiteur reçoit la feuille de connexion.
Future<bool> createRouteAlert(
  BuildContext context,
  HomeRoute route,
  SearchMode mode,
) async {
  if (!getIt<FirebaseSessionProbe>().hasRealSession) {
    unawaited(AuthRequiredSheet.show(context));
    return false;
  }
  return showSearchAlertForm(
    context,
    mode: mode,
    departureCity: route.departureCity,
    arrivalCity: route.arrivalCity,
  );
}

/// Formulaire d'alerte prérempli avec un corridor, dans la direction de [mode].
///
/// Ne vérifie pas la session : l'appelant doit le faire avant (un visiteur ne
/// peut pas enregistrer d'alerte).
Future<bool> showSearchAlertForm(
  BuildContext context, {
  required SearchMode mode,
  required String departureCity,
  required String arrivalCity,
  DateTime? dateFrom,
  DateTime? dateTo,
}) {
  final user = switch (context.read<AuthBloc>().state) {
    final AuthAuthenticated a => a.user,
    final AuthProfileUpdated a => a.user,
    _ => null,
  };
  return CorridorAlertFormSheet.show(
    context,
    prefill: CorridorAlertDraft(
      departureCity: departureCity,
      arrivalCity: arrivalCity,
      dateFrom: dateFrom,
      dateTo: dateTo,
      direction: mode.isTrips
          ? AlertDirection.senderWantsTrips
          : AlertDirection.travelerWantsPackages,
    ),
    isTraveler: user?.isTraveler ?? false,
    isSender: user?.isSender ?? false,
  );
}

/// Publie une demande d'envoi (mode Trajets) ou un trajet (mode Colis). Même
/// parcours que la feuille « + » : un invité tombe sur la feuille de connexion,
/// le modal vidéo de l'admin passe devant le formulaire, puis l'intro
/// (conditions et engagements) s'ouvre.
Future<void> publishFromRoute(BuildContext context, SearchMode mode) async {
  if (!getIt<FirebaseSessionProbe>().hasRealSession) {
    unawaited(AuthRequiredSheet.show(context));
    return;
  }
  // `maybeOf` : hors routeur (tests de rendu isolé) il n'y a rien à ouvrir.
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    return;
  }
  final choice = mode.isTrips
      ? HomePublishChoice.parcel
      : HomePublishChoice.trip;
  final proceed = await VideoModalGate.before(
    context,
    choice.videoModalTrigger,
  );
  if (!proceed || !context.mounted) {
    return;
  }
  unawaited(router.push<Object?>(choice.route));
}
