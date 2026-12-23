/// Suite d'un trajet enregistré, partagée par l'ancien formulaire
/// (`create_trip_screen.dart`) et le parcours en étapes : écran de succès,
/// écran « brouillon enregistré », plafonds PRO. Le contexte reçu est celui
/// de l'écran de saisie, fermé par `pop(true)` avant d'ouvrir la destination.
library;

import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/di/pending_search_notifier.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/billing/presentation/pro_limit_dialog.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/trip_moment_corridor.dart';
import 'package:dony/features/matching/presentation/widgets/trip_published/trip_published_item_prices_card.dart';
import 'package:dony/features/matching/presentation/widgets/trip_series/trip_series_card.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Ferme le formulaire puis ouvre [location] : `push` par défaut, `go`
/// avec [replace].
///
/// Le formulaire peut être SEUL dans la pile : l'intro de publication,
/// atteinte par un `go` (premiers pas de l'accueil), le remplace par
/// `pushReplacement`. `Navigator.pop(true)` retirait alors la dernière page
/// (« You have popped the last page off of the stack », pile vide en
/// release ; même défaut que YADONY-FLUTTER-PROD-2Y/2Z côté demande). Sans
/// appelant à qui rendre `true`, la destination remplace la pile, et son
/// bouton retour retombe sur l'accueil.
void leaveTripFormTo(
  BuildContext formContext,
  GoRouter router,
  String location, {
  Object? extra,
  bool replace = false,
}) {
  final navigator = Navigator.of(formContext);
  if (!navigator.canPop()) {
    router.go(location, extra: extra);
    return;
  }
  navigator.pop(true); // ferme l'écran de saisie, contrat bool intact
  if (replace) {
    router.go(location, extra: extra);
  } else {
    unawaited(router.push(location, extra: extra));
  }
}

/// Écran de succès d'un trajet enregistré en brouillon (FLUTTER-FW).
///
/// Même mécanique de pops que l'écran « Trajet publié » : le GoRouter est
/// capturé AVANT de fermer l'écran de succès puis le formulaire (contrat
/// `pop(true)` intact pour les appelants).
Future<void> showTripDraftSaved(
  BuildContext context,
  AnnouncementModel announcement,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) => DonySuccessScreen(
        key: const Key('trip-draft-saved'),
        mascotteType: DonyMascotteType.succes,
        title: routeContext.l10n.tripDraftSavedTitle,
        subtitle: routeContext.l10n.tripDraftSavedSubtitle,
        ctaLabel: routeContext.l10n.tripDraftSavedViewDraftsCta,
        onCta: () {
          final router = GoRouter.of(routeContext);
          Navigator.of(routeContext).pop();
          leaveTripFormTo(context, router, '/announcements/trips?filter=draft');
        },
        analyticsContext: 'trip_draft_saved',
        secondaryLabel: routeContext.l10n.tripDraftSavedViewDraftCta,
        onSecondary: () {
          final router = GoRouter.of(routeContext);
          Navigator.of(routeContext).pop();
          leaveTripFormTo(
            context,
            router,
            '/announcements/${announcement.id}/trip',
          );
        },
      ),
    ),
  );
}

