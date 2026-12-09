import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/search_mode_selector.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/l10n_test_helpers.dart';

const _trajetsKey = Key('search_mode_segment_trips');
const _colisKey = Key('search_mode_segment_colis');
const _compteurKey = Key('mode-other-count');

void main() {
  Widget wrap(Widget child) => MaterialApp(
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );

  testWidgets(
    'les deux segments nomment l\'intention, sur une seule ligne, sans '
    'sous-titre affiché',
    (tester) async {
      await tester.pumpWidget(
        wrap(SearchModeSelector(mode: SearchMode.trips, onChanged: (_) {})),
      );

      expect(find.text('J\'envoie'), findsOneWidget);
      expect(find.text('Je voyage'), findsOneWidget);
      // Le sous-titre prenait une ligne à la liste : il ne reste que dans le
      // libellé sémantique (voir plus bas).
      expect(find.text('Voyageurs disponibles'), findsNothing);
      expect(find.text('Colis à transporter'), findsNothing);
    },
  );

  testWidgets('taper sur le segment inactif notifie le nouveau mode', (
    tester,
  ) async {
    SearchMode? recu;
    await tester.pumpWidget(
      wrap(
        SearchModeSelector(mode: SearchMode.trips, onChanged: (m) => recu = m),
      ),
    );

    await tester.tap(find.byKey(_colisKey));
    await tester.pumpAndSettle();

    expect(recu, SearchMode.parcels);
  });

  testWidgets('taper sur le segment déjà actif ne notifie pas', (tester) async {
    var appels = 0;
    await tester.pumpWidget(
      wrap(
        SearchModeSelector(mode: SearchMode.trips, onChanged: (_) => appels++),
      ),
    );

    await tester.tap(find.byKey(_trajetsKey));
    await tester.pumpAndSettle();

    expect(appels, 0);
  });

  testWidgets(
    'le compteur s\'affiche en pastille sur le segment inactif seulement',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          SearchModeSelector(
            mode: SearchMode.trips,
            onChanged: (_) {},
            otherModeCount: 8,
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(_colisKey),
          matching: find.byKey(_compteurKey),
        ),
        findsOneWidget,
      );
      expect(tester.widget<Text>(find.byKey(_compteurKey)).data, '8');
      expect(
        find.descendant(
          of: find.byKey(_trajetsKey),
          matching: find.byKey(_compteurKey),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('compteur nul ou zéro : aucune pastille, sans clé', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SearchModeSelector(
          mode: SearchMode.trips,
          onChanged: (_) {},
          otherModeCount: 0,
        ),
      ),
    );

    expect(find.byKey(_compteurKey), findsNothing);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('un seul résultat de l\'autre côté : pastille « 1 »', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SearchModeSelector(
          mode: SearchMode.parcels,
          onChanged: (_) {},
          otherModeCount: 1,
        ),
      ),
    );

    expect(tester.widget<Text>(find.byKey(_compteurKey)).data, '1');
    // L'accord au singulier reste dit au lecteur d'écran.
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byKey(_trajetsKey)),
      matchesSemantics(
        label: 'J\'envoie, 1 voyageur disponible',
        isButton: true,
        hasSelectedState: true,
      ),
    );
    handle.dispose();
  });

  testWidgets(
    'le libellé sémantique porte l\'intention et le sous-titre, sans doublon',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          SearchModeSelector(
            mode: SearchMode.trips,
            onChanged: (_) {},
            otherModeCount: 8,
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byKey(_trajetsKey)),
        matchesSemantics(
          label: 'J\'envoie, Voyageurs disponibles',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(_colisKey)),
        matchesSemantics(
          label: 'Je voyage, 8 colis à transporter',
          isButton: true,
          hasSelectedState: true,
        ),
      );

      handle.dispose();
    },
  );

  testWidgets(
    'chaque segment a une zone tactile d\'au moins 44 points de haut',
    (tester) async {
      await tester.pumpWidget(
        wrap(SearchModeSelector(mode: SearchMode.trips, onChanged: (_) {})),
      );

      for (final key in [_trajetsKey, _colisKey]) {
        final size = tester.getSize(
          find.descendant(
            of: find.byKey(key),
            matching: find.byType(GestureDetector),
          ),
        );
        expect(size.height, greaterThanOrEqualTo(44));
      }
    },
  );

  testWidgets(
    'mode parcels : « Je voyage » est actif et le compteur se pose sur l\'autre segment',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          SearchModeSelector(
            mode: SearchMode.parcels,
            onChanged: (_) {},
            otherModeCount: 5,
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byKey(_colisKey)),
        matchesSemantics(
          label: 'Je voyage, Colis à transporter',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(_trajetsKey)),
        matchesSemantics(
          label: 'J\'envoie, 5 voyageurs disponibles',
          isButton: true,
          hasSelectedState: true,
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(_trajetsKey),
          matching: find.byKey(_compteurKey),
        ),
        findsOneWidget,
      );

      handle.dispose();
    },
  );

  testWidgets('le sélecteur prend toute la largeur disponible', (tester) async {
    await tester.pumpWidget(
      wrap(SearchModeSelector(mode: SearchMode.trips, onChanged: (_) {})),
    );

    final largeur = tester.getSize(find.byType(SearchModeSelector)).width;
    final ecran = tester.getSize(find.byType(Scaffold)).width;
    expect(largeur, ecran - 32);
  });

  testWidgets('en anglais : intentions et compteur traduits', (tester) async {
    useEnglish();
    await tester.pumpWidget(
      wrap(
        SearchModeSelector(
          mode: SearchMode.parcels,
          onChanged: (_) {},
          otherModeCount: 2,
        ),
      ),
    );

    expect(find.text("I'm sending"), findsOneWidget);
    expect(find.text("I'm traveling"), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(_compteurKey)).data, '2');
    expect(find.text('Parcels to carry'), findsNothing);
  });

  testWidgets('en anglais : compteur de colis au singulier', (tester) async {
    useEnglish();
    await tester.pumpWidget(
      wrap(
        SearchModeSelector(
          mode: SearchMode.trips,
          onChanged: (_) {},
          otherModeCount: 1,
        ),
      ),
    );

    expect(tester.widget<Text>(find.byKey(_compteurKey)).data, '1');
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byKey(_colisKey)),
      matchesSemantics(
        label: "I'm traveling, 1 parcel to carry",
        isButton: true,
        hasSelectedState: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('chaque segment porte son icône Lucide, teintée selon l\'état', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(SearchModeSelector(mode: SearchMode.trips, onChanged: (_) {})),
    );

    final envoi = find.descendant(
      of: find.byKey(_trajetsKey),
      matching: find.byKey(const Key('search_mode_icon_package')),
    );
    final voyage = find.descendant(
      of: find.byKey(_colisKey),
      matching: find.byKey(const Key('search_mode_icon_plane')),
    );
    expect(envoi, findsOneWidget);
    expect(voyage, findsOneWidget);

    final cs = Theme.of(tester.element(envoi)).colorScheme;
    final iconeEnvoi = tester.widget<DonyIcon>(envoi);
    final iconeVoyage = tester.widget<DonyIcon>(voyage);
    expect(iconeEnvoi.name, 'package');
    expect(iconeVoyage.name, 'plane');
    expect(iconeEnvoi.size, iconeVoyage.size);
    expect(iconeEnvoi.color, cs.onInverseSurface);
    expect(iconeVoyage.color, cs.onSurfaceVariant);
  });

  testWidgets('les icônes, décoratives, n\'entrent pas dans la sémantique', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      wrap(SearchModeSelector(mode: SearchMode.trips, onChanged: (_) {})),
    );

    expect(
      tester.getSemantics(find.byKey(_trajetsKey)),
      matchesSemantics(
        label: 'J\'envoie, Voyageurs disponibles',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );
    handle.dispose();
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('aucun débordement à 320 dp avec textScaler $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SearchModeSelector(
                    mode: SearchMode.trips,
                    onChanged: (_) {},
                    otherModeCount: 128,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(DonyIcon), findsNWidgets(2));
    });
  }

  // Recette « remise et livraison confirmées » (accueil, 360 dp) : « I'm
  // sending a parcel » (136,6 dp pour 118) et « J'envoie un colis » avec la
  // pastille du compteur s'affichaient coupés. Vraies polices de l'app ; le
  // sélecteur le plus étroit est celui de l'en-tête de la feuille de
  // résultats (marges de 20 dp), soit 320 dp de large à 360 dp.
  group('libellés entiers à 360 dp, pastille comprise', () {
    setUpAll(loadAppFonts);

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final mode in SearchMode.values) {
        for (final count in [null, 8, 128]) {
          testWidgets('${locale.languageCode}, mode ${mode.name}, '
              'compteur $count', (tester) async {
            tester.view.physicalSize = const Size(360, 800);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light(),
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.lg,
                    ),
                    child: SearchModeSelector(
                      mode: mode,
                      onChanged: (_) {},
                      otherModeCount: count,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            final l = tester.element(find.byType(SearchModeSelector)).l10n;
            expect(l.localeName, locale.languageCode);
            for (final title in [
              SearchModeSelector.tripsTitle(l),
              SearchModeSelector.parcelsTitle(l),
            ]) {
              final paragraph = tester.renderObject<RenderParagraph>(
                find.text(title),
              );
              expect(paragraph.didExceedMaxLines, isFalse, reason: title);
              // Taille du thème, jamais rétrécie pour faire tenir le texte.
              expect(paragraph.text.style?.fontSize, 14, reason: title);
            }
            if (count != null) {
              expect(find.byKey(_compteurKey), findsOneWidget);
            }
          });
        }
      }
    }
  });
}
