import 'package:json_annotation/json_annotation.dart';

part 'member_activity_model.g.dart';

/// Une étape faite par un membre (`MemberActivityResponse`). Jamais de nom de
/// client, de téléphone ni de montant. `stepLabel` est déjà traduit par le back.
@JsonSerializable()
class MemberActivityModel {
  const MemberActivityModel({
    required this.bidId,
    this.trackingNumber = '',
    this.step = '',
    this.stepLabel = '',
    this.scannedAt,
    this.storeName,
  });

  /// `scannedAt` arrive en UTC sans décalage (`LocalDateTime` du back) :
  /// lu tel quel, `DateTime.parse` le prendrait pour l'heure du téléphone.
  factory MemberActivityModel.fromJson(Map<String, dynamic> json) =>
      _$MemberActivityModelFromJson({
        ...json,
        'scannedAt': _asUtc(json['scannedAt']),
      });

  static final _offset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false);

  static Object? _asUtc(Object? raw) {
    if (raw is! String || raw.isEmpty || _offset.hasMatch(raw)) return raw;
    return '${raw}Z';
  }

  final String bidId;
  @JsonKey(defaultValue: '')
  final String trackingNumber;
  @JsonKey(defaultValue: '')
  final String step;
  @JsonKey(defaultValue: '')
  final String stepLabel;
  final DateTime? scannedAt;
  final String? storeName;

  Map<String, dynamic> toJson() => _$MemberActivityModelToJson(this);
}

/// Une page d'activités (`PageResponse` du back).
class MemberActivityPage {
  const MemberActivityPage({
    required this.content,
    required this.page,
    required this.last,
  });

  factory MemberActivityPage.fromJson(Map<String, dynamic> json) =>
      MemberActivityPage(
        content: (json['content'] as List? ?? const [])
            .map((e) => MemberActivityModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        page: (json['page'] as num?)?.toInt() ?? 0,
        last: json['last'] as bool? ?? true,
      );

  final List<MemberActivityModel> content;
  final int page;
  final bool last;
}
