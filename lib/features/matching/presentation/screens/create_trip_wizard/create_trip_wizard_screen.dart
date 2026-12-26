import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/storage/form_draft_cubit.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/ai_form_draft/bloc/ai_form_draft_availability_cubit.dart';
import 'package:dony/features/ai_form_draft/data/ai_form_draft_models.dart';
import 'package:dony/features/ai_form_draft/data/trip_ai_draft_mapper.dart';
import 'package:dony/features/ai_form_draft/presentation/ai_form_draft_launcher.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_entry_card.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_filled_banner.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/company_account.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_company_trips_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_import.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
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
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_corridor.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Nouveau parcours « Publier un trajet » en neuf écrans (création seulement).
///
/// Cette coque porte l'en-tête, la barre de progression et la barre du bas ;
/// chaque écran est un widget à part dans `steps/`. Les [args] portent le
/// brouillon local ou le modèle à reprendre (`trip_wizard_import.dart`) ; un
/// brouillon gardé par la vérification d'identité (`fromKycGate`) mesure sa
/// publication en `publish_kyc_gate_resumed`.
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
        // Écran 1 (société) : équipe et derniers trajets pour « Qui fait ce
        // voyage ? ». Au niveau de l'écran : lus une fois, revenir sur
        // l'écran 1 ne les relit pas.
        if (isCompany && getIt.isRegistered<CarrierPickerCubit>())
          BlocProvider<CarrierPickerCubit>(
            create: (_) =>
                getIt<CarrierPickerCubit>(param1: const CarrierPickerArgs())
                  ..load(isCompany: true),
          ),
        if (isCompany && getIt.isRegistered<TripWizardCompanyTripsCubit>())
          BlocProvider<TripWizardCompanyTripsCubit>(
            create: (_) => getIt<TripWizardCompanyTripsCubit>()..load(),
          ),
        // Au niveau de l'écran, pas de l'écran 2 : la récurrence choisie
        // survit au changement d'écran, et la publication y lit les dates de
        // la série.
        BlocProvider<TripRecurrenceCubit>(
          create: (_) => getIt<TripRecurrenceCubit>(),
        ),
        // Écrans 3 et 4 : adresses déjà utilisées et magasins de la société.
        // Au niveau de l'écran : lus une fois, les magasins figés par le
        // serveur (publication) survivent au changement d'écran.
        if (getIt.isRegistered<TripAddressSuggestionsCubit>())
          BlocProvider<TripAddressSuggestionsCubit>(
            create: (_) => getIt<TripAddressSuggestionsCubit>(),
          ),
        if (getIt.isRegistered<TripStoresCubit>())
          BlocProvider<TripStoresCubit>(
            lazy: false,
            create: (_) => getIt<TripStoresCubit>()..load(isCompany: isCompany),
          ),
        // Écrans 6 et 7 : prix conseillés de la route et grille du profil. Au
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
        // Écran 9 : publication et moyens de paiement. `.value` pour le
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
        // Voyage à plusieurs étapes (lien de l'écran 9).
        if (getIt.isRegistered<TripLegsCubit>())
          BlocProvider<TripLegsCubit>(create: (_) => getIt<TripLegsCubit>()),
        // Écran 9 : « Je reçois des achats en ligne », dernier réglage repris.
        if (shoppingVisible() && getIt.isRegistered<ShoppingOptionDraftCubit>())
          BlocProvider<ShoppingOptionDraftCubit>(
            lazy: false,
            create: (_) => getIt<ShoppingOptionDraftCubit>()..load(),
          ),
        // Écran 8 : catalogue des contenus de colis. Au niveau de l'écran :
        // lu une fois, le va-et-vient entre les écrans ne le relit pas.
        if (getIt.isRegistered<TripWizardContentCatalogCubit>())
          BlocProvider<TripWizardContentCatalogCubit>(
            lazy: false,
            create: (_) => getIt<TripWizardContentCatalogCubit>()..load(),
          ),
      ],
      child: _LockedSidesSync(child: _WizardSession(args: args)),
    );
  }
}