/// Écran de succès d'un trajet créé ([AnnouncementCreated], voyage à
/// plusieurs étapes compris) ou modifié ([AnnouncementUpdated]).
///
/// [recurrenceDates] : dates de la série choisie au moment de la saisie
/// (trajet direct seulement), qui part depuis la carte de l'écran de succès.
/// [routeSuggestion] : prix de la route déjà chargés, repris par la carte
/// « Prix par article ». [stripe] : statut du compte de versement, qui
/// propose « Configurer mes paiements » quand il reste à faire.
Future<void> showTripSavedSuccess(
  BuildContext context, {
  required AnnouncementState state,
  required List<DateTime> recurrenceDates,
  TripPriceSuggestionState? routeSuggestion,
  StripeAccountState? stripe,
}) {
  final isEdit = state is AnnouncementUpdated;
  final announcement = state is AnnouncementCreated
      ? state.announcement
      : (state as AnnouncementUpdated).announcement;
  final needsPayouts =
      !isEdit &&
      stripe is StripeAccountReady &&
      stripe.accountStatus.needsOnboarding &&
      stripe.connectAvailableInCountry;
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (routeContext) {
        // Le contexte de la route succès (routeContext) reste monté
        // sous le Navigator racine après les deux pops ci-dessous —
        // on capture donc le GoRouter AVANT de popper, pour éviter
        // « Looking up a deactivated widget's ancestor is unsafe »
        // (même classe de bug que le fix bid-payé, feb86b71).
        // Chaque action referme l'écran de succès puis le formulaire
        // (contrat bool intact pour les 3 appelants) avant de
        // naviguer, même quand le formulaire est seul dans la
        // pile (voir leaveTripFormTo).
        void leaveTo(String location, {Object? extra, bool replace = false}) {
          final router = GoRouter.of(routeContext);
          Navigator.of(routeContext).pop(); // ferme DonySuccessScreen
          leaveTripFormTo(
            context,
            router,
            location,
            extra: extra,
            replace: replace,
          );
        }

        void viewTrip() => leaveTo('/announcements/${announcement.id}/trip');
        // Le partage de texte seul ne convertit pas : sur Facebook,
        // c'est le visuel qui arrête le regard, et le lien doit
        // vivre dans la légende pour rester cliquable. On envoie
        // donc vers l'affiche, qui fournit l'image, le lien et la
        // légende en un seul écran.
        void sharePoster() => leaveTo(
          '/announcements/${announcement.id}/affiche',
          extra: announcement,
        );
        // Guidage après KYC : les paiements ne sont plus demandés
        // à l'inscription ; on les propose ici, une fois le premier
        // trajet publié, si le compte Stripe reste à configurer.
        void setUpPayouts() => leaveTo('/connect/onboarding/intro');
        // Médiane de 2,7 jours entre la publication d'un trajet et
        // la première offre sur un colis : on emmène le voyageur
        // droit vers les colis compatibles avec ses trajets.
        void seeParcels() {
          getIt<PendingSearchNotifier>().setPendingParcelsForMyTrips();
          leaveTo('/home', replace: true);
        }

        final l = routeContext.l10n;
        return DonySuccessScreen(
          mascotteType: DonyMascotteType.succes,
          // Création : bandeau « publié » compact, prix par article,
          // puis « Et maintenant ? » en lignes (récurrence, affiche,
          // paiements), sans mascotte ni croix : tout tient sans
          // défiler, les sorties sont les deux boutons du bas.
          layout: isEdit ? DonySuccessLayout.hero : DonySuccessLayout.banner,
          showCloseButton: isEdit,
          title: isEdit
              ? l.tripPublishSuccessTitleEdit
              : l.tripPublishSuccessTitleCreate,
          subtitle: state is AnnouncementTripCreated
              ? l.tripLegsSuccessSubtitle(
                  state.legs.length,
                  [
                    state.legs.first.departureCity,
                    ...state.legs.map((leg) => leg.arrivalCity),
                  ].join(' → '),
                )
              : l.tripPublishSuccessSubtitle(
                  announcement.departureCity,
                  announcement.arrivalCity,
                ),
          ctaVariant: DonyButtonVariant.accent,
          // Création : « Voir les colis pour ce trajet » d'abord,
          // « Voir mon trajet » en secondaire. Modification : le
          // trajet existait déjà, l'écran garde « Voir mon trajet »
          // en bouton principal. Le contexte change (`_v2`) pour ne
          // pas mélanger, dans PostHog, deux sens du même bouton.
          ctaLabel: isEdit
              ? l.tripPublishSuccessCta
              : l.tripPublishSuccessParcelsCta,
          onCta: isEdit ? viewTrip : seeParcels,
          modalMoment: isEdit
              ? null
              : VideoModalMoment.action(
                  VideoModalTrigger.tripPublished,
                  corridor: tripMomentCorridor(announcement),
                ),
          momentShare: isEdit ? null : sharePoster,
          analyticsContext: isEdit ? 'trip_published' : 'trip_published_v2',
          // Création : prix par article du trajet publié, ou
          // proposition des prix de la route si la grille est
          // vide ; puis, pour un trajet direct, la récurrence
          // (yadony-back #525).
          extra: isEdit
              ? null
              : TripPublishedItemPricesCard(
                  announcement: announcement,
                  routeSuggestion: routeSuggestion,
                ),
          listItems:
              !isEdit &&
                  state is! AnnouncementTripCreated &&
                  announcement.tripGroupId == null
              ? [
                  TripSeriesCard(
                    announcement: announcement,
                    autoDates: recurrenceDates,
                    compact: true,
                  ),
                ]
              : const [],
          secondaryLabel: isEdit ? null : l.tripPublishSuccessCta,
          onSecondary: isEdit ? null : viewTrip,
          secondaryIconAsset: null,
          tertiaryLabel: isEdit ? null : l.tripPublishSuccessShareCta,
          tertiarySubtitle: l.tripPublishSuccessShareHint,
          tertiaryIconAsset: 'share-curved',
          onTertiary: isEdit ? null : sharePoster,
          extraActions: needsPayouts
              ? [
                  DonySuccessAction(
                    label: l.tripPublishSuccessPayoutsCta,
                    subtitle: l.tripPublishSuccessPayoutsHint,
                    iconAsset: 'credit-card',
                    onTap: setUpPayouts,
                  ),
                ]
              : const [],
        );
      },
    ),
  );
}

/// Plafond PRO atteint à la création (mensuel ou brouillons) : le formulaire
/// se ferme, puis le dialogue propose l'abonnement.
Future<void> showTripLimitReached(
  BuildContext context, {
  required String title,
  required AppException error,
}) async {
  context.pop();
  if (context.mounted) {
    final goPro = await showProLimitReachedDialog(
      context,
      title: title,
      message: ErrorPresenter.resolve(error, l10n: context.l10n).message,
    );
    if (goPro && context.mounted) {
      unawaited(context.push('/profile/upgrade-to-pro'));
    }
  }
}
