import 'dart:async';

import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/di/pending_search_notifier.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/pricing/kg_price_stepper.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/form_draft_cubit.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ai_form_draft/bloc/ai_filled_fields_cubit.dart';
import 'package:dony/features/ai_form_draft/bloc/ai_form_draft_availability_cubit.dart';
import 'package:dony/features/ai_form_draft/data/ai_form_draft_models.dart';
import 'package:dony/features/ai_form_draft/data/trip_ai_draft_mapper.dart';
import 'package:dony/features/ai_form_draft/presentation/ai_form_draft_launcher.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_entry_card.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_filled_banner.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/billing/presentation/pro_limit_dialog.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/company_account.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/trip_carrier_field.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/kyc/data/kyc_recheck.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_form_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_creation_keys.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_missing_fields_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/presentation/trip_moment_corridor.dart';
import 'package:dony/features/matching/presentation/widgets/announcement_preview_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/_shared_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/currency_selection_banner.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/lieux_capacite_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/prix_conditions_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trajet_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_currencies_confirm_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_legs_section.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_price_section.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_recurrence_card.dart';
import 'package:dony/features/matching/presentation/widgets/trip_published/trip_published_item_prices_card.dart';
import 'package:dony/features/matching/presentation/widgets/trip_series/trip_series_card.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/locked_trip_context.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart'
    show NegotiationThreadStatus;
import 'package:dony/features/package_request/presentation/widgets/payment_capability_block_sheets.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_active.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_event.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/payments/cash/bloc/commission_method_bloc.dart';
import 'package:dony/features/payments/cash/bloc/commission_method_event.dart';
import 'package:dony/features/publish_gate/bloc/publish_kyc_gate_cubit.dart';
import 'package:dony/features/publish_gate/presentation/publish_kyc_gate_sheet.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/traveler_status/data/publishing_eligibility.dart';
import 'package:dony/features/traveler_status/presentation/publish_blocked_screen.dart';
import 'package:dony/features/traveler_status/presentation/traveler_status_prompt.dart';
import 'package:dony/features/traveler_status/presentation/traveler_status_sheet.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_corridor.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class CreateTripArgs {
  final AnnouncementModel? announcement;
  final LockedTripContext? lockContext;
  final NegotiationBloc? negotiationBloc;
  final bool lockCorridorAndDate;

  /// Ouvert depuis la feuille des brouillons (« Terminer ce trajet ») : ce
  /// brouillon local est rechargé dès l'ouverture, à l'étape où il en était.
  final TripFormDraft? resumeDraft;

  /// Ouvert depuis « Mes modèles » de la feuille « Publier un trajet » : le
  /// modèle est appliqué dès l'ouverture, les dates restent à choisir.
  final TripTemplate? template;

  /// [resumeDraft] avait été gardé par la vérification d'identité, au clic
  /// sur « Publier » : sa publication se mesure en
  /// `publish_kyc_gate_resumed`.
  final bool fromKycGate;

  const CreateTripArgs({
    this.announcement,
    this.lockContext,
    this.negotiationBloc,
    this.lockCorridorAndDate = false,
    this.resumeDraft,
    this.template,
    this.fromKycGate = false,
  });
}

/// Index de l'étape Prix & conditions, la dernière du formulaire, en tête de
/// laquelle se choisit la devise du trajet (FLUTTER-RA).
const int _kPriceStep = 2;

class CreateTripScreen extends StatefulWidget {
  final CreateTripArgs? args;

  const CreateTripScreen({super.key, this.args});

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  late final ValueNotifier<bool> _canSubmitNotifier;
  late final ValueNotifier<int> _currentStepNotifier;
  late final ValueNotifier<bool> _canContinueNotifier;
  late final ValueNotifier<bool> _canContinueStep1Notifier;
  late final ValueNotifier<TimeOfDay?> _departureTimeNotifier;
  void Function({bool saveAsDraft})? _submit;

  /// « Continuer » des étapes 1 et 2 : vrai si rien ne manque, sinon les
  /// champs vides sont signalés (cf. `_TripFormContent.onContinueReady`).
  bool Function(int step)? _tryContinue;

  /// Moyens de paiement tels qu'ils partiront au submit (FLUTTER-GJ) : l'aperçu
  /// les affiche au lieu de les recalculer.
  List<String> Function()? _paymentMethods;

  /// Vérification « au moins un moyen de paiement » du formulaire
  /// (cf. `_TripFormContent.onPaymentGuardReady`).
  bool Function(String action)? _ensurePaymentMethod;

  /// Devise de l'annonce. En création, choisie par l'utilisateur (défaut :
  /// devise du portefeuille) ; en édition ou trajet dédié, figée sur la
  /// devise déjà portée par l'annonce/le verrou — elle ne se change plus une
  /// fois l'annonce publiée.
  late final ValueNotifier<SupportedCurrency> _currencyNotifier =
      ValueNotifier<SupportedCurrency>(_initialCurrency());

  /// Modification : la devise peut-elle encore changer ? Valeur servie par le
  /// serveur (`currencyEditable`, FLUTTER-KV) : `true` ouvre le sélecteur,
  /// `false` fige la devise avec une explication, `null` (champ absent, back
  /// antérieur) la fige sans rien ajouter. Repasse à `false` sur un 409
  /// `currency-locked` (demande arrivée entre-temps).
  late final ValueNotifier<bool?> _currencyEditableNotifier =
      ValueNotifier<bool?>(widget.args?.announcement?.currencyEditable);

  SupportedCurrency _initialCurrency() {
    final announcement = widget.args?.announcement;
    if (announcement != null) {
      return SupportedCurrency.fromCodeOrDefault(announcement.currency);
    }
    // Trajet dédié à une demande de colis : le prix convenu est dans la devise
    // de la demande, pas celle du portefeuille du voyageur. Sans cette ligne,
    // 50 000 XOF convenus s'affichaient « 50 000 € » à un voyageur parisien.
    final lock = widget.args?.lockContext;
    if (lock != null) {
      return SupportedCurrency.fromCodeOrDefault(lock.currency);
    }
    return ActiveCurrency.current ?? SupportedCurrency.eur;
  }

  /// Vrai dès que l'utilisateur a modifié un champ depuis l'ouverture.
  ///
  /// Piloté par `_TripFormContentState`, qui n'arme ses listeners qu'après le
  /// pré-remplissage : ouvrir un trajet en modification ne rend donc pas
  /// l'écran « sale ». Sert uniquement à décider si la sortie doit être
  /// confirmée.
  final ValueNotifier<bool> _isDirtyNotifier = ValueNotifier<bool>(false);

  /// Défilement du formulaire : le « Modifier » de la devise du récapitulatif
  /// remonte au sélecteur posé en tête (FLUTTER-NN).
  final ScrollController _formScrollController = ScrollController();

  /// Vrai pendant l'affichage du dialogue de confirmation, pour ne pas en
  /// empiler deux si l'utilisateur insiste sur le retour système.
  bool _confirmingExit = false;

  /// Brouillon local proposé en création seulement : un trajet modifié ou
  /// dédié à une demande part d'un contenu déjà connu.
  late final bool _draftsEnabled =
      widget.args?.announcement == null && widget.args?.lockContext == null;

  /// Porté par l'écran : la sortie et le bouton brouillon s'en servent depuis
  /// ce `State`, au-dessus des providers.
  late final FormDraftCubit? _draftCubit = _draftsEnabled
      ? getIt<FormDraftCubit>(param1: FormDraftKind.trip)
      : null;

  /// Fournis par le formulaire (cf. `_TripFormContent.onDraftHandlersReady`).
  TripFormDraft Function()? _draftSnapshot;
  void Function(TripFormDraft)? _restoreDraft;

  /// « Créer avec l'IA » : création libre seulement, ni modification, ni
  /// trajet dédié, ni reprise de brouillon, ni modèle appliqué (spec §2.1).
  late final AiFormDraftAvailabilityCubit? _aiAvailability =
      widget.args?.announcement == null &&
          widget.args?.lockContext == null &&
          widget.args?.resumeDraft == null &&
          widget.args?.template == null
      ? getIt<AiFormDraftAvailabilityCubit>()
      : null;

  /// Champs remplis par l'IA : marque « IA », bandeau, propriété `from_ai`.
  final AiFilledFieldsCubit _aiFilled = AiFilledFieldsCubit();

