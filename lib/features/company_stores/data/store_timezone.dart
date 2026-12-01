/// Fuseau IANA d'un magasin, exigé par le back (`timezone`) pour dire s'il
/// est ouvert à l'heure du magasin, pas à celle du téléphone.
///
/// Un fuseau par pays du catalogue, aligné sur `UserZones` du back. Les
/// États-Unis et le Canada en ont plusieurs : la longitude du magasin choisit
/// le fuseau (découpage par bandes, juste pour les villes des corridors).
/// Pays inconnu : `Europe/Paris`, le repli du back.
String storeTimezoneFor(String country, double lat, double lng) {
  final code = country.trim().toUpperCase();
  if (code == 'US') return _usZone(lat, lng);
  if (code == 'CA') return _caZone(lng);
  return _zones[code] ?? _fallback;
}

/// Tous les fuseaux que [storeTimezoneFor] peut rendre (test de validité).
Set<String> get storeTimezones => {
  ..._zones.values,
  _fallback,
  'America/New_York',
  'America/Chicago',
  'America/Denver',
  'America/Los_Angeles',
  'America/Anchorage',
  'Pacific/Honolulu',
  'America/Halifax',
  'America/St_Johns',
  'America/Toronto',
  'America/Winnipeg',
  'America/Regina',
  'America/Edmonton',
  'America/Vancouver',
};

const _fallback = 'Europe/Paris';

const _zones = <String, String>{
  // Europe
  'DE': 'Europe/Berlin',
  'AT': 'Europe/Vienna',
  'BE': 'Europe/Brussels',
  'CY': 'Asia/Nicosia',
  'HR': 'Europe/Zagreb',
  'ES': 'Europe/Madrid',
  'EE': 'Europe/Tallinn',
  'FI': 'Europe/Helsinki',
  'FR': 'Europe/Paris',
  'GR': 'Europe/Athens',
  'IE': 'Europe/Dublin',
  'IT': 'Europe/Rome',
  'LV': 'Europe/Riga',
  'LT': 'Europe/Vilnius',
  'LU': 'Europe/Luxembourg',
  'MT': 'Europe/Malta',
  'NL': 'Europe/Amsterdam',
  'PT': 'Europe/Lisbon',
  'GB': 'Europe/London',
  'SK': 'Europe/Bratislava',
  'SI': 'Europe/Ljubljana',
  'CH': 'Europe/Zurich',
  // Afrique de l'Ouest
  'BJ': 'Africa/Porto-Novo',
  'BF': 'Africa/Ouagadougou',
  'CI': 'Africa/Abidjan',
  'GW': 'Africa/Bissau',
  'ML': 'Africa/Bamako',
  'NE': 'Africa/Niamey',
  'SN': 'Africa/Dakar',
  'TG': 'Africa/Lome',
  // Afrique centrale
  'CM': 'Africa/Douala',
  'CF': 'Africa/Bangui',
  'CG': 'Africa/Brazzaville',
  'GA': 'Africa/Libreville',
  'GQ': 'Africa/Malabo',
  'TD': 'Africa/Ndjamena',
};

String _usZone(double lat, double lng) {
  if (lng < -140) return lat > 50 ? 'America/Anchorage' : 'Pacific/Honolulu';
  if (lng < -114.5) return 'America/Los_Angeles';
  if (lng < -101) return 'America/Denver';
  if (lng < -86.5) return 'America/Chicago';
  return 'America/New_York';
}

String _caZone(double lng) {
  if (lng < -120) return 'America/Vancouver';
  if (lng < -110) return 'America/Edmonton';
  if (lng < -101.5) return 'America/Regina';
  if (lng < -89) return 'America/Winnipeg';
  if (lng < -67) return 'America/Toronto';
  if (lng < -59.5) return 'America/Halifax';
  return 'America/St_Johns';
}
