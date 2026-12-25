import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _messages(String path) {
  final arb = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final e in arb.entries)
      if (!e.key.startsWith('@')) e.key: e.value as String,
  };
}

/// Extrait les paramètres ICU d'un message : les `{nom}` simples — y compris
/// ceux imbriqués dans une branche de pluriel/select — et le nom de variable
/// d'un `{nom, plural, ...}` / `{nom, select, ...}` / `{nom, selectordinal,
/// ...}`.
///
/// Exclusion structurelle (pas une heuristique sur la casse) : le texte
/// d'une branche (`=0{…}`, `zero{…}`, `one{…}`, `few{…}`, `many{…}`,
/// `other{…}`, ou un cas de `select`) n'est jamais un paramètre — seul son
/// contenu est réanalysé pour d'éventuels paramètres imbriqués. Avant cette
/// exclusion structurelle, une branche à un seul mot sans espace
/// (`=0{Rechercher}`) était prise pour un placeholder nommé "Rechercher".
Set<String> _placeholders(String message) {
  final result = <String>{};
  _scanIcuMessage(message, result);
  return result;
}

/// Repère chaque `{...}` de plus haut niveau dans [text] : son contenu est
/// soit `nom`, soit `nom, type, style`. Le nom est ajouté ; si le type est
/// `plural`, `select` ou `selectordinal`, le style est délégué à
/// [_scanIcuBranches] plutôt que traité comme un message ordinaire.
void _scanIcuMessage(String text, Set<String> result) {
  var i = 0;
  while (i < text.length) {
    if (text[i] != '{') {
      i++;
      continue;
    }
    final end = _matchingBrace(text, i);
    if (end == -1) break;
    final body = text.substring(i + 1, end);
    final commaIndex = body.indexOf(',');
    if (commaIndex == -1) {
      final name = body.trim();
      if (RegExp(r'^\w+$').hasMatch(name)) result.add(name);
    } else {
      final name = body.substring(0, commaIndex).trim();
      if (RegExp(r'^\w+$').hasMatch(name)) result.add(name);
      final rest = body.substring(commaIndex + 1);
      final typeMatch = RegExp(
        r'^\s*(plural|select|selectordinal)\s*,(.*)$',
        dotAll: true,
      ).firstMatch(rest);
      if (typeMatch != null) {
        _scanIcuBranches(typeMatch.group(2)!, result);
      } else {
        // Format number/date avec un skeleton : pas de branches à parcourir,
        // mais un skeleton ne contient normalement pas de paramètre imbriqué.
        _scanIcuMessage(rest, result);
      }
    }
    i = end + 1;
  }
}

/// Parcourt une suite de branches `selecteur{message}` (`=0{…}`, `zero{…}`,
/// `one{…}`, `few{…}`, `many{…}`, `other{…}`, ou un cas de `select`). Le
/// sélecteur lui-même n'est jamais un paramètre ; seul le contenu de chaque
/// `{message}` est réanalysé via [_scanIcuMessage] pour ses éventuels
/// paramètres imbriqués.
void _scanIcuBranches(String text, Set<String> result) {
  var i = 0;
  while (i < text.length) {
    if (text[i].trim().isEmpty) {
      i++;
      continue;
    }
    final braceIdx = text.indexOf('{', i);
    if (braceIdx == -1) break;
    final end = _matchingBrace(text, braceIdx);
    if (end == -1) break;
    _scanIcuMessage(text.substring(braceIdx + 1, end), result);
    i = end + 1;
  }
}

