import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

/// Une annonce en ligne d'une personne trouvée par son nom : un trajet
/// (voyageur) ou une demande d'envoi (auteur).
class PersonListing extends Equatable {
  const PersonListing({
    required this.id,
    required this.departureCity,
    required this.arrivalCity,
    this.date,
  });

  factory PersonListing.fromJson(Map<String, dynamic> json, String dateKey) =>
      PersonListing(
        id: json['id'] as String,
        departureCity: (json['departureCity'] as String?) ?? '',
        arrivalCity: (json['arrivalCity'] as String?) ?? '',
        date: DateTime.tryParse((json[dateKey] as String?) ?? ''),
      );

  final String id;
  final String departureCity;
  final String arrivalCity;

  /// Départ du trajet, ou date souhaitée de la demande (`null` : flexible).
  final DateTime? date;

  @override
  List<Object?> get props => [id, departureCity, arrivalCity, date];
}

/// Une personne trouvée par son nom dans la recherche : un voyageur qui a un
/// trajet en ligne (mode « J'envoie »), ou l'auteur d'une demande d'envoi en
/// ligne (mode « Je voyage »). Jamais de nom complet : `displayName` vaut
/// « Prénom I. ».
class PersonHit extends Equatable {
  const PersonHit({
    required this.id,
    required this.displayName,
    required this.listings,
    required this.listingCount,
    this.username,
    this.avatarUrl,
    this.rating,
    this.ratingCount = 0,
    this.kycVerified = false,
    this.gpPro = false,
  });

  /// `GET /travelers/search` (yadony-back #831).
  factory PersonHit.traveler(Map<String, dynamic> json) => PersonHit(
    id: json['travelerId'] as String,
    displayName: (json['displayName'] as String?) ?? '',
    username: json['username'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
    rating: (json['rating'] as num?)?.toDouble(),
    ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
    kycVerified: json['kycVerified'] as bool? ?? false,
    gpPro: json['gpPro'] as bool? ?? false,
    listingCount: (json['openTripCount'] as num?)?.toInt() ?? 0,
    listings: [
      for (final t in (json['openTrips'] as List? ?? const []))
        PersonListing.fromJson(t as Map<String, dynamic>, 'departureDate'),
    ],
  );

  /// `GET /package-requests/authors/search` (yadony-back #831).
  factory PersonHit.author(Map<String, dynamic> json) => PersonHit(
    id: json['userId'] as String,
    displayName: (json['displayName'] as String?) ?? '',
    username: json['username'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
    rating: (json['rating'] as num?)?.toDouble(),
    ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
    kycVerified: json['kycVerified'] as bool? ?? false,
    listingCount: (json['openRequestCount'] as num?)?.toInt() ?? 0,
    listings: [
      for (final r in (json['openRequests'] as List? ?? const []))
        PersonListing.fromJson(r as Map<String, dynamic>, 'desiredDate'),
    ],
  );

  final String id;
  final String displayName;
  final String? username;
  final String? avatarUrl;
  final double? rating;
  final int ratingCount;
  final bool kycVerified;
  final bool gpPro;

  /// Trajets ou demandes en ligne en tout (les 5 premiers sont dans
  /// [listings]).
  final int listingCount;
  final List<PersonListing> listings;

  @override
  List<Object?> get props => [
    id,
    displayName,
    username,
    avatarUrl,
    rating,
    ratingCount,
    kycVerified,
    gpPro,
    listingCount,
    listings,
  ];
}

/// Recherche d'une personne par son nom (yadony-back #831).
///
/// Rend `null` quand la recherche n'est pas disponible pour ce compte ou ce
/// back : route absente (404, back antérieur), rôle refusé (403 : la
/// recherche des auteurs n'est ouverte qu'aux voyageurs et aux visiteurs),
/// trop de recherches (429). L'écran masque alors la section, sans message.
/// Les autres échecs remontent à l'appelant.
class PeopleSearchRepository {
  const PeopleSearchRepository(this._dio);

  final Dio _dio;

  /// Moins de 2 caractères : le back rend une liste vide sans rien lire ; on
  /// ne l'appelle même pas.
  static const minQueryLength = 2;

  Future<List<PersonHit>?> travelers(String query) =>
      _search('/travelers/search', query, PersonHit.traveler);

  Future<List<PersonHit>?> authors(String query) =>
      _search('/package-requests/authors/search', query, PersonHit.author);

  Future<List<PersonHit>?> _search(
    String path,
    String query,
    PersonHit Function(Map<String, dynamic>) parse,
  ) async {
    final q = query.trim();
    if (q.length < minQueryLength) return const [];
    try {
      final response = await _dio.get<dynamic>(path, queryParameters: {'q': q});
      final data = response.data;
      final results = data is Map ? data['results'] : null;
      return [
        for (final r in (results as List? ?? const []))
          parse(r as Map<String, dynamic>),
      ];
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 403 || status == 429) return null;
      rethrow;
    }
  }
}
