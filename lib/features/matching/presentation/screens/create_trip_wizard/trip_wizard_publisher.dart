import 'dart:async';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/kyc/data/kyc_recheck.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_creation_keys.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_payment_rules.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/presentation/screens/trip_published_flow.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_currencies_confirm_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_legs_section.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_active.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/publish_gate/bloc/publish_kyc_gate_cubit.dart';
import 'package:dony/features/publish_gate/presentation/publish_kyc_gate_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_option_publish_card.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/traveler_status/presentation/publish_blocked_screen.dart';
import 'package:dony/features/traveler_status/presentation/traveler_status_prompt.dart';
import 'package:dony/features/traveler_status/presentation/traveler_status_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Moyens de paiement utilisables pour [data], d'après les comptes du
/// voyageur lus dans le contexte (mêmes règles que l'ancien formulaire).
/// Sans bloc de compte (tests isolés), rien n'est utilisable.
({bool cardUsable, bool mobileMoneyUsable}) tripWizardPaymentFlags(
  BuildContext context,
  TripWizardData data,
) {
  final currency = wizardCurrency(data);
  final stripe = maybeRead<StripeAccountBloc>(context)?.state;
  final mm = maybeRead<MobileMoneyAccountBloc>(context)?.state;
  return (
    cardUsable:
        stripe != null &&
        tripCardStatusFor(stripe, currency) == TripCardStatus.active,
    mobileMoneyUsable:
        mm != null &&
        tripMobileMoneyUsable(
          currency,
          accountActive: mobileMoneyAccountActiveFrom(mm),
          accountCurrencies: mobileMoneyAccountCurrenciesFrom(mm),
        ),
  );
}

/// Publication du parcours en étapes : les mêmes portes, dans le même ordre,
/// que `CreateTripScreen._submit` (création), puis la même suite.
///
/// Ordre : identité vérifiée (sauf brouillon) → question du statut (sauf
/// brouillon) → écrans 1 à 8 complets → au moins un moyen de paiement →
/// étapes ajoutées (bornes de prix, devises) → envoi. Réponses du serveur
/// ([onAnnouncementState]) : succès ou brouillon, plafonds PRO, limite
/// mensuelle, erreurs (l'écran concerné revient, champ en orange).
///
/// Garde son état d'une publication à l'autre (clés d'idempotence, verrous
/// de ré-entrance, porte d'identité) : un par ouverture du parcours, fourni
/// par [TripWizardPublishScope].
class TripWizardPublisher {
  TripWizardPublisher({
    TripCreationKeys? keys,
    this.resumedFromKycGate = false,
    this.saveLocalDraft,
    this.kycReturnTo,
    DateTime Function()? now,
  }) : _keys = keys ?? TripCreationKeys(),
       _now = now ?? DateTime.now;

  final TripCreationKeys _keys;
  final DateTime Function() _now;

  /// Saisie reprise d'un brouillon gardé par la vérification d'identité.
  final bool resumedFromKycGate;

  /// Garde la saisie en brouillon local avant d'ouvrir la vérification
  /// d'identité (qui quitte le parcours). `null` : rien n'est gardé.
  final Future<bool> Function()? saveLocalDraft;

  /// Route rouverte après une vérification réussie, seulement si la saisie a
  /// été gardée ([saveLocalDraft]).
  final String? kycReturnTo;

  PublishKycGateCubit? _kycGate;
  bool _kycRecheckedVerified = false;
  bool _kycGateOpening = false;
  bool _travelerStatusReminded = false;
  bool _reminding = false;

  void dispose() {
    unawaited(_kycGate?.close());
  }

  PublishKycGateCubit _ensureKycGate() =>
      _kycGate ??= getIt<PublishKycGateCubit>(
        param1: KycGateSubject.trip,
        param2: resumedFromKycGate,
      );