/// Dit au [TripWizardCubit] quels côtés le serveur a figés (magasin déjà
/// passé par un colis), pour que changer de ville à l'écran 1 n'en vide pas
/// l'adresse. Vit au niveau du parcours : le verrou tombe à la publication,
/// quand les écrans d'adresses ne sont plus affichés.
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

/// Brouillon local, reprise et publication du parcours : reprend le modèle
/// ou le brouillon des [args] à l'ouverture, garde la saisie en brouillon
/// local (sortie, vérification d'identité) et l'efface une fois le trajet
/// créé.
class _WizardSession extends StatefulWidget {
  const _WizardSession({required this.args});

  final CreateTripArgs? args;

  @override
  State<_WizardSession> createState() => _WizardSessionState();
}

class _WizardSessionState extends State<_WizardSession> {
  late final FormDraftCubit? _draftCubit = getIt.isRegistered<FormDraftCubit>()
      ? getIt<FormDraftCubit>(param1: FormDraftKind.trip)
      : null;

  /// Publication : la vérification d'identité garde la saisie en brouillon
  /// local puis, une fois l'identité vérifiée, rouvre le formulaire rempli
  /// par l'écran des engagements (`?resume=kyc`), comme l'ancien formulaire.
  late final TripWizardPublisher _publisher = TripWizardPublisher(
    resumedFromKycGate: widget.args?.fromKycGate ?? false,
    saveLocalDraft: _draftCubit == null ? null : _saveForKycGate,
    kycReturnTo: kycResumeTripRoute,
  );

  /// « Créer avec l'IA » : création libre seulement, comme l'ancien
  /// formulaire (ni reprise de brouillon, ni modèle appliqué).
  late final AiFormDraftAvailabilityCubit? _aiAvailability =
      widget.args?.resumeDraft == null &&
          widget.args?.template == null &&
          getIt.isRegistered<AiFormDraftAvailabilityCubit>()
      ? getIt<AiFormDraftAvailabilityCubit>()
      : null;

  @override
  void initState() {
    super.initState();
    _importArgs();
    final aiAvailability = _aiAvailability;
    if (aiAvailability != null) unawaited(aiAvailability.refresh());
  }

  @override
  void dispose() {
    unawaited(_draftCubit?.close());
    super.dispose();
  }

  Future<bool> _saveForKycGate() async {
    final draftCubit = _draftCubit;
    if (draftCubit == null || !mounted) return false;
    return draftCubit.save(
      tripWizardDraftOf(context).toJson(),
      source: FormDraftSource.kycGate,
    );
  }

