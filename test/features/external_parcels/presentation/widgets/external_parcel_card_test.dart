import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_fonts.dart';

ExternalParcel _parcel({
  ExternalParcelStatus status = ExternalParcelStatus.arrived,
  String? photoUrl = 'https://cdn.example/p.jpg',
  String category = 'VETEMENTS',
  double weightKg = 12,
}) => ExternalParcel(
  id: 'p1',
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-483920',
  status: status,
  weightKg: weightKg,
  contentCategory: category,
  photoUrl: photoUrl,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  Locale locale = const Locale('fr'),
  double width = 360,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: card),
      ),
    ),
  );
}

void main() {
  // Vraies polices : la police de repli (un carré par caractère) fausserait la
  // mesure des libellés de bouton à 360 dp.
  setUpAll(loadAppFonts);

  testWidgets('montre photo, nature et poids, destinataire, badge et étape, '
      'sans aucun montant', (tester) async {
    await _pump(
      tester,
      ExternalParcelCard(
        parcel: _parcel(status: ExternalParcelStatus.withTraveler),
        busy: false,
      ),
    );
    expect(find.byType(CachedNetworkImage), findsOneWidget);
    expect(find.text('Vêtements & tissus · 12 kg'), findsOneWidget);
    expect(find.text('Moussa Ba'), findsOneWidget);
    expect(find.byType(ExternalBadge), findsOneWidget);
    expect(find.text('Hors Yadony'), findsOneWidget);
    expect(find.text('Remis au voyageur'), findsOneWidget);
    expect(find.text('N° DON-HY-483920'), findsOneWidget);
    expect(find.textContaining('€'), findsNothing);
    expect(find.textContaining('FCFA'), findsNothing);
  });

  testWidgets('showBadge: false → pas de pastille « Hors Yadony », l\'étape '
      'reste', (tester) async {
    await _pump(
      tester,
      ExternalParcelCard(
        parcel: _parcel(status: ExternalParcelStatus.withTraveler),
        showBadge: false,
        busy: false,
      ),
    );
    expect(find.byType(ExternalBadge), findsNothing);
    expect(find.text('Hors Yadony'), findsNothing);
    expect(find.text('Remis au voyageur'), findsOneWidget);
    expect(find.text('Moussa Ba'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('showBadge vaut true par défaut', () {
    expect(
      ExternalParcelCard(parcel: _parcel(), busy: false).showBadge,
      isTrue,
    );
  });

  testWidgets('poids décimal et nature libre', (tester) async {
    await _pump(
      tester,
      ExternalParcelCard(
        parcel: _parcel(category: 'Tissus', weightKg: 4.5),
        busy: false,
      ),
    );
    // Séparateur décimal de la langue, comme Mes colis.
    expect(find.text('Tissus · 4,5 kg'), findsOneWidget);
  });

  testWidgets('poids décimal en anglais : point, jamais toStringAsFixed', (
    tester,
  ) async {
    await _pump(
      tester,
      ExternalParcelCard(
        parcel: _parcel(category: 'Tissus', weightKg: 4.5),
        busy: false,
      ),
      locale: const Locale('en'),
    );
    expect(find.text('Tissus · 4.5 kg'), findsOneWidget);
  });

  testWidgets('poids entier et deux décimales', (tester) async {
    await _pump(
      tester,
      ExternalParcelCard(parcel: _parcel(category: 'Tissus'), busy: false),
    );
    expect(find.text('Tissus · 12 kg'), findsOneWidget);
    await _pump(
      tester,
      ExternalParcelCard(
        parcel: _parcel(category: 'Tissus', weightKg: 0.25),
        busy: false,
      ),
    );
    expect(find.text('Tissus · 0,25 kg'), findsOneWidget);
  });

  testWidgets('sans photo : un repère à la place, sans erreur', (tester) async {
    await _pump(
      tester,
      ExternalParcelCard(parcel: _parcel(photoUrl: null), busy: false),
    );
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('étapes', () {
    const labels = {
      ExternalParcelStatus.atDepartureStore: 'Enregistré',
      ExternalParcelStatus.withTraveler: 'Remis au voyageur',
      ExternalParcelStatus.arrived: 'Arrivé',
      ExternalParcelStatus.delivered: 'Livré',
      ExternalParcelStatus.returned: "Rendu à l'expéditeur",
      ExternalParcelStatus.cancelled: 'Annulé',
    };
    for (final entry in labels.entries) {
      testWidgets('${entry.key.name} : ${entry.value}', (tester) async {
        await _pump(
          tester,
          ExternalParcelCard(parcel: _parcel(status: entry.key), busy: false),
        );
        expect(find.text(entry.value), findsOneWidget);
      });
    }

    testWidgets('statut inconnu : aucune étape, rien ne casse', (tester) async {
      await _pump(
        tester,
        ExternalParcelCard(
          parcel: _parcel(status: ExternalParcelStatus.unknown),
          busy: false,
        ),
      );
      expect(find.byType(ExternalBadge), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('boutons', () {
    testWidgets('arrivé : « J\'ai livré » et « Prévenir » côte à côte', (
      tester,
    ) async {
      var delivered = 0;
      var notified = 0;
      await _pump(
        tester,
        ExternalParcelCard(
          parcel: _parcel(),
          busy: false,
          onDelivered: () => delivered++,
          onNotify: () => notified++,
        ),
      );
      final deliver = find.byKey(const Key('external-parcel-deliver-p1'));
      final notify = find.byKey(const Key('external-parcel-notify-p1'));
      expect(find.text("J'ai livré"), findsOneWidget);
      expect(find.text('Prévenir'), findsOneWidget);
      expect(
        tester.getCenter(deliver).dy,
        closeTo(tester.getCenter(notify).dy, 0.5),
      );
      await tester.tap(deliver);
      await tester.tap(notify);
      expect(delivered, 1);
      expect(notified, 1);
    });

    testWidgets('onNotify nul : « Prévenir » masqué, « J\'ai livré » reste', (
      tester,
    ) async {
      await _pump(
        tester,
        ExternalParcelCard(parcel: _parcel(), busy: false, onDelivered: () {}),
      );
      expect(find.text("J'ai livré"), findsOneWidget);
      expect(find.text('Prévenir'), findsNothing);
    });

    testWidgets('onDelivered nul : aucun bouton « J\'ai livré »', (
      tester,
    ) async {
      await _pump(
        tester,
        ExternalParcelCard(parcel: _parcel(), busy: false, onNotify: () {}),
      );
      expect(find.text("J'ai livré"), findsNothing);
      expect(find.text('Prévenir'), findsOneWidget);
    });

    for (final status in ExternalParcelStatus.values.where(
      (s) => s != ExternalParcelStatus.arrived,
    )) {
      testWidgets('${status.name} : aucun bouton', (tester) async {
        await _pump(
          tester,
          ExternalParcelCard(
            parcel: _parcel(status: status),
            busy: false,
            onDelivered: () {},
            onNotify: () {},
          ),
        );
        expect(find.byType(DonyButton), findsNothing);
      });
    }

    testWidgets('occupé : les boutons sont éteints, celui de livraison '
        'tourne', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        ExternalParcelCard(
          parcel: _parcel(),
          busy: true,
          onDelivered: () => taps++,
          onNotify: () => taps++,
        ),
      );
      await tester.tap(
        find.byKey(const Key('external-parcel-deliver-p1')),
        warnIfMissed: false,
      );
      await tester.tap(
        find.byKey(const Key('external-parcel-notify-p1')),
        warnIfMissed: false,
      );
      expect(taps, 0);
    });

    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets(
        '${locale.languageCode} à 360 dp : libellés sur une ligne, taille '
        'inchangée, aucun débordement',
        (tester) async {
          await _pump(
            tester,
            ExternalParcelCard(
              parcel: _parcel(),
              busy: false,
              onDelivered: () {},
              onNotify: () {},
            ),
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          final l = AppLocalizations.of(
            tester.element(find.byType(ExternalParcelCard)),
          );
          for (final label in [
            l.externalParcelDelivered,
            l.externalParcelNotify,
          ]) {
            final text = tester.widget<Text>(find.text(label));
            expect(text.maxLines ?? 1, 1);
            final box = tester.renderObject<RenderBox>(find.text(label));
            // Une seule ligne : hauteur d'une ligne de texte de bouton.
            expect(box.size.height, lessThan(24));
          }
          // Aucun libellé rétréci par le FittedBox du bouton : chaque texte
          // garde la hauteur de sa police (même hauteur pour les deux).
          double rendered(String t) {
            final f = find.text(t);
            return (tester.getBottomRight(f) - tester.getTopLeft(f)).dy;
          }

          expect(
            rendered(l.externalParcelDelivered),
            closeTo(rendered(l.externalParcelNotify), 0.5),
            reason: 'libellé rétréci dans ${locale.languageCode}',
          );
          // Pas de FittedBox qui rétrécit : les deux boutons ont même taille.
          final dh = tester.getSize(
            find.byKey(const Key('external-parcel-deliver-p1')),
          );
          final nh = tester.getSize(
            find.byKey(const Key('external-parcel-notify-p1')),
          );
          expect(dh.height, nh.height);
        },
      );
    }
  });

  group('recherche', () {
    testWidgets('met en évidence le nom du destinataire', (tester) async {
      await _pump(
        tester,
        ExternalParcelCard(parcel: _parcel(), busy: false, query: 'mous'),
      );
      expect(_highlighted(tester, 'Moussa Ba'), 'Mous');
    });

    testWidgets('met en évidence le numéro, séparateurs ignorés ou non', (
      tester,
    ) async {
      await _pump(
        tester,
        ExternalParcelCard(parcel: _parcel(), busy: false, query: '4839'),
      );
      expect(_highlighted(tester, 'N° DON-HY-483920'), '4839');
    });

    testWidgets('sans recherche, rien n\'est surligné', (tester) async {
      await _pump(tester, ExternalParcelCard(parcel: _parcel(), busy: false));
      expect(_highlighted(tester, 'Moussa Ba'), isNull);
    });
  });

  testWidgets('tap sur la carte', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      ExternalParcelCard(
        parcel: _parcel(status: ExternalParcelStatus.delivered),
        busy: false,
        onTap: () => taps++,
      ),
    );
    await tester.tap(find.byType(ExternalParcelCard));
    expect(taps, 1);
  });

  testWidgets('badge seul, sans débordement à 360 dp en anglais', (
    tester,
  ) async {
    await _pump(tester, const ExternalBadge(), locale: const Locale('en'));
    expect(find.text('Outside Yadony'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Fragment surligné du texte [full] (rendu en `Text.rich`), `null` si rien
/// n'est surligné.
String? _highlighted(WidgetTester tester, String full) {
  for (final w in tester.widgetList<Text>(find.byType(Text))) {
    final span = w.textSpan;
    if (span == null || span.toPlainText() != full) continue;
    String? found;
    span.visitChildren((s) {
      if (s is TextSpan && s.style?.backgroundColor != null) found = s.text;
      return true;
    });
    return found;
  }
  return null;
}
