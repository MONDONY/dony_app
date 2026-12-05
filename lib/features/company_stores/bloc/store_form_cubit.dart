import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/store_hours_draft.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/store_timezone.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'store_form_state.dart';

/// Formulaire « Nouveau magasin » / « Modifier le magasin » (maquette 3).
///
/// Tout est vérifié avant l'envoi (nom, adresse placée sur la carte, ville,
/// téléphone, horaires) : un formulaire incomplet n'appelle jamais le back et
/// dit quoi corriger. Le back reste juge (`store-hours-invalid`…).
class StoreFormCubit extends Cubit<StoreFormState> {
  StoreFormCubit(
    this._repository,
    this._analytics, {
    String? storeId,
    StoreModel? initial,
    String defaultCountry = 'FR',
  }) : super(_initialState(storeId, initial, defaultCountry));

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;

  static StoreFormState _initialState(
    String? storeId,
    StoreModel? initial,
    String defaultCountry,
  ) {
    if (initial != null) return _fromStore(initial);
    return StoreFormState(
      status: storeId == null
          ? StoreFormStatus.editing
          : StoreFormStatus.loading,
      storeId: storeId,
      country: defaultCountry.trim().toUpperCase(),
      hours: StoreHoursDraft.initial(),
    );
  }

  static StoreFormState _fromStore(StoreModel store) => StoreFormState(
    status: StoreFormStatus.editing,
    storeId: store.id,
    name: store.name,
    addressText: store.addressLabel,
    addressLabel: store.addressLabel,
    lat: store.lat,
    lng: store.lng,
    city: store.city,
    country: store.country.trim().toUpperCase(),
    phone: store.phoneE164 ?? '',
    hours: StoreHoursDraft.fromModel(store.openingHours),
    originalCountry: store.country.trim().toUpperCase(),
    originalTimezone: store.timezone,
    originalLat: store.lat,
    originalLng: store.lng,
  );

  /// Ouverture par un lien sans le magasin : il est relu dans la liste (le
  /// back n'a pas de lecture d'un seul magasin).
  Future<void> load() async {
    final id = state.storeId;
    if (id == null || state.status == StoreFormStatus.editing) return;
    if (state.status != StoreFormStatus.loading) {
      emit(state.copyWith(status: StoreFormStatus.loading));
    }
    try {
      final stores = await _repository.listStores();
      if (isClosed) return;
      final store = stores.where((s) => s.id == id).firstOrNull;
      emit(
        store == null
            ? state.copyWith(status: StoreFormStatus.notFound)
            : _fromStore(store),
      );
    } on StoresUnavailableException {
      if (!isClosed) emit(state.copyWith(status: StoreFormStatus.unavailable));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: StoreFormStatus.loadFailed,
          error: unwrapDioError(e),
        ),
      );
    }
  }

  void nameChanged(String value) => emit(state.copyWith(name: value));

  /// Texte du champ d'adresse modifié à la main : la position choisie ne
  /// correspond plus, elle est oubliée.
  void addressTextChanged(String value) {
    if (value == state.addressText) return;
    emit(
      state.copyWith(
        addressText: value,
        clearPosition: true,
        clearAddressError: true,
      ),
    );
  }

  /// La suggestion choisie n'a pas pu être placée (hors ligne, serveur) :
  /// l'écran le dit tout de suite, sans attendre « Enregistrer ».
  void addressResolveFailed(Object error) =>
      emit(state.copyWith(addressError: unwrapDioError(error)));

  /// Suggestion choisie : adresse complète, position, ville et pays quand la
  /// suggestion les donne (sinon ceux déjà saisis restent).
  void addressResolved(AddressData data, {required String displayedText}) {
    final city = data.city?.trim();
    final country = data.country?.trim().toUpperCase();
    emit(
      state.copyWith(
        addressText: displayedText,
        addressLabel: data.label.trim(),
        lat: data.lat,
        lng: data.lng,
        clearAddressError: true,
        city: (city == null || city.isEmpty) ? null : city,
        country: (country != null && RegExp(r'^[A-Z]{2}$').hasMatch(country))
            ? country
            : null,
      ),
    );
  }

  void cityChanged(String value) => emit(state.copyWith(city: value));

  void countryChanged(String code) =>
      emit(state.copyWith(country: code.trim().toUpperCase()));

  void phoneChanged(String value) => emit(state.copyWith(phone: value));

  void dayToggled(String day) =>
      emit(state.copyWith(hours: state.hours.toggleDay(day)));

  void sameHoursChanged(bool same) =>
      emit(state.copyWith(hours: state.hours.withSameEveryDay(same)));

  void rangeChanged({String? day, required int index, int? open, int? close}) =>
      emit(
        state.copyWith(
          hours: state.hours.withRange(
            day: day,
            index: index,
            open: open,
            close: close,
          ),
        ),
      );

  void rangeAdded({String? day}) =>
      emit(state.copyWith(hours: state.hours.addRange(day: day)));

  void rangeRemoved({String? day, required int index}) => emit(
    state.copyWith(
      hours: state.hours.removeRange(day: day, index: index),
    ),
  );

  Future<void> submit() async {
    if (state.status != StoreFormStatus.editing) return;
    final invalid = state.invalidFields;
    if (invalid.isNotEmpty) {
      emit(state.copyWith(showErrors: true));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyStoreFormInvalid,
          properties: {'fields': invalid.join(',')},
        ),
      );
      return;
    }
    final mode = state.isEditing ? 'edit' : 'create';
    final request = _request();
    emit(state.copyWith(status: StoreFormStatus.submitting, showErrors: true));
    try {
      final id = state.storeId;
      if (id == null) {
        await _repository.createStore(request);
      } else {
        await _repository.updateStore(id, request);
      }
      if (isClosed) return;
      emit(state.copyWith(status: StoreFormStatus.saved));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyStoreSaved,
          properties: {
            'mode': mode,
            'has_phone': request.phoneE164 != null,
            'open_days': state.hours.openDays.length,
            'max_ranges': state.hours.maxRanges,
          },
        ),
      );
    } on StoresUnavailableException {
      if (!isClosed) emit(state.copyWith(status: StoreFormStatus.unavailable));
    } catch (e) {
      final error = unwrapDioError(e);
      if (!isClosed) {
        emit(state.copyWith(status: StoreFormStatus.editing, error: error));
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyStoreSaveFailed,
          properties: {'mode': mode, 'error_code': error.code ?? 'unknown'},
        ),
      );
    }
  }

  StoreRequest _request() {
    final s = state;
    return StoreRequest(
      name: s.name.trim(),
      addressLabel: s.addressLabel,
      city: s.city.trim(),
      country: s.country,
      lat: s.lat!,
      lng: s.lng!,
      timezone: s.keepsOriginalTimezone
          ? s.originalTimezone!
          : storeTimezoneFor(s.country, s.lat!, s.lng!),
      openingHours: s.hours.toModel(),
      phoneE164: s.phoneE164,
    );
  }
}