  /// Modèle ou brouillon local des [CreateTripArgs] : saisie reprise, écran
  /// d'ouverture, étapes ajoutées, rythme d'un trajet régulier et magasins
  /// de la société.
  void _importArgs() {
    final args = widget.args;
    final template = args?.template;
    final draft = args?.resumeDraft;
    final TripWizardImport imported;
    if (draft != null) {
      imported = importLocalDraft(draft);
    } else if (template != null) {
      imported = importTemplate(
        template,
        suggestedPricePerKg: fallbackSuggestedPrice(
          wizardCurrency(
            TripWizardData(
              currency: template.currency,
              departureCountryCode: template.departureCountryCode,
            ),
          ),
        ),
      );
    } else {
      return;
    }
    final wizard = context.read<TripWizardCubit>()
      ..restore(
        imported.data,
        imported.step,
        itemPricesSettled: imported.itemPricesSettled,
      );
    if (draft != null) maybeRead<TripLegsCubit>(context)?.restore(draft.legs);
    // Le rythme seul est gardé : les dates se recalculent depuis le départ.
    final rhythm = wizard.state.data.recurrence;
    if (rhythm != null) {
      context.read<TripRecurrenceCubit>()
        ..departureDateChanged(wizard.state.data.departureDate)
        ..restore(enabled: true, frequency: rhythm);
    }
    if (draft != null) unawaited(_relinkStores(draft));
    if (template != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        DonySnackbar.show(
          context,
          message: context.l10n.tripPublishTemplateAppliedMessage(
            template.label,
          ),
          type: DonySnackbarType.success,
        );
      });
    }
  }

  /// Brouillon d'un trajet de société : l'adresse gardée redevient le
  /// magasin dès que les magasins sont lus. Un magasin archivé ou retiré
  /// laisse l'adresse recopiée ; un côté changé entre-temps n'est pas touché.
  Future<void> _relinkStores(TripFormDraft draft) async {
    final departureId = draft.departureStoreId;
    final arrivalId = draft.arrivalStoreId;
    if (departureId == null && arrivalId == null) return;
    final cubit = maybeRead<TripStoresCubit>(context);
    if (cubit == null) return;
    TripStoresState stores;
    try {
      stores = await cubit.whenLoaded();
    } on StateError {
      return; // Parcours fermé pendant la lecture.
    }
    if (!mounted) return;
    AddressData? relink(AddressData? current, String? id) {
      final store = stores.activeStore(id);
      if (store == null || current == null || current is StoreAddressData) {
        return current;
      }
      return StoreAddressData(store);
    }

    context.read<TripWizardCubit>().adjust(
      (d) => d.copyWith(
        pickup: relink(d.pickup, departureId),
        delivery: relink(d.delivery, arrivalId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draftCubit = _draftCubit;
    Widget child = TripWizardPublishScope(
      publisher: _publisher,
      child: _WizardView(aiAvailability: _aiAvailability),
    );
    if (draftCubit == null) return child;
    // Trajet créé (publié ou brouillon serveur) : la saisie locale est
    // devenue inutile.
    if (maybeRead<AnnouncementBloc>(context) != null) {
      child = BlocListener<AnnouncementBloc, AnnouncementState>(
        listenWhen: (_, next) => next is AnnouncementCreated,
        listener: (_, _) => unawaited(draftCubit.clear()),
        child: child,
      );
    }
    return BlocProvider<FormDraftCubit>.value(value: draftCubit, child: child);
  }
}

/// Saisie courante du parcours au format du brouillon local, à l'écran
/// affiché, étapes ajoutées comprises.
TripFormDraft tripWizardDraftOf(BuildContext context) {
  final state = context.read<TripWizardCubit>().state;
  return wizardDraftFrom(
    state.data,
    state.step,
    legs: maybeRead<TripLegsCubit>(context)?.state.legs ?? const [],
    catalogLabels: maybeRead<TripWizardContentCatalogCubit>(context)?.state,
  );
}

class _WizardView extends StatefulWidget {
  const _WizardView({this.aiAvailability});

  /// `null` : pas d'entrée « Créer avec l'IA » (reprise, modèle, tests).
  final AiFormDraftAvailabilityCubit? aiAvailability;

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
    // La ligne « Carte bancaire » de l'écran 9 se lit sur le statut Stripe :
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

  /// Croix, ou retour sur le premier écran. Sans saisie (ou saisie reprise
  /// intacte) on sort directement ; sinon : garder en brouillon, quitter sans
  /// enregistrer, ou rester (comme l'ancien formulaire).
  Future<void> _requestExit() async {
    if (maybeRead<ShoppingOptionDraftCubit>(context)?.applying ?? false) return;
    if (!context.read<TripWizardCubit>().isDirty) {
      _leave();
      return;
    }
    if (_confirmingExit) return;
    _confirmingExit = true;
    final draftCubit = maybeRead<FormDraftCubit>(context);
    if (draftCubit == null) {
      final confirmed = await DonyDialog.confirmDiscard(context);
      _confirmingExit = false;
      if (!mounted || confirmed != true) return;
      _notifyAbandoned();
      _leave();
      return;
    }
    final choice = await DonyDialog.confirmExitWithDraft(context);
    _confirmingExit = false;
    if (!mounted || choice == null) return;
    switch (choice) {
      case DraftExitChoice.save:
        await _saveDraftAndLeave(draftCubit);
      case DraftExitChoice.discard:
        _notifyAbandoned();
        await draftCubit.discard(source: FormDraftSource.exitDialog);
        if (mounted) _leave();
    }
  }

  /// Garde la saisie en brouillon local, à l'écran affiché, puis quitte. En
  /// cas d'échec, le voyageur reste sur sa saisie.
  Future<void> _saveDraftAndLeave(FormDraftCubit draftCubit) async {
    final saved = await draftCubit.save(
      tripWizardDraftOf(context).toJson(),
      source: FormDraftSource.exitDialog,
    );
    if (!mounted) return;
    DonySnackbar.show(
      context,
      message: saved
          ? context.l10n.formDraftSavedMessage
          : context.l10n.formDraftSaveFailedMessage,
      type: saved ? DonySnackbarType.success : DonySnackbarType.error,
    );
    if (!saved) return;
    _notifyAbandoned();
    _leave();
  }

  /// Parcours commencé puis quitté sans publier : moment d'action des modals
  /// (`formAbandoned`), avec le corridor déjà saisi, comme l'ancien
  /// formulaire.
  void _notifyAbandoned() {
    final data = context.read<TripWizardCubit>().state.data;
    VideoModalMoments.notify(
      VideoModalMoment.action(
        VideoModalTrigger.formAbandoned,
        corridor: VideoModalMomentCorridor(
          fromCity: data.departureCity,
          fromCountryCode: data.departureCountryCode,
          toCity: data.arrivalCity,
          toCountryCode: data.arrivalCountryCode,
        ),
      ),
    );
  }

  /// « Créer avec l'IA » (même feuille et même conversion que l'ancien
  /// formulaire) : le brouillon de l'IA, posé sur la saisie courante, est
  /// repris comme un ancien brouillon ; la saisie compte comme modifiée et
  /// la création le mesure (`from_ai`).
  Future<void> _openAi() async {
    final cubit = context.read<TripWizardCubit>();
    final current = cubit.state.data;
    final outcome = await getIt<AiFormDraftLauncher>().open(
      context,
      kind: AiFormKind.trip,
      defaultCurrency: wizardCurrency(current).code,
      isCardReady: () =>
          mounted && tripWizardPaymentFlags(context, current).cardUsable,
    );
    if (!mounted || outcome == null) return;
    final imported = importAiDraft(
      TripAiDraftMapper.toFormDraft(
        outcome.draft,
        base: tripWizardDraftOf(context),
      ),
    );
    cubit.restore(
      imported.data.copyWith(carrierId: cubit.state.data.carrierId),
      imported.step,
      itemPricesSettled: imported.itemPricesSettled,
      asBaseline: false,
    );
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
          // Une clé par écran : les deux écrans d'adresses (même widget, côté
          // différent) ne partagent ni leur `State` ni leur saisie en cours.
          body: KeyedSubtree(
            key: ValueKey(state.step),
            child: _body(state.step, fromAi: state.data.fromAi),
          ),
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

  Widget _body(TripWizardStep step, {required bool fromAi}) => switch (step) {
    TripWizardStep.route => switch (widget.aiAvailability) {
      final availability? => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: DonySpacing.base),
            child: fromAi
                ? AiFilledBanner(onTalkAgain: () => unawaited(_openAi()))
                : AiEntryGate(
                    availability: availability,
                    child: AiEntryCard(
                      kind: AiFormKind.trip,
                      onPressed: () => unawaited(_openAi()),
                    ),
                  ),
          ),
          const RouteStep(),
        ],
      ),
      null => const RouteStep(),
    },
    TripWizardStep.when => const WhenStep(),
    TripWizardStep.pickup => const PlacesStep(side: TripAddressSide.pickup),
    TripWizardStep.delivery => const PlacesStep(side: TripAddressSide.delivery),
    TripWizardStep.kilos => const KilosStep(),
    TripWizardStep.price => const PriceStep(),
    TripWizardStep.itemPrices => const ItemPricesStep(),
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
