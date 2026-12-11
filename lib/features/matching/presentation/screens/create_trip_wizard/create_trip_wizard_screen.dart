import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/company_account.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/capacity_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/content_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/places_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/route_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/summary_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/when_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/trip_wizard_publisher.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_event.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Nouveau parcours « Publier un trajet » en six écrans (création seulement).
///
/// Cette coque porte l'en-tête, la barre de progression et la barre du bas ;
/// chaque écran est un widget à part dans `steps/`. Les [args] (brouillon ou
/// modèle à reprendre) sont lus par la reprise de brouillon, pas encore
/// branchée.
class CreateTripWizardScreen extends StatelessWidget {
  const CreateTripWizardScreen({super.key, this.args});

  final CreateTripArgs? args;

  @override
  Widget build(BuildContext context) {
    final user = maybeRead<AuthBloc>(context)?.state.currentUser;
    final isCompany = isCompanyAccount(user);
    final isGpPro = user?.gpPro ?? false;
    return MultiBlocProvider(
      providers: [
        BlocProvider<TripWizardCubit>(
          create: (_) => getIt<TripWizardCubit>(
            param1: (isCompany: isCompany, isGpPro: isGpPro),
          ),
        ),
        // Au niveau de l'écran, pas de l'écran 2 : la récurrence choisie
        // survit au changement d'écran, et la publication y lit les dates de
        // la série.
        BlocProvider<TripRecurrenceCubit>(
          create: (_) => getIt<TripRecurrenceCubit>(),
        ),
        // Écran 3 : adresses déjà utilisées et magasins de la société. Au
        // niveau de l'écran : lus une fois, les magasins figés par le serveur
        // (publication) survivent au changement d'écran.
        if (getIt.isRegistered<TripAddressSuggestionsCubit>())
          BlocProvider<TripAddressSuggestionsCubit>(
            create: (_) => getIt<TripAddressSuggestionsCubit>(),
          ),
        if (getIt.isRegistered<TripStoresCubit>())
          BlocProvider<TripStoresCubit>(
            lazy: false,
            create: (_) => getIt<TripStoresCubit>()..load(isCompany: isCompany),
          ),
        // Écran 4 : prix conseillés de la route et grille du profil. Au
        // niveau de l'écran : lus une fois, ils survivent au va-et-vient
        // entre les écrans (le prix conseillé ne réécrase pas un prix réglé).
        if (getIt.isRegistered<TripPriceSuggestionCubit>())
          BlocProvider<TripPriceSuggestionCubit>(
            create: (_) => getIt<TripPriceSuggestionCubit>(),
          ),
        if (getIt.isRegistered<TripWizardGridCubit>())
          BlocProvider<TripWizardGridCubit>(
            lazy: false,
            create: (_) => getIt<TripWizardGridCubit>()..load(),
          ),
        // Écran 6 : publication et moyens de paiement. `.value` pour le
        // statut Stripe : singleton de l'app, jamais fermé par cet écran.
        if (getIt.isRegistered<AnnouncementBloc>())
          BlocProvider<AnnouncementBloc>(
            create: (_) => getIt<AnnouncementBloc>(),
          ),
        if (getIt.isRegistered<StripeAccountBloc>())
          BlocProvider<StripeAccountBloc>.value(
            value: getIt<StripeAccountBloc>(),
          ),
        if (getIt.isRegistered<MobileMoneyAccountBloc>())
          BlocProvider<MobileMoneyAccountBloc>(
            create: (_) =>
                getIt<MobileMoneyAccountBloc>()
                  ..add(const MobileMoneyAccountsRequested()),
          ),
        // Voyage à plusieurs étapes (lien de l'écran 6).
        if (getIt.isRegistered<TripLegsCubit>())
          BlocProvider<TripLegsCubit>(create: (_) => getIt<TripLegsCubit>()),
        // Écran 5 : catalogue des contenus de colis. Au niveau de l'écran :
        // lu une fois, le va-et-vient entre les écrans ne le relit pas.
        if (getIt.isRegistered<TripWizardContentCatalogCubit>())
          BlocProvider<TripWizardContentCatalogCubit>(
            lazy: false,
            create: (_) => getIt<TripWizardContentCatalogCubit>()..load(),
          ),
      ],
      child: const _LockedSidesSync(
        child: TripWizardPublishScope(child: _WizardView()),
      ),
    );
  }
}

