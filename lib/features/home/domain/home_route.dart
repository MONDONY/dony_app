import 'package:equatable/equatable.dart';

/// D'où l'app tient la route habituelle d'une personne.
enum HomeRouteSource { recent, request, alert, trip }

/// Une route orientée (ex. Paris → Abidjan), proposée sur l'accueil.
class HomeRoute extends Equatable {
  const HomeRoute({
    required this.departureCity,
    required this.arrivalCity,
    required this.source,
    this.departureDate,
  });

  final String departureCity;
  final String arrivalCity;
  final HomeRouteSource source;

  /// Jour de départ, seulement pour [HomeRouteSource.trip].
  final DateTime? departureDate;

  /// Même route, dans le même sens ; casse et espaces autour ignorés.
  bool sameCorridor(String departure, String arrival) =>
      _normalize(departureCity) == _normalize(departure) &&
      _normalize(arrivalCity) == _normalize(arrival);

  static String _normalize(String city) => city.trim().toLowerCase();

  @override
  List<Object?> get props => [
    departureCity,
    arrivalCity,
    source,
    departureDate,
  ];
}