  /// « Publier mon trajet » ([saveAsDraft] faux) ou « Enregistrer en
  /// brouillon » (brouillon serveur).
  Future<void> publish(
    BuildContext context, {
    required bool saveAsDraft,
  }) async {
    // Identité : publier demande un profil vérifié. Le cache peut être
    // périmé, le serveur est relu avant de bloquer.
    final user = maybeRead<AuthBloc>(context)?.state.currentUser;
    if (!saveAsDraft &&
        !_kycRecheckedVerified &&
        user != null &&
        !user.isKycVerified) {
      await _recheckKycThenPublish(context);
      return;
    }
    if (!saveAsDraft &&
        !_travelerStatusReminded &&
        travelerStatusMissing(context)) {
      await _remindTravelerStatusThenPublish(context);
      return;
    }

    final cubit = context.read<TripWizardCubit>();
    final flags = tripWizardPaymentFlags(context, cubit.state.data);
    // Champs obligatoires (dont la date limite de remise) : le premier écran
    // incomplet revient, en orange.
    if (!cubit.ensureStepsComplete(
      cardUsable: flags.cardUsable,
      mobileMoneyUsable: flags.mobileMoneyUsable,
    )) {
      return;
    }
    // Contenus : jamais bloquants (« Autre » sans précision est écarté).
    if (!cubit.ensurePaymentMethod(
      saveAsDraft ? 'draft' : 'publish',
      cardUsable: flags.cardUsable,
      mobileMoneyUsable: flags.mobileMoneyUsable,
    )) {
      return;
    }

    final data = cubit.state.data;
    final currency = wizardCurrency(data);
    final suggestion = maybeRead<TripPriceSuggestionCubit>(context)?.state;
    final fallbackPrice = suggestion != null && suggestion.currency == currency
        ? suggestion.suggestedPricePerKg
        : TripPriceSuggestionState(currency: currency).suggestedPricePerKg;
    // Sans bloc de grille (tests isolés) : comme une grille lue et vide.
    final grid = maybeRead<TripWizardGridCubit>(context)?.state;
    final legs = maybeRead<TripLegsCubit>(context)?.state.legs ?? const [];
    final create = buildWizardCreateRequest(
      data,
      idempotencyKey: _keys.keyFor(
        saveAsDraft: saveAsDraft,
        multiLeg: legs.isNotEmpty,
      ),
      saveAsDraft: saveAsDraft,
      hasGrid: grid?.hasGrid ?? false,
      gridLoaded: grid?.loaded ?? true,
      cardUsable: flags.cardUsable,
      mobileMoneyUsable: flags.mobileMoneyUsable,
      now: _now(),
      fallbackPricePerKg: fallbackPrice,
    );
    final bloc = context.read<AnnouncementBloc>();
    if (legs.isEmpty) {
      bloc.add(create);
      return;
    }

    // Voyage à plusieurs étapes (FLUTTER-4D) : mêmes contrôles que l'ancien
    // formulaire, chaque étape a sa devise (FLUTTER-HP).
    SupportedCurrency legCurrency(int i) =>
        TripLegCurrency.of(legs[i], currency);
    final l = context.l10n;
    final aboveMax = TripLegsSection.priceAboveMaxIndexes(legs, currency);
    if (aboveMax.isNotEmpty) {
      _showError(
        context,
        l.tripLegsPriceAboveMax(legCurrency(aboveMax.first).symbol),
      );
      return;
    }
    final belowMin = TripLegsSection.priceBelowMinIndexes(legs, currency);
    if (belowMin.isNotEmpty) {
      _showError(
        context,
        l.tripLegsPriceBelowMin(legCurrency(belowMin.first).symbol),
      );
      return;
    }
    if (create.pricingMode == 'KG' &&
        TripLegsSection.priceMissingIndexes(legs, currency).isNotEmpty) {
      _showError(context, l.tripLegsPriceMissing);
      return;
    }
    final event = AnnouncementTripCreateRequested(first: create, legs: legs);
    final lines = <TripCurrencyLine>[
      TripCurrencyLine(
        route: '${create.departureCity} → ${create.arrivalCity}',
        currency: currency,
      ),
      for (var i = 0; i < legs.length; i++)
        TripCurrencyLine(
          route:
              '${i == 0 ? create.arrivalCity : legs[i - 1].arrivalCity} → ${legs[i].arrivalCity}',
          currency: legCurrency(i),
        ),
    ];
    // Plusieurs devises : confirmation avant de publier, les prix ne sont pas
    // convertis. Un brouillon se corrige encore : pas de confirmation.
    if (!saveAsDraft && TripCurrenciesConfirmSheet.needed(lines)) {
      final confirmed = await TripCurrenciesConfirmSheet.show(
        context,
        lines: lines,
      );
      if (!confirmed || !context.mounted) return;
    }
    bloc.add(event);
  }

