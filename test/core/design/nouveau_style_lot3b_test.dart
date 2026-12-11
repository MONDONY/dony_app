import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/home_filter_chips_row.dart';
import 'package:dony/features/tracking/bloc/suivi_cubit.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;
import '../../helpers/l10n_test_helpers.dart';

/// Nouveau style, lot 3b : filtres et puces faits à la main à la forme du
/// filtre commun (`DonyChip`), OutlinedButton en bouton secondaire.
void main() {
  final light = AppTheme.light();
  final cs = light.colorScheme;

  Widget app(Widget child, {Locale locale = AppL10n.fr, double width = 360}) =>
      MaterialApp(
        theme: light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      );

  /// Décoration peinte par la pilule sous [chip].
  BoxDecoration pillOf(WidgetTester tester, Finder chip) {
    final box = tester
        .widgetList<AnimatedContainer>(
          find.descendant(of: chip, matching: find.byType(AnimatedContainer)),
        )
        .first;
    return box.decoration! as BoxDecoration;
  }

  group('HomeSmallChip', () {
    for (final selected in [true, false]) {
      testWidgets('${selected ? 'choisi' : 'non choisi'} : fond '
          '${selected ? 'inverseSurface' : 'surfaceContainerHighest'}, sans '
          'contour ni ombre, 44 de haut', (tester) async {
        await tester.pumpWidget(
          app(
            HomeSmallChip(
              key: const Key('chip'),
              label: 'Urgent',
              isActive: selected,
              iconAsset: 'calendar',
              onTap: () {},
            ),
          ),
        );
        final deco = pillOf(tester, find.byKey(const Key('chip')));
        expect(
          deco.color,
          selected ? cs.inverseSurface : cs.surfaceContainerHighest,
        );
        expect(deco.border, isNull);
        expect(deco.boxShadow, isNull);
        expect(deco.borderRadius, BorderRadius.circular(DonyRadius.full));
        final text = tester.widget<Text>(find.text('Urgent'));
        expect(
          text.style?.color,
          selected ? cs.onInverseSurface : cs.onSurface,
        );
        expect(
          tester.getSize(find.byKey(const Key('chip'))).height,
          greaterThanOrEqualTo(kDonyMinTapTarget),
        );
        // La sélection est annoncée, pas seulement colorée.
        expect(
          tester.getSemantics(find.text('Urgent')),
          isSemantics(isSelected: selected, isButton: true),
        );
      });
    }

    testWidgets('contraste élevé : le contour revient sur le non choisi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(
            a11y: const A11yThemeOptions(highContrast: true),
          ),
          home: Scaffold(
            body: AccessibilityScope(
              underlineLinks: false,
              reinforceLabels: false,
              persistentMessages: false,
              confirmImportantActions: false,
              highContrast: true,
              child: HomeSmallChip(
                key: const Key('chip'),
                label: 'Urgent',
                isActive: false,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      expect(pillOf(tester, find.byKey(const Key('chip'))).border, isNotNull);
    });
  });

  group('SuiviModeTabs (_ModeTab)', () {
    testWidgets('actif en bleu nuit, inactif en gris clair, sans contour, '
        '44 de haut', (tester) async {
      await tester.pumpWidget(
        app(
          SuiviModeTabs(
            mode: SuiviMode.valider,
            onDark: false,
            onSelected: (_) {},
          ),
        ),
      );
      final active = pillOf(
        tester,
        find.byKey(const Key('suivi-mode-valider')),
      );
      final idle = pillOf(tester, find.byKey(const Key('suivi-mode-suivre')));
      expect(active.color, cs.inverseSurface);
      expect(idle.color, cs.surfaceContainerHighest);
      expect(active.border, isNull);
      expect(idle.border, isNull);
      expect(idle.borderRadius, BorderRadius.circular(DonyRadius.full));
      for (final key in ['suivi-mode-valider', 'suivi-mode-suivre']) {
        expect(
          tester.getSize(find.byKey(Key(key))).height,
          greaterThanOrEqualTo(kDonyMinTapTarget),
        );
      }
    });

    testWidgets('sur la caméra, l’onglet inactif reste lisible '
        '(voile blanc, texte blanc)', (tester) async {
      await tester.pumpWidget(
        app(
          SuiviModeTabs(
            mode: SuiviMode.valider,
            onDark: true,
            onSelected: (_) {},
          ),
        ),
      );
      final idle = pillOf(tester, find.byKey(const Key('suivi-mode-suivre')));
      expect(idle.color, DonyColors.neutral0.withValues(alpha: 0.16));
    });
  });

  group('outlinedButtonTheme', () {
    test('clair : fond bleu clair, texte bleu, sans contour', () {
      final style = light.outlinedButtonTheme.style!;
      expect(style.side?.resolve({}), BorderSide.none);
      expect(style.backgroundColor?.resolve({}), cs.primaryContainer);
      expect(style.foregroundColor?.resolve({}), cs.primary);
    });

    test('contraste élevé : le contour revient', () {
      final hc = AppTheme.light(
        a11y: const A11yThemeOptions(highContrast: true),
      );
      final side = hc.outlinedButtonTheme.style!.side!.resolve({})!;
      expect(side, isNot(BorderSide.none));
      expect(side.color, hc.colorScheme.primary);
    });

    testWidgets('un OutlinedButton sans style peint le fond bleu clair', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(OutlinedButton(onPressed: () {}, child: const Text('Réessayer'))),
      );
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(OutlinedButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, cs.primaryContainer);
      final shape = material.shape! as OutlinedBorder;
      expect(shape.side, BorderSide.none);
    });
  });

  // Règle « texte des boutons » : à 360 de large, en français et en anglais,
  // chaque libellé tient sur une ligne, à sa taille, sans rien couper.
  group('libellés sur une ligne à 360 dp', () {
    // Vraies polices de l'app : la police de test par défaut donne à chaque
    // lettre la largeur d'un carré et ne mesure rien.
    setUpAll(loadAppFonts);
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('rangée de filtres de l’accueil (${locale.languageCode})', (
        tester,
      ) async {
        if (locale == AppL10n.en) enableEnglish();
        for (final mode in SearchMode.values) {
          await tester.pumpWidget(
            app(
              HomeFilterChipsRow(
                mode: mode,
                filters: const HomeSearchFilters(),
                onUrgentToggle: () {},
                onDateTap: () {},
                onDateClear: () {},
                onRatingTap: () {},
                onRatingClear: () {},
                onCapacityTap: () {},
                onCapacityClear: () {},
                onPriceTap: () {},
                onPriceClear: () {},
                onGpProToggle: () {},
                onSuitcase23Toggle: () {},
                onMaxWeightTap: () {},
                onMaxWeightClear: () {},
                onParcelSizeTap: () {},
                onParcelSizeClear: () {},
                onMatchingMyTripsToggle: () {},
                onMatchingMyTripsBlocked: () {},
              ),
              locale: locale,
            ),
          );
          expect(tester.takeException(), isNull);
          _expectSingleLineLabels(tester, find.byType(HomeSmallChip));
        }
      });

      testWidgets('onglets Valider / Suivre (${locale.languageCode})', (
        tester,
      ) async {
        if (locale == AppL10n.en) enableEnglish();
        await tester.pumpWidget(
          app(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.lg),
              child: SuiviModeTabs(
                mode: SuiviMode.suivre,
                onDark: false,
                onSelected: (_) {},
              ),
            ),
            locale: locale,
          ),
        );
        expect(tester.takeException(), isNull);
        _expectSingleLineLabels(
          tester,
          find.byKey(const Key('suivi-mode-valider')),
        );
        _expectSingleLineLabels(
          tester,
          find.byKey(const Key('suivi-mode-suivre')),
        );
      });
    }
  });
}

/// Aucun libellé sous [chips] ne passe à la ligne, ne déborde ni ne rapetisse
/// (pas de `FittedBox` entre la pilule et son texte).
void _expectSingleLineLabels(WidgetTester tester, Finder chips) {
  // Les libellés seuls : les icônes passent aussi par un RichText.
  final labels = find.descendant(
    of: chips,
    matching: find.byWidgetPredicate((w) => w is Text && w.data != null),
  );
  expect(labels, findsWidgets);
  for (final element in labels.evaluate()) {
    final label = find.byWidget(element.widget);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: label, matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isFalse);
    final lineHeight = paragraph.getFullHeightForCaret(
      const TextPosition(offset: 0),
    );
    expect(
      paragraph.size.height,
      lessThanOrEqualTo(lineHeight * 1.5),
      reason: '« ${(element.widget as Text).data} » sur plusieurs lignes',
    );
    // Jamais rétréci pour rentrer.
    expect(
      find.ancestor(of: label, matching: find.byType(FittedBox)),
      findsNothing,
    );
  }
}