/// Dit au [TripWizardCubit] quels côtés le serveur a figés (magasin déjà
/// passé par un colis), pour que changer de ville à l'écran 1 n'en vide pas
/// l'adresse. Vit au niveau du parcours : le verrou tombe à la publication,
/// quand l'écran 3 n'est plus affiché.
class _LockedSidesSync extends StatelessWidget {
  const _LockedSidesSync({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (maybeRead<TripStoresCubit>(context) == null) return child;
    return BlocListener<TripStoresCubit, TripStoresState>(
      listenWhen: (a, b) =>
          a.departureLocked != b.departureLocked ||
          a.arrivalLocked != b.arrivalLocked,
      listener: (context, state) =>
          context.read<TripWizardCubit>().setLockedSides(
            departure: state.departureLocked,
            arrival: state.arrivalLocked,
          ),
      child: child,
    );
  }
}

class _WizardView extends StatefulWidget {
  const _WizardView();

  @override
  State<_WizardView> createState() => _WizardViewState();
}

class _WizardViewState extends State<_WizardView> {
  final ScrollController _scroll = ScrollController();
  bool _confirmingExit = false;

  @override
  void initState() {
    super.initState();
    // Vue d'ouverture : `trip_create_started` et le premier écran.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TripWizardCubit>().opened();
    });
    // La ligne « Carte bancaire » de l'écran 6 se lit sur le statut Stripe :
    // il est relu à chaque ouverture, comme l'ancien formulaire (FLUTTER-CS).
    final stripe = maybeRead<StripeAccountBloc>(context);
    if (stripe != null && !stripe.isClosed) {
      stripe.add(const StripeAccountStatusRefreshed(showProgress: true));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  /// Croix, ou retour sur le premier écran. Sans saisie on sort directement ;
  /// sinon on confirme.
  ///
  // TODO(abou): tâche 12, remplacer la confirmation par `confirmExitWithDraft`
  /// (garder en brouillon, jeter, rester) quand le brouillon local sera branché.
  Future<void> _requestExit() async {
    if (!context.read<TripWizardCubit>().isDirty) {
      _leave();
      return;
    }
    if (_confirmingExit) return;
    _confirmingExit = true;
    final confirmed = await DonyDialog.confirmDiscard(context);
    _confirmingExit = false;
    if (!mounted || confirmed != true) return;
    _leave();
  }

  void _onBack() {
    final cubit = context.read<TripWizardCubit>();
    if (cubit.state.step == TripWizardStep.route) {
      unawaited(_requestExit());
    } else {
      cubit.previous();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripWizardCubit, TripWizardState>(
      listenWhen: (a, b) => a.step != b.step,
      listener: (context, state) {
        // Chaque écran s'ouvre en haut, pas au milieu du précédent.
        if (_scroll.hasClients) _scroll.jumpTo(0);
      },
      builder: (context, state) {
        final cubit = context.read<TripWizardCubit>();
        return StepWizardScaffold(
          title: context.l10n.tripPublishTitle,
          subtitle: tripWizardSubtitle(
            state.data,
            Localizations.localeOf(context).toString(),
          ),
          step: state.step.index,
          total: kTripWizardStepCount,
          scrollController: _scroll,
          trailing: state.step == TripWizardStep.content
              ? TextButton(
                  key: const Key('content-skip'),
                  onPressed: cubit.skipContent,
                  child: Text(
                    context.l10n.tripWizardContentSkip,
                    maxLines: 1,
                    softWrap: false,
                  ),
                )
              : null,
          body: _body(state.step),
          bottom: state.step == TripWizardStep.summary
              ? const SummaryNavBar()
              : StepNavBar(
                  isFirst: state.step == TripWizardStep.route,
                  showMissingHint: state.highlighted.isNotEmpty,
                  onPrevious: cubit.previous,
                  onNext: () {
                    final flags = tripWizardPaymentFlags(context, state.data);
                    cubit.next(
                      cardUsable: flags.cardUsable,
                      mobileMoneyUsable: flags.mobileMoneyUsable,
                    );
                  },
                ),
          onClose: () => unawaited(_requestExit()),
          onBack: _onBack,
        );
      },
    );
  }

  Widget _body(TripWizardStep step) => switch (step) {
    TripWizardStep.route => const RouteStep(),
    TripWizardStep.when => const WhenStep(),
    TripWizardStep.places => const PlacesStep(),
    TripWizardStep.capacity => const CapacityStep(),
    TripWizardStep.content => const ContentStep(),
    TripWizardStep.summary => const SummaryStep(),
  };
}

/// Sous-titre de l'en-tête : « Paris → Dakar · ven. 19 déc. ». Absent tant
/// que les deux villes ne sont pas choisies ; la date s'ajoute dès qu'elle
/// est connue.
String? tripWizardSubtitle(TripWizardData data, String locale) {
  final from = data.departureCity?.trim() ?? '';
  final to = data.arrivalCity?.trim() ?? '';
  if (from.isEmpty || to.isEmpty) return null;
  final date = data.departureDate;
  if (date == null) return '$from → $to';
  return '$from → $to · ${DateFormat.MMMEd(locale).format(date)}';
}
