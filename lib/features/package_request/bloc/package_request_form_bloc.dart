import 'dart:async';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/pricing/commission_grid_store.dart';
import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_properties.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/package_request/bloc/package_request_form_event.dart';
import 'package:dony/features/package_request/bloc/package_request_form_state.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/package_request_duplicate.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PackageRequestFormBloc
    extends Bloc<PackageRequestFormEvent, PackageRequestFormState> {
  /// [editing] non-null → mode édition : l'état initial est pré-rempli depuis la
  /// demande existante (de façon synchrone, pour que les steps puissent lire ces
  /// valeurs dans leur `initState`). La soumission de l'étape 3 appellera alors
  /// `update` au lieu de `create`.
  ///
  /// [duplicating] non-null → création pré-remplie depuis une demande
  /// existante (dupliquer / republier) : pas d'id d'édition, pas de photos.
  PackageRequestFormBloc(
    this._repository, {
    required AnalyticsService analytics,
    PackageRequest? editing,
    PackageRequestDuplicate? duplicating,
  }) : _analytics = analytics,
       super(
         editing != null
             ? _prefilledFrom(editing)
             : duplicating != null
             ? _duplicatedFrom(duplicating)
             : const PackageRequestFormState(),
       ) {
    on<FormStep1Submitted>(_onStep1);
    on<FormDesiredDateCleared>(_onDesiredDateCleared);
    on<FormStep2Submitted>(_onStep2);
    on<FormStep3Submitted>(_onStep3);
    on<FormStepBack>(_onStepBack);
    on<FormReset>((_, emit) => emit(const PackageRequestFormState()));
    on<FormDraftRestored>((e, emit) {
      if (e.fromAi) _fromAi = true;
      emit(e.draft.copyWith(draftRevision: state.draftRevision + 1));
    });
    on<PackageRequestNegotiableToggled>(
      (e, emit) => emit(state.copyWith(negotiable: e.value)),
    );
    on<PackageRequestPaymentMethodToggled>(_onPaymentMethodToggled);
    on<PackageRequestCurrencyChanged>(_onCurrencyChanged);
    on<PackageRequestTotalBudgetChanged>(
      (e, emit) => emit(
        state.copyWith(
          totalBudgetEur: e.value,
          clearTotalBudgetEur: e.value == null,
        ),
      ),
    );
    on<PackageRequestPromoCodeChanged>(
      (e, emit) => emit(
        state.copyWith(
          promoCode: e.value,
          clearPromoCode: e.value == null || e.value!.isEmpty,
        ),
      ),
    );
  }

  final PackageRequestRepository _repository;
  final AnalyticsService _analytics;

  /// Le formulaire a été rempli par « Créer avec l'IA » (`from_ai`).
  bool _fromAi = false;

  /// Construit l'état initial pré-rempli pour l'édition. L'utilisateur
  /// saisit et voit le brut, le backend stocke le net : le brut servi par le
  /// serveur ([PackageRequest.grossPriceEur]) prime, sinon le net est
  /// reconverti sur la grille figée de la demande quand l'app la connaît (à
  /// défaut la grille en vigueur). Une demande sans grille figée a été créée
  /// avant les paliers : le back la recalcule au taux unique, l'app aussi.
  static PackageRequestFormState _prefilledFrom(PackageRequest r) {
    final net = r.targetPriceEur;
    final gross =
        r.grossPriceEur ??
        (net != null
            ? senderPriceForNet(
                net,
                r.currency,
                grid: CommissionGridStore.byId(r.commissionGridId),
                legacy: r.commissionGridId == null,
              ).gross
            : null);
    return PackageRequestFormState(
      editingRequestId: r.id,
      departureCity: r.departureCity,
      arrivalCity: r.arrivalCity,
      desiredDate: r.desiredDate,
      dateToleranceDays: r.dateToleranceDays,
      transportMode: r.transportMode,
      weightKg: r.weightKg,
      parcelSize: r.parcelSize,
      categories: r.categories,
      description: r.description,
      photoUrl: r.photoUrl,
      pickupNeighborhood: r.pickupNeighborhood,
      deliveryNeighborhood: r.deliveryNeighborhood,
      negotiable: r.negotiable,
      acceptedPaymentMethods: r.acceptedPaymentMethods.isEmpty
          ? kDefaultPackageRequestPaymentMethods
          : r.acceptedPaymentMethods,
      totalBudgetEur: gross,
      targetPriceEur: gross,
      promoCode: r.promoCode,
      // Devise de la demande éditée, pas celle du portefeuille actif : sinon
      // les puces de l'étape 3 se calent sur ActiveCurrency et proposent
      // « Mobile money » sur une demande EUR (ou « Carte » sur une XOF) qui
      // sera silencieusement retirée au PUT (restrictToCurrency côté back).
      currency: SupportedCurrency.fromCodeOrDefault(r.currency),
      commissionGridId: r.commissionGridId,
      // Valeur du colis relue dans sa propre devise (repli : celle de la
      // demande). Une demande publiée au-delà de 500 € est forcément signée
      // côté serveur : la case revient cochée. Un brouillon a pu être gardé
      // sans signature, que la réponse ne dit pas : la case est à recocher.
      parcelValue: r.parcelValue,
      parcelValueCurrency: SupportedCurrency.fromCodeOrDefault(
        r.parcelValueCurrency ?? r.currency,
      ),
      customsRiskAcknowledged:
          r.status != PackageRequestStatus.draft && r.highValueParcel,
    );
  }

  /// Création pré-remplie depuis une demande existante. Pas d'id d'édition (la
  /// soumission appelle `create`), pas de photos (une clé R2 n'appartient qu'à
  /// une demande), date vidée pour « Republier avec de nouvelles dates ».
  static PackageRequestFormState _duplicatedFrom(PackageRequestDuplicate d) {
    final base = _prefilledFrom(d.source);
    return PackageRequestFormState(
      departureCity: base.departureCity,
      arrivalCity: base.arrivalCity,
      countries: (
        departure: d.source.departureCountryCode,
        arrival: d.source.arrivalCountryCode,
      ),
      desiredDate: d.clearDate ? null : base.desiredDate,
      dateToleranceDays: base.dateToleranceDays,
      transportMode: base.transportMode,
      weightKg: base.weightKg,
      parcelSize: base.parcelSize,
      categories: base.categories,
      description: base.description,
      pickupNeighborhood: base.pickupNeighborhood,
      deliveryNeighborhood: base.deliveryNeighborhood,
      negotiable: base.negotiable,
      acceptedPaymentMethods: base.acceptedPaymentMethods,
      totalBudgetEur: base.totalBudgetEur,
      targetPriceEur: base.targetPriceEur,
      currency: base.currency,
      // La valeur décrit le colis et se reprend ; la signature, elle, vaut
      // pour une demande : la nouvelle est à signer de nouveau.
      parcelValue: base.parcelValue,
      parcelValueCurrency: base.parcelValueCurrency,
    );
  }

  /// Une chaîne vide signifie « champ laissé à blanc » côté formulaire ; le
  /// backend, lui, attend `null` pour l'absence de valeur.
  static String? _blankToNull(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();

  void _onStep1(FormStep1Submitted e, Emitter<PackageRequestFormState> emit) {
    final hasDate = e.desiredDate != null;
    emit(
      state.copyWith(
        currentStep: 1,
        departureCity: e.departureCity,
        arrivalCity: e.arrivalCity,
        countries: e.countries,
        desiredDate: e.desiredDate,
        dateToleranceDays: hasDate ? e.dateToleranceDays : null,
        clearDesiredDate: !hasDate,
        transportMode: e.transportMode,
      ),
    );
    _logStepCompleted(1, {
      'transport_mode': e.transportMode.name,
      'has_date': hasDate,
    });
  }

  /// Étape du formulaire validée : sans cet événement, l'abandon par étape
  /// ne se reconstruisait pas (seul `form_draft_saved` en gardait une trace,
  /// quand l'utilisateur enregistrait). Propriétés `step` (1, 2), `editing`
  /// et des choix sans PII de l'étape.
  void _logStepCompleted(int step, Map<String, Object> extra) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.packageRequestStepCompleted,
        properties: {
          'step': step,
          'editing': state.editingRequestId != null,
          ...extra,
        },
      ),
    );
  }

  void _onDesiredDateCleared(
    FormDesiredDateCleared e,
    Emitter<PackageRequestFormState> emit,
  ) {
    emit(state.copyWith(clearDesiredDate: true));
  }

  void _onStep2(FormStep2Submitted e, Emitter<PackageRequestFormState> emit) {
    emit(
      state.copyWith(
        currentStep: 2,
        weightKg: e.weightKg,
        parcelSize: e.parcelSize,
        categories: e.categories,
        description: e.description,
        parcelValue: e.parcelValue,
        parcelValueCurrency: e.parcelValueCurrency,
        customsRiskAcknowledged: e.customsRiskAcknowledged,
      ),
    );
    _logStepCompleted(2, {
      'parcel_size': e.parcelSize.wireName,
      'categories_count': e.categories.length,
    });
  }

  Future<void> _onStep3(
    FormStep3Submitted e,
    Emitter<PackageRequestFormState> emit,
  ) async {
    final totalBudgetEur = state.totalBudgetEur ?? e.targetPriceEur;
    if (totalBudgetEur == null) {
      emit(
        state.copyWith(
          submissionStatus: FormSubmissionStatus.error,
          formError: PackageRequestFormError.budgetRequired,
          clearDraftLimitMessage: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        submissionStatus: FormSubmissionStatus.submitting,
        targetPriceEur: totalBudgetEur,
        // Chaque nouvelle tentative repart d'un message de limite propre :
        // sinon un draftLimitMessage périmé d'une tentative précédente peut
        // survivre à côté d'un nouvel errorMessage générique posé par le
        // catch ci-dessous. Idem pour formError : sans ce clear, un
        // budgetRequired affiché une fois resterait lu par l'écran à la
        // tentative suivante, même après un succès serveur.
        clearDraftLimitMessage: true,
        clearFormError: true,
      ),
    );
    try {
      final editingId = state.editingRequestId;
      PackageRequest saved;
      if (editingId != null) {
        saved = await _repository.update(
          editingId,
          departureCity: state.departureCity!,
          arrivalCity: state.arrivalCity!,
          countries: state.countries,
          desiredDate: state.desiredDate,
          dateToleranceDays: state.desiredDate == null
              ? null
              : state.dateToleranceDays ?? 0,
          weightKg: state.weightKg!,
          categories: state.categories,
          parcelSize: state.parcelSize!,
          transportMode: state.transportMode!,
          negotiable: state.negotiable,
          acceptedPaymentMethods: state.acceptedPaymentMethods,
          totalBudgetEur: totalBudgetEur,
          description: state.description,
          // null → conserver les photos existantes ; liste → remplacer l'ensemble.
          photoKeys: e.photoKeys,
          pickupNeighborhood: _blankToNull(state.pickupNeighborhood),
          deliveryNeighborhood: _blankToNull(state.deliveryNeighborhood),
          promoCode: _blankToNull(state.promoCode),
          parcelValue: state.parcelValue,
          parcelValueCurrency: _parcelValueCurrencyCode,
          customsRiskAcknowledged: state.customsRiskAcknowledged,
        );
      } else {
        saved = await _repository.create(
          departureCity: state.departureCity!,
          arrivalCity: state.arrivalCity!,
          countries: state.countries,
          desiredDate: state.desiredDate,
          dateToleranceDays: state.desiredDate == null
              ? null
              : state.dateToleranceDays ?? 0,
          weightKg: state.weightKg!,
          categories: state.categories,
          parcelSize: state.parcelSize!,
          transportMode: state.transportMode!,
          negotiable: state.negotiable,
          acceptedPaymentMethods: state.acceptedPaymentMethods,
          totalBudgetEur: totalBudgetEur,
          description: state.description,
          photoKeys: e.photoKeys,
          // Le lieu de remise n'est plus saisi à la publication ; il ne
          // subsiste que sur les demandes déjà créées, et l'édition doit le
          // conserver au lieu de l'écraser.
          pickupNeighborhood: _blankToNull(state.pickupNeighborhood),
          deliveryNeighborhood: _blankToNull(state.deliveryNeighborhood),
          saveAsDraft: e.saveAsDraft,
          promoCode: _blankToNull(state.promoCode),
          // Devise choisie à l'étape budget. Absente → l'API retombe sur la
          // devise du portefeuille de l'expéditeur (jamais renvoyée en
          // édition : une demande déjà créée garde sa devise d'origine).
          currency: state.currency?.code,
          // Valeur dans sa propre devise, distincte du budget.
          parcelValue: state.parcelValue,
          parcelValueCurrency: _parcelValueCurrencyCode,
          customsRiskAcknowledged: state.customsRiskAcknowledged,
        );
      }
      if (!e.saveAsDraft && saved.status == PackageRequestStatus.draft) {
        saved = await _repository.publish(saved.id);
      }
      emit(
        state.copyWith(
          submissionStatus: FormSubmissionStatus.success,
          createdRequest: saved,
        ),
      );
      unawaited(
        _analytics.logEvent(
          editingId != null
              ? AnalyticsEvents.packageRequestUpdated
              : AnalyticsEvents.packageRequestCreated,
          properties: {
            'corridor': '${state.departureCity}→${state.arrivalCity}',
            'negotiable': state.negotiable,
            'payment_methods': state.acceptedPaymentMethods
                .map((m) => m.wireName)
                .toList(),
            'from_ai': _fromAi,
            // Un brouillon partait sous le même nom qu'une publication :
            // seul `success_screen_viewed.context` permettait de les séparer.
            'is_draft': saved.status == PackageRequestStatus.draft,
            'currency': saved.currency,
            'budget_bracket': analyticsAmountBracket(totalBudgetEur),
            if (state.transportMode != null)
              'transport_mode': state.transportMode!.name,
            if (state.parcelSize != null)
              'parcel_size': state.parcelSize!.wireName,
            'has_photos': (e.photoKeys ?? const []).isNotEmpty,
            'has_promo_code': _blankToNull(state.promoCode) != null,
          },
        ),
      );
    } catch (err) {
      final error = unwrapDioError(err);
      // Soumission refusée (limite de brouillons, KYC, réseau…) : l'échec
      // n'était visible qu'à l'écran.
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.packageRequestSubmitFailed,
          properties: {
            'error_code': error.code ?? 'unknown',
            'is_draft': e.saveAsDraft,
            'editing': state.editingRequestId != null,
          },
        ),
      );
      if (error is ForbiddenException && error.code == 'draft-limit-reached') {
        emit(
          state.copyWith(
            submissionStatus: FormSubmissionStatus.error,
            draftLimitMessage: error.message,
            error: error,
          ),
        );
      } else {
        emit(
          state.copyWith(
            submissionStatus: FormSubmissionStatus.error,
            errorMessage: error.message,
            error: error,
          ),
        );
      }
    }
  }

  /// Devise de la valeur du colis, seulement quand une valeur part : seule,
  /// elle ne dit rien au back.
  String? get _parcelValueCurrencyCode =>
      state.parcelValue == null ? null : state.parcelValueCurrency?.code;

  void _onStepBack(FormStepBack e, Emitter<PackageRequestFormState> emit) {
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1));
    }
  }

  /// Peut-on encore décocher un mode de paiement ? La règle est lue ici et par
  /// l'écran, qui a besoin de la même réponse pour expliquer son refus.
  static bool canDeselectPaymentMethod(Set<PaymentMethod> selected) =>
      selected.length > 1;

  /// La devise borne les moyens de paiement : entrer en franc CFA retire la
  /// carte (le serveur la retirerait de toute façon) et coche le mobile money
  /// avec les espèces, l'expéditeur pouvant le décocher ensuite ; entre XOF
  /// et XAF le choix est conservé ; repasser en euro retire le mobile money.
  /// Le choix ne reste jamais vide : l'espèce est toujours possible.
  void _onCurrencyChanged(
    PackageRequestCurrencyChanged e,
    Emitter<PackageRequestFormState> emit,
  ) {
    final allowed = PaymentMethod.selectableIn(e.currency);
    final enteringCfa =
        e.currency.isMobileMoneyEligible &&
        !(state.currency?.isMobileMoneyEligible ?? false);
    final next = enteringCfa
        ? allowed.toSet()
        : state.acceptedPaymentMethods.where(allowed.contains).toSet();
    if (next.isEmpty) {
      next.add(PaymentMethod.cash);
    }
    emit(state.copyWith(currency: e.currency, acceptedPaymentMethods: next));
  }

  void _onPaymentMethodToggled(
    PackageRequestPaymentMethodToggled e,
    Emitter<PackageRequestFormState> emit,
  ) {
    final next = {...state.acceptedPaymentMethods};
    if (next.contains(e.method)) {
      // Décocher le dernier mode retenu était absorbé en silence : la case se
      // rendait décochée puis re-cochée, et le tap passait pour une panne. On
      // refuse explicitement, l'écran peut alors dire pourquoi.
      if (!canDeselectPaymentMethod(next)) return;
      next.remove(e.method);
    } else {
      next.add(e.method);
    }
    emit(state.copyWith(acceptedPaymentMethods: next));
  }
}
