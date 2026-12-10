import 'package:dony/core/utils/text_search.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';

// Recherche d'un colis hors Yadony dans les listes du voyageur (feuille
// « Colis » du trajet, liste des colis) : filtrage local, sans requête, par
// nom du destinataire, nom de l'expéditeur ou numéro de suivi. Le téléphone
// n'est jamais cherché.

final _spaces = RegExp(r'\s+');

/// Espaces et tirets (trait d'union, tirets typographiques, tiret bas) d'un
/// numéro de suivi : « DON-HY-4839 20 » et « donhy483920 » se valent.
final _trackingSeparators = RegExp(r'[\s\-_‐-―]');

String _key(String text) =>
    normalizeSearch(text.trim()).replaceAll(_spaces, ' ');

String _compactTracking(String text) =>
    normalizeSearch(text).replaceAll(_trackingSeparators, '');

/// Le colis [parcel] répond-il à [query] ? Toujours vrai pour une recherche
/// vide. Sous-chaîne, insensible à la casse et aux accents.
bool externalParcelMatches(ExternalParcel parcel, String query) {
  final q = _key(query);
  if (q.isEmpty) return true;
  if (_key(parcel.recipientName).contains(q)) return true;
  if (_key(parcel.senderName).contains(q)) return true;
  final compactQuery = _compactTracking(q);
  return compactQuery.isNotEmpty &&
      _compactTracking(parcel.trackingNumber).contains(compactQuery);
}

/// Colis de [parcels] qui répondent à [query], dans l'ordre reçu.
List<ExternalParcel> externalParcelsMatching(
  List<ExternalParcel> parcels,
  String query,
) {
  if (_key(query).isEmpty) return parcels;
  return [
    for (final p in parcels)
      if (externalParcelMatches(p, query)) p,
  ];
}
