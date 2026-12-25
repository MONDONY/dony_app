import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:native_exif/native_exif.dart';

/// Position enregistrée avec une étape : coordonnées et lieu lisible.
class ScanPosition {
  const ScanPosition({required this.lat, required this.lon, this.label});

  final double lat;
  final double lon;

  /// « Rue, ville, pays », `null` si le géocodage inverse a échoué.
  final String? label;

  ScanPosition withLabel(String? label) =>
      ScanPosition(lat: lat, lon: lon, label: label);
}

/// Position du voyageur au moment d'une étape, et son inscription dans les
/// métadonnées EXIF de la photo. Jamais bloquant : sans permission ou sans
/// signal, l'étape part sans position.
class ScanLocator {
  const ScanLocator();

  /// Attente maximale d'un relevé GPS frais. Au-delà (intérieur, batterie
  /// faible), la dernière position connue du téléphone prend le relais
  /// (FLUTTER-D1 : sans limite, l'appareil photo attendait indéfiniment).
  static const fixTimeout = Duration(seconds: 8);

  /// La demande du système a déjà été affichée par un scan depuis l'ouverture
  /// de l'app. Un scan relève la position à la photo puis à l'envoi : sans
  /// cette mémoire, un refus était suivi d'une nouvelle demande à chaque étape.
  static bool _prompted = false;

  @visibleForTesting
  static void resetPrompt() => _prompted = false;

  /// Attente maximale du géocodage inverse, qui passe par le réseau.
  static const labelTimeout = Duration(seconds: 4);

  /// Position actuelle avec son lieu lisible, `null` sans permission ou en
  /// cas d'échec.
  Future<ScanPosition?> capture() async {
    final position = await captureCoordinates();
    if (position == null) return null;
    return resolveLabel(position);
  }

  /// Coordonnées seules, sans réseau : relevé frais borné par [fixTimeout],
  /// sinon dernière position connue, sinon `null`. Peut afficher la demande
  /// d'autorisation du système, une seule fois par ouverture de l'app : à
  /// réserver au scan d'un colis.
  /// « Je pars » et « Je suis arrivé » passent par [quickPositionIfGranted],
  /// qui ne demande jamais rien.
  Future<ScanPosition?> captureCoordinates() async {
    try {
      final permission = _prompted
          ? await Geolocator.checkPermission()
          : await _prompt();
      return await _fix(permission);
    } catch (_) {
      return null;
    }
  }

  Future<LocationPermission> _prompt() {
    _prompted = true;
    return Geolocator.requestPermission();
  }

  /// Comme [captureCoordinates], mais NE DEMANDE JAMAIS l'autorisation :
  /// `null` tant qu'elle n'est pas déjà accordée (en cours d'utilisation ou
  /// toujours). Pour l'envoi silencieux de la position à la reprise de l'app.
  Future<ScanPosition?> captureCoordinatesIfGranted() async {
    try {
      final permission = await Geolocator.checkPermission();
      return await _fix(permission);
    } catch (_) {
      return null;
    }
  }

  /// Dernière position connue du téléphone, instantanée : seulement
  /// `checkPermission` puis `getLastKnownPosition`, jamais de demande ni de
  /// relevé frais. `null` sans autorisation ou sans position mémorisée.
  Future<ScanPosition?> lastKnownCoordinatesIfGranted() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return null;
      }
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      return ScanPosition(lat: position.latitude, lon: position.longitude);
    } catch (_) {
      return null;
    }
  }

  /// L'autorisation de localisation est-elle déjà accordée ? Ne demande rien.
  Future<bool> isPermissionGranted() async {
    try {
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Affiche la demande d'autorisation du système (une fois par installation
  /// côté iOS) et rend `true` si la position est accordée. Ne relève aucune
  /// position : pour le consentement au suivi.
  Future<bool> requestPermission() async {
    try {
      final permission = await Geolocator.requestPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Refus définitif : le système n'affichera plus la demande, seuls les
  /// réglages du téléphone peuvent la lever.
  Future<bool> isPermanentlyDenied() async {
    try {
      return await Geolocator.checkPermission() ==
          LocationPermission.deniedForever;
    } catch (_) {
      return false;
    }
  }

  /// Ouvre les réglages de l'application dans le système.
  Future<void> openSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  Future<ScanPosition?> _fix(LocationPermission permission) async {
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      return null;
    }
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(fixTimeout);
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }
    if (position == null) return null;
    return ScanPosition(lat: position.latitude, lon: position.longitude);
  }

  /// [position] complétée de son lieu lisible ; inchangée si le géocodage
  /// échoue ou dépasse [labelTimeout].
  Future<ScanPosition> resolveLabel(ScanPosition position) async {
    final label = await _resolveLabel(
      position.lat,
      position.lon,
    ).timeout(labelTimeout, onTimeout: () => null);
    return position.withLabel(label);
  }

  Future<String?> _resolveLabel(double lat, double lon) async {
    try {
      final places = await placemarkFromCoordinates(lat, lon);
      if (places.isEmpty) return null;
      return formatPlacemark(places.first);
    } catch (_) {
      return null;
    }
  }

  /// « Rue, ville, région » : trois parties au plus, sans doublon.
  static String? formatPlacemark(Placemark place) {
    final unique = <String>[];
    for (final part in [
      place.street,
      place.locality,
      place.administrativeArea,
      place.country,
    ]) {
      final trimmed = part?.trim();
      if (trimmed == null || trimmed.isEmpty) continue;
      if (!unique.contains(trimmed)) unique.add(trimmed);
    }
    return unique.isEmpty ? null : unique.take(3).join(', ');
  }

  /// Inscrit [position] dans l'EXIF de la photo. Un échec est ignoré : la
  /// position part de toute façon avec l'étape.
  Future<void> writeExif(String path, ScanPosition position) async {
    try {
      final exif = await Exif.fromPath(path);
      // Clés EXIF standard, jamais traduites (i18n-ignore).
      await exif.writeAttributes({
        'GPSLatitude': toExifDms(position.lat.abs()), // i18n-ignore
        'GPSLatitudeRef': position.lat >= 0 ? 'N' : 'S', // i18n-ignore
        'GPSLongitude': toExifDms(position.lon.abs()), // i18n-ignore
        'GPSLongitudeRef': position.lon >= 0 ? 'E' : 'W', // i18n-ignore
      });
      await exif.close();
    } catch (_) {}
  }

  /// Degrés décimaux en rationnels EXIF « d/1,m/1,s/100 ».
  static String toExifDms(double decimal) {
    final deg = decimal.floor();
    final minFull = (decimal - deg) * 60;
    final min = minFull.floor();
    final sec = ((minFull - min) * 60 * 100).round();
    return '$deg/1,$min/1,$sec/100';
  }
}

/// Attente maximale ajoutée à une action du voyageur (« Je pars », « Arrivé »)
/// par la prise de position.
const quickPositionBudget = Duration(seconds: 2);

/// Position pour une action centrale : la dernière position connue d'abord
/// (la position est floutée côté serveur), sinon un relevé frais, le tout
/// borné par [budget]. Ne demande jamais l'autorisation, ne lève jamais ;
/// `null` si rien n'arrive à temps.
Future<ScanPosition?> quickPositionIfGranted(
  ScanLocator locator, {
  Duration budget = quickPositionBudget,
}) async {
  try {
    return await (() async {
      return await locator.lastKnownCoordinatesIfGranted() ??
          await locator.captureCoordinatesIfGranted();
    })().timeout(budget);
  } catch (_) {
    return null;
  }
}
