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

  Map<String, dynamic> toJson() => _$StoreModelToJson(this);
}
