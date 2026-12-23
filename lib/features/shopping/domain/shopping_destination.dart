import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingDefaultDeliveryCountry;
import 'package:equatable/equatable.dart';

/// Ville où l'achat en ligne doit arriver, choisie en tête du Shopping
/// (« Livrer à Abidjan »).
class ShoppingDestination extends Equatable {
  const ShoppingDestination({required this.city, this.countryCode});

  /// Nom de la ville, tel que la liste des villes le donne.
  final String city;

  /// Code ISO alpha-2 du pays, nul s'il n'est pas connu.
  final String? countryCode;

  /// Ville du profil, sauf si elle est dans le pays de départ : un expéditeur
  /// de la diaspora habite en France, il n'y fait pas livrer. Nulle sans
  /// ville, ou si son pays n'est pas connu (elle peut être en France).
  static ShoppingDestination? fromProfile({String? city, String? country}) {
    final name = city?.trim() ?? '';
    final code = _iso(country);
    if (name.isEmpty ||
        code == null ||
        code == kShoppingDefaultDeliveryCountry) {
      return null;
    }
    return ShoppingDestination(city: name, countryCode: code);
  }

  Map<String, dynamic> toJson() => {'city': city, 'country': ?countryCode};

  /// Relit [toJson], nul au moindre doute.
  static ShoppingDestination? fromJsonOrNull(Object? json) {
    if (json is! Map) return null;
    final city = json['city'];
    if (city is! String || city.trim().isEmpty) return null;
    final country = json['country'];
    return ShoppingDestination(
      city: city.trim(),
      countryCode: country is String ? _iso(country) : null,
    );
  }

  static String? _iso(String? raw) {
    final code = raw?.trim().toUpperCase();
    return code != null && _iso2.hasMatch(code) ? code : null;
  }

  static final _iso2 = RegExp(r'^[A-Z]{2}$');

  @override
  List<Object?> get props => [city, countryCode];
}
