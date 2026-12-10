import 'package:dony/features/company_stores/data/models/store_hours_model.dart';

/// Corps de `POST /company/stores` et `PUT /company/stores/{id}`.
class StoreRequest {
  const StoreRequest({
    required this.name,
    required this.addressLabel,
    required this.city,
    required this.country,
    required this.lat,
    required this.lng,
    required this.timezone,
    required this.openingHours,
    this.phoneE164,
  });

  final String name;
  final String addressLabel;
  final String city;

  /// Code pays à deux lettres.
  final String country;
  final double lat;
  final double lng;
  final String timezone;
  final StoreHoursModel openingHours;

  /// Facultatif : absent du corps quand il est vide.
  final String? phoneE164;

  Map<String, dynamic> toJson() => {
    'name': name,
    'addressLabel': addressLabel,
    'city': city,
    'country': country,
    'lat': lat,
    'lng': lng,
    if (phoneE164 != null && phoneE164!.isNotEmpty) 'phoneE164': phoneE164,
    'timezone': timezone,
    'openingHours': openingHours.toJson(),
  };
}
