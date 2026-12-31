import 'dart:async';

import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/announcement_form_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/data/models/grid_preview_item.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnnouncementFormBloc
    extends Bloc<AnnouncementFormEvent, AnnouncementFormState> {
  final PriceGridRepository? _priceGridRepository;
  final AnalyticsService _analytics;

  AnnouncementFormBloc({
    PriceGridRepository? priceGridRepository,
    required AnalyticsService analytics,
  }) : _priceGridRepository = priceGridRepository,
       _analytics = analytics,
       super(const AnnouncementFormState()) {
    on<DepartureCityChanged>(_onDepartureCityChanged);
    on<ArrivalCityChanged>(_onArrivalCityChanged);
    on<DepartureDateChanged>(_onDepartureDateChanged);
    on<PriceChanged>(_onPriceChanged);
    on<AvailableKgChanged>(_onAvailableKgChanged);
    on<CapacityUnitChanged>(_onCapacityUnitChanged);
    on<DescriptionChanged>(_onDescriptionChanged);
    on<TransportModeChanged>(_onTransportModeChanged);
    on<PickupAddressChanged>(_onPickupAddressChanged);
    on<DeliveryAddressChanged>(_onDeliveryAddressChanged);
    on<CashAcceptedChanged>(_onCashAcceptedChanged);
    on<MobileMoneyAcceptedChanged>(_onMobileMoneyAcceptedChanged);
    on<NegotiableChanged>(_onNegotiableChanged);
    on<AcceptedTypesChanged>(_onAcceptedTypesChanged);
    on<RejectedTypesChanged>(_onRejectedTypesChanged);
    on<FormResetRequested>(_onFormReset);
    on<AnnouncementPricingModeSetRequested>(_onPricingModeSet);
    on<AnnouncementGridPreviewLoadRequested>(_onGridPreviewLoad);
    on<AnnouncementItemPricesToggled>(_onItemPricesToggled);
    on<AnnouncementPricePerKgClearedRequested>(_onPricePerKgCleared);
    on<AnnouncementPublishBlockedPaymentRequested>(_onPublishBlockedPayment);
    on<AnnouncementCashAcceptedFromNotice>(
      (_, _) => unawaited(
        _analytics.logEvent(AnalyticsEvents.tripCashAcceptedFromNotice),
      ),
    );
  }

  void _onDepartureCityChanged(
    DepartureCityChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(
      state.copyWith(
        departureCity: event.city,
        // Le code suit toujours la ville courante, y compris quand il est nul :
        // un `??` gardait celui de la ville précédente (interversion, modèle).
        departureCountryCodeGetter: () => event.countryCode,
      ),
    );
  }

  void _onArrivalCityChanged(
    ArrivalCityChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(
      state.copyWith(
        arrivalCity: event.city,
        arrivalCountryCodeGetter: () => event.countryCode,
      ),
    );
  }

  void _onDepartureDateChanged(
    DepartureDateChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(departureDate: event.date));
  }

  void _onPriceChanged(
    PriceChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    final reference = KgPriceReference.forCurrency(event.currency);
    PriceWarning? warning;
    if (reference.isTooLow(event.price)) {
      warning = PriceWarning.tooLow;
    } else if (reference.isTooHigh(event.price)) {
      warning = PriceWarning.tooHigh;
    }
    emit(
      state.copyWith(
        pricePerKg: event.price,
        priceWarningGetter: () => warning,
      ),
    );
  }

  void _onAvailableKgChanged(
    AvailableKgChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(availableKgGetter: () => event.kg.toDouble()));
  }

  void _onCapacityUnitChanged(
    CapacityUnitChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    switch (event.unit) {
      case CapacityUnit.suitcase23kg:
      case CapacityUnit.suitcase32kg:
        emit(
          state.copyWith(
            capacityUnit: event.unit,
            availableKgGetter: () => event.unit.maxKg,
          ),
        );
      case CapacityUnit.kgFree:
        // « Kg libre » : capacité illimitée, vendue au kilo. availableKg n'a pas
        // de sens ici — le backend exige >= 1 (@DecimalMin 1.0) mais ignore la
        // valeur pour KG_FREE. On garde la valeur courante (ou 1 par défaut)
        // pour rester soumettable sans saisie ET ne pas perdre un kg déjà saisi
        // si l'utilisateur revient en mode « exact ». L'UI ne montre pas de champ.
        emit(
          state.copyWith(
            capacityUnit: event.unit,
            availableKgGetter: () => state.availableKg ?? 1.0,
          ),
        );
      case CapacityUnit.custom:
        emit(
          state.copyWith(
            capacityUnit: event.unit,
            availableKgGetter: () => state.availableKg ?? 1.0,
          ),
        );
    }
  }

  void _onDescriptionChanged(
    DescriptionChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(description: event.description));
  }

  void _onTransportModeChanged(
    TransportModeChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(transportModeGetter: () => event.mode));
  }

  void _onPickupAddressChanged(
    PickupAddressChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(pickupAddressGetter: () => event.address));
  }

  void _onDeliveryAddressChanged(
    DeliveryAddressChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(deliveryAddressGetter: () => event.address));
  }

  void _onCashAcceptedChanged(
    CashAcceptedChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(cashAccepted: event.accepted));
  }

  void _onMobileMoneyAcceptedChanged(
    MobileMoneyAcceptedChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(mobileMoneyAccepted: event.accepted));
  }

  void _onNegotiableChanged(
    NegotiableChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(negotiable: event.negotiable));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripNegotiableToggled,
        properties: {'enabled': event.negotiable},
      ),
    );
  }

  void _onAcceptedTypesChanged(
    AcceptedTypesChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(acceptedTypes: event.types));
  }

  void _onRejectedTypesChanged(
    RejectedTypesChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(rejectedTypes: event.types));
  }

  void _onFormReset(
    FormResetRequested event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(const AnnouncementFormState());
  }

  void _onPricingModeSet(
    AnnouncementPricingModeSetRequested event,
    Emitter<AnnouncementFormState> emit,
  ) {
    // Trajet modifié, brouillon ou modèle « au kilo » : ses prix par article
    // restent écartés, même avec une grille remplie.
    final excluded = event.mode == PricingMode.kg;
    if (state.gridLoaded) {
      emit(
        state.copyWith(
          itemPricesExcluded: excluded,
          pricingMode: _modeFor(state.gridPreviewItems.isEmpty, excluded),
        ),
      );
      return;
    }
    final wasAlreadyMixed = state.pricingMode == PricingMode.mixed;
    emit(state.copyWith(pricingMode: event.mode, itemPricesExcluded: excluded));
    if (event.mode == PricingMode.mixed && !wasAlreadyMixed) {
      add(const AnnouncementGridPreviewLoadRequested());
    }
  }

  void _onItemPricesToggled(
    AnnouncementItemPricesToggled event,
    Emitter<AnnouncementFormState> emit,
  ) {
    final excluded = !event.included;
    emit(
      state.copyWith(
        itemPricesExcluded: excluded,
        pricingMode: _modeFor(state.gridPreviewItems.isEmpty, excluded),
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripItemPricesToggled,
        properties: {'enabled': event.included},
      ),
    );
  }

  static PricingMode _modeFor(bool gridEmpty, bool excluded) =>
      gridEmpty || excluded ? PricingMode.kg : PricingMode.mixed;

  Future<void> _onGridPreviewLoad(
    AnnouncementGridPreviewLoadRequested event,
    Emitter<AnnouncementFormState> emit,
  ) async {
    if (_priceGridRepository == null) return;
    try {
      final items = await _priceGridRepository.getItems();
      final previewItems = items
          .map(
            (e) => GridPreviewItem(
              id: e.id,
              label: e.label,
              unitPriceDisplay: e.unitPriceDisplay,
              unitPriceNet: e.unitPriceNet,
            ),
          )
          .toList();
      // Une grille remplie publie en MIXED (articles + reste au kilo), sauf
      // si le voyageur l'a écartée de ce trajet ; une grille vide, au kilo.
      emit(
        state.copyWith(
          gridPreviewItems: previewItems,
          gridLoaded: true,
          pricingMode: _modeFor(previewItems.isEmpty, state.itemPricesExcluded),
        ),
      );
    } catch (_) {
      // silence — preview only, non bloquant
    }
  }

  void _onPublishBlockedPayment(
    AnnouncementPublishBlockedPaymentRequested event,
    Emitter<AnnouncementFormState> emit,
  ) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripPublishBlockedPayment,
        properties: {'action': event.action},
      ),
    );
  }

  void _onPricePerKgCleared(
    AnnouncementPricePerKgClearedRequested event,
    Emitter<AnnouncementFormState> emit,
  ) {
    emit(state.copyWith(pricePerKgGetter: () => null));
  }
}
