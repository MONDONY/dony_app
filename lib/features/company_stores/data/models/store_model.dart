import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:json_annotation/json_annotation.dart';

part 'store_model.g.dart';

StoreHoursModel _hoursFromJson(Object? json) => StoreHoursModel.fromJson(json);
Object? _hoursToJson(StoreHoursModel hours) => hours.toJson();

/// Un magasin d'une société (`StoreResponse` du back). Tout champ ajouté
/// plus tard par le back est facultatif ici : un ancien back ne casse rien.
@JsonSerializable()
class StoreModel {
  const StoreModel({
    required this.id,
    required this.name,
    this.addressLabel = '',
    this.city = '',
    this.country = '',
    this.lat = 0,
    this.lng = 0,
    this.timezone = 'UTC',
    this.openingHours = const StoreHoursModel(),
    this.openNow = false,
    this.nextChangeLabel,
    this.phoneE164,
    this.status = 'ACTIVE',
    this.storekeeperCount,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) =>
      _$StoreModelFromJson(json);

  final String id;
  final String name;
  @JsonKey(defaultValue: '')
  final String addressLabel;
  @JsonKey(defaultValue: '')
  final String city;
  @JsonKey(defaultValue: '')
  final String country;
  @JsonKey(defaultValue: 0)
  final double lat;
  @JsonKey(defaultValue: 0)
  final double lng;
  @JsonKey(defaultValue: 'UTC')
  final String timezone;
  @JsonKey(fromJson: _hoursFromJson, toJson: _hoursToJson)
  final StoreHoursModel openingHours;
  @JsonKey(defaultValue: false)
  final bool openNow;

  /// Libellé prêt à afficher venu du back (« Ferme à 19:00 »), absent si le
  /// magasin n'ouvre ni ne ferme jamais.
  final String? nextChangeLabel;
  final String? phoneE164;
  @JsonKey(defaultValue: 'ACTIVE')
  final String status;

  /// Absent du back actuel ; réservé si le back le renvoie un jour.
  final int? storekeeperCount;

  bool get isArchived => status == 'ARCHIVED';

  /// Le même magasin sans son téléphone : le profil public n'en porte jamais.
  StoreModel withoutPhone() => StoreModel(
    id: id,
    name: name,
    addressLabel: addressLabel,
    city: city,
    country: country,
    lat: lat,
    lng: lng,
    timezone: timezone,
    openingHours: openingHours,
    openNow: openNow,
    nextChangeLabel: nextChangeLabel,
    status: status,
    storekeeperCount: storekeeperCount,
  );

  Map<String, dynamic> toJson() => _$StoreModelToJson(this);
}

/// Lit un magasin joint à une réponse d'un autre écran (fiche colis, profil
/// public). Tolérant : absent, illisible ou sans identifiant ni nom donne
/// `null`, et la réponse qui le porte se lit comme avant.
StoreModel? storeFromJson(Object? json) {
  if (json is! Map || json['id'] is! String || json['name'] is! String) {
    return null;
  }
  try {
    return StoreModel.fromJson(json.cast<String, dynamic>());
  } on Object {
    return null;
  }
}

Map<String, dynamic>? storeToJson(StoreModel? store) => store?.toJson();

/// Lit une liste de magasins en écartant ceux qui sont illisibles ; tout ce
/// qui n'est pas une liste donne une liste vide.
List<StoreModel> storesFromJson(Object? json) => json is List
    ? [for (final raw in json) ?storeFromJson(raw)]
    : const <StoreModel>[];
