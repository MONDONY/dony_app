import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/l10n/l10n.dart';

/// « En ligne », « Actif il y a 12 min », « Actif hier »… ; nul sans présence à
/// montrer. « Actif », jamais « Vu », qui laisserait croire que la personne a
/// lu le message (FLUTTER-EV).
///
/// Plus fin que le profil public, qui reste au jour près.
String? presenceLabel(AppLocalizations l, ConversationPresence? presence) {
  if (presence == null) return null;
  if (presence.online) return l.presenceOnline;
  final seen = presence.lastSeenAt.toLocal();
  final now = presence.readAt.toLocal();
  final elapsed = now.difference(seen);
  if (elapsed.inHours < 1) {
    return l.presenceMinutesAgo(elapsed.inMinutes < 1 ? 1 : elapsed.inMinutes);
  }
  final days = _calendarDaysBetween(seen, now);
  // Juste après minuit, « il y a 3 h » dit mieux que « hier ».
  if (days == 0 || elapsed.inHours < 6) {
    return l.presenceHoursAgo(elapsed.inHours);
  }
  if (days == 1) return l.profilePublicLastSeenYesterday;
  if (days <= 30) return l.profilePublicLastSeenDaysAgo(days);
  return l.profilePublicLastSeenLongAgo;
}

/// En dates UTC construites à la main : un jour de 23 heures, au changement
/// d'heure, compte pour un jour.
int _calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
