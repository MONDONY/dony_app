import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Tous les boutons ont la même forme, donnée par le thème. Un `styleFrom` qui
/// écrit son propre arrondi recrée un bouton différent des autres : ce test le
/// refuse. Seuls `DonyRadius.button` et `DonyRadius.full` sont permis.
void main() {
  final styleFrom = RegExp(
    r'\b(?:Elevated|Filled|Outlined|Text)Button\.styleFrom\(',
  );
  final radius = RegExp(r'circular\(\s*([\w.]+)');
  const allowed = {'DonyRadius.button', 'DonyRadius.full'};

  test("aucun bouton n'écrit son propre arrondi", () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    var calls = 0;
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final call in styleFrom.allMatches(source)) {
        calls++;
        final body = source.substring(call.end, _closing(source, call.end));
        for (final m in radius.allMatches(body)) {
          if (allowed.contains(m.group(1))) continue;
          final line = '\n'.allMatches(source.substring(0, call.start)).length;
          offenders.add('${file.path}:${line + 1} (${m.group(1)})');
        }
      }
    }
    // Garde-fou du garde-fou : un motif cassé ne trouverait plus rien.
    expect(calls, greaterThan(20));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  // Boutons et sélecteurs dessinés sans widget Material : le thème ne les
  // atteint pas, ils doivent donc écrire eux-mêmes la forme commune.
  const handDrawn = {
    'lib/features/matching/presentation/widgets/recipient_contact/recipient_contact.dart':
        ['_ContactButton'],
    'lib/features/matching/presentation/widgets/recipient_contact/recipient_declined_panel.dart':
        ['_PanelButton'],
    'lib/features/matching/presentation/widgets/billet/copy_code_button.dart': [
      '_CopyCodeButtonState',
    ],
    'lib/features/matching/presentation/widgets/traveler_announcement_bottom_sheet.dart':
        ['_SafetyButton'],
    'lib/features/matching/presentation/widgets/bid_detail/amendment_request_sheet.dart':
        ['_StepButton'],
    'lib/features/profile/presentation/widgets/wallet_balance_card.dart': [
      '_RechargeButton',
    ],
    'lib/features/support/presentation/screens/support_ticket_detail_screen.dart':
        ['_WhatsAppAction'],
    'lib/features/tracking/presentation/widgets/suivi_header.dart': [
      '_ModeTab',
    ],
    'lib/features/matching/presentation/widgets/shipment_period_filter_sheet.dart':
        ['_BasisTab'],
    'lib/features/package_request/presentation/screens/sender/create_wizard/steps/step_3_recap_budget.dart':
        ['_Segment'],
  };
  for (final MapEntry(key: path, value: classes) in handDrawn.entries) {
    for (final name in classes) {
      test('$name a la forme des boutons', () {
        final source = File(path).readAsStringSync();
        final start = source.indexOf(
          RegExp('class ${RegExp.escape(name)}(?:<| )'),
        );
        expect(start, isNonNegative, reason: '$name introuvable dans $path');
        final next = source.indexOf(RegExp(r'\nclass '), start);
        final body = source.substring(start, next < 0 ? source.length : next);
        final found = radius.allMatches(body).map((m) => m.group(1)).toSet();
        expect(found, isNotEmpty);
        expect(found.difference(allowed), isEmpty);
      });
    }
  }
}

/// Position de la parenthèse qui ferme l'appel ouvert juste avant [start].
int _closing(String source, int start) {
  var depth = 1;
  var i = start;
  while (i < source.length && depth > 0) {
    if (source[i] == '(') depth++;
    if (source[i] == ')') depth--;
    i++;
  }
  return i;
}
