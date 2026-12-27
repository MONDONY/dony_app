import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/features/messaging/presentation/presence_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

ConversationPresence _away(DateTime seen, DateTime now) =>
    ConversationPresence(online: false, lastSeenAt: seen, readAt: now);

void main() {
  final fr = lookupAppLocalizations(const Locale('fr'));
  final en = lookupAppLocalizations(const Locale('en'));
  final noon = DateTime(2026, 12, 27, 12);

  String? ago(Duration d, {AppLocalizations? l}) =>
      presenceLabel(l ?? fr, _away(noon.subtract(d), noon));

  test('rien à montrer sans présence', () {
    expect(presenceLabel(fr, null), isNull);
  });

  test('en ligne', () {
    final online = ConversationPresence(
      online: true,
      lastSeenAt: noon,
      readAt: noon,
    );
    expect(presenceLabel(fr, online), 'En ligne');
    expect(presenceLabel(en, online), 'Online');
  });

  test('textes de la spec, en français et en anglais', () {
    for (final (elapsed, french, english) in [
      (const Duration(minutes: 12), 'Actif il y a 12 min', 'Active 12 min ago'),
      (
        const Duration(minutes: 59, seconds: 59),
        'Actif il y a 59 min',
        'Active 59 min ago',
      ),
      (const Duration(hours: 1), 'Actif il y a 1 h', 'Active 1 h ago'),
      (const Duration(hours: 11), 'Actif il y a 11 h', 'Active 11 h ago'),
      (const Duration(hours: 13), 'Actif hier', 'Active yesterday'),
      (const Duration(days: 4), 'Actif il y a 4 jours', 'Active 4 days ago'),
      (const Duration(days: 30), 'Actif il y a 30 jours', 'Active 30 days ago'),
      (
        const Duration(days: 31),
        "Actif il y a plus d'un mois",
        'Active over a month ago',
      ),
    ]) {
      expect(ago(elapsed), french);
      expect(ago(elapsed, l: en), english);
    }
  });

  test('autour de minuit', () {
    final seen = DateTime(2026, 12, 26, 23, 30);
    expect(
      presenceLabel(fr, _away(seen, DateTime(2026, 12, 27, 0, 15))),
      'Actif il y a 45 min',
    );
    expect(
      presenceLabel(fr, _away(seen, DateTime(2026, 12, 27, 3))),
      'Actif il y a 3 h',
    );
    expect(
      presenceLabel(fr, _away(seen, DateTime(2026, 12, 27, 8))),
      'Actif hier',
    );
  });

  test('changement d’heure : les jours restent justes', () {
    // Nuit de 23 heures à Paris : une différence de dates locales en heures
    // compterait un jour de moins.
    expect(
      presenceLabel(
        fr,
        _away(DateTime(2026, 3, 27, 12), DateTime(2026, 3, 30, 12)),
      ),
      'Actif il y a 3 jours',
    );
  });

  test('dates UTC : comptées dans le fuseau du téléphone', () {
    expect(
      presenceLabel(
        fr,
        _away(noon.subtract(const Duration(days: 4)).toUtc(), noon.toUtc()),
      ),
      'Actif il y a 4 jours',
    );
  });
}
