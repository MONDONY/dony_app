import 'package:dony/features/tracking/data/models/scan_method.dart';

class TrackingEventModel {
  final String id;
  final String bidId;
  final String eventType;
  final DateTime scannedAt;
  final double? gpsLat;
  final double? gpsLon;
  final String? gpsLabel;
  final String? photoUrl;

  /// Photo supprimée par le serveur après la livraison (`photoUrl` est alors
  /// `null`). Faux si le back ne renvoie pas le champ.
  final bool photoPurged;
  final DateTime? offlineTimestamp;
  final DateTime createdAt;

  /// Provenance de l'étape, `null` si le back ne la connaît pas.
  final ScanMethod? scanMethod;

  /// Vrai type de l'étape (`step` du back), dont `STORE_ARRIVAL`, que
  /// [eventType] sert en `TRANSIT` aux apps déjà installées. `null` sur un
  /// back antérieur aux magasins.
  final String? step;

  /// Libellé de l'étape déjà traduit par le back (`stepLabel` : « Au
  /// magasin · … », « En route », « Arrivé au magasin · … », « Livré ») :
  /// affiché tel quel, jamais reconstruit par l'app quand il est là.
  final String? serverStepLabel;

  /// Auteur d'une arrivée au magasin, en prénom + initiale (rejeu d'un
  /// `STORE_ARRIVAL` par son auteur), `null` ailleurs.
  final String? actorName;

  /// Magasin de l'étape, quand le back le donne.
  final String? storeName;

  /// Réponse 200 de `POST /tracking/events` : l'étape existait déjà (rejeu
  /// idempotent, rien de créé). Le back répond 201 quand il la crée. Jamais
  /// lu du JSON : posé par [TrackingRepository.postScan].
  final bool replayed;

  /// Type à comparer : [step] s'il est connu, sinon [eventType].
  String get stepType => step ?? eventType;

  const TrackingEventModel({
    required this.id,
    required this.bidId,
    required this.eventType,
    required this.scannedAt,
    this.gpsLat,
    this.gpsLon,
    this.gpsLabel,
    this.photoUrl,
    this.photoPurged = false,
    this.offlineTimestamp,
    required this.createdAt,
    this.scanMethod,
    this.step,
    this.serverStepLabel,
    this.actorName,
    this.storeName,
    this.replayed = false,
  });

  factory TrackingEventModel.fromJson(Map<String, dynamic> json) =>
      TrackingEventModel(
        id: json['id'] as String,
        bidId: json['bidId'] as String,
        eventType: json['eventType'] as String,
        scannedAt: DateTime.parse(json['scannedAt'] as String),
        gpsLat: (json['gpsLat'] as num?)?.toDouble(),
        gpsLon: (json['gpsLon'] as num?)?.toDouble(),
        gpsLabel: json['gpsLabel'] as String?,
        photoUrl: json['photoUrl'] as String?,
        photoPurged: json['photoPurged'] as bool? ?? false,
        offlineTimestamp: json['offlineTimestamp'] == null
            ? null
            : DateTime.parse(json['offlineTimestamp'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        scanMethod: ScanMethod.fromWire(json['scanMethod']),
        step: _text(json['step']),
        serverStepLabel: _text(json['stepLabel']),
        actorName: _text(json['actorName']),
        storeName: _text(json['storeName']),
      );

  /// La même étape, marquée rejouée ([replayed]).
  TrackingEventModel asReplayed() => TrackingEventModel(
    id: id,
    bidId: bidId,
    eventType: eventType,
    scannedAt: scannedAt,
    gpsLat: gpsLat,
    gpsLon: gpsLon,
    gpsLabel: gpsLabel,
    photoUrl: photoUrl,
    photoPurged: photoPurged,
    offlineTimestamp: offlineTimestamp,
    createdAt: createdAt,
    scanMethod: scanMethod,
    step: step,
    serverStepLabel: serverStepLabel,
    actorName: actorName,
    storeName: storeName,
    replayed: true,
  );

  /// Champ facultatif du back : une valeur absente, vide ou d'un type
  /// inattendu vaut `null` au lieu de casser la lecture.
  static String? _text(Object? raw) =>
      raw is String && raw.trim().isNotEmpty ? raw : null;
}