  Future<void> _recheckKycThenPublish(BuildContext context) async {
    if (_kycGateOpening) return;
    _kycGateOpening = true;
    try {
      final verified = await recheckKycVerified(context.read<AuthBloc>());
      if (!context.mounted) return;
      if (verified) {
        _kycRecheckedVerified = true;
        await publish(context, saveAsDraft: false);
        return;
      }
      await _openKycGate(context);
    } finally {
      _kycGateOpening = false;
    }
  }

  /// Identité non vérifiée au clic sur « Publier » : la saisie est gardée
  /// (si le parcours sait la garder), puis la feuille « Dernière étape »
  /// s'ouvre.
  Future<void> _openKycGate(BuildContext context) async {
    final gate = _ensureKycGate();
    final kycStatus =
        context.read<AuthBloc>().state.currentUser?.kycStatus ?? 'NOT_STARTED';
    await gate.open(kycStatus: kycStatus, saveDraft: saveLocalDraft);
    if (!context.mounted) return;
    await PublishKycGateSheet.show(
      context,
      gate: gate,
      returnTo: saveLocalDraft == null ? null : kycReturnTo,
    );
  }

  /// Question « particulier ou GP Pro » avant la publication. Un formulaire
  /// GP Pro quitté sans envoyer la demande ne publie rien.
  Future<void> _remindTravelerStatusThenPublish(BuildContext context) async {
    if (_reminding) return;
    _reminding = true;
    final TravelerStatusOutcome? outcome;
    try {
      outcome = await remindTravelerStatusBeforePublish(context);
    } finally {
      _reminding = false;
    }
    if (!context.mounted || outcome == TravelerStatusOutcome.gpProAbandoned) {
      return;
    }
    _travelerStatusReminded = true;
    await publish(context, saveAsDraft: false);
  }

