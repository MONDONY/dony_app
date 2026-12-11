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
        // Une forme rangée dans une variable échapperait à la lecture du rayon.
        if (!file.path.endsWith('app_theme.dart') &&
            RegExp(r'shape: [a-z_]\w*,').hasMatch(body)) {
          offenders.add('${file.path} : forme passée par variable');
        }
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
    'lib/features/home/presentation/widgets/search_mode_selector.dart': [
      'SearchModeSelector',
      '_Segment',
    ],
    'lib/features/home/presentation/widgets/home_filter_chips_row.dart': [
      'HomeSmallChip',
    ],
    'lib/features/tracking/presentation/screens/reception_confirm_screen.dart':
        ['_TabToggle', '_TabItem'],
    'lib/features/package_request/presentation/screens/shared/my_negotiations_screen.dart':
        ['_FilterChip'],
    'lib/features/package_request/presentation/screens/sender/my_package_requests_screen.dart':
        ['_FilterChip'],
    'lib/features/assistant/presentation/widgets/assistant_message_bubble.dart':
        ['_ActionButton'],
    'lib/features/recipients/presentation/widgets/recipient_section.dart': [
      '_PickerButton',
    ],
    'lib/features/recipients/presentation/screens/recipient_edit_screen.dart': [
      '_ContactImportButton',
    ],
    'lib/features/package_request/presentation/widgets/traveler/trip_tile.dart':
        ['_ModifyButton'],
    'lib/features/referral/presentation/widgets/referral_reward_sheets.dart': [
      'ReferralCopyButton',
    ],
  };
  for (final MapEntry(key: path, value: classes) in handDrawn.entries) {
    for (final name in classes) {
      test('$name a la forme des boutons', () {
        final body = _classBody(path, name);
        // Délégué au filtre commun (lot 3b) : DonyChip porte la pilule.
        if (body.contains('DonyChip(')) return;
        final found = radius.allMatches(body).map((m) => m.group(1)).toSet();
        expect(found, isNotEmpty);
        expect(found.difference(allowed), isEmpty);
      });
    }
  }

  // Un filtre ou un onglet actif est bleu marine partout, jamais bleu vif.
  const darkWhenActive = [
    (
      'lib/features/home/presentation/widgets/search_mode_selector.dart',
      '_Segment',
    ),
    (
      'lib/features/home/presentation/widgets/home_filter_chips_row.dart',
      'HomeSmallChip',
    ),
    (
      'lib/features/tracking/presentation/screens/reception_confirm_screen.dart',
      '_TabItem',
    ),
    (
      'lib/features/tracking/presentation/widgets/suivi_header.dart',
      '_ModeTab',
    ),
    (
      'lib/features/matching/presentation/widgets/shipment_period_filter_sheet.dart',
      '_BasisTab',
    ),
    (
      'lib/features/package_request/presentation/screens/shared/my_negotiations_screen.dart',
      '_FilterChip',
    ),
    (
      'lib/features/package_request/presentation/screens/sender/my_package_requests_screen.dart',
      '_FilterChip',
    ),
    (
      'lib/features/package_request/presentation/screens/sender/create_wizard/steps/step_3_recap_budget.dart',
      '_Segment',
    ),
    (
      'lib/features/home/presentation/widgets/search_filter_fields.dart',
      'ContentTypeChip',
    ),
    (
      'lib/features/home/presentation/widgets/search_filter_fields.dart',
      'QuickChip',
    ),
    (
      'lib/features/messaging/presentation/conversation_list_screen.dart',
      '_FilterPill',
    ),
    (
      'lib/features/corridor_alerts/presentation/widgets/corridor_alert_form_sheet.dart',
      '_Pill',
    ),
  ];
  for (final (path, name) in darkWhenActive) {
    test('$name de ${path.split('/').last} : actif en bleu marine', () {
      final body = _classBody(path, name);
      // Délégué au filtre commun (lot 3b) : DonyChip est bleu nuit une fois
      // choisi, son propre test le vérifie.
      if (body.contains('DonyChip(')) return;
      expect(body, contains('cs.inverseSurface'));
      expect(body, contains('cs.onInverseSurface'));
    });
  }

  test('les fenêtres de dialogue ont toutes le même arrondi', () {
    final offenders = <String>[];
    var dialogs = 0;
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final call in RegExp(
        r'(?<![\w.])(?:Alert)?Dialog\(\s',
      ).allMatches(source)) {
        dialogs++;
        final body = source.substring(call.end, _closing(source, call.end));
        // La forme, si elle est écrite, précède le contenu du dialogue.
        final shape = RegExp(
          r'shape: RoundedRectangleBorder\(\s*borderRadius: BorderRadius\.circular\(\s*([\w.]+)',
        ).firstMatch(body);
        if (shape == null || shape.group(1) == 'DonyRadius.card') continue;
        final line = '\n'.allMatches(source.substring(0, call.start)).length;
        offenders.add('${file.path}:${line + 1} (${shape.group(1)})');
      }
    }
    expect(dialogs, greaterThan(5));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  // Décision du propriétaire (08/12/2026) : ce qui représente un trajet garde
  // son dessin, et ce qui l'entoure garde le même arrondi que lui.
  for (final path in [
    'lib/features/matching/presentation/widgets/traveler_card.dart',
    'lib/features/matching/presentation/widgets/trip_card.dart',
    'lib/features/matching/presentation/widgets/billet/trip_billet_card.dart',
    'lib/features/corridor_alerts/presentation/widgets/trip_match_card.dart',
    'lib/features/package_request/presentation/widgets/request_detail/compatible_traveler_card.dart',
    // Même liste que les trajets, sur l'accueil : même arrondi.
    'lib/features/package_request/presentation/widgets/package_request_list_card.dart',
    'lib/features/matching/presentation/screens/trip_poster_screen.dart',
    'lib/features/matching/presentation/screens/announcement_list_screen.dart',
  ]) {
    test(
      '${path.split('/').last} garde l\u2019arrondi des cartes de trajet',
      () {
        final source = File(path).readAsStringSync();
        expect(source, contains('DonyRadius.tripCard'));
        expect(source, isNot(contains('DonyRadius.card')));
      },
    );
  }

  // Le bouton secondaire a un fond bleu clair : posé sur un encadré de la même
  // couleur, il disparaît.
  for (final (path, name) in [
    (
      'lib/features/auth/presentation/screens/auth_method_screen.dart',
      'authMethodGuestSemantics',
    ),
    (
      'lib/features/profile/presentation/screens/faq_screen.dart',
      'faqContactCardTitle',
    ),
  ]) {
    test('encadré de $name : fond neutre sous le bouton secondaire', () {
      final source = File(path).readAsStringSync();
      final at = source.indexOf(name);
      final start = source.lastIndexOf('\nclass ', at);
      final end = source.indexOf('\nclass ', at);
      final body = source.substring(start, end < 0 ? source.length : end);
      expect(body, contains('DonyButtonVariant.secondary'));
      expect(body, isNot(contains('primaryContainer')));
    });
  }
}

/// Corps de la classe [name] du fichier [path].
String _classBody(String path, String name) {
  final source = File(path).readAsStringSync();
  final start = source.indexOf(RegExp('class ${RegExp.escape(name)}(?:<| )'));
  expect(start, isNonNegative, reason: '$name introuvable dans $path');
  final next = source.indexOf(RegExp(r'\nclass '), start);
  return source.substring(start, next < 0 ? source.length : next);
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
