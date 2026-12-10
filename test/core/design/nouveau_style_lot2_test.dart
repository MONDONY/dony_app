import 'dart:convert';
import 'dart:io';

import 'package:dony/app/widgets/dony_nav_item.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/presentation/widgets/parcel_status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Nouveau style, lot 2 : textes en minuscules, grands titres, barre du bas.
void main() {
  group('textes en minuscules', () {
    // Sigles et marques gardés en capitales, décision du 09/12/2026.
    const allowedCaps = {
      'authLegalTermsLink',
      'authOnboardingLegalTermsLink',
      'shellTermsTitle',
      'requestCreateCguLink',
      'settingsTermsLabel',
      'listingProBadge',
      'profileProBadge',
      'profilePublicProBadge',
      'followProBadge',
      'travelerContactSms',
      'externalParcelShareSms',
      'storeNumberHint',
      'ticketHeaderTagline',
    };

    for (final lang in ['fr', 'en']) {
      test('aucun texte $lang tout en majuscules hors sigles', () {
        final arb =
            jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
                as Map<String, dynamic>;
        final offenders = <String>[];
        arb.forEach((key, value) {
          if (key.startsWith('@') || allowedCaps.contains(key)) return;
          if (value is! String) return;
          final letters = value
              .replaceAll(RegExp(r'\{[a-zA-Z_]+\}'), '')
              .replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
          if (letters.length >= 3 &&
              letters.toUpperCase() == letters &&
              RegExp('[A-Z]{3}').hasMatch(letters)) {
            offenders.add('$key = $value');
          }
        });
        expect(offenders, isEmpty);
      });
    }
  });

  testWidgets('pastille d\'état : minuscules, sans point, 12 en gras', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: ParcelStatusPill(
            badge: (bg: Colors.white, fg: Colors.blue, label: 'Arrivé'),
          ),
        ),
      ),
    );

    final text = tester.widget<Text>(find.text('Arrivé'));
    expect(text.style?.fontSize, 12);
    expect(text.style?.fontWeight, FontWeight.w700);
    final dots = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle,
    );
    expect(dots, findsNothing);
  });

  test('grand titre d\'onglet : Hanken 36 extra-gras, lettres serrées', () {
    expect(DonyTypography.tabTitle.fontSize, 36);
    expect(DonyTypography.tabTitle.fontWeight, FontWeight.w800);
    expect(DonyTypography.tabTitle.fontFamily, DonyTypography.fontDisplay);
    expect(DonyTypography.tabTitle.letterSpacing, lessThan(0));
  });

  test('pastille de l\'onglet actif : 58 × 38', () {
    expect(DonyNavItem.pillWidth, 58);
    expect(DonyNavItem.pillHeight, 38);
  });

  test('étiquettes du thème sans espacement de lettres', () {
    final tt = DonyTypography.textTheme;
    expect(tt.labelMedium?.letterSpacing, isNull);
    expect(tt.labelSmall?.letterSpacing, isNull);
  });
}