  /// Réponse de l'`AnnouncementBloc` à une création. [context] est celui du
  /// parcours (sous ses blocs) : le succès le ferme par `pop(true)`.
  Future<void> onAnnouncementState(
    BuildContext context,
    AnnouncementState state,
  ) async {
    _settleCreationKey(state);
    if (state is AnnouncementCreated) {
      final announcement = state.announcement;
      // Avant l'écran de succès : les dates d'une série reprennent l'option.
      await applyShoppingOptionDraft(context, state);
      if (!context.mounted) return;
      // Le statut renvoyé par le serveur fait foi (FLUTTER-FW).
      if (announcement.status == 'DRAFT') {
        unawaited(showTripDraftSaved(context, announcement));
        return;
      }
      // Brouillon gardé par la vérification puis repris : la feuille ne
      // s'est pas rouverte (identité vérifiée entre-temps), la reprise se
      // mesure quand même (`publish_kyc_gate_resumed`).
      if (resumedFromKycGate &&
          _kycGate == null &&
          getIt.isRegistered<PublishKycGateCubit>()) {
        _ensureKycGate();
      }
      _kycGate?.publicationSucceeded();
      // Série choisie à l'écran 2 : elle part depuis la carte de l'écran de
      // succès (trajet direct seulement).
      final recurrenceDates = state is AnnouncementTripCreated
          ? const <DateTime>[]
          : maybeRead<TripRecurrenceCubit>(context)?.state.seriesDates ??
                const <DateTime>[];
      unawaited(
        showTripSavedSuccess(
          context,
          state: state,
          recurrenceDates: recurrenceDates,
          routeSuggestion: maybeRead<TripPriceSuggestionCubit>(context)?.state,
          stripe: maybeRead<StripeAccountBloc>(context)?.state,
        ),
      );
    } else if (state is AnnouncementProLimitReached) {
      await showTripLimitReached(
        context,
        title: context.l10n.tripPublishMonthlyLimitTitle,
        error: state.error,
      );
    } else if (state is AnnouncementDraftLimitReached) {
      await showTripLimitReached(
        context,
        title: context.l10n.tripPublishDraftLimitTitle,
        error: state.error,
      );
    } else if (state is AnnouncementPublishingBlocked) {
      // Limite mensuelle : écran de blocage, puis la publication reprend si
      // plus rien ne bloque.
      final canPublish = await showPublishingBlocked(context, state.reason);
      if (!canPublish || !context.mounted) return;
      _travelerStatusReminded = true;
      await publish(context, saveAsDraft: false);
    } else if (state is AnnouncementTripUnsupported) {
      DonySnackbar.show(
        context,
        message: context.l10n.tripLegsUnsupported,
        type: DonySnackbarType.warning,
      );
    } else if (state is AnnouncementError) {
      final error = state.error;
      // Magasin figé par le serveur : le côté se verrouille (le parcours
      // garde son adresse) et l'écran de l'adresse de ce côté revient, en orange.
      maybeRead<TripStoresCubit>(context)?.lockFromError(error);
      final target = wizardServerErrorTarget(error);
      if (target != null) {
        maybeRead<TripWizardCubit>(
          context,
        )?.showServerError(target.step, target.fields);
      }
      unawaited(ErrorPresenter.show(context, error));
    }
  }

  /// Un refus définitif (4xx) renouvelle la clé d'idempotence de la dernière
  /// création ; un échec où le trajet a pu être créé la garde.
  void _settleCreationKey(AnnouncementState state) {
    switch (state) {
      case AnnouncementError(:final error):
        _keys.onFailure(error);
      case AnnouncementDraftLimitReached(:final error):
        _keys.onFailure(error);
      case AnnouncementProLimitReached(:final error):
        _keys.onFailure(error);
      case AnnouncementPublishingBlocked(:final error):
        _keys.onFailure(error);
      case AnnouncementTripUnsupported():
        _keys.renewLast();
      default:
        break;
    }
  }

  void _showError(BuildContext context, String message) {
    DonySnackbar.show(context, message: message, type: DonySnackbarType.error);
  }
}

/// Fournit le [TripWizardPublisher] du parcours et écoute les réponses de
/// l'`AnnouncementBloc` (quand il est fourni au-dessus).
class TripWizardPublishScope extends StatefulWidget {
  const TripWizardPublishScope({
    super.key,
    required this.child,
    this.publisher,
  });

  final Widget child;

  /// Publication déjà construite (tests, reprise d'un brouillon gardé par la
  /// vérification d'identité). Sinon, une nouvelle.
  final TripWizardPublisher? publisher;

  @override
  State<TripWizardPublishScope> createState() => _TripWizardPublishScopeState();
}

class _TripWizardPublishScopeState extends State<TripWizardPublishScope> {
  late final TripWizardPublisher _publisher =
      widget.publisher ?? TripWizardPublisher();

  @override
  void dispose() {
    _publisher.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = RepositoryProvider<TripWizardPublisher>.value(
      value: _publisher,
      child: widget.child,
    );
    if (maybeRead<AnnouncementBloc>(context) == null) return child;
    return BlocListener<AnnouncementBloc, AnnouncementState>(
      listener: (context, state) =>
          unawaited(_publisher.onAnnouncementState(context, state)),
      child: child,
    );
  }
}
