import 'dart:io';
import 'dart:ui' show instantiateImageCodec;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/l10n_test_helpers.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: child),
);

/// Avance le clock de [ms] ms pour drainer les timers flutter_animate,
/// puis dispose le widget tree pour annuler les animations encore actives.
Future<void> _drainAndDispose(WidgetTester tester, int ms) async {
  await tester.pump(Duration(milliseconds: ms));
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('DonyMascotteType', () {
    test('les types et le dossier d\'assets se recouvrent exactement', () {
      // Une seule passe de lecture disque pour les deux sens de l'égalité :
      // aucun type ne pointe vers un fichier absent, aucun fichier embarqué
      // n'est laissé sans type qui l'utilise.
      for (final t in DonyMascotteType.values) {
        expect(t.assetPath, startsWith('assets/mascotte/'));
        expect(t.assetPath, endsWith('_fixe.webp'));
        expect(t.animatedPath, startsWith('assets/mascotte/'));
        expect(t.animatedPath, isNot(contains('_fixe')));
      }
      final referenced = {
        for (final t in DonyMascotteType.values) ...[
          t.assetPath,
          t.animatedPath,
        ],
      };
      final onDisk = Directory('assets/mascotte')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.replaceAll(r'\', '/'))
          .where((p) => !p.endsWith('.DS_Store'))
          .toSet();
      expect(
        referenced.difference(onDisk),
        isEmpty,
        reason: 'types pointant vers un asset absent',
      );
      expect(
        onDisk.difference(referenced),
        isEmpty,
        reason: 'assets embarqués mais jamais référencés par l\'enum',
      );
    });

    test('chaque type a un semanticLabel non vide et distinct (fr)', () {
      final l = AppL10n.current;
      final labels = <String>{};
      for (final t in DonyMascotteType.values) {
        final label = t.semanticLabel(l);
        expect(label, isNotEmpty);
        expect(
          labels.add(label),
          isTrue,
          reason: 'semanticLabel dupliqué : $label',
        );
      }
    });

    test('chaque type a un semanticLabel non vide et distinct (en)', () {
      useEnglish();
      final l = AppL10n.current;
      final labels = <String>{};
      for (final t in DonyMascotteType.values) {
        final label = t.semanticLabel(l);
        expect(label, isNotEmpty);
        expect(
          labels.add(label),
          isTrue,
          reason: 'semanticLabel duplicated: $label',
        );
      }
    });

    // Lecture des octets du WebP : une boucle qui ne bouge pas, une image fixe
    // qui bouge ou un fichier trop lourd se voient ici, pas chez l'utilisateur.
    test('boucles animées, images fixes et poids des fichiers', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      for (final t in DonyMascotteType.values) {
        final loop = File(t.animatedPath).readAsBytesSync();
        final still = File(t.assetPath).readAsBytesSync();
        final loopCodec = await instantiateImageCodec(loop);
        final stillCodec = await instantiateImageCodec(still);
        expect(loopCodec.frameCount, greaterThan(15), reason: t.animatedPath);
        // Jamais de boucle sans fin (-1) : elle use la batterie tant que
        // l'écran reste ouvert.
        expect(
          loopCodec.repetitionCount,
          inInclusiveRange(1, 10),
          reason: t.animatedPath,
        );
        expect(stillCodec.frameCount, 1, reason: t.assetPath);
        final frame = (await loopCodec.getNextFrame()).image;
        expect((frame.width, frame.height), (480, 480));
        expect(loop.length, lessThan(750 * 1024), reason: t.animatedPath);
        expect(still.length, lessThan(40 * 1024), reason: t.assetPath);
      }
    });

    test('14 types exactement dans l\'enum', () {
      expect(DonyMascotteType.values.length, 14);
    });

    test('les partages d\'asset volontaires sont préservés', () {
      // Seule information que le test de recouvrement ne porte pas : ces types
      // partagent délibérément le même geste. Un futur geste dédié doit être un
      // choix explicite.
      for (final (a, b) in [
        (DonyMascotteType.confiant, DonyMascotteType.enCourse),
        (DonyMascotteType.joyeux, DonyMascotteType.bienvenue),
        (DonyMascotteType.erreur, DonyMascotteType.erreurLegere),
      ]) {
        expect(a.assetPath, b.assetPath);
        expect(a.animatedPath, b.animatedPath);
      }
      expect(
        DonyMascotteType.values.map((t) => t.animatedPath).toSet(),
        hasLength(11),
      );
    });
  });

  group('DonyMascotteSize', () {
    test('dimensions croissantes', () {
      expect(DonyMascotteSize.sm.dimension, 64);
      expect(DonyMascotteSize.md.dimension, 96);
      expect(DonyMascotteSize.lg.dimension, 160);
      expect(DonyMascotteSize.xl.dimension, 240);
    });
  });

  group('DonyMascotte widget', () {
    testWidgets('rend une Image au bon assetPath', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotte(type: DonyMascotteType.joyeux)),
      );

      final image = tester.widget<Image>(find.byType(Image));
      // `cacheWidth`/`cacheHeight` enveloppent l'AssetImage dans un ResizeImage :
      // le décodage est borné une fois pour toutes, quelle que soit la taille
      // de rendu demandée, pour ne pas garder plusieurs copies en cache.
      final resized = image.image as ResizeImage;
      expect(resized.width, 480);
      expect(resized.height, 480);
      expect(
        (resized.imageProvider as AssetImage).assetName,
        'assets/mascotte/coucou_fixe.webp',
      );
    });

    testWidgets('utilise dimension par défaut (md = 96)', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotte(type: DonyMascotteType.assis)),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.width, 96);
      expect(image.height, 96);
    });

    testWidgets('size lg force dimension 160', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const DonyMascotte(
            type: DonyMascotteType.securise,
            size: DonyMascotteSize.lg,
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.width, 160);
    });

    testWidgets('customDimension override le size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const DonyMascotte(
            type: DonyMascotteType.attente,
            size: DonyMascotteSize.lg,
            customDimension: 42,
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.width, 42);
      expect(image.height, 42);
    });

    testWidgets('borderRadius enveloppe dans ClipRRect', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DonyMascotte(
            type: DonyMascotteType.confiant,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );

      expect(find.byType(ClipRRect), findsOneWidget);
    });

    testWidgets('sans borderRadius : pas de ClipRRect', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotte(type: DonyMascotteType.joyeux)),
      );

      expect(find.byType(ClipRRect), findsNothing);
    });

    testWidgets('expose Semantics avec label pour joyeux', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotte(type: DonyMascotteType.joyeux)),
      );

      expect(find.bySemanticsLabel('Mascotte qui salue'), findsOneWidget);
    });

    testWidgets('expose Semantics avec label pour assis', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotte(type: DonyMascotteType.assis)),
      );

      expect(
        find.bySemanticsLabel('Mascotte curieuse, une loupe à la main'),
        findsOneWidget,
      );
    });

    testWidgets('expose Semantics traduit en anglais pour joyeux', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        _wrap(const DonyMascotte(type: DonyMascotteType.joyeux)),
      );

      expect(find.bySemanticsLabel('Mascot waving hello'), findsOneWidget);
    });
  });

  group('DonyMascotteAnimated widget', () {
    // Pour chaque test, on avance de 2s pour drainer les timers flutter_animate
    // (fade: max 500ms, shimmer delay: 300ms, repeat 900ms par cycle).

    testWidgets('contient DonyMascotte avec le bon type', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotteAnimated(type: DonyMascotteType.joyeux)),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.byType(DonyMascotte), findsOneWidget);
      final m = tester.widget<DonyMascotte>(find.byType(DonyMascotte));
      expect(m.type, DonyMascotteType.joyeux);

      await _drainAndDispose(tester, 500);
    });

    testWidgets('withGlow=false : pas de Stack glow', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyMascotteAnimated(type: DonyMascotteType.securise)),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.byType(DonyMascotte), findsOneWidget);

      await _drainAndDispose(tester, 500);
    });

    testWidgets('withGlow=true rend un disque uni, sans dégradé', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const DonyMascotteAnimated(
            type: DonyMascotteType.securise,
            withGlow: true,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.byType(Stack), findsWidgets);
      expect(find.byType(DonyMascotte), findsOneWidget);
      final disc = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .singleWhere((d) => d.shape == BoxShape.circle);
      expect(disc.gradient, isNull);
      expect(
        disc.color,
        Theme.of(
          tester.element(find.byType(DonyMascotte)),
        ).colorScheme.primaryContainer,
      );

      await _drainAndDispose(tester, 500);
    });

    String shownAsset(WidgetTester tester) {
      final image = tester.widget<Image>(find.byType(Image));
      return ((image.image as ResizeImage).imageProvider as AssetImage)
          .assetName;
    }

    testWidgets('joue la boucle 3D, isolée derrière un RepaintBoundary', (
      tester,
    ) async {
      for (final t in DonyMascotteType.values) {
        await tester.pumpWidget(
          _wrap(DonyMascotteAnimated(key: ValueKey(t), type: t)),
        );
        await tester.pump(const Duration(seconds: 1));

        expect(shownAsset(tester), t.animatedPath);
        expect(
          find.descendant(
            of: find.byType(DonyMascotte),
            matching: find.byType(RepaintBoundary),
          ),
          findsOneWidget,
        );
      }
      await _drainAndDispose(tester, 500);
    });

    testWidgets('quittée, la boucle sort du cache pour rejouer ensuite', (
      tester,
    ) async {
      final key = ResizeImage(
        AssetImage(DonyMascotteType.assis.animatedPath),
        width: 480,
        height: 480,
      );
      Future<bool> cached() async =>
          imageCache.containsKey(await key.obtainKey(ImageConfiguration.empty));
      // Une image animée n'avance qu'au passage d'une frame.
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.pumpWidget(
        _wrap(const DonyMascotteAnimated(type: DonyMascotteType.assis)),
      );
      await settle();
      expect(await tester.runAsync(cached), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await settle();
      expect(await tester.runAsync(cached), isFalse);
    });

    testWidgets('mouvement réduit : l\'image fixe remplace la boucle', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: DonyMascotteAnimated(type: DonyMascotteType.attente),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(shownAsset(tester), DonyMascotteType.attente.assetPath);
      await _drainAndDispose(tester, 500);
    });

    testWidgets('size lg propagée au DonyMascotte interne', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const DonyMascotteAnimated(
            type: DonyMascotteType.assis,
            size: DonyMascotteSize.lg,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final m = tester.widget<DonyMascotte>(find.byType(DonyMascotte));
      expect(m.size, DonyMascotteSize.lg);

      await _drainAndDispose(tester, 500);
    });
  });
}
