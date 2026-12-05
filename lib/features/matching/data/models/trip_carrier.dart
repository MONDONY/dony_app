import 'package:equatable/equatable.dart';

/// Voyageur d'un trajet de société (`CarrierView` du back) : la personne de
/// l'équipe qui transporte les colis. Jamais de téléphone.
class TripCarrierModel extends Equatable {
  const TripCarrierModel({required this.id, this.displayName = ''});

  factory TripCarrierModel.fromJson(Map<String, dynamic> json) =>
      TripCarrierModel(
        id: json['id'] as String,
        displayName: (json['displayName'] as String?)?.trim() ?? '',
      );

  final String id;

  /// Prénom et initiale du nom (« Moussa D. »), déjà composé par le back.
  final String displayName;

  /// Initiales de [displayName] (« MD »), `?` sans nom.
  String get initials => initialsOf(displayName);

  Map<String, dynamic> toJson() => {'id': id, 'displayName': displayName};

  @override
  List<Object?> get props => [id, displayName];
}

/// Initiales d'un nom affiché : première lettre des deux premiers mots
/// (« Moussa D. » → « MD », « Awa » → « A »), `?` pour un nom vide. Le `@`
/// d'un pseudo est ignoré.
String initialsOf(String name) {
  final words = name
      .replaceAll('@', '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  return words.take(2).map((w) => w.substring(0, 1).toUpperCase()).join();
}
