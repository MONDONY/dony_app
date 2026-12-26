import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show ShoppingReceptionAddress;
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/reception_address_input.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ShoppingOptionFormState {
  const ShoppingOptionFormState();
}

final class ShoppingOptionFormIdle extends ShoppingOptionFormState {
  const ShoppingOptionFormIdle();
}

final class ShoppingOptionFormSaving extends ShoppingOptionFormState {
  const ShoppingOptionFormSaving();
}

/// Enregistrée, ou prête à partir avec le trajet pas encore publié.
final class ShoppingOptionFormSaved extends ShoppingOptionFormState {
  const ShoppingOptionFormSaved(this.option);

  final TripShoppingOption option;
}

final class ShoppingOptionFormFailed extends ShoppingOptionFormState {
  const ShoppingOptionFormFailed(this.error);

  final AppException error;
}

/// Feuille « Achats en ligne » : enregistre l'adresse nouvelle dans le carnet,
/// puis l'option du trajet. Sans trajet (publication en cours), l'option est
/// rendue telle quelle : elle part une fois le trajet créé.
///
/// Mesures `shopping_trip_option_saved` (`enabled`, `max_kg`, `source` :
/// `trip` ou `publish`) et `shopping_trip_option_failed` (`error_code`,
/// `source`) : jamais l'adresse ni le nom.
class ShoppingOptionFormCubit extends Cubit<ShoppingOptionFormState> {
  ShoppingOptionFormCubit(this._shopping, this._addresses, this._analytics)
    : super(const ShoppingOptionFormIdle());

  final ShoppingRepository _shopping;
  final PickupAddressRepository _addresses;
  final AnalyticsService _analytics;

  /// Adresse déjà ajoutée au carnet par un essai qui a échoué ensuite : un
  /// nouvel essai de la même saisie ne la crée pas deux fois.
  (ReceptionAddressInput, PickupAddress)? _created;

  Future<void> enable({
    required String? tripId,
    required ReceptionAddressInput address,
    required String recipientName,
    required double maxKg,
    String? phone,
  }) => _run(tripId, () async {
    final saved = switch (address) {
      SavedReceptionAddress(:final address) => address,
      final NewReceptionAddress typed => await _create(typed),
    };
    return TripShoppingOption(
      enabled: true,
      maxKg: maxKg,
      pickupAddressId: saved.id,
      address: ShoppingReceptionAddress(
        label: saved.label,
        street: saved.street,
        extra: saved.floorApartment,
        postalCode: saved.postalCode,
        city: saved.city,
        country: saved.country,
        recipientName: recipientName,
      ),
      recipientName: recipientName,
      phone: phone,
    );
  });

  /// Éteint l'option ; le back garde le réglage.
  Future<void> disable({
    required String? tripId,
    required TripShoppingOption current,
  }) => _run(tripId, () async => current.withEnabled(enabled: false));

  Future<PickupAddress> _create(NewReceptionAddress typed) async {
    final created = _created;
    if (created != null && created.$1 == typed) return created.$2;
    final address = await _addresses.create({
      'label': typed.label,
      'street': typed.street,
      'postalCode': typed.postalCode,
      'city': typed.city,
      'country': typed.country,
      'floorApartment': ?typed.extra,
      'isDefault': false,
    });
    _created = (typed, address);
    return address;
  }

  Future<void> _run(
    String? tripId,
    Future<TripShoppingOption> Function() build,
  ) async {
    if (state is ShoppingOptionFormSaving || state is ShoppingOptionFormSaved) {
      return;
    }
    emit(const ShoppingOptionFormSaving());
    final source = tripId == null ? 'publish' : 'trip';
    try {
      final option = await build();
      final saved = tripId == null
          ? option
          : await _shopping.saveTripOption(tripId, option);
      // Mesuré à la publication, quand l'option part vraiment.
      if (tripId != null) logShoppingOptionSaved(_analytics, saved, source);
      if (!isClosed) emit(ShoppingOptionFormSaved(saved));
    } on Object catch (e) {
      final error = unwrapDioError(e);
      logShoppingOptionFailed(_analytics, error, source);
      if (!isClosed) emit(ShoppingOptionFormFailed(error));
    }
  }
}

void logShoppingOptionSaved(
  AnalyticsService analytics,
  TripShoppingOption option,
  String source,
) => unawaited(
  analytics.logEvent(
    AnalyticsEvents.shoppingTripOptionSaved,
    properties: {
      'enabled': option.enabled,
      if (option.enabled) 'max_kg': ?option.maxKg,
      'source': source,
    },
  ),
);

void logShoppingOptionFailed(
  AnalyticsService analytics,
  AppException error,
  String source,
) => unawaited(
  analytics.logEvent(
    AnalyticsEvents.shoppingTripOptionFailed,
    properties: {'error_code': error.code ?? 'unknown', 'source': source},
  ),
);
