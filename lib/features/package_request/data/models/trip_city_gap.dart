import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:equatable/equatable.dart';

/// Côté du trajet où la ville n'est pas celle de la demande.
enum TripCityGapSide { departure, arrival }

/// La ville qui diffère entre un trajet et une demande de colis : un trajet
/// Paris → Dakar peut porter une demande Paris → Thiès, le colis est alors
/// livré à Dakar et l'expéditeur doit le savoir avant d'accepter.
class TripCityGap extends Equatable {
  const TripCityGap({
    required this.side,
    required this.tripCity,
    required this.requestCity,
  });

  final TripCityGapSide side;
  final String tripCity;
  final String requestCity;

  /// Null si les deux villes sont identiques, si les deux diffèrent ou s'il en
  /// manque une : il n'y a alors rien à signaler.
  static TripCityGap? between({
    required String? tripDeparture,
    required String? tripArrival,
    required String? requestDeparture,
    required String? requestArrival,
  }) {
    if ([
      tripDeparture,
      tripArrival,
      requestDeparture,
      requestArrival,
    ].any((c) => c == null || cityKey(c).isEmpty)) {
      return null;
    }
    final sameDeparture = cityKey(tripDeparture!) == cityKey(requestDeparture!);
    final sameArrival = cityKey(tripArrival!) == cityKey(requestArrival!);
    if (sameDeparture == sameArrival) return null;
    return sameDeparture
        ? TripCityGap(
            side: TripCityGapSide.arrival,
            tripCity: _cityName(tripArrival),
            requestCity: _cityName(requestArrival),
          )
        : TripCityGap(
            side: TripCityGapSide.departure,
            tripCity: _cityName(tripDeparture),
            requestCity: _cityName(requestDeparture),
          );
  }

  @override
  List<Object?> get props => [side, tripCity, requestCity];
}

/// Pays ISO-2 choisis avec les deux villes d'une demande. Null quand la ville
/// n'est pas passée par la liste (saisie par l'assistant, demande ancienne) :
/// le serveur le déduit alors du nom, ce qui trompe pour les homonymes
/// (Saint-Denis, Orléans).
typedef CityCountries = ({String? departure, String? arrival});

const CityCountries kNoCityCountries = (departure: null, arrival: null);

String _cityName(String city) => city.split(',').first.trim();

/// Clé de comparaison d'une ville, la même que le serveur : ce qui précède la
/// virgule, sans espaces autour, en minuscules.
String cityKey(String city) => _cityName(city).toLowerCase();

/// Vrai si [trip] a une ville en commun avec la demande et l'autre dans le même
/// pays. Même règle que le serveur (`CorridorProximity`), qui refuserait
/// l'offre sinon. Pays absents (ancien serveur, ville inconnue) : faux, seuls
/// les trajets aux deux villes identiques sont proposés.
bool isNearbyTrip(
  AnnouncementModel trip, {
  required String departureCity,
  required String arrivalCity,
  required String? departureCountryCode,
  required String? arrivalCountryCode,
}) {
  final from = departureCountryCode?.toUpperCase();
  final to = arrivalCountryCode?.toUpperCase();
  if (from == null ||
      to == null ||
      from == to ||
      trip.departureCountryCode?.toUpperCase() != from ||
      trip.arrivalCountryCode?.toUpperCase() != to) {
    return false;
  }
  return TripCityGap.between(
        tripDeparture: trip.departureCity,
        tripArrival: trip.arrivalCity,
        requestDeparture: departureCity,
        requestArrival: arrivalCity,
      ) !=
      null;
}