/// Index de la `}` qui referme la `{` à [openIndex], en tenant compte des
/// accolades imbriquées. `-1` si le message est malformé.
int _matchingBrace(String text, int openIndex) {
  var depth = 0;
  for (var i = openIndex; i < text.length; i++) {
    if (text[i] == '{') depth++;
    if (text[i] == '}') {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

/// Clés dont l'anglais est volontairement identique au français.
/// Toute nouvelle entrée doit être justifiée en commentaire.
const _sameInBothLanguages = <String>{
  'shoppingReserveTotal', // « Total » : même mot dans les deux langues
  'shoppingParcelTabDiscussion', // « Discussion » : même mot dans les deux langues
  'shoppingReserveTransport', // « Transport » : idem
  'shoppingReserveMethodMobileMoney', // « Mobile Money » : nom du moyen
  'shoppingReserveApprox', // « ≈ {amount} » : aucun mot
  'shoppingRequestPayTotal', // « Transport » : même mot dans les deux langues
  'wheelDurationMinutes', // « 45 minutes » : même mot dans les deux langues
  'shoppingStrayPhotosLabel', // « Photos » : même mot dans les deux langues
  'shoppingPriceApprox', // « ≈ {converted} ({original}) » : aucun mot
  'shoppingDateFrom', // « {date}, {city} » : aucun mot
  'homeHubServiceShopping', // « Shopping » : le mot s'emploie tel quel en français
  'homeHubServiceAssistant', // « Assistant » : même mot dans les deux langues
  'tripPublishItemPriceExample', // « {label} · {price} » : article et montant seuls
  'storeParcelsSubtitle', // « {store} · {company} » : deux noms propres
  'storeParcelWeight', // « {weight} kg » : nombre et unité
  'tripWizardCapacityKgValue', // « {kg} kg » : nombre et unité
  'externalParcelTitle', // « {category} · {weight} kg » : nature et poids déjà traduits
  'bidWizardTileWeightAndItems', // « {weight} + {items} » : deux valeurs
  'storeNumberHint', // « DON-… » : format du numéro de colis, sans mot
  'profileSectionGpPro', // « GP PRO » : nom du statut, même mot
  'travelerStatusOptionGpPro', // « GP Pro » : nom du statut, même mot
  'profileTravelerStatusGpPro', // « GP Pro » : nom du statut, même mot
  'profileTravelerStatusGpProNamed', // « GP Pro · {name} » : nom du statut et raison sociale
  'amendmentSheetKgValue', // « +{kg} kg » : signe, nombre et unité
  'amendmentRailMobileMoney', // nom de service
  'amendmentLineMethodMobileMoney', // nom de service
  'amendmentTravelerParcelWeightValue', // « {from} → {to} kg » : même texte
  'requestPosterDateFlexibleValue', // « Flexible » se dit pareil
  'tripPosterTimeRange', // « {departure} → {arrival} » : heures déjà localisées
  'storeHoursLine', // « {days}, {hours} » : jours et heures déjà traduits
  'tripPosterPricePerKgShort', // « {price}/kg » : montant et unité
  'assistantCharCount', // « {count}/500 » : chiffres seuls
  'inquiryAskTileBadge', // « {limit} messages » : même mot en anglais
  'moneyChannelMobileMoney', // nom de service, FLUTTER-P3
  'externalShipmentRoute', // « {from} → {to} » : le trajet, sans mot
  'flightsRouteTitle', // « {origin} → {destination} » : le trajet, sans mot
  'flightsStopsDirect', // « Direct » se dit pareil
  'tripTodoUrgentLabel', // « Urgent » se dit pareil (« À traiter » du trajet)
  'flightsAlertAtMost', // « ≤ {price} » : symbole et montant
  'flightsAlertMaxShort', // « max {price} » : abréviation commune
  'flightsFieldDestination', // « Destination » se dit pareil
  'flightsRouteRoundTrip', // « {origin} ↔ {destination} » : symbole seul
  'flightsDateRange', // « {start} – {end} » : dates déjà localisées
  'flightsTabDirect', // « Direct » se dit pareil
  'flightsVia', // « via {gate} » se dit pareil
  'recipientNotifyRoute', // « (Paris → Dakar) » : seulement le trajet, sans mot
  'walletTopupMmFromValue', // « {operator} ••{last2} » : opérateur et chiffres
  'commonOk', // « OK » se dit pareil
  'assistantTranscriptAssistant', // « Assistant » se dit pareil
  'tripStopsDirect', // « Direct » (vol direct) se dit pareil (FLUTTER-GE)
  'tripLegSheetCurrencyOption', // « {name} ({symbol}) » : sans mot (FLUTTER-HP)
  'tripLegSheetKgSuffix', // « kg » : unité (FLUTTER-HN)
  'tripLegSheetPriceSuffix', // « {currency}/kg » : unité (FLUTTER-HN)
  'moneyItemWeight', // « {weight} kg » : unité (FLUTTER-HV)
  'homeComposerPaymentMobileMoney', // « Mobile money » se dit pareil (FLUTTER-G0)
  'travelerContactWhatsApp', // « WhatsApp » : nom de l'application
  'travelerContactSms', // « SMS » se dit pareil
  'externalParcelShareWhatsApp', // « WhatsApp » : nom de l'application
  'externalParcelShareSms', // « SMS » se dit pareil
  'travelerContactInAppMessage', // « Message » se dit pareil
  'chatEditFieldLabel', // « Message » se dit pareil (FLUTTER-MG)
  'authEmailStepLabel', // « Email » se dit pareil
  'authOnboardingDestinationsEyebrow', // « Destinations » se dit pareil
  'negotiationParcelSheetPhotos', // « Photos » se dit pareil
  'negotiationParcelSheetDescription', // « Description » se dit pareil
  'walletTopupCodeFieldLabel', // « Code » se dit pareil
  'mobileMoneyPayoutReviewOperatorCountry', // « {operator} · {country} » : sans mot
  // Noms propres identiques en français et en anglais.
  'gpProBadgeLabel', // « GP Pro » : nom du badge, identique dans les deux langues
  'gpProScreenTitle', // « GP Pro » : titre de l'écran, nom du badge
  'countryNameFr',
  'countryNameLu',
  'countryNamePt',
  'countryNameCa',
  'countryNameBf',
  'countryNameCi',
  'countryNameMl',
  'countryNameNe',
  'countryNameTg',
  'countryNameCg',
  'countryNameGa',
  'countryZoneEurope',
  'shellTabMessages', // « Messages » se dit pareil
  'shellPlaceholderAdmin', // « Admin » se dit pareil
  'homeFilterChipsDate', // « Date » se dit pareil
  'homeFilterChipsUrgent', // « 🔥 Urgent » se dit pareil
  'tourStepUrgentTitle', // « Urgent » se dit pareil
  'homeFilterFieldsTransport', // « TRANSPORT » se dit pareil
  'homeFilterFieldsDate', // « DATE » se dit pareil
  'tripTransportTrain', // « Train » se dit pareil
  'tripTransportBus', // « Bus » se dit pareil
  'tripTileConditions', // « Conditions » se dit pareil (tuile « Votre trajet »)
  'paymentMethodMobileMoney', // « Mobile money » se dit pareil
  'requestCreateDateFieldLabel', // « Date » se dit pareil
  'requestDetailMessageCta', // « Message » se dit pareil
  'requestDescriptionLabel', // « Description » se dit pareil
  'requestPublicBudget', // « Budget » se dit pareil
  'requestCreatePriceUnitPerKilo', // « {symbol} / kg » : symbole et unité
  'bidWizardKgPrice', // « {price} / kg » : montant et unité
  'requestPosterTileBudget', // « Budget » se dit pareil
  'requestPosterCaptionBudget', // gabarit identique, seuls {price} et {terms} varient
  'requestPublicZonesLabel', // « Zones » se dit pareil
  'requestSearchBudgetLine', // gabarit identique, seul {amount} varie
  'requestMatchingBudgetPerKg', // gabarit identique, seul {amount} varie
  'requestPreviewPhotos', // gabarit identique, seul le pluriel ICU varie
  'requestPreviewPhotosLabel', // « Photos » se dit pareil
  'requestCreateRecapTransport', // « Transport » se dit pareil
  'listingProBadge', // « PRO » se dit pareil
  'listingRowLabelNote', // « Note » se dit pareil
  'listingRowLabelDate', // « Date » se dit pareil
  'bidCreateMobileMoneySubtitle', // « Orange Money, Wave, MTN » : noms de marque
  'suiviRecentScanStepByQr', // gabarit identique, « QR » se dit pareil
  'bidCreateTotalLabel', // « Total » se dit pareil
  'bidCreatePromoBadge', // « Promo » se dit pareil
  'negotiationRoundCounter', // « Round » déjà utilisé tel quel en français
  'negotiationMakeOfferMessageLabel', // « MESSAGE » se dit pareil
  'negotiationPriceBreakdownPromoBadge', // « Promo » se dit pareil
  'negotiationCounterOfferSubtitle', // gabarit identique, « Round » déjà utilisé tel quel en français
  'bidDetailFallbackDestination', // « destination » se dit pareil
  'bidDetailGainMobileMoneyPill', // « Mobile money » se dit pareil
  'bidDetailOptionsTitle', // « Options » se dit pareil (tâche D2)
  'bidDetailMobileMoneyBadge', // « MOBILE MONEY » se dit pareil (tâche D2)
  'bidDetailCashBadge', // « CASH » se dit pareil (tâche D2)
  'bidDetailDescriptionLabel', // « Description » se dit pareil (tâche D2, correction R40)
  'ticketMiniStatCategoryLabel', // « TYPE » se dit pareil (tâche D3)
  'shipmentDestinationFallback', // « destination » se dit pareil (tâche D3, clé dédiée : duplique bidDetailFallbackDestination d'un autre préfixe, R40)
  'tripOwnerArrivalFieldLabel', // « Instructions » se dit pareil (tâche D4)
  'activityRevenueMobileMoney', // « Mobile money » se dit pareil (tâche D5)
  'activityMenuButtonTooltip', // « Menu » se dit pareil (tâche D5)
  'bidCreateMaxWeightLabel', // « max » se dit pareil (vague finale D, I5/M12)
  'currencyNameEur', // « Euro » se dit pareil (tâche E1)
  'paymentSummaryTypeLabel', // « Type » se dit pareil (tâche E1)
  'walletTopupMethodCardSubtitle', // « Via Stripe · Visa, Mastercard » : noms de marques (tâche E3)
  'walletTopupMethodMobileMoneySubtitle', // « Orange Money, Wave, MTN MoMo » : noms de marques (tâche E3)
  'walletTopupBelowMinimum', // « Minimum » se dit pareil (tâche E3)
  'connectOnboardingBenefitTimeTitle', // « 5 minutes » se dit pareil (tâche E4)
  'walletActiveCurrencyBadge', // « active » se dit pareil (vague finale E, mineur 5)
  'chatPreviewPhoto', // « 📷 Photo » se dit pareil (tâche F1)
  'chatUnknownConversationLabel', // « Conversation » se dit pareil (tâche F1)
  'conversationListTitle', // « Messages » se dit pareil (tâche F1)
  'archivedConversationsTitle', // « Archives » se dit pareil (tâche F1)
  'trackingStepTransit', // « Transit » se dit pareil (tâche F2)
  'chatQuotePhoto', // « Photo » se dit pareil (citation d'une photo, FLUTTER-86)
  'receptionConfirmTitle', // « Confirmation » se dit pareil (tâche F3)
  'receptionCodeOptionLabel', // « OPTION »/« CODE » se disent pareil (tâche F3)
  'profileFieldPhotoShort', // « Photo » se dit pareil (tâche G2)
  'profileFieldEmailShort', // « Email » se dit pareil (tâche G2)
  'profileChipEmailVerified', // « Email ✓ » se dit pareil (tâche G2)
  'profileMenuButtonTooltip', // « Menu » se dit pareil (tâche G2)
  'profileFooterVersion', // pied de page déjà en anglais dans le fr d'origine (tâche G2)
  'profileFieldEmailAllCaps', // « EMAIL » se dit pareil (tâche G2)
  'profileLanguageWolof', // « Wolof » se dit pareil (tâche G2)
  'profileLanguageBambara', // « Bambara » se dit pareil (tâche G2)
  'profileLanguageHindi', // « Hindi » se dit pareil (FLUTTER-9Z)
  'profileLanguageYoruba', // « Yoruba » se dit pareil (FLUTTER-9Z)
  'profileLanguageIgbo', // « Igbo » se dit pareil (FLUTTER-9Z)
  'profileLanguageLingala', // « Lingala » se dit pareil (FLUTTER-9Z)
  'profileLanguageSwahili', // « Swahili » se dit pareil (FLUTTER-9Z)
  'profilePublicBadgesSectionLabel', // « BADGES » se dit pareil (tâche G3)
  'settingsThemeAuto', // « Auto » se dit pareil (tâche H1)
  'settingsNotificationsLabel', // « Notifications » se dit pareil (tâche H1)
  'diagnosticsTitle', // « Diagnostics » se dit pareil (tâche H1)
  'securitySectionApplication', // « APPLICATION » se dit pareil (tâche H1)
  'securitySectionSession', // « SESSION » se dit pareil (tâche H1)
  'diagnosticsSectionApplication', // « APPLICATION » se dit pareil (tâche H1)
  'diagnosticsVersionLabel', // « Version » se dit pareil (tâche H1)
  'diagnosticsSectionSupport', // « SUPPORT » se dit pareil (tâche H1)
  'a11yPreviewUrgentLabel', // « Urgent » se dit pareil (tâche H2)
  'notificationSettingsTitle', // « Notifications » se dit pareil (tâche H2)
  'notificationSettingsMessagesLabel', // « Messages » se dit pareil (tâche H2)
  'prefsContactModeMessage', // « Message » se dit pareil (tâche H2)
  'notificationAgeMinutes', // gabarit identique, seul {minutes} varie (tâche H4)
  'notificationAgeHours', // gabarit identique, seul {hours} varie (tâche H4)
  'notificationSheetTitle', // « Notifications » se dit pareil (tâche H4)
  'notificationDetailFallbackTitle', // « Notification » se dit pareil (tâche H4)
  'supportScreenTitle', // « Support » se dit pareil (tâche H4)
  'supportCreateTicketMessageLabel', // « Message » se dit pareil (tâche H4)
  'corridorAlertCardMenuTooltip', // « Options » se dit pareil (tâche I1)
  'corridorAlertNotifyTitle', // « Notifications » se dit pareil (tâche I1)
  'reportDescriptionLabel', // « Description » se dit pareil (tâche I1)
  'reportReasonSpam', // « Spam » se dit pareil (tâche I1)
  'followPushBadge', // « Push » se dit pareil (tâche I2)
  'pickupAddressInstructionsSectionTitle', // « Instructions » se dit pareil (tâche I3)
  'deliveryAddressInstructionsSectionTitle', // « Instructions » se dit pareil (tâche I3)
  'dsUrgent', // « 🔥 Urgent » se dit pareil (tâche J1)
  'feedbackKindBug', // « Bug » se dit pareil
  'feedbackKindSuggestion', // « Suggestion » se dit pareil
  'settingsSectionAssistant', // « ASSISTANT » se dit pareil
  'pendingExitMessages', // « Messages » se dit pareil
  'pendingExitSupport', // « Support » se dit pareil
  'pendingCertifyTotal', // « Total » se dit pareil
  'ratingQueueTripLine', // « {from} → {to} · {date} » : villes et date déjà formatées
  'ratingQueueMeaningTitle', // « {stars} ★  {title} » : nombre et titre déjà traduit
  'ratingQueueDoneStars', // « ★ {stars} » : symbole et nombre
};

void main() {
  final fr = _messages('lib/l10n/app_fr.arb');
  final en = _messages('lib/l10n/app_en.arb');

  test('les deux fichiers ont exactement les mêmes clés', () {
    expect(en.keys.toSet(), fr.keys.toSet());
  });

  test('chaque traduction garde les mêmes paramètres', () {
    for (final key in fr.keys) {
      expect(_placeholders(en[key]!), _placeholders(fr[key]!), reason: key);
    }
  });

  test('aucun texte vide', () {
    for (final entry in [...fr.entries, ...en.entries]) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
    }
  });

  test('aucun tiret cadratin', () {
    for (final entry in [...fr.entries, ...en.entries]) {
      expect(entry.value.contains('—'), isFalse, reason: entry.key);
    }
  });

  test('la marque affichée est Yadony, jamais Dony', () {
    final dony = RegExp(r'(?<![A-Za-z])Dony\b');
    for (final entry in [...fr.entries, ...en.entries]) {
      expect(dony.hasMatch(entry.value), isFalse, reason: entry.key);
    }
  });

  // FLUTTER-CD : l'app passait du « tu » au « vous » d'un écran à l'autre.
  // Ton unique : le vouvoiement. Garde-fou sur les pronoms (les impératifs
  // à la 2e personne du singulier se relisent à la main).
  test('le français vouvoie : aucun pronom de tutoiement', () {
    final tutoiement = RegExp(
      r"(?<![\wÀ-ÿ’'-])(tu|te|ton|ta|tes|toi)(?![\wÀ-ÿ’'])"
      r"|(?<![\wÀ-ÿ’'-])t['’](?=[a-zà-ÿ])|-toi\b|-tu\b",
      caseSensitive: false,
    );
    for (final entry in fr.entries) {
      expect(
        tutoiement.hasMatch(entry.value),
        isFalse,
        reason: '${entry.key} : ${entry.value}',
      );
    }
  });

  test("l'anglais est traduit (pas une copie du français)", () {
    for (final key in fr.keys) {
      if (_sameInBothLanguages.contains(key)) continue;
      expect(en[key], isNot(fr[key]), reason: key);
    }
  });

  group('_placeholders (extraction ICU)', () {
    test('pluriel : le texte des branches n\'est pas un paramètre', () {
      expect(
        _placeholders(
          '{count, plural, =0{aucun} =1{{count} colis} other{{count} colis}}',
        ),
        {'count'},
      );
    });

    test('placeholder simple imbriqué dans du texte', () {
      expect(_placeholders('Bonjour {name}'), {'name'});
    });

    test('select : seule sa variable est un paramètre, jamais ses cas', () {
      expect(
        _placeholders('{gender, select, male{He} female{She} other{They}}'),
        {'gender'},
      );
    });

    test('aucun placeholder dans un texte fixe', () {
      expect(_placeholders('Faire une demande'), isEmpty);
    });

    test('plusieurs paramètres distincts, y compris imbriqués', () {
      expect(
        _placeholders(
          '{first} et {rest, plural, =1{{rest} autre} other{{rest} autres}}',
        ),
        {'first', 'rest'},
      );
    });
  });
}
