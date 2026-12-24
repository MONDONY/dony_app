/// Trajet à venir du voyageur où un achat resté à quai peut partir.
class ShoppingNextTripOption {
  const ShoppingNextTripOption({
    required this.announcementId,
    required this.departureCity,
    required this.arrivalCity,
    required this.departureDate,
    required this.fits,
    this.remainingKg,
  });

  final String announcementId;
  final String departureCity;
  final String arrivalCity;
  final DateTime departureDate;

  /// Kilos restants, nul au kilo libre.
  final double? remainingKg;

  /// Le colis tient dans la place restante ; faux, le back refuserait l'ajout
  /// (409 `capacity-insufficient`).
  final bool fits;

  /// Nul si le trajet est mal formé (sans identifiant ou sans date) : il est
  /// écarté plutôt que montré à moitié.
  static ShoppingNextTripOption? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['announcementId'];
    final date = DateTime.tryParse('${json['departureDate']}');
    if (id is! String || id.isEmpty || date == null) return null;
    final kg = json['remainingKg'];
    return ShoppingNextTripOption(
      announcementId: id,
      departureCity: json['departureCity'] as String? ?? '',
      arrivalCity: json['arrivalCity'] as String? ?? '',
      departureDate: date,
      remainingKg: kg is num ? kg.toDouble() : null,
      fits: json['fits'] != false,
    );
  }
}

/// Réponse de `GET /bids/{id}/shopping/next-trips`.
class ShoppingNextTrips {
  const ShoppingNextTrips({required this.clientWaits, required this.trips});

  /// Le client a choisi d'attendre : sans ce choix, le back refuse l'ajout.
  final bool clientWaits;

  /// Du plus proche au plus lointain ; vide si rien n'est publié vers la même
  /// ville.
  final List<ShoppingNextTripOption> trips;

  factory ShoppingNextTrips.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const ShoppingNextTrips(clientWaits: false, trips: []);
    }
    final trips = json['trips'];
    return ShoppingNextTrips(
      clientWaits: json['clientWaits'] == true,
      trips: trips is List
          ? [for (final t in trips) ?ShoppingNextTripOption.fromJsonOrNull(t)]
          : const [],
    );
  }
}
