import 'dart:math' as math;

import 'package:dony/core/utils/text_search.dart';
import 'package:dony/features/matching/data/models/address_data.dart';

/// Clé de comparaison d'une ville : partie avant la première virgule, sans
/// casse ni accents, ponctuation ramenée à des espaces
/// (« Saint-Denis, France » devient « saint denis »).
String tripCityKey(String? city) {
  final head = (city ?? '').split(',').first;
  return normalizeSearch(head).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Deux noms de ville désignent le même endroit : clés égales, ou l'une
/// contient l'autre en mots entiers (« Paris » et « Paris 8e arrondissement »).
/// Une clé vide ne correspond à rien.
bool sameTripCity(String? a, String? b) {
  final ka = tripCityKey(a);
  final kb = tripCityKey(b);
  if (ka.isEmpty || kb.isEmpty) return false;
  if (ka == kb) return true;
  return ' $ka '.contains(' $kb ') || ' $kb '.contains(' $ka ');
}

/// L'adresse est dans [city]. Sans ville connue pour l'adresse (position GPS,
/// anciens trajets), le libellé est cherché en mots entiers. [city] vide :
/// aucun jugement possible, l'adresse est gardée.
bool addressMatchesCity(AddressData address, String? city) {
  final key = tripCityKey(city);
  if (key.isEmpty) return true;
  final own = address.city;
  if (own != null && own.trim().isNotEmpty) return sameTripCity(own, city);
  final label = normalizeSearch(
    address.label,
  ).replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  return ' $label '.contains(' $key ');
}

/// Clé de comparaison d'un libellé d'adresse (sans casse, accents ni
/// ponctuation superflue).
String tripAddressLabelKey(String label) =>
    normalizeSearch(label).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Distance en mètres entre deux points (haversine).
double distanceInMeters(double lat1, double lng1, double lat2, double lng2) {
  const earth = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * earth * math.asin(math.min(1, math.sqrt(a)));
}

/// Deux adresses désignent le même lieu : même libellé, ou moins de
/// [thresholdMeters] d'écart. Une position (0, 0) est une position inconnue :
/// seul le libellé compte alors.
bool sameTripPlace(
  AddressData a,
  AddressData b, {
  double thresholdMeters = 50,
}) {
  if (tripAddressLabelKey(a.label) == tripAddressLabelKey(b.label)) {
    return true;
  }
  final unknownA = a.lat == 0 && a.lng == 0;
  final unknownB = b.lat == 0 && b.lng == 0;
  if (unknownA || unknownB) return false;
  return distanceInMeters(a.lat, a.lng, b.lat, b.lng) < thresholdMeters;
}