  @override
  void initState() {
    super.initState();
    final args = widget.args;
    _canSubmitNotifier = ValueNotifier<bool>(
      args?.announcement?.transportMode != null || args?.lockContext != null,
    );
    _currentStepNotifier = ValueNotifier<int>(0);
    _departureTimeNotifier = ValueNotifier<TimeOfDay?>(null);
    _canContinueNotifier = ValueNotifier<bool>(
      args?.announcement != null || args?.lockContext != null,
    );
    _canContinueStep1Notifier = ValueNotifier<bool>(
      args?.announcement?.pickupAddress != null &&
          args?.announcement?.deliveryAddress != null,
    );

    final isCreation = args?.announcement == null && args?.lockContext == null;
    if (isCreation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            getIt<AnalyticsService>().logEvent(
              AnalyticsEvents.tripCreateStarted,
            ),
          );
        }
      });
    }

    // La ligne « Carte bancaire » se lit sur le statut Stripe chargé au
    // démarrage du shell. S'il manque (session pas prête à ce moment-là),
    // a échoué ou date d'avant la fin de l'onboarding, la carte restait
    // verrouillée sur un compte pourtant complet (Sentry FLUTTER-CS/D2).
    // On redemande donc le statut à Stripe à chaque ouverture.
    final stripeBloc = getIt<StripeAccountBloc>();
    if (!stripeBloc.isClosed) {
      stripeBloc.add(const StripeAccountStatusRefreshed(showProgress: true));
    }

    final resumeDraft = args?.resumeDraft;
    if (_draftsEnabled && resumeDraft != null) {
      // Après la première frame : le formulaire doit avoir remis ses
      // fonctions de restauration (onDraftHandlersReady).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _resumeLocalDraft(resumeDraft);
      });
    }
    final aiAvailability = _aiAvailability;
    if (aiAvailability != null) unawaited(aiAvailability.refresh());
  }

  @override
  void dispose() {
    _canSubmitNotifier.dispose();
    _currentStepNotifier.dispose();
    _departureTimeNotifier.dispose();
    _canContinueNotifier.dispose();
    _canContinueStep1Notifier.dispose();
    _isDirtyNotifier.dispose();
    _currencyNotifier.dispose();
    _currencyEditableNotifier.dispose();
    _formScrollController.dispose();
    unawaited(_draftCubit?.close());
    unawaited(_aiFilled.close());
    super.dispose();
  }

  /// Formulaire quitté sans publier après avoir été commencé (saisie
  /// modifiée, donc `_isDirtyNotifier`) : moment d'action des modals, avec le
  /// corridor déjà saisi. Création seulement : un trajet modifié ou dédié à
  /// une demande n'est pas « abandonné ».
  void _notifyAbandoned() {
    if (!_draftsEnabled) return;
    TripFormDraft? draft;
    try {
      draft = _draftSnapshot?.call();
    } on Object {
      draft = null;
    }
    VideoModalMoments.notify(
      VideoModalMoment.action(
        VideoModalTrigger.formAbandoned,
        corridor: VideoModalMomentCorridor(
          fromCity: draft?.departureCity,
          fromCountryCode: draft?.departureCountryCode,
          toCity: draft?.arrivalCity,
          toCountryCode: draft?.arrivalCountryCode,
        ),
      ),
    );
  }

  /// Sortie demandée (croix de l'app bar ou retour système).
  ///
  /// Sans saisie en cours on sort directement : imposer une confirmation à
  /// quelqu'un qui n'a fait qu'ouvrir l'écran serait une nuisance.
  Future<void> _handleExitRequest() async {
    if (!_isDirtyNotifier.value) {
      _leave();
      return;
    }
    if (_confirmingExit) return;
    _confirmingExit = true;
    final draftCubit = _draftCubit;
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
        await _saveDraftAndLeave(FormDraftSource.exitDialog);
      case DraftExitChoice.discard:
        _notifyAbandoned();
        await draftCubit.discard(source: FormDraftSource.exitDialog);
        if (mounted) _leave();
    }
  }

  /// Garde la saisie en brouillon local, à l'étape où elle en est, puis
  /// quitte le formulaire. En cas d'échec, l'utilisateur reste sur sa saisie.
  Future<void> _saveDraftAndLeave(FormDraftSource source) async {
    final snapshot = _draftSnapshot;
    final draftCubit = _draftCubit;
    if (snapshot == null || draftCubit == null) return;
    final saved = await draftCubit.save(snapshot().toJson(), source: source);
    if (!mounted) return;
    if (!saved) {
      DonySnackbar.show(
        context,
        message: context.l10n.formDraftSaveFailedMessage,
        type: DonySnackbarType.error,
      );
      return;
    }
    DonySnackbar.show(
      context,
      message: context.l10n.formDraftSavedMessage,
      type: DonySnackbarType.success,
    );
    _notifyAbandoned();
    _leave();
  }

  /// Bouton « Brouillon » de la barre, disponible à chaque étape.
  void _onSaveDraftPressed() {
    if (!_isDirtyNotifier.value) {
      DonySnackbar.show(
        context,
        message: context.l10n.formDraftNothingToSaveMessage,
      );
      return;
    }
    unawaited(_saveDraftAndLeave(FormDraftSource.appBar));
  }

  /// Recharge le brouillon local choisi dans la feuille des brouillons, puis
  /// remet le voyageur à l'étape où il s'était arrêté, si les étapes
  /// précédentes sont toujours complètes.
  void _resumeLocalDraft(TripFormDraft restored) {
    _restoreDraft?.call(restored);
    var step = restored.step;
    if (step >= 1 && !_canContinueNotifier.value) step = 0;
    if (step >= 2 && !_canContinueStep1Notifier.value) step = 1;
    _currentStepNotifier.value = step;
  }

  /// Ouvre « Créer avec l'IA » puis applique le brouillon par le chemin de
  /// reprise de brouillon, posé sur la saisie courante, à l'étape 1.
  Future<void> _openAiDraft() async {
    final outcome = await getIt<AiFormDraftLauncher>().open(
      context,
      kind: AiFormKind.trip,
      defaultCurrency: _currencyNotifier.value.code,
      isCardReady: _isCardReady,
    );
    final snapshot = _draftSnapshot;
    final restore = _restoreDraft;
    if (!mounted || outcome == null || snapshot == null || restore == null) {
      return;
    }
    restore(TripAiDraftMapper.toFormDraft(outcome.draft, base: snapshot()));
    _currentStepNotifier.value = 0;
    // « Reparler » complète : les marques de la passe précédente restent.
    _aiFilled.markFilled({..._aiFilled.state, ...outcome.filledFields});
    if (_formScrollController.hasClients) {
      unawaited(
        _formScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  /// Même règle que la ligne « Carte bancaire » du formulaire : onboarding
  /// Stripe Connect terminé.
  bool _isCardReady() {
    final state = getIt<StripeAccountBloc>().state;
    return state is StripeAccountReady && state.accountStatus.isComplete;
  }

  /// « Modifier » de la ligne Devise du récapitulatif (FLUTTER-NN) : ferme
  /// l'aperçu, revient à l'étape Prix & conditions dont l'encart de devise
  /// ouvre l'étape (FLUTTER-RA), remonte en tête du formulaire, puis ouvre
  /// directement son sélecteur. Création seulement : en modification ou en
  /// trajet dédié la devise est figée.
  Future<void> _changeCurrencyFromPreview(BuildContext formContext) async {
    Navigator.of(formContext, rootNavigator: true).pop();
    _currentStepNotifier.value = _kPriceStep;
    if (_formScrollController.hasClients) {
      await _formScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted || !formContext.mounted) return;
    await CurrencySelectionBanner.openSelector(formContext, _currencyNotifier);
  }

  /// La devise se choisit encore : création libre, ou modification d'un
  /// trajet que le serveur déclare modifiable (FLUTTER-KV). Jamais pour un
  /// trajet dédié, dont la devise est celle de la demande.
  bool get _canChangeCurrency {
    final args = widget.args;
    if (args?.lockContext != null) return false;
    if (args?.announcement == null) return true;
    return _currencyEditableNotifier.value == true;
  }

  /// Quitte l'écran. `pop` quand il y a une page dessous, repli sur l'accueil
  /// sinon (deep link direct vers /trips/create).
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final isLocked = args?.lockContext != null;
    final isEdit = args?.announcement != null;

    final providers = <BlocProvider>[
      BlocProvider<AnnouncementBloc>(create: (_) => getIt<AnnouncementBloc>()),
      BlocProvider<CommissionMethodBloc>(
        create: (_) => getIt<CommissionMethodBloc>(),
      ),
      BlocProvider<AnnouncementFormBloc>(
        create: (_) => getIt<AnnouncementFormBloc>(),
      ),
      // Prix conseillés de la route (yadony-back#788), repli embarqué.
      BlocProvider<TripPriceSuggestionCubit>(
        create: (_) => getIt<TripPriceSuggestionCubit>(),
      ),
      // Étapes supplémentaires d'un voyage (FLUTTER-4D), en création seulement.
      BlocProvider<TripLegsCubit>(create: (_) => getIt<TripLegsCubit>()),
      BlocProvider<AiFilledFieldsCubit>.value(value: _aiFilled),
      // Récurrence choisie à l'étape 1 (création d'un trajet direct) et
      // champs obligatoires manquants des étapes 1 et 2.
      BlocProvider<TripRecurrenceCubit>(
        create: (_) => getIt<TripRecurrenceCubit>(),
      ),
      BlocProvider<TripMissingFieldsCubit>(
        create: (_) => getIt<TripMissingFieldsCubit>(),
      ),
      BlocProvider<MobileMoneyAccountBloc>(
        create: (_) =>
            getIt<MobileMoneyAccountBloc>()
              ..add(const MobileMoneyAccountsRequested()),
      ),
      // `.value` obligatoire : StripeAccountBloc est un lazySingleton GetIt
      // partagé par toute l'app. Avec `create:`, le provider fermerait le
      // singleton au démontage de l'écran et tout `add` ultérieur (reset au
      // logout, refresh après onboarding Connect) lèverait
      // « Cannot add new events after calling close ».
      BlocProvider<StripeAccountBloc>.value(value: getIt<StripeAccountBloc>()),
      if (args?.negotiationBloc != null)
        BlocProvider<NegotiationBloc>.value(value: args!.negotiationBloc!),
    ];

    // Trajet de société (hors trajet dédié) : « Mes magasins » dans les
    // feuilles d'adresse, et « Voyageur du trajet » à la création. Pour tout
    // autre compte, aucun appel : le formulaire reste celui d'avant.
    final company =
        !isLocked &&
        isCompanyAccount(maybeRead<AuthBloc>(context)?.state.currentUser);
    if (!isLocked && getIt.isRegistered<TripStoresCubit>()) {
      providers.add(
        BlocProvider<TripStoresCubit>(
          lazy: false,
          create: (_) => getIt<TripStoresCubit>()..load(isCompany: company),
        ),
      );
    }
    if (!isLocked && !isEdit && getIt.isRegistered<CarrierPickerCubit>()) {
      providers.add(
        BlocProvider<CarrierPickerCubit>(
          lazy: false,
          create: (_) =>
              getIt<CarrierPickerCubit>(param1: const CarrierPickerArgs())
                ..load(isCompany: company),
        ),
      );
    }

    final draftCubit = _draftCubit;
    if (draftCubit != null) {
      providers.add(BlocProvider<FormDraftCubit>.value(value: draftCubit));
    }

    return MultiBlocProvider(
      providers: providers,
      child: _withDraftListeners(
        child: ValueListenableBuilder<bool>(
          valueListenable: _isDirtyNotifier,
          builder: (context, isDirty, child) => PopScope(
            // canPop false tant qu'il y a de la saisie : le retour système et le
            // swipe iOS sont alors interceptés au lieu de fermer l'écran.
            canPop: !isDirty,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) unawaited(_handleExitRequest());
            },
            child: child!,
          ),
          child: Scaffold(
            appBar: AppBar(
              actions: [
                if (_draftsEnabled)
                  IconButton(
                    key: const Key('trip-save-draft'),
                    tooltip: context.l10n.formDraftSaveTooltip,
                    onPressed: _onSaveDraftPressed,
                    icon: DonyIcon(
                      'notebook-pen',
                      color: Theme.of(context).colorScheme.primary,
                      size: 22,
                    ),
                  ),
                const DonyFeedbackButton(),
              ],
              leading: DonyAppBarBackButton(
                leadingIconAsset: 'x',
                onBack: () => unawaited(_handleExitRequest()),
              ),
              title: Text(
                isLocked
                    ? context.l10n.tripPublishDedicatedTitle
                    : (isEdit
                          ? context.l10n.tripPublishEditTitle
                          : context.l10n.tripPublishTitle),
              ),
            ),
            resizeToAvoidBottomInset: true,
            // Bouton sticky dans `body` (pas `bottomNavigationBar`) : Flutter ne
            // remonte pas fiablement `bottomNavigationBar` au-dessus du clavier,
            // ce qui le cachait derrière sur PrixConditionsStep (champs prix /
            // conditions). Même fix que phone_auth_screen.dart.
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _formScrollController,
                    padding: const EdgeInsets.all(DonySpacing.base),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_aiAvailability case final availability?)
                          _AiTripEntry(
                            availability: availability,
                            filled: _aiFilled,
                            currentStepNotifier: _currentStepNotifier,
                            onOpen: () => unawaited(_openAiDraft()),
                          ),
                        const SizedBox(height: DonySpacing.base),
                        // L'encart de devise vit en tête de l'étape Prix &
                        // conditions, juste avant les prix (FLUTTER-RA) : il
                        // n'a rien à faire à l'étape des villes et dates.
                        _TripFormContent(
                          // Réservé aux tests : cf. `handoverDeadlineForTest`
                          // sur `_TripFormContentState`, atteint via ce Key
                          // faute de pouvoir nommer `_TripFormContent` (privé)
                          // depuis un autre fichier.
                          key: const Key('trip-form-content'),
                          announcement: args?.announcement,
                          initialTemplate: args?.template,
                          lockContext: args?.lockContext,
                          lockCorridorAndDate:
                              args?.lockCorridorAndDate ?? false,
                          canSubmitNotifier: _canSubmitNotifier,
                          canContinueNotifier: _canContinueNotifier,
                          canContinueStep1Notifier: _canContinueStep1Notifier,
                          currentStepNotifier: _currentStepNotifier,
                          departureTimeNotifier: _departureTimeNotifier,
                          currencyNotifier: _currencyNotifier,
                          currencyEditableNotifier: _currencyEditableNotifier,
                          onSubmitReady: (fn) => _submit = fn,
                          onContinueReady: (fn) => _tryContinue = fn,
                          onPaymentMethodsReady: (fn) => _paymentMethods = fn,
                          onPaymentGuardReady: (fn) =>
                              _ensurePaymentMethod = fn,
                          onDraftHandlersReady: (snapshot, restore) {
                            _draftSnapshot = snapshot;
                            _restoreDraft = restore;
                          },
                          dirtyNotifier: _isDirtyNotifier,
                          resumedFromKycGate:
                              _draftsEnabled && (args?.fromKycGate ?? false),
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.base,
                      vertical: DonySpacing.sm,
                    ),
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        _canSubmitNotifier,
                        _currentStepNotifier,
                      ]),
                      builder: (ctx, _) {
                        final step = _currentStepNotifier.value;
                        final canSubmit = _canSubmitNotifier.value;

                        // ── Étapes 0 et 1 : Continuer (+ Retour si step > 0) ──
                        // « Continuer » reste actif : avec des champs vides,
                        // il ne fait pas avancer, les signale et les liste
                        // en pastilles au-dessus du bouton.
                        if (step < 2) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TripMissingFieldsChips(step: step),
                              Row(
                                children: [
                                  if (step > 0) ...[
                                    Expanded(
                                      child: DonyButton(
                                        label: ctx.l10n.commonBack,
                                        variant: DonyButtonVariant.secondary,
                                        icon: DonyIcons.back,
                                        onPressed: () =>
                                            _currentStepNotifier.value =
                                                step - 1,
                                      ),
                                    ),
                                    const SizedBox(width: DonySpacing.sm),
                                  ],
                                  Expanded(
                                    child: DonyButton(
                                      key: const Key('trip-step-continue'),
                                      label: ctx.l10n.commonContinue,
                                      iconRight: DonyIcons.arrowRight,
                                      onPressed: () {
                                        if (_tryContinue?.call(step) ?? true) {
                                          _currentStepNotifier.value = step + 1;
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }

                        // ── Étape 2 — Trajet dédié : Confirmer ──
                        if (isLocked) {
                          return BlocBuilder<NegotiationBloc, NegotiationState>(
                            builder: (ctx, state) {
                              final isLoading =
                                  state is NegotiationLoading ||
                                  state is NegotiationActionInProgress;
                              return Row(
                                children: [
                                  Expanded(
                                    child: DonyButton(
                                      label: ctx.l10n.commonBack,
                                      variant: DonyButtonVariant.secondary,
                                      icon: DonyIcons.back,
                                      onPressed: () =>
                                          _currentStepNotifier.value = step - 1,
                                    ),
                                  ),
                                  const SizedBox(width: DonySpacing.sm),
                                  Expanded(
                                    child: DonyButton(
                                      key: const Key(
                                        'create-dedicated-trip-submit',
                                      ),
                                      label:
                                          ctx.l10n.tripPublishSubmitDedicated,
                                      isLoading: isLoading,
                                      onPressed: (canSubmit && !isLoading)
                                          ? () => _submit?.call()
                                          : null,
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }

                        // ── Étape 2 — Mode édition : Enregistrer ──
                        if (isEdit) {
                          return BlocBuilder<
                            AnnouncementBloc,
                            AnnouncementState
                          >(
                            builder: (ctx, state) {
                              final isLoading = state is AnnouncementLoading;
                              return Row(
                                children: [
                                  Expanded(
                                    child: DonyButton(
                                      label: ctx.l10n.commonBack,
                                      variant: DonyButtonVariant.secondary,
                                      icon: DonyIcons.back,
                                      onPressed: () =>
                                          _currentStepNotifier.value = step - 1,
                                    ),
                                  ),
                                  const SizedBox(width: DonySpacing.sm),
                                  Expanded(
                                    child: DonyButton(
                                      key: const Key(
                                        'create-announcement-submit',
                                      ),
                                      label: ctx.l10n.commonSave,
                                      isLoading: isLoading,
                                      onPressed: (canSubmit && !isLoading)
                                          ? () {
                                              if (!(_ensurePaymentMethod?.call(
                                                    'save',
                                                  ) ??
                                                  true)) {
                                                return;
                                              }
                                              _submit?.call();
                                            }
                                          : null,
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }

                        // ── Étape 2 — Mode création : Aperçu ──
                        // Publiable sans Stripe configuré (cash-only) — Stripe n'est
                        // plus une condition bloquante ici, seule la section paiement
                        // (PrixConditionsStep) reflète le verrouillage de la carte.
                        return BlocBuilder<AnnouncementBloc, AnnouncementState>(
                          builder: (ctx, annState) {
                            final isLoading = annState is AnnouncementLoading;
                            // Trajet créé : le formulaire se ferme, plus aucun
                            // envoi (il resterait visible un instant sous
                            // l'écran de succès).
                            final isSubmitLocked =
                                isLoading || annState is AnnouncementCreated;
                            return BlocBuilder<
                              AnnouncementFormBloc,
                              AnnouncementFormState
                            >(
                              builder: (ctx2, formState) {
                                return Row(
                                  children: [
                                    Expanded(
                                      child: DonyButton(
                                        label: ctx2.l10n.commonBack,
                                        variant: DonyButtonVariant.secondary,
                                        icon: DonyIcons.back,
                                        onPressed: () =>
                                            _currentStepNotifier.value =
                                                step - 1,
                                      ),
                                    ),
                                    const SizedBox(width: DonySpacing.sm),
                                    Expanded(
                                      child: DonyButton(
                                        key: const Key(
                                          'create-announcement-preview',
                                        ),
                                        label:
                                            ctx2.l10n.tripPublishPreviewButton,
                                        iconRight: DonyIcons.arrowRight,
                                        isLoading: isLoading,
                                        onPressed:
                                            (canSubmit && !isSubmitLocked)
                                            ? () {
                                                // Aucun moyen de paiement :
                                                // pas d'aperçu, la section
                                                // paiement passe en orange.
                                                if (!(_ensurePaymentMethod
                                                        ?.call('publish') ??
                                                    true)) {
                                                  return;
                                                }
                                                AnnouncementPreviewSheet.show(
                                                  ctx2,
                                                  formState: ctx2
                                                      .read<
                                                        AnnouncementFormBloc
                                                      >()
                                                      .state,
                                                  onConfirm: () {
                                                    // Intentional: closes the preview sheet,
                                                    // not the CreateTripScreen.
                                                    Navigator.of(
                                                      ctx2,
                                                      rootNavigator: true,
                                                    ).pop();
                                                    _submit?.call();
                                                  },
                                                  onSaveDraft: () {
                                                    // Même fermeture du sheet que onConfirm.
                                                    Navigator.of(
                                                      ctx2,
                                                      rootNavigator: true,
                                                    ).pop();
                                                    _submit?.call(
                                                      saveAsDraft: true,
                                                    );
                                                  },
                                                  isSubmitting: isLoading,
                                                  departureTime:
                                                      _departureTimeNotifier
                                                          .value,
                                                  currency:
                                                      _currencyNotifier.value,
                                                  paymentMethods:
                                                      _paymentMethods?.call(),
                                                  // « Modifier » : en création, ou
                                                  // en modification d'un trajet
                                                  // encore sans demande (FLUTTER-KV).
                                                  onChangeCurrency:
                                                      _canChangeCurrency
                                                      ? () => unawaited(
                                                          _changeCurrencyFromPreview(
                                                            ctx2,
                                                          ),
                                                        )
                                                      : null,
                                                );
                                              }
                                            : null,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// En création seulement : le brouillon local est effacé une fois le
  /// trajet publié (ou enregistré en brouillon serveur).
  Widget _withDraftListeners({required Widget child}) {
    final draftCubit = _draftCubit;
    if (draftCubit == null) return child;
    return BlocListener<AnnouncementBloc, AnnouncementState>(
      listenWhen: (_, next) => next is AnnouncementCreated,
      listener: (_, _) => unawaited(draftCubit.clear()),
      child: child,
    );
  }
}

// ─── Content widget ───────────────────────────────────────────────────────────

class _TripFormContent extends StatefulWidget {
  final AnnouncementModel? announcement;
  final LockedTripContext? lockContext;

  /// Édition d'un trajet à lier à une négo : corridor + date verrouillés, et on
  /// reste sur l'écran de liaison au succès (pas de redirection /announcements).
  final bool lockCorridorAndDate;
  final ValueNotifier<bool>? canSubmitNotifier;
  final ValueNotifier<bool>? canContinueNotifier;
  final ValueNotifier<bool>? canContinueStep1Notifier;
  final ValueNotifier<int>? currentStepNotifier;

  /// Passe à true dès la première modification utilisateur. Le parent s'en
  /// sert pour décider si quitter l'écran doit être confirmé.
  final ValueNotifier<bool>? dirtyNotifier;
  final ValueNotifier<TimeOfDay?>? departureTimeNotifier;

  /// Devise de l'annonce, portée par le parent (cf. `_CreateTripScreenState`).
  /// Choisie par l'utilisateur en création, figée en édition/trajet dédié.
  final ValueNotifier<SupportedCurrency> currencyNotifier;

  /// Devise encore modifiable en édition (cf. `_CreateTripScreenState`).
  /// `null` en création comme pour un back antérieur.
  final ValueNotifier<bool?>? currencyEditableNotifier;
  final void Function(void Function({bool saveAsDraft}))? onSubmitReady;

  /// Remet au parent la vérification des champs obligatoires de l'étape
  /// avant « Continuer » (cf. `TripMissingFieldsCubit`).
  final void Function(bool Function(int step))? onContinueReady;
  final void Function(List<String> Function())? onPaymentMethodsReady;

  /// Remet au parent la vérification « au moins un moyen de paiement »,
  /// appelée avant l'aperçu (création) ou l'enregistrement (modification).
  final void Function(bool Function(String action))? onPaymentGuardReady;

  /// Remet au parent de quoi lire la saisie (brouillon local) et la
  /// recharger (reprise du brouillon).
  final void Function(
    TripFormDraft Function() snapshot,
    void Function(TripFormDraft) restore,
  )?
  onDraftHandlersReady;

  /// Modèle à appliquer dès l'ouverture (cf. `CreateTripArgs.template`).
  final TripTemplate? initialTemplate;

  /// Saisie reprise d'un brouillon gardé par la vérification d'identité.
  final bool resumedFromKycGate;

  const _TripFormContent({
    super.key,
    this.announcement,
    this.initialTemplate,
    this.lockContext,
    this.lockCorridorAndDate = false,
    this.canSubmitNotifier,
    this.canContinueNotifier,
    this.canContinueStep1Notifier,
    this.currentStepNotifier,
    this.dirtyNotifier,
    this.departureTimeNotifier,
    required this.currencyNotifier,
    this.currencyEditableNotifier,
    this.onSubmitReady,
    this.onContinueReady,
    this.onPaymentMethodsReady,
    this.onPaymentGuardReady,
    this.onDraftHandlersReady,
    this.resumedFromKycGate = false,
  });

  @override
  State<_TripFormContent> createState() => _TripFormContentState();
}

class _TripFormContentState extends State<_TripFormContent> {
  final _formKey = GlobalKey<FormState>();

  /// Clés d'idempotence des créations de ce formulaire : un renvoi après une
  /// réponse perdue retombe sur le trajet déjà créé (voir [TripCreationKeys]).
  final _creationKeys = TripCreationKeys();

  /// The last `NegotiationStartWithDedicatedTripRequested` dispatched by
  /// `_submit()` — brand-new offer with no existing thread yet
  /// (`lockContext.threadId == null`). Kept to tell that flow apart from the
  /// existing-thread one when the shared `NegotiationBloc` reports success:
  /// the two pop with different results and different messages.
  NegotiationStartWithDedicatedTripRequested? _lastStartWithDedicatedTripEvent;

  final _departureCityNotifier = ValueNotifier<String?>(null);
  final _arrivalCityNotifier = ValueNotifier<String?>(null);
  // Code pays ISO-2 capturé lors de la sélection ville. Synchronisé vers le
  // form bloc via _syncCityToFormBloc et lu au submit depuis l'état du bloc.
  final _departureCountryCodeNotifier = ValueNotifier<String?>(null);
  final _arrivalCountryCodeNotifier = ValueNotifier<String?>(null);
  final _departureDateNotifier = ValueNotifier<DateTime?>(null);
  final _departureTimeNotifier = ValueNotifier<TimeOfDay?>(null);
  final _arrivalTimeNotifier = ValueNotifier<TimeOfDay?>(null);

  /// Jours entre le départ et l'arrivée (vol de nuit, escale : FLUTTER-4E).
  final _arrivalDayOffsetNotifier = ValueNotifier<int>(0);

  /// Date limite de dépôt : jour et heure choisis par le voyageur
  /// (FLUTTER-PK). Une valeur à minuit est un jour sans heure (modèle
  /// appliqué, ancien brouillon, heure annulée) : son heure se déduit à
  /// l'envoi (cf. [_resolveHandoverDeadline]).
  final _handoverDeadlineNotifier = ValueNotifier<DateTime?>(null);

  /// Réservé aux tests : lecture seule de la date limite de dépôt, pour
  /// vérifier son recalcul après application d'un modèle sans piloter le
  /// calendrier natif (cf. `handoverDeadlineOf` dans les tests).
  @visibleForTesting
  ValueListenable<DateTime?> get handoverDeadlineForTest =>
      _handoverDeadlineNotifier;
  final _pickupAddressNotifier = ValueNotifier<AddressData?>(null);
  final _deliveryAddressNotifier = ValueNotifier<AddressData?>(null);
  AddressData? get _pickupAddress => _pickupAddressNotifier.value;
  AddressData? get _deliveryAddress => _deliveryAddressNotifier.value;
  // Même défaut que le bloc (une valise de 23 kg) : le compteur affiche le
  // bloc, la soumission lit ce notifier (YADONY-FLUTTER-PROD-18).
  final _availableKgNotifier = ValueNotifier<double>(defaultAvailableKg);
  final _priceOptionNotifier = ValueNotifier<int>(-1); // -1 = aucune sélection
  final _transportModeNotifier = ValueNotifier<TransportMode?>(null);

  // ── Champs obligatoires manquants ───────────────────────────────────────────
  // Rien n'est marqué tant que « Continuer » n'a pas été touché avec des
  // champs vides (cf. TripMissingFieldsCubit) : un formulaire vierge reste
  // neutre.

  /// Ancres de défilement des champs obligatoires (pastilles, premier champ
  /// vide après « Continuer »).
  final Map<TripRequiredField, GlobalKey> _fieldKeys = {
    for (final f in TripRequiredField.values) f: GlobalKey(),
  };

  // Rien de coché d'office : trois catégories présélectionnées étaient
  // « pas utiles » (FLUTTER-1Y). Une liste vide = tous les contenus acceptés.
  final _selectedContentNotifier = ValueNotifier<Set<String>>({});
  final _customAcceptedNotifier = ValueNotifier<Set<String>>({});
  // Catalogue de types de contenu — seedé synchrone avec le catalogue
  // embarqué (fallbackCatalog), puis remplacé par le catalogue live du
  // repository dès qu'il répond (repli automatique hors ligne intégré).
  final _catalogLabelsNotifier = ValueNotifier<List<String>>(
    fallbackCatalog.map((c) => c.label).toList(),
  );
  final _refusedTypesNotifier = ValueNotifier<Set<String>>({});
  // Espèces cochées par défaut à la création : c'est le moyen que tous les
  // expéditeurs peuvent utiliser. Modification, modèle et brouillon
  // réécrivent cette valeur avec la leur.
  final _cashEnabledNotifier = ValueNotifier<bool>(true);

  /// Le voyageur garde la carte sur ce trajet (FLUTTER-FT) : cochée par
  /// défaut, elle n'est envoyée que si Stripe Connect est prêt et la devise
  /// éligible.
  final _cardEnabledNotifier = ValueNotifier<bool>(true);

  /// Escales du vol (FLUTTER-GE), facultatives, envoyées pour l'avion seul.
  final _stopsNotifier = ValueNotifier<TripStops?>(null);

  /// Le voyageur accepte le paiement par mobile money (Orange Money, Wave,
  /// MTN via pawaPay). Uniquement pertinent pour un trajet en zone CFA
  /// (XOF/XAF) — remis à `false` par [_onCurrencyChanged] si la devise
  /// quitte cette zone après activation.
  final _mobileMoneyEnabledNotifier = ValueNotifier<bool>(false);

  /// Le voyageur ouvre son trajet aux propositions de prix des expéditeurs.
  final _negotiableNotifier = ValueNotifier<bool>(false);

  /// Modification d'un trajet vendu aux seuls prix par article (aucun prix
  /// au kilo publié) : il le reste, sauf si le voyageur ajoute lui-même un
  /// prix au kilo (« Ajouter un prix au kilo »).
  final _kgPriceAddedNotifier = ValueNotifier<bool>(false);

  /// Le prix au kilo affiché a été posé par l'app (prix conseillé de la
  /// route), pas par le voyageur : un nouveau prix conseillé (réponse du
  /// back, changement de route ou de devise) le remplace. Le moindre geste
  /// sur le prix, un brouillon, un modèle ou l'IA le figent.
  bool _priceIsAutoSuggested = false;

  /// Vrai pendant l'écriture d'un prix conseillé : les écouteurs du prix ne
  /// doivent pas y voir un geste du voyageur.
  bool _applyingAutoPrice = false;

  /// Publication arrêtée faute de moyen de paiement : la section paiement de
  /// l'étape passe en orange (cf. `PrixConditionsStep.paymentErrorNotifier`).
  final _paymentErrorNotifier = ValueNotifier<bool>(false);

  /// Section des moyens de paiement, cible du défilement quand la
  /// publication est arrêtée.
  final _paymentSectionKey = GlobalKey();
  final _descriptionCtrl = TextEditingController();
  final _customAcceptedCtrl = TextEditingController();
  final _refusedCtrl = TextEditingController();
  final _customPriceCtrl = TextEditingController();
  final _customPriceNotifier = ValueNotifier<double>(6.0);

  bool get _isEdit => widget.announcement != null;
  bool get _isLocked => widget.lockContext != null;

  /// Modification d'un trajet dont la devise peut encore changer (FLUTTER-KV).
  bool get _isEditCurrencyEditable =>
      _isEdit && widget.currencyEditableNotifier?.value == true;

  /// Devise de l'annonce — suit le sélecteur du parent (`_CreateTripScreenState`),
  /// pas la devise active du profil : une annonce se publie désormais dans la
  /// devise choisie à la création, potentiellement distincte du portefeuille.
  SupportedCurrency get _currency => widget.currencyNotifier.value;

  /// Chips de prix de la devise de l'annonce (1 000 à 3 000 F CFA/kg en zone
  /// CFA, 5 à 8 €/kg en euro). Un même index désigne donc un autre montant
  /// dès que le sélecteur de devise change.
  List<double> get _presets => KgPriceReference.forCurrency(_currency).presets;
  bool get _isCustomPrice => _priceOptionNotifier.value == _presets.length;
  double get _pricePerKg => _isCustomPrice
      ? _customPriceNotifier.value
      : _presets[_priceOptionNotifier.value.clamp(0, _presets.length - 1)];

  // Vrai si le prix est correctement renseigné :
  // — mode verrouillé → prix fixé par la demande, toujours valide
  // — kg toggle OFF (mode grille) → tarification via la grille, toujours valide
  // — aucun choix effectué (idx == -1) → invalide
  // — chip preset sélectionnée → valide
  // — "Autre prix" sélectionné → le champ doit contenir un nombre compris
  //   entre le plancher et le plafond de la devise DE L'ANNONCE (pas celle du
  //   profil) : changer de devise dans le sélecteur fait donc suivre ces
  //   bornes, sans quoi un montant valide en XOF resterait bloqué au plafond
  //   (bien plus bas) de l'euro, ou l'inverse laisserait passer un montant
  //   que le serveur refuserait. Le plancher (1 €/kg converti) arrête les
  //   8 XOF/kg saisis en croyant taper des euros (FLUTTER-GK).
  /// Modification d'un trajet publié sans prix au kilo (prix par article
  /// seuls) : le prix au kilo y est facultatif.
  bool get _kgPriceOptionalOnEdit =>
      _isEdit &&
      !widget.lockCorridorAndDate &&
      widget.announcement!.pricePerKg == null;

  bool get _isPriceValid {
    if (_isLocked) return true;
    // Trajet sans prix au kilo gardé tel quel : rien à valider.
    if (_kgPriceOptionalOnEdit && !_kgPriceAddedNotifier.value) return true;
    final idx = _priceOptionNotifier.value;
    if (idx == -1) return false;
    if (!_isCustomPrice) return true;
    final parsed = double.tryParse(_customPriceCtrl.text.replaceAll(',', '.'));
    return parsed != null &&
        parsed > 0 &&
        unitPriceOutOfBounds(parsed, _currency) == null;
  }

  Future<void> _loadCatalog() async {
    final categories = await getIt<IContentCategoryRepository>()
        .getCategories();
    if (!mounted) return;
    _catalogLabelsNotifier.value = categories.map((c) => c.label).toList();
  }

  @override
  void initState() {
    super.initState();
    // Brouillon gardé par la vérification d'identité : sa publication sera
    // mesurée (`publish_kyc_gate_resumed`).
    if (widget.resumedFromKycGate) _ensureKycGate();
    unawaited(_loadCatalog());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CommissionMethodBloc>().add(
          CommissionMethodLoadRequested(),
        );
      }
    });
    if (_isLocked) {
      final ctx = widget.lockContext!;
      _departureCityNotifier.value = ctx.departureCity;
      _arrivalCityNotifier.value = ctx.arrivalCity;
      _departureDateNotifier.value = ctx.preferredDate ?? ctx.desiredDate;
      _availableKgNotifier.value = ctx.weightKg;
      _transportModeNotifier.value = ctx.transportMode;
    }
    if (_isEdit) {
      final a = widget.announcement!;
      _departureCityNotifier.value = a.departureCity;
      _arrivalCityNotifier.value = a.arrivalCity;
      _departureCountryCodeNotifier.value = a.departureCountryCode;
      _arrivalCountryCodeNotifier.value = a.arrivalCountryCode;
      _departureDateNotifier.value = a.departureDate;
      // En heure locale : le jour comparé à celui du départ en dépend.
      _handoverDeadlineNotifier.value = _initialEditHandoverDeadline(a);
      _availableKgNotifier.value = a.availableKg;

      if (a.departureTime != null) {
        final parts = a.departureTime!.split(':');
        _departureTimeNotifier.value = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
      if (a.arrivalTime != null) {
        final parts = a.arrivalTime!.split(':');
        _arrivalTimeNotifier.value = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
      final arrivalDate = a.arrivalDate;
      if (arrivalDate != null) {
        _arrivalDayOffsetNotifier.value = DateUtils.dateOnly(
          arrivalDate,
        ).difference(DateUtils.dateOnly(a.departureDate)).inDays.clamp(0, 2);
      }
      // Côté avec magasin : le magasin (nom, horaires) plutôt que l'adresse
      // recopiée. Sans magasin, l'adresse d'avant.
      _pickupAddressNotifier.value = _initialSide(
        a.departureStore,
        a.pickupAddress,
      );
      _deliveryAddressNotifier.value = _initialSide(
        a.arrivalStore,
        a.deliveryAddress,
      );
      _transportModeNotifier.value = a.transportMode;
      _stopsNotifier.value = a.stops;

      if (a.description != null) {
        _descriptionCtrl.text = a.description!;
      }

      if (a.acceptedContentTypes != null) {
        final presets = Set<String>.from(
          a.acceptedContentTypes!.where(_catalogLabelsNotifier.value.contains),
        );
        final custom = Set<String>.from(
          a.acceptedContentTypes!.where(
            (t) => !_catalogLabelsNotifier.value.contains(t),
          ),
        );
        _selectedContentNotifier.value = presets;
        _customAcceptedNotifier.value = custom;
      }
      if (a.refusedTypes != null) {
        _refusedTypesNotifier.value = Set<String>.from(a.refusedTypes!);
      }

      _cashEnabledNotifier.value = a.acceptedPaymentMethods.contains(
        BidPaymentMethod.cash,
      );
      _cardEnabledNotifier.value = a.acceptedPaymentMethods.contains(
        BidPaymentMethod.stripe,
      );
      _mobileMoneyEnabledNotifier.value = a.acceptedPaymentMethods.contains(
        BidPaymentMethod.mobileMoney,
      );

      // Sans ce report, rouvrir un trajet ouvert aux propositions pour le
      // modifier le refermerait en silence à l'enregistrement.
      _negotiableNotifier.value = a.negotiable;

      // pricePerKg est le net voyageur : absent uniquement pour un lecteur
      // anonyme, jamais pour le propriétaire du trajet qui l'édite ici. On
      // laisse les notifiers de prix à leur valeur initiale si, malgré tout,
      // il manquait.
      final price = a.pricePerKg;
      if (price != null) {
        final presetIdx = _presets.indexOf(price);
        if (presetIdx != -1) {
          _priceOptionNotifier.value = presetIdx;
        } else {
          // Prix custom — sélectionner "Autre" et pré-remplir le champ
          _priceOptionNotifier.value = _presets.length;
          _customPriceNotifier.value = price;
          _customPriceCtrl.text = price.toStringAsFixed(0);
        }
      }

      // Sync capacityUnit et pricingMode vers le BLoC (requiert context → postFrame)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final formBloc = context.read<AnnouncementFormBloc>();

        final unit = switch (a.capacityUnit) {
          'KG_FREE' => CapacityUnit.kgFree,
          'SUITCASE_32KG' => CapacityUnit.suitcase32kg,
          'KG_EXACT' => CapacityUnit.custom,
          _ => CapacityUnit.suitcase23kg,
        };
        formBloc.add(CapacityUnitChanged(unit));
        // L'unité réécrit le kg à sa contenance (une valise) ; le kg du
        // trajet passe ensuite, sinon un trajet de deux valises, ou déjà
        // en partie réservé, s'enregistrait à une seule valise pleine.
        formBloc.add(AvailableKgChanged(a.availableKg));

        final mode = a.pricingMode == 'MIXED'
            ? PricingMode.mixed
            : PricingMode.kg;
        formBloc.add(AnnouncementPricingModeSetRequested(mode));

        // Seed le prix dans le form bloc depuis les notifiers pré-remplis : le
        // listener ne s'est pas déclenché (valeurs posées avant son attache).
        // Indispensable quand la section prix est masquée (lockPrice) — sinon
        // le submit enverrait pricePerKg = 0 et écraserait le prix du trajet.
        _syncPriceToFormBloc();

        // Seed la ville + le code pays dans le form bloc depuis les notifiers
        // pré-remplis : le listener _syncCityToFormBloc n'a pas pu se déclencher
        // (valeurs posées avant son attache). Sans ce sync explicite, éditer une
        // annonce SANS re-sélectionner la ville submitterait
        // departureCountryCode/arrivalCountryCode = null. Edit-mode uniquement.
        _syncCityToFormBloc();
      });
    }
    if (!_isEdit) _seedAvailableKgToFormBloc();
    widget.onSubmitReady?.call(_submit);
    widget.onContinueReady?.call(_tryContinue);
    widget.onPaymentMethodsReady?.call(_paymentMethods);
    widget.onPaymentGuardReady?.call(_ensurePaymentMethod);
    widget.onDraftHandlersReady?.call(_draftSnapshot, _restoreDraft);
    final initialTemplate = widget.initialTemplate;
    if (initialTemplate != null && widget.announcement == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyTemplate(initialTemplate);
      });
    }
    // Prix conseillé posé d'emblée en création (médiane embarquée de la
    // devise), remplacé par celui de la route dès que le back répond. Jamais
    // en modification ni en trajet dédié : le trajet a déjà son prix.
    if (!_isEdit && !_isLocked) {
      _applyAutoPrice(
        KgPriceReference.forCurrency(_currency).marketMedian,
        force: true,
      );
    }
    _priceOptionNotifier.addListener(_onPriceTouched);
    _kgPriceAddedNotifier.addListener(_onKgPriceAddedChanged);
    _customPriceNotifier.addListener(_onPriceTouched);
    _transportModeNotifier.addListener(_syncCanSubmit);
    _priceOptionNotifier.addListener(_syncCanSubmit);
    _customPriceCtrl.addListener(_syncCanSubmit);
    // Un prix custom valide dans une devise peut dépasser le plafond d'une
    // autre (cf. _isPriceValid) : changer de devise doit donc réévaluer
    // canSubmit sans que l'utilisateur retouche le champ prix.
    widget.currencyNotifier.addListener(_syncCanSubmit);
    // Le mobile money n'est proposé qu'en zone CFA (XOF/XAF) : si le
    // voyageur l'avait activé puis change de devise vers une devise hors
    // zone, la bascule doit se remettre à false — sinon la liste envoyée au
    // submit contiendrait MOBILE_MONEY pour un trajet dans une autre devise.
    widget.currencyNotifier.addListener(_onCurrencyChanged);
    // Avion sélectionné par défaut en mode création
    if (!_isEdit && !_isLocked) {
      _transportModeNotifier.value = TransportMode.plane;
    }
    _syncCanSubmit(); // état initial — transport + prix

    // Désactivation du bouton Continuer tant que les 3 champs obligatoires
    // de l'étape 0 ne sont pas renseignés.
    _departureCityNotifier.addListener(_updateCanContinue);
    _arrivalCityNotifier.addListener(_updateCanContinue);
    _departureDateNotifier.addListener(_updateCanContinue);
    _departureTimeNotifier.addListener(_updateCanContinue);
    _transportModeNotifier.addListener(_updateCanContinue);
    _handoverDeadlineNotifier.addListener(_updateCanContinue);
    _updateCanContinue(); // état initial (pré-remplissage en mode édition)

    // Changer d'étape relit les manquants de la nouvelle étape (et efface
    // les marques de la précédente).
    widget.currentStepNotifier?.addListener(_syncMissingFields);
    _updateCanContinueStep1();

    // Récurrence (création d'un trajet direct) : les dates suivantes
    // découlent de la date de départ.
    _departureDateNotifier.addListener(_syncRecurrenceDate);

    // Détection de saisie en cours. La référence n'est PAS prise ici : elle
    // l'est après deux post-frames (_captureInitialSignature), et le garde
    // `_initialFormSignature == null` de _markDirty neutralise l'intervalle.
    for (final l in _userEditableListenables) {
      l.addListener(_markDirty);
    }
    _captureInitialSignature();

    // Sync form fields to AnnouncementFormBloc for preview and validation
    _departureCityNotifier.addListener(_syncCityToFormBloc);
    _arrivalCityNotifier.addListener(_syncCityToFormBloc);
    _departureDateNotifier.addListener(_syncDateToFormBloc);
    // Recalcule la date limite de dépôt d'un modèle appliqué (délai en jours
    // avant départ) dès que la date de départ change, tant que l'utilisateur
    // n'a pas choisi lui-même un jour limite (cf. _applyTemplate,
    // _applyPendingHandoverLead, _selectHandoverDeadline).
    _departureDateNotifier.addListener(_applyPendingHandoverLead);
    _priceOptionNotifier.addListener(_syncPriceToFormBloc);
    _customPriceNotifier.addListener(_syncPriceToFormBloc);
    _availableKgNotifier.addListener(_syncKgToFormBloc);
    _descriptionCtrl.addListener(_syncDescriptionToFormBloc);
    _transportModeNotifier.addListener(_syncTransportModeToFormBloc);
    _cashEnabledNotifier.addListener(_syncCashAcceptedToFormBloc);
    _mobileMoneyEnabledNotifier.addListener(_syncMobileMoneyAcceptedToFormBloc);
    _selectedContentNotifier.addListener(_syncAcceptedTypesToFormBloc);
    _customAcceptedNotifier.addListener(_syncAcceptedTypesToFormBloc);
    _refusedTypesNotifier.addListener(_syncRejectedTypesToFormBloc);
    _departureTimeNotifier.addListener(_syncDepartureTimeToParent);

    // Section paiement en orange après une publication arrêtée : elle
    // redevient normale dès qu'un moyen est coché.
    _cashEnabledNotifier.addListener(_clearPaymentErrorIfResolved);
    _cardEnabledNotifier.addListener(_clearPaymentErrorIfResolved);
    _mobileMoneyEnabledNotifier.addListener(_clearPaymentErrorIfResolved);

    // Prix conseillés de la route, rechargés quand la route ou la devise
    // change. Sans objet pour un trajet dédié (prix fixé par la demande).
    if (!_isLocked) {
      _departureCityNotifier.addListener(_requestPriceSuggestion);
      _arrivalCityNotifier.addListener(_requestPriceSuggestion);
      widget.currencyNotifier.addListener(_requestPriceSuggestion);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _requestPriceSuggestion();
      // Prix par article : la grille du profil est lue d'emblée, le mode de
      // tarification en découle (cf. AnnouncementFormBloc). Pas quand le
      // prix est fixé par une négociation : son mode ne bouge pas.
      if (!_isLocked && !widget.lockCorridorAndDate) {
        context.read<AnnouncementFormBloc>().add(
          const AnnouncementGridPreviewLoadRequested(),
        );
      }
    });
  }

  /// Prix conseillé de la route dans la devise du trajet : médiane du back
  /// si elle est arrivée, sinon médiane embarquée de la devise.
  double get _suggestedPricePerKg {
    final state = context.read<TripPriceSuggestionCubit>().state;
    if (state.currency == _currency) return state.suggestedPricePerKg;
    return TripPriceSuggestionState(currency: _currency).suggestedPricePerKg;
  }

  /// Un geste sur le prix (« − / + », retour au prix conseillé, brouillon,
  /// modèle, IA) le fige : un prix conseillé arrivé ensuite ne l'écrase plus.
  /// « Ajouter un prix au kilo » / « Retirer le prix au kilo » en
  /// modification d'un trajet sans prix au kilo : la carte − / + part du prix
  /// conseillé, et le retrait remet le trajet tel qu'il était publié.
  void _onKgPriceAddedChanged() {
    if (!mounted || !_kgPriceOptionalOnEdit) return;
    if (_kgPriceAddedNotifier.value) {
      writeKgPrice(
        price: _suggestedPricePerKg,
        currency: _currency,
        priceOptionNotifier: _priceOptionNotifier,
        customPriceNotifier: _customPriceNotifier,
        customPriceCtrl: _customPriceCtrl,
      );
    } else {
      _priceOptionNotifier.value = -1;
      context.read<AnnouncementFormBloc>().add(
        const AnnouncementPricePerKgClearedRequested(),
      );
    }
    _syncCanSubmit();
  }

  void _onPriceTouched() {
    if (_applyingAutoPrice) return;
    _priceIsAutoSuggested = false;
  }

  /// Pose [price] comme prix conseillé.
  ///
  /// Sans [force], seulement si le prix affiché est encore un prix posé par
  /// l'app. [keepClean] : le formulaire auquel personne n'a touché le reste
  /// (le prix conseillé arrive après la prise de la référence de saisie, ce
  /// n'est pas une modification du voyageur).
  void _applyAutoPrice(
    double price, {
    bool force = false,
    bool keepClean = false,
  }) {
    if (!force && !_priceIsAutoSuggested) return;
    final wasClean =
        keepClean &&
        _initialFormSignature != null &&
        !_restoredFromDraft &&
        _formSignature == _initialFormSignature;
    _applyingAutoPrice = true;
    try {
      writeKgPrice(
        price: price,
        currency: _currency,
        priceOptionNotifier: _priceOptionNotifier,
        customPriceNotifier: _customPriceNotifier,
        customPriceCtrl: _customPriceCtrl,
      );
    } finally {
      _applyingAutoPrice = false;
    }
    _priceIsAutoSuggested = true;
    if (wasClean) {
      _initialFormSignature = _formSignature;
      _markDirty();
    }
  }

  /// Demande les prix conseillés de la route saisie, dans la devise du
  /// trajet. Le cubit ignore une route déjà chargée.
  void _requestPriceSuggestion() {
    if (!mounted || _isLocked) return;
    final from = _departureCityNotifier.value;
    final to = _arrivalCityNotifier.value;
    if (from == null || to == null) return;
    unawaited(
      context.read<TripPriceSuggestionCubit>().load(
        departureCity: from,
        arrivalCity: to,
        currency: _currency,
      ),
    );
  }

  /// Prix conseillé de la route reçu : il remplace le prix affiché s'il n'a
  /// été posé que par l'app. Jamais en modification, où le trajet a déjà le
  /// sien.
  void _onPriceSuggestionLoaded(TripPriceSuggestionState state) {
    if (_isEdit || _isLocked || state.currency != _currency) return;
    _applyAutoPrice(state.suggestedPricePerKg, keepClean: true);
  }

  /// Retire l'alerte de la section paiement dès qu'un moyen est coché.
  void _clearPaymentErrorIfResolved() {
    if (!mounted || !_paymentErrorNotifier.value) return;
    if (_paymentMethods().isNotEmpty) _paymentErrorNotifier.value = false;
  }

  /// Vérifie qu'au moins un moyen de paiement est coché avant d'envoyer.
  ///
  /// Sinon le bouton reste actif mais rien ne part : la section paiement
  /// passe en orange avec son message, l'écran y défile, et l'arrêt est
  /// compté (`trip_publish_blocked_payment`, [action] : `publish`, `save`,
  /// `draft`). Sans objet pour un trajet dédié, dont le moyen est fixé.
  bool _ensurePaymentMethod(String action) {
    if (_isLocked || _paymentMethods().isNotEmpty) return true;
    _paymentErrorNotifier.value = true;
    context.read<AnnouncementFormBloc>().add(
      AnnouncementPublishBlockedPaymentRequested(action),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _paymentSectionKey.currentContext;
      if (target == null || !target.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        ),
      );
    });
    return false;
  }

  /// Champs obligatoires manquants de l'étape [step], dans l'ordre
  /// d'affichage : source unique du bouton « Continuer », des marques, du
  /// bandeau et des pastilles. Une date limite de dépôt postérieure au départ
  /// compte comme manquante (même règle que la publication).
  List<TripRequiredField> _missingFor(int step) => switch (step) {
    0 => [
      if (_departureCityNotifier.value == null) TripRequiredField.departureCity,
      if (_arrivalCityNotifier.value == null) TripRequiredField.arrivalCity,
      if (_departureDateNotifier.value == null) TripRequiredField.departureDate,
      if (_departureTimeNotifier.value == null) TripRequiredField.departureTime,
      if (_transportModeNotifier.value == null) TripRequiredField.transportMode,
      if (_handoverDeadlineNotifier.value == null ||
          _isHandoverDeadlineInvalid())
        TripRequiredField.handoverDeadline,
    ],
    1 => [
      if (_pickupAddress == null) TripRequiredField.pickupAddress,
      if (_deliveryAddress == null) TripRequiredField.deliveryAddress,
    ],
    _ => const [],
  };

  int get _currentStep => widget.currentStepNotifier?.value ?? 0;

  /// Pousse les manquants de l'étape affichée vers le cubit : remplir un
  /// champ retire sa marque et fait baisser le compteur.
  void _syncMissingFields() {
    if (!mounted) return;
    final step = _currentStep;
    context.read<TripMissingFieldsCubit>().sync(step, _missingFor(step));
  }

  /// « Continuer » de l'étape [step] (cf. `onContinueReady`).
  bool _tryContinue(int step) => context
      .read<TripMissingFieldsCubit>()
      .tryContinue(step, _missingFor(step));

  /// Défile jusqu'au champ demandé (premier champ vide, pastille touchée).
  void _scrollToField(TripRequiredField? field) {
    if (field == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _fieldKeys[field]?.currentContext;
      if (target == null || !target.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        ),
      );
    });
  }

  void _syncRecurrenceDate() {
    if (!mounted || _isEdit || _isLocked) return;
    context.read<TripRecurrenceCubit>().departureDateChanged(
      _departureDateNotifier.value,
    );
  }

  void _updateCanContinue() {
    widget.canContinueNotifier?.value = _missingFor(0).isEmpty;
    _syncMissingFields();
  }

  /// Tout ce que l'utilisateur peut modifier dans le formulaire.
  ///
  /// `_catalogLabelsNotifier` en est volontairement absent : il est rempli par
  /// le chargement asynchrone du catalogue, pas par une action utilisateur.
  List<Listenable> get _userEditableListenables => [
    _departureCityNotifier,
    _arrivalCityNotifier,
    _departureDateNotifier,
    _departureTimeNotifier,
    _arrivalTimeNotifier,
    _arrivalDayOffsetNotifier,
    _handoverDeadlineNotifier,
    _pickupAddressNotifier,
    _deliveryAddressNotifier,
    _availableKgNotifier,
    _priceOptionNotifier,
    _customPriceNotifier,
    _transportModeNotifier,
    _selectedContentNotifier,
    _customAcceptedNotifier,
    _refusedTypesNotifier,
    _cashEnabledNotifier,
    _cardEnabledNotifier,
    _mobileMoneyEnabledNotifier,
    _stopsNotifier,
    _negotiableNotifier,
    _kgPriceAddedNotifier,
    _descriptionCtrl,
    _customAcceptedCtrl,
    _refusedCtrl,
    _customPriceCtrl,
  ];

  /// Signature de l'état saisissable du formulaire.
  ///
  /// La saleté se mesure en comparant cette signature à celle prise à
  /// l'ouverture, et non en écoutant les notifications : plusieurs champs sont
  /// réécrits avec leur propre valeur au démarrage (le `BlocListener` sur
  /// les prix conseillés arrivent après coup, et les notifiers de
  /// `Set` notifient dès qu'on leur assigne un ensemble égal mais distinct).
  /// Compter ces échos comme des modifications faisait apparaître la
  /// confirmation de sortie sur un formulaire auquel personne n'avait touché.
  ///
  /// Effet de bord souhaitable : revenir à la saisie d'origine « nettoie » le
  /// formulaire, et quitter redevient silencieux.
  String get _formSignature {
    String set(Set<String> v) => (v.toList()..sort()).join(',');
    return [
      _departureCityNotifier.value,
      _arrivalCityNotifier.value,
      _departureDateNotifier.value,
      _departureTimeNotifier.value,
      _arrivalTimeNotifier.value,
      _arrivalDayOffsetNotifier.value,
      _handoverDeadlineNotifier.value,
      _pickupAddressNotifier.value?.label,
      _deliveryAddressNotifier.value?.label,
      _availableKgNotifier.value,
      _priceOptionNotifier.value,
      _customPriceNotifier.value,
      _transportModeNotifier.value,
      _cashEnabledNotifier.value,
      _cardEnabledNotifier.value,
      _mobileMoneyEnabledNotifier.value,
      _stopsNotifier.value,
      _negotiableNotifier.value,
      _kgPriceAddedNotifier.value,
      set(_selectedContentNotifier.value),
      set(_customAcceptedNotifier.value),
      set(_refusedTypesNotifier.value),
      _descriptionCtrl.text,
      _customAcceptedCtrl.text,
      _refusedCtrl.text,
      _customPriceCtrl.text,
    ].join('|');
  }

  /// Référence de comparaison. Nulle tant que la première frame n'a pas été
  /// rendue : voir `_captureInitialSignature`.
  String? _initialFormSignature;

  /// Formulaire rechargé depuis un brouillon local : il compte comme entamé,
  /// la sortie doit proposer de garder ou de supprimer ce brouillon.
  bool _restoredFromDraft = false;

  void _markDirty() {
    if (_initialFormSignature == null) return;
    final dirty = _restoredFromDraft || _formSignature != _initialFormSignature;
    if (widget.dirtyNotifier != null && widget.dirtyNotifier!.value != dirty) {
      widget.dirtyNotifier!.value = dirty;
    }
  }

  /// Reprend la référence une fois la première frame passée.
  ///
  /// Certains champs sont positionnés par l'application elle-même, pas par
  /// l'utilisateur, et seulement une fois l'arbre construit : `PrixConditionsStep`
  /// force par exemple les espèces à ON en post-frame quand Stripe n'est pas
  /// configuré. Pris à la fin de `initState`, l'instantané précède ces
  /// écritures et l'écran s'ouvrait « sale », réclamant une confirmation de
  /// sortie à quelqu'un qui n'avait rien touché.
  ///
  /// Deux post-frames sont nécessaires : le premier s'exécute avant les
  /// callbacks enregistrés pendant le build initial (ordre d'inscription),
  /// donc c'est au second que tout est réellement stabilisé. Aucune saisie
  /// utilisateur ne peut s'intercaler en deux frames.
  void _captureInitialSignature() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _initialFormSignature = _formSignature;
        _markDirty();
      });
    });
  }

  void _updateCanContinueStep1() {
    widget.canContinueStep1Notifier?.value = _missingFor(1).isEmpty;
    _syncMissingFields();
  }

  void _syncCanSubmit() {
    widget.canSubmitNotifier?.value =
        _transportModeNotifier.value != null && _isPriceValid;
  }

  /// Valide les champs obligatoires de l'étape 0 (Trajet).
  /// Affiche un snackbar d'erreur si un champ manque et retourne false.
  /// Vrai si la date limite de dépôt saisie est postérieure au départ,
  /// faux si elle est correcte (ou pas encore renseignée).
  ///
  /// Fonction pure, sans texte : appelée depuis `_updateCanContinue()` (donc
  /// potentiellement depuis `initState()`, où dépendre d'un `Localizations`
  /// via `context.l10n` lève « dependOnInheritedWidgetOfExactType() was
  /// called before initState() completed »). Le message localisé n'est
  /// résolu qu'à l'affichage, dans l'`AnimatedBuilder` qui le montre — seul
  /// endroit qui a besoin de se réabonner à `Localizations` pour rester
  /// réactif à un changement de langue à chaud.
  bool _isHandoverDeadlineInvalid() {
    final deadline = _resolveHandoverDeadline();
    if (deadline == null) return false;
    final bound = _departureBound();
    if (bound == null) return false;
    return deadline.isAfter(bound);
  }

  /// Instant du départ, même calcul qu'à l'envoi : jour et heure de départ.
  /// Sans heure de départ, la fin du jour du départ : seul le jour se
  /// compare alors.
  DateTime? _departureBound() {
    final date = _departureDateNotifier.value;
    if (date == null) return null;
    final time = _departureTimeNotifier.value;
    return time == null
        ? DateTime(date.year, date.month, date.day, 23, 59, 59)
        : DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  static bool _hasTime(DateTime d) => d.hour != 0 || d.minute != 0;

  /// Date limite d'une annonce modifiée, en heure locale. Celle qui tombait
  /// pile à l'heure de départ (règle d'avant FLUTTER-PK) redevient un jour
  /// sans heure : elle suit encore l'heure de départ si celle-ci change.
  static DateTime? _initialEditHandoverDeadline(AnnouncementModel a) {
    final deadline = a.handoverDeadline?.toLocal();
    if (deadline == null) return null;
    final time = a.departureTime;
    final atDeparture =
        DateUtils.isSameDay(deadline, a.departureDate) &&
        time != null &&
        time.length >= 5 &&
        '${deadline.hour.toString().padLeft(2, '0')}:'
                '${deadline.minute.toString().padLeft(2, '0')}' ==
            time.substring(0, 5);
    return atDeparture ? DateUtils.dateOnly(deadline) : deadline;
  }

  /// Instant envoyé au backend.
  ///
  /// L'heure choisie par le voyageur est gardée telle quelle (FLUTTER-PK) :
  /// postérieure au départ, elle est signalée par
  /// [_isHandoverDeadlineInvalid] au lieu d'être corrigée en silence. Un jour
  /// sans heure (minuit : modèle appliqué `handoverLeadDays`, ancien
  /// brouillon, heure annulée) se borne à la fin de journée, sauf le jour du
  /// départ où la limite devient l'heure de départ : le backend refuse toute
  /// date limite postérieure au départ.
  DateTime? _resolveHandoverDeadline() {
    final deadline = _handoverDeadlineNotifier.value;
    if (deadline == null) return null;
    if (_hasTime(deadline)) return deadline;
    return _fallbackHandoverDeadline(deadline);
  }

  /// Heure de repli d'un jour limite choisi sans heure.
  DateTime _fallbackHandoverDeadline(DateTime day) {
    final date = _departureDateNotifier.value;
    final time = _departureTimeNotifier.value;
    if (date != null && time != null && DateUtils.isSameDay(day, date)) {
      return DateTime(day.year, day.month, day.day, time.hour, time.minute);
    }
    return DateTime(day.year, day.month, day.day, 23, 59);
  }

  /// Date limite telle qu'elle partira au serveur, jour et heure.
  String? _handoverDeadlineDisplay(AppLocalizations l) {
    final resolved = _resolveHandoverDeadline();
    if (resolved == null) return null;
    return l.commonDateAtTime(
      DateFormat.MMMd(l.localeName).format(resolved),
      DateFormat.jm(l.localeName).format(resolved),
    );
  }

  void _syncCityToFormBloc() {
    if (!mounted) return;
    final formBloc = context.read<AnnouncementFormBloc>();
    if (_departureCityNotifier.value != null) {
      formBloc.add(
        DepartureCityChanged(
          _departureCityNotifier.value!,
          countryCode: _departureCountryCodeNotifier.value,
        ),
      );
    }
    if (_arrivalCityNotifier.value != null) {
      formBloc.add(
        ArrivalCityChanged(
          _arrivalCityNotifier.value!,
          countryCode: _arrivalCountryCodeNotifier.value,
        ),
      );
    }
  }

  void _syncDateToFormBloc() {
    if (!mounted) return;
    if (_departureDateNotifier.value != null) {
      context.read<AnnouncementFormBloc>().add(
        DepartureDateChanged(_departureDateNotifier.value!),
      );
    }
  }

  void _syncPriceToFormBloc() {
    if (!mounted) return;
    if (_priceOptionNotifier.value == -1) return; // pas encore de sélection
    context.read<AnnouncementFormBloc>().add(
      PriceChanged(_pricePerKg, currency: _currency),
    );
  }

  /// Vrai le temps que le `BlocListener` recopie `state.availableKg` dans
  /// `_availableKgNotifier` : cette écriture vient du bloc, la lui renvoyer
  /// serait un écho. Sans cette garde, `_applyTemplate` laisse deux valeurs
  /// différentes en file (le maxKg de l'unité, puis le kg du modèle) qui se
  /// relancent l'une l'autre sans fin — une boucle de microtâches où les
  /// timers ne tournent jamais, donc que `--timeout` ne coupe pas.
  bool _applyingKgFromBloc = false;

  /// Une seule source de vérité au démarrage d'une création : le kg du
  /// notifier (défaut, ou poids d'un trajet dédié) part tout de suite dans le
  /// bloc, que le compteur de valises affiche. Sans cet envoi, le bloc restait
  /// à `null` (compteur sur 23 kg) et la soumission envoyait le défaut du
  /// notifier (15 kg, YADONY-FLUTTER-PROD-18).
  ///
  /// Appelé en `initState`, avant tout préremplissage (modèle, brouillon,
  /// assistant) : leurs événements sont ajoutés après, et l'emportent.
  void _seedAvailableKgToFormBloc() {
    final bloc = context.read<AnnouncementFormBloc>();
    if (bloc.state.availableKg != null) return;
    bloc.add(AvailableKgChanged(_availableKgNotifier.value));
  }

  /// Kg envoyés au serveur. En création libre avec une unité valise, ramenés
  /// à un nombre entier de valises : le compteur ne montre jamais autre chose.
  /// L'édition garde le kg du trajet, qui baisse à chaque réservation ; le
  /// trajet dédié garde le poids fixé par la demande.
  /// Réservé aux tests : kg que la création enverrait, lu comme
  /// [handoverDeadlineForTest] via le `Key` de `_TripFormContent`.
  @visibleForTesting
  double get availableKgToSubmitForTest => _availableKgToSubmit;

  double get _availableKgToSubmit {
    final kg = _availableKgNotifier.value;
    if (_isEdit || _isLocked) return kg;
    return context.read<AnnouncementFormBloc>().state.capacityUnit.normalizeKg(
      kg,
    );
  }

  void _syncKgToFormBloc() {
    if (!mounted || _applyingKgFromBloc) return;
    final bloc = context.read<AnnouncementFormBloc>();
    if (bloc.state.availableKg == _availableKgNotifier.value) return;
    bloc.add(AvailableKgChanged(_availableKgNotifier.value));
  }

  void _syncDescriptionToFormBloc() {
    if (!mounted) return;
    final desc = _descriptionCtrl.text.trim();
    if (desc.isNotEmpty) {
      context.read<AnnouncementFormBloc>().add(DescriptionChanged(desc));
    }
  }

  void _syncTransportModeToFormBloc() {
    if (!mounted) return;
    final mode = _transportModeNotifier.value;
    if (mode != null) {
      context.read<AnnouncementFormBloc>().add(TransportModeChanged(mode));
    }
  }

  void _syncCashAcceptedToFormBloc() {
    if (!mounted) return;
    context.read<AnnouncementFormBloc>().add(
      CashAcceptedChanged(_cashEnabledNotifier.value),
    );
  }

  void _syncMobileMoneyAcceptedToFormBloc() {
    if (!mounted) return;
    context.read<AnnouncementFormBloc>().add(
      MobileMoneyAcceptedChanged(_mobileMoneyEnabledNotifier.value),
    );
  }

  /// Remet la bascule mobile money à `false` quand la devise quitte la zone
  /// CFA (XOF/XAF). Ne fait rien si elle y reste ou y entre — seule la
  /// sortie de zone doit désactiver un choix devenu invalide.
  ///
  /// Resynchronise aussi le prix vers le bloc : l'index de chip est conservé
  /// mais désigne un autre montant dans la nouvelle devise, et la fourchette
  /// d'alerte change avec elle.
  void _onCurrencyChanged() {
    if (!widget.currencyNotifier.value.isMobileMoneyEligible) {
      _mobileMoneyEnabledNotifier.value = false;
    }
    if (!_isEdit && !_isLocked) {
      // Le prix conseillé suit la devise (8 € ne font pas 8 F CFA). Un prix
      // choisi par le voyageur reste, sauf s'il sort des bornes de la
      // nouvelle devise.
      final price = currentKgPrice(
        currency: _currency,
        priceOption: _priceOptionNotifier.value,
        customPrice: _customPriceNotifier.value,
        customPriceText: _customPriceCtrl.text,
      );
      final bounds = kgPriceStepperBoundsFor(_currency);
      final outOfBounds =
          price == null || price < bounds.min || price > bounds.max;
      if (_priceIsAutoSuggested || outOfBounds) {
        _applyAutoPrice(
          _suggestedPricePerKg,
          force: true,
          keepClean: _priceIsAutoSuggested,
        );
      }
    }
    _syncPriceToFormBloc();
  }

  void _syncAcceptedTypesToFormBloc() {
    if (!mounted) return;
    final all = {
      ..._selectedContentNotifier.value,
      ..._customAcceptedNotifier.value,
    }.toList();
    context.read<AnnouncementFormBloc>().add(AcceptedTypesChanged(all));
  }

  void _syncDepartureTimeToParent() {
    widget.departureTimeNotifier?.value = _departureTimeNotifier.value;
  }

  void _syncRejectedTypesToFormBloc() {
    if (!mounted) return;
    context.read<AnnouncementFormBloc>().add(
      RejectedTypesChanged(_refusedTypesNotifier.value.toList()),
    );
  }

  @override
  void dispose() {
    unawaited(_kycGate?.close());
    _departureCityNotifier.removeListener(_updateCanContinue);
    _arrivalCityNotifier.removeListener(_updateCanContinue);
    _departureDateNotifier.removeListener(_updateCanContinue);
    _departureTimeNotifier.removeListener(_updateCanContinue);
    _handoverDeadlineNotifier.removeListener(_updateCanContinue);
    _departureCityNotifier.removeListener(_syncCityToFormBloc);
    _arrivalCityNotifier.removeListener(_syncCityToFormBloc);
    _departureDateNotifier.removeListener(_syncDateToFormBloc);
    _departureDateNotifier.removeListener(_applyPendingHandoverLead);
    _priceOptionNotifier.removeListener(_syncPriceToFormBloc);
    _customPriceNotifier.removeListener(_syncPriceToFormBloc);
    _availableKgNotifier.removeListener(_syncKgToFormBloc);
    _descriptionCtrl.removeListener(_syncDescriptionToFormBloc);
    _transportModeNotifier.removeListener(_syncCanSubmit);
    _transportModeNotifier.removeListener(_syncTransportModeToFormBloc);
    _cashEnabledNotifier.removeListener(_syncCashAcceptedToFormBloc);
    _mobileMoneyEnabledNotifier.removeListener(
      _syncMobileMoneyAcceptedToFormBloc,
    );
    _selectedContentNotifier.removeListener(_syncAcceptedTypesToFormBloc);
    _customAcceptedNotifier.removeListener(_syncAcceptedTypesToFormBloc);
    _refusedTypesNotifier.removeListener(_syncRejectedTypesToFormBloc);
    _departureTimeNotifier.removeListener(_syncDepartureTimeToParent);
    _priceOptionNotifier.removeListener(_onPriceTouched);
    _customPriceNotifier.removeListener(_onPriceTouched);
    _cashEnabledNotifier.removeListener(_clearPaymentErrorIfResolved);
    _cardEnabledNotifier.removeListener(_clearPaymentErrorIfResolved);
    _mobileMoneyEnabledNotifier.removeListener(_clearPaymentErrorIfResolved);
    _departureCityNotifier.removeListener(_requestPriceSuggestion);
    _arrivalCityNotifier.removeListener(_requestPriceSuggestion);
    widget.currencyNotifier.removeListener(_requestPriceSuggestion);
    _priceOptionNotifier.removeListener(_syncCanSubmit);
    _customPriceCtrl.removeListener(_syncCanSubmit);
    widget.currencyNotifier.removeListener(_syncCanSubmit);
    widget.currencyNotifier.removeListener(_onCurrencyChanged);
    _paymentErrorNotifier.dispose();
    _kgPriceAddedNotifier.removeListener(_onKgPriceAddedChanged);
    _kgPriceAddedNotifier.dispose();
    _cashEnabledNotifier.dispose();
    _cardEnabledNotifier.dispose();
    _stopsNotifier.dispose();
    _mobileMoneyEnabledNotifier.dispose();
    _negotiableNotifier.dispose();
    _descriptionCtrl.dispose();
    _customAcceptedCtrl.dispose();
    _refusedCtrl.dispose();
    _customPriceCtrl.dispose();
    _customPriceNotifier.dispose();
    _departureCityNotifier.dispose();
    _arrivalCityNotifier.dispose();
    _departureCountryCodeNotifier.dispose();
    _arrivalCountryCodeNotifier.dispose();
    _departureDateNotifier.dispose();
    _departureTimeNotifier.dispose();
    _arrivalTimeNotifier.dispose();
    _arrivalDayOffsetNotifier.dispose();
    _handoverDeadlineNotifier.dispose();
    _availableKgNotifier.dispose();
    _priceOptionNotifier.dispose();
    _selectedContentNotifier.dispose();
    _customAcceptedNotifier.dispose();
    _catalogLabelsNotifier.dispose();
    _refusedTypesNotifier.dispose();
    _transportModeNotifier.dispose();
    _pickupAddressNotifier.dispose();
    _deliveryAddressNotifier.dispose();
    widget.currentStepNotifier?.removeListener(_syncMissingFields);
    _departureDateNotifier.removeListener(_syncRecurrenceDate);
    for (final l in _userEditableListenables) {
      l.removeListener(_markDirty);
    }
    super.dispose();
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Onboarding Stripe complet ? Lu depuis le `StripeAccountBloc` fourni par
  /// l'écran parent. Utilisé pour ne jamais soumettre une liste de méthodes
  /// de paiement vide (cash forcé quand Stripe n'est pas configuré).
  bool _isStripeConfigured() {
    final state = context.read<StripeAccountBloc>().state;
    return state is StripeAccountReady && state.accountStatus.isComplete;
  }

  /// Moyens de paiement envoyés au submit, et affichés tels quels par l'aperçu
  /// (FLUTTER-GJ).
  ///
  /// Publiable sans Stripe (cash-only) : STRIPE n'est inclus que si
  /// configuré. La carte n'existe pas en zone CFA (pas de Stripe Connect) :
  /// elle n'est envoyée que si la devise du trajet l'autorise, comme
  /// l'aperçu du sélecteur de devise. Le backend la retirerait de toute
  /// façon. Chaque moyen se décoche (carte : FLUTTER-FT) : la liste peut donc
  /// être vide, et [_ensurePaymentMethod] arrête alors la publication au lieu
  /// d'ajouter les espèces en silence.
  List<String> _paymentMethods() {
    final stripeConfigured =
        _isStripeConfigured() && _currency.isStripeEligible;
    final cardOn = stripeConfigured && _cardEnabledNotifier.value;
    return [
      if (cardOn) 'STRIPE',
      if (_cashEnabledNotifier.value) 'CASH',
      if (_mobileMoneyEnabledNotifier.value) 'MOBILE_MONEY',
    ];
  }

  /// Moyens de paiement possibles pour une étape ajoutée (FLUTTER-HP), lus à
  /// l'ouverture de sa feuille : le voyageur y coche lui-même les siens.
  TripLegPaymentRails _legPaymentRails() {
    final mobileMoneyState = context.read<MobileMoneyAccountBloc>().state;
    return TripLegPaymentRails(
      stripeConfigured: _isStripeConfigured(),
      mobileMoneyAccountActive: mobileMoneyAccountActiveFrom(mobileMoneyState),
      mobileMoneyAccountCurrencies: mobileMoneyAccountCurrenciesFrom(
        mobileMoneyState,
      ),
    );
  }

  /// Devises des étapes ajoutées, dans l'ordre du voyage (FLUTTER-HP).
  List<SupportedCurrency> _extraLegCurrencies() => [
    for (final leg in context.read<TripLegsCubit>().state.legs)
      TripLegCurrency.of(leg, _currency),
  ];

  /// La question « Vous voyagez en tant que ? » a déjà été montrée (ou le
  /// voyageur y a répondu) pour cette publication : on ne la remontre pas.
  bool _travelerStatusReminded = false;

  /// La question du statut est en cours (lecture de la demande GP Pro puis
  /// feuille) : verrou de ré-entrance, sans `setState`.
  bool _reminding = false;

  /// Question du statut avant la publication d'un nouveau trajet. Jamais pour
  /// un brouillon, une modification ou un trajet dédié à une demande. Fermée
  /// d'un « Plus tard », ou après l'envoi d'une demande GP Pro (le voyageur
  /// publie comme particulier pendant la validation), la publication continue.
  /// Un formulaire GP Pro quitté sans envoyer la demande ne publie rien et ne
  /// dit rien : le voyageur retrouve son formulaire, la question reviendra.
  Future<void> _remindTravelerStatusThenSubmit() async {
    // Verrou posé dès l'appui, avant la lecture de la demande GP Pro : un second
    // appui sur « Publier » pendant l'attente n'ouvre pas une deuxième feuille.
    if (_reminding) return;
    _reminding = true;
    final TravelerStatusOutcome? outcome;
    try {
      outcome = await remindTravelerStatusBeforePublish(context);
    } finally {
      _reminding = false;
    }
    if (!mounted || outcome == TravelerStatusOutcome.gpProAbandoned) return;
    _travelerStatusReminded = true;
    _submit();
  }

  /// Publication refusée par la limite mensuelle (403 `traveler-status-required`,
  /// `monthly-limit-reached` ou `gp-pro-pending`) : l'écran de blocage s'ouvre.
  /// Si plus rien ne bloque au retour, la publication reprend ; sinon le
  /// voyageur retrouve son formulaire, qu'il peut enregistrer en brouillon.
  Future<void> _onPublishingBlocked(PublishingReason reason) async {
    final canPublish = await showPublishingBlocked(context, reason);
    if (!canPublish || !mounted) return;
    _travelerStatusReminded = true;
    _submit();
  }

  /// Vrai quand le serveur a confirmé VERIFIED alors que le profil en cache
  /// disait le contraire : le gate d'identité est franchi sans attendre que
  /// l'AuthBloc ait publié le profil resynchronisé.
  bool _kycRecheckedVerified = false;

  /// Relecture du serveur puis feuille de vérification en cours : un second
  /// appui sur « Publier » n'ouvre pas une deuxième feuille.
  bool _kycGateOpening = false;

  /// Vérification d'identité au moment de publier. Créé seulement quand elle
  /// sert (feuille ouverte, ou saisie reprise d'un brouillon gardé par elle).
  PublishKycGateCubit? _kycGate;

  PublishKycGateCubit _ensureKycGate() =>
      _kycGate ??= getIt<PublishKycGateCubit>(
        param1: KycGateSubject.trip,
        param2: widget.resumedFromKycGate,
      );

  /// Le cache dit « identité non vérifiée » : on relit le serveur avant de
  /// bloquer (validation faite hors de l'app, sans push).
  Future<void> _recheckKycThenSubmit() async {
    if (_kycGateOpening) return;
    _kycGateOpening = true;
    try {
      final verified = await recheckKycVerified(context.read<AuthBloc>());
      if (!mounted) return;
      if (verified) {
        _kycRecheckedVerified = true;
        _submit();
        return;
      }
      await _openKycGate();
    } finally {
      _kycGateOpening = false;
    }
  }

  /// Identité non vérifiée au clic sur « Publier » : la saisie est d'abord
  /// gardée en brouillon local (la vérification quitte le formulaire), puis
  /// la feuille « Dernière étape » s'ouvre. Au retour d'une vérification
  /// réussie, l'écran des engagements rouvre ce brouillon (`resume=kyc`).
  /// Sans brouillon local (modification d'un trajet publié), rien n'est
  /// gardé et la vérification ramène à l'accueil.
  Future<void> _openKycGate() async {
    final gate = _ensureKycGate();
    final draftCubit = maybeRead<FormDraftCubit>(context);
    final kycStatus =
        context.read<AuthBloc>().state.currentUser?.kycStatus ?? 'NOT_STARTED';
    await gate.open(
      kycStatus: kycStatus,
      saveDraft: draftCubit == null
          ? null
          : () => draftCubit.save(
              _draftSnapshot().toJson(),
              source: FormDraftSource.kycGate,
            ),
    );
    if (!mounted) return;
    await PublishKycGateSheet.show(
      context,
      gate: gate,
      returnTo: draftCubit == null ? null : kycResumeTripRoute,
    );
  }

  void _submit({bool saveAsDraft = false}) {
    // Gate KYC — inchangé pour le reste du flux, nouveau uniquement ici :
    // publier/modifier un trajet nécessite une identité vérifiée. Si ce n'est
    // pas le cas, on ouvre l'onboarding KYC au lieu d'appeler l'API.
    final user = context.read<AuthBloc>().state.currentUser;
    if (!saveAsDraft &&
        !_kycRecheckedVerified &&
        user != null &&
        !user.isKycVerified) {
      unawaited(_recheckKycThenSubmit());
      return;
    }
    if (!saveAsDraft &&
        !_isEdit &&
        !_isLocked &&
        !_travelerStatusReminded &&
        travelerStatusMissing(context)) {
      unawaited(_remindTravelerStatusThenSubmit());
      return;
    }

    final departureCity = _departureCityNotifier.value;
    final arrivalCity = _arrivalCityNotifier.value;
    final departureDate = _departureDateNotifier.value;
    final departureTimeVal = _departureTimeNotifier.value;
    final arrivalTimeVal = _arrivalTimeNotifier.value;

    if (departureCity == null) {
      _showError(
        tripRequiredFieldMessage(context.l10n, TripRequiredField.departureCity),
      );
      return;
    }
    if (arrivalCity == null) {
      _showError(
        tripRequiredFieldMessage(context.l10n, TripRequiredField.arrivalCity),
      );
      return;
    }
    if (departureDate == null) {
      _showError(
        tripRequiredFieldMessage(context.l10n, TripRequiredField.departureDate),
      );
      return;
    }
    // D1 : l'heure de départ est obligatoire (backstop du verrou d'annulation).
    if (departureTimeVal == null) {
      _showError(
        tripRequiredFieldMessage(context.l10n, TripRequiredField.departureTime),
      );
      return;
    }

    _formKey.currentState!.save();

    if (_pickupAddress == null) {
      _showError(
        tripRequiredFieldMessage(context.l10n, TripRequiredField.pickupAddress),
      );
      return;
    }
    if (_deliveryAddress == null) {
      _showError(
        tripRequiredFieldMessage(
          context.l10n,
          TripRequiredField.deliveryAddress,
        ),
      );
      return;
    }
    if (_transportModeNotifier.value == null) {
      _showError(
        tripRequiredFieldMessage(context.l10n, TripRequiredField.transportMode),
      );
      return;
    }

    // departureTimeVal est garanti non-null par le guard plus haut (heure de
    // départ obligatoire — tranche A).
    final departureTime = _formatTime(departureTimeVal);
    final arrivalTime = arrivalTimeVal != null
        ? _formatTime(arrivalTimeVal)
        : null;
    // Envoyée seulement si l'arrivée est un autre jour que le départ.
    final arrivalOffset = arrivalTimeVal != null
        ? _arrivalDayOffsetNotifier.value
        : 0;
    final arrivalDate = arrivalOffset > 0
        ? DateFormat('yyyy-MM-dd').format(
            DateUtils.dateOnly(
              departureDate,
            ).add(Duration(days: arrivalOffset)),
          )
        : null;

    final allAccepted = acceptedContentWithPrecision(
      selected: _selectedContentNotifier.value,
      custom: _customAcceptedNotifier.value,
      otherPrecision: _customAcceptedCtrl.text,
    );
    if (allAccepted == null) {
      _showError(context.l10n.tripPublishOtherContentPrecisionRequired);
      return;
    }
    final refused = _refusedTypesNotifier.value.toList();
    final description = _descriptionCtrl.text.trim().isEmpty
        ? null
        : _descriptionCtrl.text.trim();

    final transportMode = _transportModeNotifier.value!;

    if (_isLocked) {
      final lc = widget.lockContext!;
      final pickupAddress = {
        'label': _pickupAddress!.label,
        'lat': _pickupAddress!.lat,
        'lng': _pickupAddress!.lng,
      };
      final deliveryAddress = {
        'label': _deliveryAddress!.label,
        'lat': _deliveryAddress!.lat,
        'lng': _deliveryAddress!.lng,
      };

      if (lc.threadId != null) {
        final event = NegotiationCreateDedicatedTripRequested(
          threadId: lc.threadId!,
          departureDate: departureDate,
          departureTime: departureTime,
          arrivalTime: arrivalTime,
          arrivalDate: arrivalDate,
          pickupAddress: pickupAddress,
          deliveryAddress: deliveryAddress,
          description: description,
          acceptedContentTypes: allAccepted,
          refusedTypes: refused,
          paymentMethod: lc.paymentMethod,
        );
        context.read<NegotiationBloc>().add(event);
        return;
      }

      // No existing negotiation thread: the traveler reached this form
      // directly from the package request (no AWAITING_TRIP thread to link
      // to yet) — create the offer AND the dedicated trip atomically.
      final startEvent = NegotiationStartWithDedicatedTripRequested(
        packageRequestId: lc.packageRequestId,
        proposedPriceEur: lc.agreedPriceEur,
        travelerTravelDate: departureDate,
        travelerAvailableKg: lc.offerAvailableKg ?? lc.weightKg,
        body: lc.offerBody,
        dedicatedTrip: DedicatedTripPayload(
          departureDate: departureDate,
          departureTime: departureTime,
          arrivalTime: arrivalTime,
          arrivalDate: arrivalDate,
          pickupAddress: pickupAddress,
          deliveryAddress: deliveryAddress,
          description: description,
          acceptedContentTypes: allAccepted,
          refusedTypes: refused,
        ),
      );
      // Distingue ce flux de celui à thread existant au retour du bloc.
      _lastStartWithDedicatedTripEvent = startEvent;
      context.read<NegotiationBloc>().add(startEvent);
      return;
    }

    if (!_ensurePaymentMethod(
      saveAsDraft ? 'draft' : (_isEdit ? 'save' : 'publish'),
    )) {
      return;
    }
    final paymentMethods = _paymentMethods();
    // Escales : avion seulement, sinon jamais envoyées.
    final stops = supportsStops(transportMode) ? _stopsNotifier.value : null;

    final formBlocState = context.read<AnnouncementFormBloc>().state;
    final capacityUnitWire = formBlocState.capacityUnit.toWire();
    // Trajet publié sans prix au kilo et gardé ainsi : même envoi
    // qu'avant (mode d'origine, prix du bloc vide). Prix au kilo ajouté :
    // articles + reste au kilo (MIXED).
    final keepsNoKgPrice =
        _kgPriceOptionalOnEdit && !_kgPriceAddedNotifier.value;
    final addedKgPrice = _kgPriceOptionalOnEdit && _kgPriceAddedNotifier.value;
    final pricingModeWire = keepsNoKgPrice
        ? widget.announcement!.pricingMode
        : addedKgPrice || formBlocState.pricingMode == PricingMode.mixed
        ? 'MIXED'
        : 'KG';
    final pricePerKgToSubmit = keepsNoKgPrice
        ? 0.0
        : formBlocState.pricePerKg ?? 0.0;

    final handoverDeadline = _resolveHandoverDeadline();
    if (handoverDeadline == null) {
      _showError(
        tripRequiredFieldMessage(
          context.l10n,
          TripRequiredField.handoverDeadline,
        ),
      );
      return;
    }
    final departureBound = DateTime(
      departureDate.year,
      departureDate.month,
      departureDate.day,
      departureTimeVal.hour,
      departureTimeVal.minute,
    );
    if (handoverDeadline.isAfter(departureBound)) {
      _showError(context.l10n.tripPublishHandoverDeadlineBeforeDeparture);
      return;
    }

    if (_isEdit) {
      context.read<AnnouncementBloc>().add(
        AnnouncementUpdateRequested(
          id: widget.announcement!.id,
          departureCity: departureCity,
          arrivalCity: arrivalCity,
          departureCountryCode: formBlocState.departureCountryCode,
          arrivalCountryCode: formBlocState.arrivalCountryCode,
          departureDate: departureDate,
          departureTime: departureTime,
          arrivalTime: arrivalTime,
          arrivalDate: arrivalDate,
          pickupAddress: _pickupAddress!,
          deliveryAddress: _deliveryAddress!,
          availableKg: _availableKgNotifier.value,
          pricePerKg: pricePerKgToSubmit,
          transportMode: transportMode,
          stops: stops,
          description: description,
          acceptedContentTypes: allAccepted,
          refusedTypes: refused,
          acceptedPaymentMethods: paymentMethods,
          capacityUnit: capacityUnitWire,
          pricingMode: pricingModeWire,
          handoverDeadline: handoverDeadline,
          negotiable: _negotiableNotifier.value,
          // Envoyée seulement si elle a changé sur un trajet encore
          // modifiable : absente, le serveur garde la devise (FLUTTER-KV).
          currency:
              _isEditCurrencyEditable &&
                  _currency.code != widget.announcement!.currency
              ? _currency.code
              : null,
          // Magasins : seulement ce qui a changé depuis l'ouverture.
          stores: TripStoreUpdate.between(
            initialDeparture: widget.announcement!.departureStore?.id,
            currentDeparture: storeIdOf(_pickupAddress),
            initialArrival: widget.announcement!.arrivalStore?.id,
            currentArrival: storeIdOf(_deliveryAddress),
          ),
        ),
      );
    } else {
      // Voyage à plusieurs étapes (FLUTTER-4D) : toutes les étapes partent
      // ensemble, en une transaction côté serveur.
      final extraLegs = context.read<TripLegsCubit>().state.legs;
      final createEvent = AnnouncementCreateRequested(
        idempotencyKey: _creationKeys.keyFor(
          saveAsDraft: saveAsDraft,
          multiLeg: extraLegs.isNotEmpty,
        ),
        departureCity: departureCity,
        arrivalCity: arrivalCity,
        departureCountryCode: formBlocState.departureCountryCode,
        arrivalCountryCode: formBlocState.arrivalCountryCode,
        departureDate: departureDate,
        departureTime: departureTime,
        arrivalTime: arrivalTime,
        arrivalDate: arrivalDate,
        pickupAddress: _pickupAddress!,
        deliveryAddress: _deliveryAddress!,
        availableKg: _availableKgToSubmit,
        pricePerKg: pricePerKgToSubmit,
        transportMode: transportMode,
        stops: stops,
        description: description,
        acceptedContentTypes: allAccepted,
        refusedTypes: refused,
        acceptedPaymentMethods: paymentMethods,
        capacityUnit: capacityUnitWire,
        pricingMode: pricingModeWire,
        handoverDeadline: handoverDeadline,
        negotiable: _negotiableNotifier.value,
        saveAsDraft: saveAsDraft,
        currency: _currency.code,
        fromAi: context.read<AiFilledFieldsCubit>().isFromAi,
        // Trajet de société : magasins choisis et voyageur du trajet.
        departureStoreId: storeIdOf(_pickupAddress),
        arrivalStoreId: storeIdOf(_deliveryAddress),
        carrierId: maybeRead<CarrierPickerCubit>(context)?.state.selectedId,
      );
      if (extraLegs.isEmpty) {
        context.read<AnnouncementBloc>().add(createEvent);
        return;
      }
      SupportedCurrency legCurrency(int i) =>
          TripLegCurrency.of(extraLegs[i], _currency);
      // Une étape au-dessus du plafond de sa devise serait refusée par le
      // serveur (FLUTTER-GK) ; chaque étape a sa devise (FLUTTER-HP).
      final aboveMax = TripLegsSection.priceAboveMaxIndexes(
        extraLegs,
        _currency,
      );
      if (aboveMax.isNotEmpty) {
        _showError(
          context.l10n.tripLegsPriceAboveMax(
            legCurrency(aboveMax.first).symbol,
          ),
        );
        return;
      }
      // Même règle pour le plancher : une étape à 8 XOF/kg est partie ainsi.
      final belowMin = TripLegsSection.priceBelowMinIndexes(
        extraLegs,
        _currency,
      );
      if (belowMin.isNotEmpty) {
        _showError(
          context.l10n.tripLegsPriceBelowMin(
            legCurrency(belowMin.first).symbol,
          ),
        );
        return;
      }
      // Tarification au kilo : une étape sans prix dans une autre devise que
      // le premier trajet n'en reçoit pas de copie (FLUTTER-HP).
      if (pricingModeWire == 'KG' &&
          TripLegsSection.priceMissingIndexes(
            extraLegs,
            _currency,
          ).isNotEmpty) {
        _showError(context.l10n.tripLegsPriceMissing);
        return;
      }
      // Chaque étape part avec les moyens de paiement cochés dans sa feuille
      // (FLUTTER-HP).
      final legs = extraLegs;
      final event = AnnouncementTripCreateRequested(
        first: createEvent,
        legs: legs,
      );
      final lines = <TripCurrencyLine>[
        TripCurrencyLine(
          route: '$departureCity → $arrivalCity',
          currency: _currency,
        ),
        for (var i = 0; i < legs.length; i++)
          TripCurrencyLine(
            route:
                '${i == 0 ? arrivalCity : legs[i - 1].arrivalCity} → ${legs[i].arrivalCity}',
            currency: legCurrency(i),
          ),
      ];
      // Plusieurs devises : le voyageur confirme avant la publication, les
      // prix ne sont pas convertis (FLUTTER-HP). Un brouillon se corrige
      // encore : pas de confirmation.
      if (!saveAsDraft && TripCurrenciesConfirmSheet.needed(lines)) {
        unawaited(_confirmCurrenciesThenCreate(lines, event));
        return;
      }
      context.read<AnnouncementBloc>().add(event);
    }
  }

  /// Un refus définitif du serveur (4xx) renouvelle la clé d'idempotence de la
  /// dernière création envoyée ; un échec où le trajet a pu être créé la garde,
  /// et un succès ne la renouvelle jamais (voir [TripCreationKeys]).
  void _settleCreationKey(AnnouncementState state) {
    switch (state) {
      case AnnouncementError(:final error):
        _creationKeys.onFailure(error);
      case AnnouncementDraftLimitReached(:final error):
        _creationKeys.onFailure(error);
      case AnnouncementProLimitReached(:final error):
        _creationKeys.onFailure(error);
      case AnnouncementPublishingBlocked(:final error):
        _creationKeys.onFailure(error);
      case AnnouncementTripUnsupported():
        // Route absente du back (404 ou 405) : rien n'a été créé.
        _creationKeys.renewLast();
      default:
        break;
    }
  }

  Future<void> _confirmCurrenciesThenCreate(
    List<TripCurrencyLine> lines,
    AnnouncementTripCreateRequested event,
  ) async {
    final confirmed = await TripCurrenciesConfirmSheet.show(
      context,
      lines: lines,
    );
    if (!confirmed || !mounted) return;
    context.read<AnnouncementBloc>().add(event);
  }

  void _showError(String message) {
    DonySnackbar.show(context, message: message, type: DonySnackbarType.error);
  }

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
  void _leaveFormTo(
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
    navigator.pop(true); // ferme create_trip_screen, contrat bool intact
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
  Future<void> _showDraftSaved(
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
            _leaveFormTo(context, router, '/announcements/trips?filter=draft');
          },
          analyticsContext: 'trip_draft_saved',
          secondaryLabel: routeContext.l10n.tripDraftSavedViewDraftCta,
          onSecondary: () {
            final router = GoRouter.of(routeContext);
            Navigator.of(routeContext).pop();
            _leaveFormTo(
              context,
              router,
              '/announcements/${announcement.id}/trip',
            );
          },
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final cs = Theme.of(context).colorScheme;
    final today = DateTime.now();
    DateTime firstDate = today;
    DateTime lastDate = today.add(const Duration(days: 365));
    if (_isLocked) {
      // Fenêtre de la demande, plancher aujourd'hui : même calcul que la
      // feuille d'offre (LockedTripContext.travelDateWindow).
      final window = widget.lockContext!.travelWindow;
      firstDate = window.first;
      lastDate = window.last;
    }
    final initial =
        _departureDateNotifier.value ??
        (_isLocked
            ? widget.lockContext!.desiredDate ??
                  today.add(const Duration(days: 1))
            : today.add(const Duration(days: 1)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) ? firstDate : initial,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: ColorScheme.light(primary: cs.primary)),
        child: child!,
      ),
    );
    if (picked != null) {
      _departureDateNotifier.value = picked;
    }
  }

  Future<void> _selectDepartureTime() async {
    final cs = Theme.of(context).colorScheme;
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _departureTimeNotifier.value ?? const TimeOfDay(hour: 8, minute: 0),
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: ColorScheme.light(primary: cs.primary)),
        child: child!,
      ),
    );
    if (picked != null) {
      _departureTimeNotifier.value = picked;
    }
  }

  Future<void> _selectArrivalTime() async {
    final cs = Theme.of(context).colorScheme;
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _arrivalTimeNotifier.value ?? const TimeOfDay(hour: 12, minute: 0),
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: ColorScheme.light(primary: cs.primary)),
        child: child!,
      ),
    );
    if (picked != null) {
      _arrivalTimeNotifier.value = picked;
      // Arrivée plus tôt que le départ le même jour : c'est un vol de nuit,
      // on propose le lendemain (modifiable).
      final dep = _departureTimeNotifier.value;
      if (dep != null &&
          _arrivalDayOffsetNotifier.value == 0 &&
          picked.hour * 60 + picked.minute <= dep.hour * 60 + dep.minute) {
        _arrivalDayOffsetNotifier.value = 1;
      }
    }
  }

  /// Sélection de la date limite de dépôt : le jour puis l'heure, en un seul
  /// geste (retour testeur FLUTTER-PK : l'heure affichée était déduite sans
  /// jamais être choisie).
  ///
  /// Le calendrier est borné à la date de départ quand elle est déjà saisie.
  /// L'heure proposée : celle déjà choisie, sinon l'heure de départ le jour du
  /// départ, 20:00 un autre jour. Heure annulée : le jour seul est gardé, son
  /// heure suit la règle de repli (cf. [_resolveHandoverDeadline]).
  Future<void> _selectHandoverDeadline() async {
    final cs = Theme.of(context).colorScheme;
    final departure = _departureDateNotifier.value;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = departure ?? today.add(const Duration(days: 365));
    final current = _handoverDeadlineNotifier.value;
    final picked = await pickDateThenTime(
      context,
      first: today,
      last: last,
      initial: current,
      primary: cs.primary,
      initialTimeFor: (day) {
        if (current != null && _hasTime(current)) {
          return TimeOfDay.fromDateTime(current);
        }
        final departureTime = _departureTimeNotifier.value;
        if (departure != null &&
            departureTime != null &&
            DateUtils.isSameDay(day, departure)) {
          return departureTime;
        }
        return const TimeOfDay(hour: 20, minute: 0);
      },
    );
    if (picked == null || !mounted) return;
    _handoverDeadlineNotifier.value = picked.instant ?? picked.day;
    // Choix manuel : annule le délai en attente d'un modèle appliqué, sinon
    // un prochain changement de date de départ écraserait ce choix.
    _pendingHandoverLeadDays = null;
  }

  @override
  Widget build(BuildContext context) {
    // Premier champ vide après « Continuer », ou pastille touchée : l'écran
    // défile jusqu'au champ.
    final formChild =
        BlocListener<TripMissingFieldsCubit, TripMissingFieldsState>(
          listenWhen: (p, c) => p.focusSeq != c.focusSeq,
          listener: (_, state) => _scrollToField(state.focusField),
          child: _buildForm(context),
        );
    if (_isLocked) {
      return BlocListener<NegotiationBloc, NegotiationState>(
        listener: (context, state) {
          if (state is NegotiationLoaded &&
              _lastStartWithDedicatedTripEvent != null) {
            // Brand-new offer + dedicated trip created atomically (no
            // pre-existing thread — cf. `_lastStartWithDedicatedTripEvent`).
            // `NegotiationBloc.start()` always leaves a freshly-created
            // thread OPEN (pending the sender's accept/reject/counter) — it
            // is never awaitingPayment straight away, since the sender
            // hasn't seen/accepted the offer yet. Mirrors the plain
            // `NegotiationStartRequested` success handling in
            // make_offer_bottom_sheet.dart, which pops on ANY NegotiationLoaded
            // without gating on thread status.
            // `pop(true)` : signale au caller (make_offer_bottom_sheet) qu'un
            // trajet a bien été créé, pour qu'il ferme la feuille d'offre
            // uniquement dans ce cas (pas sur un simple retour/annulation).
            context.pop(true);
            DonySnackbar.show(
              context,
              message: context.l10n.tripPublishOfferSentWithTrip,
              type: DonySnackbarType.success,
            );
          } else if (state is NegotiationLoaded &&
              state.thread.status == NegotiationThreadStatus.awaitingPayment) {
            context.pop(true);
            DonySnackbar.show(
              context,
              message: context.l10n.tripPublishTripLinked,
              type: DonySnackbarType.success,
            );
          } else if (state is NegotiationError) {
            // This screen OWNS payment-method-block feedback for the
            // dedicated-trip flow — LinkTripScreen, which shares this same
            // NegotiationBloc underneath, stands down while this screen is
            // on top (see its `_creatingDedicatedTripNotifier`). Reacting
            // here AND letting the generic ErrorPresenter also fire below
            // would show doubled, stacked feedback for a single 422.
            final block = PaymentCapabilityBlock.fromErrorCode(
              state.error.code,
            );
            final blockedBy = PublishingReason.fromErrorCode(state.error.code);
            if (blockedBy != null) {
              // Trajet dédié refusé par la limite mensuelle : écran de
              // blocage, puis le même envoi reprend si rien ne bloque plus.
              unawaited(_onPublishingBlocked(blockedBy));
            } else if (block == PaymentCapabilityBlock.cardCapabilityRequired) {
              unawaited(showCardCapabilityRequiredSheet(context));
            } else {
              // Not a payment-method block: fall back to the generic error UX.
              ErrorPresenter.show(context, state.error);
            }
          }
        },
        child: formChild,
      );
    }

    return BlocListener<TripPriceSuggestionCubit, TripPriceSuggestionState>(
      listenWhen: (prev, curr) =>
          curr.status == TripPriceSuggestionStatus.loaded && prev != curr,
      listener: (context, suggestion) => _onPriceSuggestionLoaded(suggestion),
      child: BlocConsumer<AnnouncementBloc, AnnouncementState>(
        listener: (context, state) async {
          _settleCreationKey(state);
          if (state is AnnouncementCreated || state is AnnouncementUpdated) {
            final announcement = state is AnnouncementCreated
                ? state.announcement
                : (state as AnnouncementUpdated).announcement;
            final isEdit = state is AnnouncementUpdated;
            // Brouillon (FLUTTER-FW) : « Trajet publié ! … est en ligne » était
            // faux, le trajet n'est visible de personne. Le statut renvoyé par
            // le serveur fait foi, pas l'intention du bouton.
            if (!isEdit && announcement.status == 'DRAFT') {
              unawaited(_showDraftSaved(context, announcement));
              return;
            }
            // Publication arrêtée plus tôt par la vérification d'identité.
            if (!isEdit) _kycGate?.publicationSucceeded();
            // Récurrence choisie à l'étape 1 : la série part depuis la carte
            // de l'écran de succès (trajet direct seulement).
            final recurrenceDates = isEdit || state is AnnouncementTripCreated
                ? const <DateTime>[]
                : context.read<TripRecurrenceCubit>().state.seriesDates;
            // Prix de la route déjà chargés par l'étape prix : la carte
            // « Prix par article » de l'écran de succès les reprend.
            final routeSuggestion = context
                .read<TripPriceSuggestionCubit>()
                .state;
            final stripe = context.read<StripeAccountBloc>().state;
            final needsPayouts =
                !isEdit &&
                stripe is StripeAccountReady &&
                stripe.accountStatus.needsOnboarding &&
                stripe.connectAvailableInCountry;
            unawaited(
              Navigator.of(context).push(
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
                    // pile (voir _leaveFormTo).
                    void leaveTo(
                      String location, {
                      Object? extra,
                      bool replace = false,
                    }) {
                      final router = GoRouter.of(routeContext);
                      Navigator.of(
                        routeContext,
                      ).pop(); // ferme DonySuccessScreen
                      _leaveFormTo(
                        context,
                        router,
                        location,
                        extra: extra,
                        replace: replace,
                      );
                    }

                    void viewTrip() =>
                        leaveTo('/announcements/${announcement.id}/trip');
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
                      getIt<PendingSearchNotifier>()
                          .setPendingParcelsForMyTrips();
                      leaveTo('/home', replace: true);
                    }

                    final l = routeContext.l10n;
                    return DonySuccessScreen(
                      mascotteType: DonyMascotteType.succes,
                      // Création : bandeau « publié » compact, prix par article,
                      // puis « Et maintenant ? » en lignes (récurrence, affiche,
                      // paiements), sans mascotte ni croix : tout tient sans
                      // défiler, les sorties sont les deux boutons du bas.
                      layout: isEdit
                          ? DonySuccessLayout.hero
                          : DonySuccessLayout.banner,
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
                      analyticsContext: isEdit
                          ? 'trip_published'
                          : 'trip_published_v2',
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
                      tertiaryLabel: isEdit
                          ? null
                          : l.tripPublishSuccessShareCta,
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
              ),
            );
          } else if (state is AnnouncementProLimitReached) {
            context.pop();
            if (context.mounted) {
              final goPro = await showProLimitReachedDialog(
                context,
                title: context.l10n.tripPublishMonthlyLimitTitle,
                message: ErrorPresenter.resolve(
                  state.error,
                  l10n: context.l10n,
                ).message,
              );
              if (goPro && context.mounted) {
                unawaited(context.push('/profile/upgrade-to-pro'));
              }
            }
          } else if (state is AnnouncementDraftLimitReached) {
            context.pop();
            if (context.mounted) {
              final goPro = await showProLimitReachedDialog(
                context,
                title: context.l10n.tripPublishDraftLimitTitle,
                message: ErrorPresenter.resolve(
                  state.error,
                  l10n: context.l10n,
                ).message,
              );
              if (goPro && context.mounted) {
                unawaited(context.push('/profile/upgrade-to-pro'));
              }
            }
          } else if (state is AnnouncementPublishingBlocked) {
            unawaited(_onPublishingBlocked(state.reason));
          } else if (state is AnnouncementTripUnsupported) {
            DonySnackbar.show(
              context,
              message: context.l10n.tripLegsUnsupported,
              type: DonySnackbarType.warning,
            );
          } else if (state is AnnouncementError) {
            // Demande arrivée pendant la modification (FLUTTER-KV) : la devise
            // se fige, l'écran revient à celle du trajet et l'explique.
            // Magasin figé (un colis y est passé) : ce côté revient au
            // magasin du trajet et ne se change plus.
            if (_isEdit) _lockStoreSide(context, state.error);
            if (_isEdit && state.error.code == 'announcement/currency-locked') {
              widget.currencyEditableNotifier?.value = false;
              widget.currencyNotifier.value =
                  SupportedCurrency.fromCodeOrDefault(
                    widget.announcement!.currency,
                  );
            }
            unawaited(ErrorPresenter.show(context, state.error));
          }
        },
        builder: (context, state) =>
            BlocListener<AnnouncementFormBloc, AnnouncementFormState>(
              listenWhen: (prev, curr) => prev.availableKg != curr.availableKg,
              listener: (context, formState) {
                final kg = formState.availableKg ?? 0.0;
                if (kg == _availableKgNotifier.value) return;
                _applyingKgFromBloc = true;
                _availableKgNotifier.value = kg;
                _applyingKgFromBloc = false;
              },
              child: formChild,
            ),
      ),
    );
  }

  /// Applique un modèle de trajet enregistré : tout le formulaire sauf la date.
  ///
  /// Un champ nul dans le modèle (modèle antérieur au formulaire complet)
  /// vaut le défaut du formulaire vierge. La devise est posée en premier :
  /// les chips de prix en dépendent. Les moyens de paiement impossibles ici
  /// (mobile money sans compte actif ou hors zone CFA) sont ignorés, comme la
  /// soumission les retirerait ; la carte reste gérée par la garde existante
  /// à la soumission (Stripe non configuré), pas dupliquée ici.
  void _applyTemplate(TripTemplate t) {
    final currency = SupportedCurrency.fromCode(t.currency);
    if (currency != null) widget.currencyNotifier.value = currency;

    // Codes pays AVANT les villes : le listener des villes recopie le code
    // courant dans le form bloc, lu à la soumission. Dans l'ordre inverse,
    // tout trajet publié depuis un modèle partait sans pays (FLUTTER-EH).
    _departureCountryCodeNotifier.value = t.departureCountryCode;
    _arrivalCountryCodeNotifier.value = t.arrivalCountryCode;
    _departureCityNotifier.value = t.departureCity;
    _arrivalCityNotifier.value = t.arrivalCity;
    // Ville identique à celle déjà saisie : le notifier ne notifie pas, le
    // bloc garderait l'ancien code. Resynchronisation explicite.
    _syncCityToFormBloc();
    _departureTimeNotifier.value = _timeOfDay(t.departureTime);
    _arrivalTimeNotifier.value = _timeOfDay(t.arrivalTime);
    // Vol de nuit mémorisé dans le modèle (FLUTTER-4E) ; sans heure
    // d'arrivée, retour au jour même.
    _arrivalDayOffsetNotifier.value = t.arrivalTime == null
        ? 0
        : t.arrivalDayOffset;
    _transportModeNotifier.value =
        transportModeFromWire(t.transportMode) ?? TransportMode.plane;
    // Valeur optimiste immédiate ; `CapacityUnitChanged` ci-dessous réécrit
    // `availableKg` à `unit.maxKg` (valise 23/32 kg) côté bloc — l'event
    // `AvailableKgChanged` émis juste après restaure la valeur du modèle via
    // le `BlocListener` existant (constat #2 : sans lui, un modèle « valise
    // 32 kg, 64 kg » s'appliquait à 32 kg).
    _availableKgNotifier.value = t.availableKg.toDouble();
    _pickupAddressNotifier.value = t.pickupAddress;
    _deliveryAddressNotifier.value = t.deliveryAddress;

    final price = t.pricePerKg;
    if (price == null) {
      // Modèle sans prix au kilo (grille seule, d'avant le prix unique) : le
      // prix conseillé reprend la main.
      _applyAutoPrice(_suggestedPricePerKg, force: true);
    } else {
      final presetIdx = _presets.indexOf(price);
      if (presetIdx != -1) {
        _priceOptionNotifier.value = presetIdx;
      } else {
        _priceOptionNotifier.value = _presets.length; // "Autre prix"
        _customPriceNotifier.value = price;
        _customPriceCtrl.text = formatKgPrice(price);
      }
    }

    _selectedContentNotifier.value = t.acceptedCategories
        .where(_catalogLabelsNotifier.value.contains)
        .toSet();
    _customAcceptedNotifier.value = t.acceptedCategories
        .where((c) => !_catalogLabelsNotifier.value.contains(c))
        .toSet();
    _refusedTypesNotifier.value = t.refusedTypes.toSet();
    _descriptionCtrl.text = t.description ?? '';
    _negotiableNotifier.value = t.negotiable;

    final mobileMoneyPossible =
        _currency.isMobileMoneyEligible &&
        mobileMoneyAccountActiveFrom(
          context.read<MobileMoneyAccountBloc>().state,
        );
    _cashEnabledNotifier.value = t.acceptedPaymentMethods.contains('CASH');
    _cardEnabledNotifier.value = t.acceptedPaymentMethods.contains('STRIPE');
    _mobileMoneyEnabledNotifier.value =
        mobileMoneyPossible &&
        t.acceptedPaymentMethods.contains('MOBILE_MONEY');

    _pendingHandoverLeadDays = t.handoverLeadDays;
    if (_pendingHandoverLeadDays == null) {
      // Champ nul = défaut du formulaire vierge : sans ce reset, la date
      // limite d'un modèle précédemment appliqué restait affichée alors que
      // celui-ci n'en porte aucune.
      _handoverDeadlineNotifier.value = null;
    } else {
      _applyPendingHandoverLead();
    }

    final unit = switch (t.capacityUnit) {
      'KG_FREE' => CapacityUnit.kgFree,
      'SUITCASE_32KG' => CapacityUnit.suitcase32kg,
      'KG_EXACT' => CapacityUnit.custom,
      _ => CapacityUnit.suitcase23kg,
    };
    final formBloc = context.read<AnnouncementFormBloc>();
    formBloc.add(CapacityUnitChanged(unit));
    formBloc.add(AvailableKgChanged(t.availableKg.toDouble()));
    formBloc.add(
      AnnouncementPricingModeSetRequested(
        t.usesPriceGrid ? PricingMode.mixed : PricingMode.kg,
      ),
    );

    DonySnackbar.show(
      context,
      message: context.l10n.tripPublishTemplateAppliedMessage(t.label),
      type: DonySnackbarType.success,
    );
  }

  /// Délai de remise du dernier modèle appliqué, en jours avant le départ.
  /// Réappliqué à chaque changement de date tant que l'utilisateur n'a pas
  /// choisi lui-même un jour limite (le choix manuel l'annule, cf.
  /// [_selectHandoverDeadline]).
  int? _pendingHandoverLeadDays;

  void _applyPendingHandoverLead() {
    final lead = _pendingHandoverLeadDays;
    final date = _departureDateNotifier.value;
    if (lead == null || date == null) return;
    _handoverDeadlineNotifier.value = DateTime(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: lead));
  }

  /// Saisie complète du formulaire, au format du brouillon local.
  TripFormDraft _draftSnapshot() {
    final formState = context.read<AnnouncementFormBloc>().state;
    final departureTime = _departureTimeNotifier.value;
    final arrivalTime = _arrivalTimeNotifier.value;
    final mode = _transportModeNotifier.value;
    return TripFormDraft(
      step: widget.currentStepNotifier?.value ?? 0,
      currency: _currency.code,
      departureCity: _departureCityNotifier.value,
      departureCountryCode: _departureCountryCodeNotifier.value,
      arrivalCity: _arrivalCityNotifier.value,
      arrivalCountryCode: _arrivalCountryCodeNotifier.value,
      departureDate: _departureDateNotifier.value,
      departureTime: departureTime == null ? null : _formatTime(departureTime),
      arrivalTime: arrivalTime == null ? null : _formatTime(arrivalTime),
      arrivalDayOffset: _arrivalDayOffsetNotifier.value,
      handoverDeadline: _handoverDeadlineNotifier.value,
      handoverLeadDays: _pendingHandoverLeadDays,
      transportMode: mode == null ? null : transportModeToWire(mode),
      stops: _stopsNotifier.value,
      pickupAddress: _pickupAddress,
      deliveryAddress: _deliveryAddress,
      // Trajet de société : le magasin de chaque côté, retrouvé à la reprise
      // (les adresses ci-dessus gardent la sienne).
      departureStoreId: storeIdOf(_pickupAddress),
      arrivalStoreId: storeIdOf(_deliveryAddress),
      availableKg: _availableKgNotifier.value,
      capacityUnit: formState.capacityUnit.toWire(),
      pricingMode: formState.pricingMode == PricingMode.mixed ? 'MIXED' : 'KG',
      // `kgPriceEnabled` garde sa valeur par défaut (vrai) : toujours un prix
      // au kilo depuis le prix unique, le champ ne sert qu'aux anciens
      // brouillons.
      priceOption: _priceOptionNotifier.value,
      customPrice: _customPriceNotifier.value,
      customPriceText: _customPriceCtrl.text,
      acceptedContent: _selectedContentNotifier.value.toList(),
      customAccepted: _customAcceptedNotifier.value.toList(),
      refusedTypes: _refusedTypesNotifier.value.toList(),
      description: _descriptionCtrl.text,
      cashEnabled: _cashEnabledNotifier.value,
      cardEnabled: _cardEnabledNotifier.value,
      mobileMoneyEnabled: _mobileMoneyEnabledNotifier.value,
      negotiable: _negotiableNotifier.value,
      legs: context.read<TripLegsCubit>().state.legs,
      recurrenceEnabled: _isEdit || _isLocked
          ? false
          : context.read<TripRecurrenceCubit>().state.enabled,
      recurrenceFrequency: _isEdit || _isLocked
          ? null
          : context.read<TripRecurrenceCubit>().state.frequency.wire,
    );
  }

  /// Recharge un brouillon local, date comprise (à la différence d'un
  /// modèle). Même ordre que [_applyTemplate] : la devise d'abord, dont
  /// dépendent les puces de prix, et les codes pays avant les villes.
  void _restoreDraft(TripFormDraft d) {
    _restoredFromDraft = true;
    final currency = SupportedCurrency.fromCode(d.currency);
    if (currency != null) widget.currencyNotifier.value = currency;

    _departureCountryCodeNotifier.value = d.departureCountryCode;
    _arrivalCountryCodeNotifier.value = d.arrivalCountryCode;
    _departureCityNotifier.value = d.departureCity;
    _arrivalCityNotifier.value = d.arrivalCity;
    _syncCityToFormBloc();
    _departureDateNotifier.value = d.departureDate;
    _departureTimeNotifier.value = _timeOfDay(d.departureTime);
    _arrivalTimeNotifier.value = _timeOfDay(d.arrivalTime);
    _arrivalDayOffsetNotifier.value = d.arrivalTime == null
        ? 0
        : d.arrivalDayOffset;
    _transportModeNotifier.value =
        transportModeFromWire(d.transportMode) ?? TransportMode.plane;
    _stopsNotifier.value = d.stops;
    // Après la date : son listener réapplique un délai de modèle en attente.
    _pendingHandoverLeadDays = d.handoverLeadDays;
    _handoverDeadlineNotifier.value = d.handoverDeadline;

    final kg = d.availableKg;
    if (kg != null) _availableKgNotifier.value = kg;
    _pickupAddressNotifier.value = d.pickupAddress;
    _deliveryAddressNotifier.value = d.deliveryAddress;
    unawaited(_restoreDraftStores(d));

    final customPrice = d.customPrice;
    if (customPrice != null) _customPriceNotifier.value = customPrice;
    _customPriceCtrl.text = d.customPriceText;
    // Brouillon « grille seule » (d'avant le prix unique) ou sans prix : le
    // prix conseillé reprend la main.
    final priceOption = d.kgPriceEnabled
        ? d.priceOption.clamp(-1, _presets.length)
        : -1;
    if (priceOption == -1) {
      _applyAutoPrice(_suggestedPricePerKg, force: true);
    } else {
      _priceOptionNotifier.value = priceOption;
    }

    _selectedContentNotifier.value = d.acceptedContent.toSet();
    _customAcceptedNotifier.value = d.customAccepted.toSet();
    _refusedTypesNotifier.value = d.refusedTypes.toSet();
    _descriptionCtrl.text = d.description;
    _negotiableNotifier.value = d.negotiable;

    final mobileMoneyPossible =
        _currency.isMobileMoneyEligible &&
        mobileMoneyAccountActiveFrom(
          context.read<MobileMoneyAccountBloc>().state,
        );
    _cashEnabledNotifier.value = d.cashEnabled;
    _cardEnabledNotifier.value = d.cardEnabled;
    _mobileMoneyEnabledNotifier.value =
        mobileMoneyPossible && d.mobileMoneyEnabled;

    final formBloc = context.read<AnnouncementFormBloc>();
    final unit = switch (d.capacityUnit) {
      'KG_FREE' => CapacityUnit.kgFree,
      'SUITCASE_32KG' => CapacityUnit.suitcase32kg,
      'KG_EXACT' => CapacityUnit.custom,
      _ => CapacityUnit.suitcase23kg,
    };
    formBloc.add(CapacityUnitChanged(unit));
    // Comme pour un modèle : l'unité réécrit le kg à son maximum, le kg
    // saisi passe ensuite.
    if (kg != null) formBloc.add(AvailableKgChanged(kg));
    // Brouillon sans mode : il ne dit rien des prix par article.
    if (d.pricingMode != null) {
      formBloc.add(
        AnnouncementPricingModeSetRequested(
          d.pricingMode == 'MIXED' ? PricingMode.mixed : PricingMode.kg,
        ),
      );
    }

    context.read<TripLegsCubit>().restore(d.legs);
    // Après la date : les dates suivantes se recalculent depuis elle. Une
    // retouche au calendrier n'est pas gardée dans le brouillon.
    context.read<TripRecurrenceCubit>().restore(
      enabled: d.recurrenceEnabled,
      frequency: TripRecurrenceFrequency.fromWire(d.recurrenceFrequency),
    );
    _updateCanContinueStep1();
    _markDirty();
  }

  /// Brouillon d'un trajet de société : retrouve le magasin de chaque côté
  /// une fois les magasins lus. Magasin archivé, retiré ou illisible :
  /// l'adresse recopiée reste (sans lien au magasin) et un message le dit.
  /// Un côté déjà changé entre-temps n'est pas touché.
  Future<void> _restoreDraftStores(TripFormDraft d) async {
    final departureId = d.departureStoreId;
    final arrivalId = d.arrivalStoreId;
    if (departureId == null && arrivalId == null) return;
    final cubit = maybeRead<TripStoresCubit>(context);
    TripStoresState stores;
    try {
      stores = cubit == null
          ? const TripStoresState(loaded: true)
          : await cubit.whenLoaded();
    } on StateError {
      return; // Formulaire fermé pendant la lecture.
    }
    if (!mounted) return;
    bool restored(
      ValueNotifier<AddressData?> side,
      String? storeId,
      AddressData? draftAddress,
    ) {
      if (storeId == null) return true;
      final store = stores.activeStore(storeId);
      if (store == null) return false;
      if (side.value == draftAddress) side.value = StoreAddressData(store);
      return true;
    }

    final pickup = restored(
      _pickupAddressNotifier,
      departureId,
      d.pickupAddress,
    );
    final delivery = restored(
      _deliveryAddressNotifier,
      arrivalId,
      d.deliveryAddress,
    );
    if (pickup && delivery) return;
    DonySnackbar.show(
      context,
      message: context.l10n.tripDraftStoreMissing,
      type: DonySnackbarType.warning,
    );
  }

  static TimeOfDay? _timeOfDay(String? hhmm) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final parts = hhmm.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  // ── Step 0 — Trajet ──────────────────────────────────────────────────────────
  /// Champs à marquer à l'étape [step] : ceux qui manquent, une fois
  /// « Continuer » touché.
  static Set<TripRequiredField> _markedAt(TripMissingFieldsState s, int step) =>
      s.attempted && s.step == step ? s.missing.toSet() : const {};

  List<Widget> _buildStep0(BuildContext context, TextTheme tt, ColorScheme cs) {
    return [
      if (_isLocked) ...[
        _LockedBanner(lockContext: widget.lockContext!),
        const SizedBox(height: DonySpacing.lg),
      ],
      const TripMissingFieldsBanner(step: 0),
      BlocBuilder<TripMissingFieldsCubit, TripMissingFieldsState>(
        buildWhen: (p, c) => !setEquals(_markedAt(p, 0), _markedAt(c, 0)),
        builder: (context, missing) => TrajetStep(
          departureCityNotifier: _departureCityNotifier,
          arrivalCityNotifier: _arrivalCityNotifier,
          departureCountryCodeNotifier: _departureCountryCodeNotifier,
          arrivalCountryCodeNotifier: _arrivalCountryCodeNotifier,
          departureDateNotifier: _departureDateNotifier,
          departureTimeNotifier: _departureTimeNotifier,
          arrivalTimeNotifier: _arrivalTimeNotifier,
          arrivalDayOffsetNotifier: _arrivalDayOffsetNotifier,
          stopsNotifier: _stopsNotifier,
          transportModeNotifier: _transportModeNotifier,
          onSelectDepartureTime: _selectDepartureTime,
          onSelectArrivalTime: _selectArrivalTime,
          onSelectDate: _selectDate,
          marked: _markedAt(missing, 0),
          fieldKeys: _fieldKeys,
          // Corridor verrouillé en modification (Q1) ET en trajet dédié (lockContext).
          // Date verrouillée seulement en modification ; le dédié la garde éditable
          // dans la fenêtre de tolérance.
          lockCorridor: widget.lockCorridorAndDate || _isLocked,
          lockDate: widget.lockCorridorAndDate,
        ),
      ),
      CaSectionLabel(
        label: context.l10n.tripPublishDropoffSectionLabel,
        iconAsset: 'package',
      ),
      const SizedBox(height: DonySpacing.xs),
      // Le jour seul ne suffisait pas : le jour du départ, la limite est
      // l'heure de départ, pas la fin de journée, et rien ne le disait
      // (Sentry FLUTTER-MY). Le voyageur choisit désormais le jour puis
      // l'heure (FLUTTER-PK) ; l'heure affichée est celle que
      // [_resolveHandoverDeadline] enverra : l'heure choisie, ou à défaut la
      // règle de repli, recalculée si le départ change.
      BlocBuilder<TripMissingFieldsCubit, TripMissingFieldsState>(
        buildWhen: (p, c) => !setEquals(_markedAt(p, 0), _markedAt(c, 0)),
        builder: (context, missing) => AnimatedBuilder(
          animation: Listenable.merge([
            _handoverDeadlineNotifier,
            _departureDateNotifier,
            _departureTimeNotifier,
          ]),
          builder: (context, _) {
            final l = context.l10n;
            final marked = _markedAt(
              missing,
              0,
            ).contains(TripRequiredField.handoverDeadline);
            // Deux messages distincts : « date limite incohérente »
            // (postérieure au départ), toujours affiché, et « date limite
            // absente », seulement après « Continuer ».
            final err = _isHandoverDeadlineInvalid()
                ? l.tripPublishHandoverDeadlineInvalid
                : (marked
                      ? tripRequiredFieldMessage(
                          l,
                          TripRequiredField.handoverDeadline,
                        )
                      : null);
            return KeyedSubtree(
              key: _fieldKeys[TripRequiredField.handoverDeadline],
              child: TripMissingFieldFrame(
                marked: marked,
                messages: [?err],
                messageKey: const Key('sheet-handover-error'),
                child: CaSectionCard(
                  child: ListTile(
                    key: const Key('sheet-handover-deadline-row'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.base,
                    ),
                    leading: DonyIcon(
                      'calendar',
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text.rich(
                      TextSpan(
                        text: l.tripPublishHandoverDeadlineLabel,
                        children: [
                          TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                    subtitle: Text(l.tripPublishHandoverDeadlineSubtitle),
                    trailing: Text(
                      _handoverDeadlineDisplay(l) ??
                          l.tripPublishHandoverDeadlineChoose,
                      key: const Key('sheet-handover-deadline-value'),
                      textAlign: TextAlign.end,
                    ),
                    onTap: _selectHandoverDeadline,
                  ),
                ),
              ),
            );
          },
        ),
      ),
      // Trajet récurrent : création d'un trajet direct seulement. Une
      // modification touche un seul trajet, un trajet dédié reste unique,
      // et un voyage en plusieurs étapes n'en propose pas.
      if (!_isEdit && !_isLocked) ...[
        const SizedBox(height: DonySpacing.xl),
        BlocBuilder<TripLegsCubit, TripLegsState>(
          buildWhen: (p, c) => p.legs.isEmpty != c.legs.isEmpty,
          builder: (context, legs) =>
              TripRecurrenceCard(multiLeg: legs.legs.isNotEmpty),
        ),
      ],
      const SizedBox(height: DonySpacing.base),
    ];
  }

  // ── Step 1 — Lieux & Capacité ────────────────────────────────────────────────
  List<Widget> _buildStep1(BuildContext context, TextTheme tt, ColorScheme cs) {
    return [
      const TripMissingFieldsBanner(step: 1),
      BlocBuilder<TripMissingFieldsCubit, TripMissingFieldsState>(
        buildWhen: (p, c) => !setEquals(_markedAt(p, 1), _markedAt(c, 1)),
        builder: (context, state) {
          final marked = _markedAt(state, 1);
          final l = context.l10n;
          return _withTripStores(
            context,
            (stores) => LieuxCapaciteStep(
              initialPickupAddress: _pickupAddressNotifier.value,
              initialDeliveryAddress: _deliveryAddressNotifier.value,
              onPickupSaved: (v) => _pickupAddressNotifier.value = v,
              onPickupChanged: (addr) {
                _pickupAddressNotifier.value = addr;
                _updateCanContinueStep1();
              },
              onDeliverySaved: (v) => _deliveryAddressNotifier.value = v,
              onDeliveryChanged: (addr) {
                _deliveryAddressNotifier.value = addr;
                _updateCanContinueStep1();
              },
              pickupAddressError:
                  marked.contains(TripRequiredField.pickupAddress)
                  ? tripRequiredFieldMessage(l, TripRequiredField.pickupAddress)
                  : null,
              deliveryAddressError:
                  marked.contains(TripRequiredField.deliveryAddress)
                  ? tripRequiredFieldMessage(
                      l,
                      TripRequiredField.deliveryAddress,
                    )
                  : null,
              pickupKey: _fieldKeys[TripRequiredField.pickupAddress],
              deliveryKey: _fieldKeys[TripRequiredField.deliveryAddress],
              requiredLabels: true,
              // Trajet dédié : capacité fixée par la demande → affichage verrouillé.
              lockedCapacityKg: _isLocked ? widget.lockContext!.weightKg : null,
              stores: stores.stores,
              departureStoreLocked: stores.departureLocked,
              arrivalStoreLocked: stores.arrivalLocked,
              onPickupStoreChosen: () => maybeRead<TripStoresCubit>(
                context,
              )?.storeChosen(TripStoreSide.departure, edit: _isEdit),
              onDeliveryStoreChosen: () => maybeRead<TripStoresCubit>(
                context,
              )?.storeChosen(TripStoreSide.arrival, edit: _isEdit),
              carrierField: maybeRead<CarrierPickerCubit>(context) == null
                  ? null
                  : const TripCarrierField(),
            ),
          );
        },
      ),
    ];
  }

  /// Magasins de la société pour l'étape « Lieux et capacité » ; rien quand
  /// le formulaire n'en propose pas (autre compte, trajet dédié).
  Widget _withTripStores(
    BuildContext context,
    Widget Function(TripStoresState stores) builder,
  ) {
    if (maybeRead<TripStoresCubit>(context) == null) {
      return builder(const TripStoresState());
    }
    return BlocBuilder<TripStoresCubit, TripStoresState>(
      builder: (context, stores) => builder(stores),
    );
  }

  /// Côté d'un trajet modifié : le magasin s'il y en a un, sinon l'adresse.
  static AddressData? _initialSide(StoreModel? store, AddressData? address) =>
      store != null ? StoreAddressData(store) : address;

  /// Refus `departure-store-locked` / `arrival-store-locked` : le côté est
  /// verrouillé dans le formulaire et revient au magasin du trajet.
  void _lockStoreSide(BuildContext context, AppException error) {
    final side = maybeRead<TripStoresCubit>(context)?.lockFromError(error);
    final trip = widget.announcement;
    if (side == null || trip == null) return;
    switch (side) {
      case TripStoreSide.departure:
        _pickupAddressNotifier.value = _initialSide(
          trip.departureStore,
          trip.pickupAddress,
        );
      case TripStoreSide.arrival:
        _deliveryAddressNotifier.value = _initialSide(
          trip.arrivalStore,
          trip.deliveryAddress,
        );
    }
  }

  // ── Step 2 — Prix & Conditions ───────────────────────────────────────────────
  List<Widget> _buildStep2(BuildContext context, TextTheme tt, ColorScheme cs) {
    return [
      // Devise du trajet, juste avant les prix qu'elle exprime (FLUTTER-RA).
      // Création : sélecteur libre ; modification : selon `currencyEditable` ;
      // trajet dédié : devise de la demande, rien à choisir.
      if (!_isEdit && !_isLocked) ...[
        CurrencySelectionBanner(currencyNotifier: widget.currencyNotifier),
        const SizedBox(height: DonySpacing.base),
      ] else if (_isEdit &&
          !_isLocked &&
          widget.currencyEditableNotifier != null)
        _EditCurrencySection(
          editableNotifier: widget.currencyEditableNotifier!,
          currencyNotifier: widget.currencyNotifier,
        ),
      BlocBuilder<MobileMoneyAccountBloc, MobileMoneyAccountState>(
        builder: (context, mobileMoneyState) {
          final mobileMoneyAccountActive = mobileMoneyAccountActiveFrom(
            mobileMoneyState,
          );
          return ListenableBuilder(
            listenable: Listenable.merge([
              widget.currencyNotifier,
              ?widget.currencyEditableNotifier,
            ]),
            builder: (context, _) => PrixConditionsStep(
              currency: widget.currencyNotifier.value,
              gridCurrency: ActiveCurrency.current,
              priceOptionNotifier: _priceOptionNotifier,
              customPriceNotifier: _customPriceNotifier,
              availableKgNotifier: _availableKgNotifier,
              cashEnabledNotifier: _cashEnabledNotifier,
              cardEnabledNotifier: _cardEnabledNotifier,
              // Chaque moyen se décoche librement ; la publication exige
              // qu'il en reste un (cf. `_ensurePaymentMethod`).
              lockCashWithoutCard: false,
              paymentErrorNotifier: _paymentErrorNotifier,
              paymentSectionKey: _paymentSectionKey,
              // Trajet publié sans prix au kilo : il le reste, sauf ajout.
              kgPriceAddedNotifier: _kgPriceOptionalOnEdit
                  ? _kgPriceAddedNotifier
                  : null,
              mobileMoneyEnabledNotifier: _mobileMoneyEnabledNotifier,
              currencyNotifier: widget.currencyNotifier,
              mobileMoneyAccountActive: mobileMoneyAccountActive,
              mobileMoneyCurrencies: mobileMoneyAccountCurrenciesFrom(
                mobileMoneyState,
              ),
              // Changer la devise du premier trajet ne touche pas celle des
              // étapes ajoutées (FLUTTER-HP) : la confirmation les cite.
              legCurrencies: _isEdit || _isLocked ? null : _extraLegCurrencies,
              onMobileMoneySetupReturned: () => context
                  .read<MobileMoneyAccountBloc>()
                  .add(const MobileMoneyAccountsRequested()),
              negotiableNotifier: _negotiableNotifier,
              selectedContentNotifier: _selectedContentNotifier,
              customAcceptedNotifier: _customAcceptedNotifier,
              refusedTypesNotifier: _refusedTypesNotifier,
              catalogLabelsNotifier: _catalogLabelsNotifier,
              descriptionCtrl: _descriptionCtrl,
              customAcceptedCtrl: _customAcceptedCtrl,
              refusedCtrl: _refusedCtrl,
              customPriceCtrl: _customPriceCtrl,
              // Prix verrouillé en modification-pour-négo ET en trajet dédié : il
              // est fixé par la négociation.
              lockPrice: widget.lockCorridorAndDate || _isLocked,
              // Trajet dédié : affiche le prix total convenu et masque la section
              // « Modes de paiement » (déjà fixé par la négociation).
              lockedTotalPriceEur: _isLocked
                  ? widget.lockContext!.agreedPriceEur
                  : null,
              showPaymentMethods: !_isLocked,
              // En modification, la devise ne change que si le serveur le
              // permet (`currencyEditable`, FLUTTER-KV) : le PUT l'envoie
              // alors. Sinon elle reste figée, sans quoi l'écran validait le
              // prix dans une devise que le PUT n'envoyait pas (FLUTTER-JS).
              currencyLocked:
                  _isLocked || (_isEdit && !_isEditCurrencyEditable),
            ),
          );
        },
      ),
      // Voyage à plusieurs étapes (FLUTTER-4D) : création seulement. Une
      // modification touche une seule étape, un trajet dédié reste unique.
      if (!_isEdit && !_isLocked)
        ListenableBuilder(
          listenable: Listenable.merge([
            _arrivalCityNotifier,
            _arrivalCountryCodeNotifier,
            _departureDateNotifier,
            _arrivalTimeNotifier,
            _arrivalDayOffsetNotifier,
            _deliveryAddressNotifier,
            _transportModeNotifier,
            _stopsNotifier,
            widget.currencyNotifier,
          ]),
          builder: (context, _) => TripLegsSection(
            origin: _firstLegOrigin(),
            showPrice: true,
            tripCurrency: _currency,
            paymentRails: _legPaymentRails,
            defaultKg: _availableKgNotifier.value,
            defaultPrice: context.read<AnnouncementFormBloc>().state.pricePerKg,
            // Escales par étape (FLUTTER-GE), préremplies avec celles du
            // premier trajet.
            showStops: supportsStops(_transportModeNotifier.value),
            defaultStops: _stopsNotifier.value,
          ),
        ),
    ];
  }

  /// Arrivée du trajet saisi, d'où part la première étape ajoutée
  /// (FLUTTER-4D). `null` tant que la ville ou la date manque.
  TripLegOrigin? _firstLegOrigin() {
    final city = _arrivalCityNotifier.value;
    final date = _departureDateNotifier.value;
    if (city == null || city.isEmpty || date == null) return null;
    final offset = _arrivalTimeNotifier.value != null
        ? _arrivalDayOffsetNotifier.value
        : 0;
    return TripLegOrigin(
      city: city,
      countryCode: _arrivalCountryCodeNotifier.value,
      arrivalDay: DateUtils.dateOnly(date).add(Duration(days: offset)),
      address: _deliveryAddress,
    );
  }

  Widget _buildForm(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    // Mode création ou édition — formulaire avec stepper.
    // Offstage garde les 3 steps dans l'arbre en permanence :
    // - les AddressPickerField (step 1) ne perdent pas leur état quand on
    //   navigue vers step 0 ou step 2
    // - form.validate() et form.save() couvrent tous les champs quelle que
    //   soit l'étape visible
    // - contrairement à IndexedStack, Offstage n'impose pas la hauteur du
    //   plus grand enfant : le sheet se dimensionne au contenu de l'étape active
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.currentStepNotifier,
        _pickupAddressNotifier,
        _deliveryAddressNotifier,
      ]),
      builder: (context, _) {
        final step = widget.currentStepNotifier!.value;
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CaStepperHeader(currentStep: step, totalSteps: _totalSteps),
              const SizedBox(height: DonySpacing.lg),
              Offstage(
                offstage: step != 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _buildStep0(context, tt, cs),
                ),
              ),
              Offstage(
                offstage: step != 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _buildStep1(context, tt, cs),
                ),
              ),
              Offstage(
                offstage: step != 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _buildStep2(context, tt, cs),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static const int _totalSteps = 3;
}

// ─── Locked banner & locked-mode helpers ─────────────────────────────────────

class _LockedBanner extends StatelessWidget {
  const _LockedBanner({required this.lockContext});
  final LockedTripContext lockContext;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon('lock', size: 20, color: cs.primary),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tripPublishLockedBannerTitle,
                  style: tt.titleMedium?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.tripPublishLockedBannerSubtitle,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Devise d'un trajet en modification (FLUTTER-KV) : sélecteur tant que le
/// serveur la déclare modifiable, explication courte une fois figée, rien
/// avec un back qui ne sert pas `currencyEditable`.
class _EditCurrencySection extends StatelessWidget {
  const _EditCurrencySection({
    required this.editableNotifier,
    required this.currencyNotifier,
  });

  final ValueNotifier<bool?> editableNotifier;
  final ValueNotifier<SupportedCurrency> currencyNotifier;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool?>(
      valueListenable: editableNotifier,
      builder: (context, editable, _) {
        if (editable == true) {
          return Padding(
            padding: const EdgeInsets.only(bottom: DonySpacing.base),
            child: CurrencySelectionBanner(currencyNotifier: currencyNotifier),
          );
        }
        if (editable == null) return const SizedBox.shrink();
        final cs = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.only(bottom: DonySpacing.base),
          child: Row(
            key: const Key('trip-edit-currency-locked-hint'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
              const SizedBox(width: DonySpacing.xs),
              Expanded(
                child: Text(
                  context.l10n.tripEditCurrencyLockedHint,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Carte « Créer avec l'IA », puis bandeau « Rempli par l'IA » avec
/// « Reparler » une fois le formulaire rempli. Étape 1 seulement.
class _AiTripEntry extends StatelessWidget {
  const _AiTripEntry({
    required this.availability,
    required this.filled,
    required this.currentStepNotifier,
    required this.onOpen,
  });

  final AiFormDraftAvailabilityCubit availability;
  final AiFilledFieldsCubit filled;
  final ValueListenable<int> currentStepNotifier;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: currentStepNotifier,
    builder: (context, step, _) {
      if (step != 0) return const SizedBox.shrink();
      return BlocBuilder<AiFilledFieldsCubit, Set<String>>(
        bloc: filled,
        builder: (context, fields) => fields.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(bottom: DonySpacing.base),
                child: AiFilledBanner(onTalkAgain: onOpen),
              )
            : AiEntryGate(
                availability: availability,
                padding: const EdgeInsets.only(bottom: DonySpacing.base),
                child: AiEntryCard(kind: AiFormKind.trip, onPressed: onOpen),
              ),
      );
    },
  );
}
