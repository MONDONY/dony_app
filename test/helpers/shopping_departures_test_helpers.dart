import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';

const abidjan = ShoppingDestination(city: 'Abidjan', countryCode: 'CI');
const dakar = ShoppingDestination(city: 'Dakar', countryCode: 'SN');

/// Trajet Paris → Abidjan de [name].
AnnouncementModel departureTrip(
  String id, {
  String? name,
  DateTime? departure,
  bool acceptsUnverified = true,
  double? pricePerKg = 12,
}) => AnnouncementModel(
  id: id,
  travelerId: 't-$id',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  arrivalCountryCode: 'CI',
  departureDate: departure ?? DateTime(2027, 1, 5),
  availableKg: 12,
  totalKg: 20,
  pricePerKg: pricePerKg,
  pricePerKgDisplay: pricePerKg,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
  traveler: TravelerProfile(
    id: 't-$id',
    displayName: name,
    averageRating: 4.9,
    totalTrips: 12,
    kycVerified: true,
    acceptsUnverified: acceptsUnverified,
  ),
);

/// Moussa, 5 janvier : Zara et Amazon à temps, Shein et Temu trop tard.
ShoppingDeparture moussa({bool acceptsUnverified = true}) => ShoppingDeparture(
  trip: departureTrip(
    'moussa',
    name: 'Moussa D.',
    acceptsUnverified: acceptsUnverified,
  ),
  orderBefore: {
    'zara': DateTime(2026, 12, 27),
    'amazon': DateTime(2026, 12, 29),
  },
  lateMerchants: const ['shein', 'temu', 'other'],
);

/// Fanta, 19 janvier : tout le monde à temps sauf AliExpress.
ShoppingDeparture fanta() => ShoppingDeparture(
  trip: departureTrip(
    'fanta',
    name: 'Fanta S.',
    departure: DateTime(2027, 1, 19),
    pricePerKg: 11,
  ),
  orderBefore: {
    'zara': DateTime(2027, 1, 10),
    'amazon': DateTime(2027, 1, 12),
    'shein': DateTime(2027, 1, 3),
    'temu': DateTime(2026, 12, 23),
    'other': DateTime(2026, 12, 23),
  },
  lateMerchants: const ['aliexpress'],
);

/// Accueil Shopping figé dans [seed] : aucune lecture.
class SeededDeparturesCubit extends ShoppingDeparturesCubit {
  SeededDeparturesCubit(
    ShoppingRepository shopping,
    AnalyticsService analytics, {
    ShoppingDeparturesState seed = const ShoppingDeparturesState(
      status: ShoppingDeparturesStatus.unavailable,
    ),
  }) : super(
         shopping,
         ShoppingDestinationMemory(),
         analytics,
         // Le 22 décembre, jour des dates limites de [moussa] et [fanta].
         clock: () => now,
       ) {
    emit(seed);
  }

  /// Heure de l'accueil, à avancer pour un écran resté ouvert.
  static DateTime now = DateTime.utc(2026, 12, 22, 10);

  int refreshes = 0;

  @override
  Future<void> load({String? profileCity, String? profileCountry}) async {}

  @override
  Future<void> refresh() async => refreshes++;
}
