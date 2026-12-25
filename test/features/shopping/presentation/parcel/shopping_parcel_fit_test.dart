import 'package:dony/core/di/injection.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/button_label_fit.dart';
import '../../../../helpers/shopping_parcel_test_helpers.dart';

/// Hauteur gardée sous la barre du haut pour les onglets « Colis » et
/// « Discussion », marges comprises.
const _tabs = 60.0;

/// Barres du système d'un iPhone de 390 × 844.
const _insets = EdgeInsets.only(top: 47, bottom: 34);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async => registerParcelServices());

  tearDown(() => getIt.reset());

  double scrollable(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .maxScrollExtent;

  /// Aucun texte coupé à droite, tronqué, ni mot cassé en deux.
  void expectNothingCut(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    final texts = find.descendant(
      of: find.byType(SingleChildScrollView).first,
      matching: find.byType(RichText),
    );
    expect(texts, findsWidgets);
    for (final element in texts.evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final text = paragraph.text.toPlainText();
      expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      // Libellé d'un bouton : mesuré par `expectDonyButtonLabelsFit`.
      if (element.findAncestorWidgetOfExactType<FittedBox>() != null) continue;
      expect(
        paragraph.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: 'mot coupé : $text',
      );
    }
  }

  group('390 × 844, en français : tout tient sans défiler', () {
    for (final (name, bid) in [
      ('D1, à commander', parcelBid(trackingToken: 'jeton')),
      ('D3, commandé', orderedParcelBid()),
      ('D1 en espèces', parcelBid(paymentMethod: BidPaymentMethod.cash)),
    ]) {
      testWidgets(name, (tester) async {
        await pumpParcelBody(
          tester,
          bid,
          size: const Size(390, 844),
          insets: _insets,
          tabs: _tabs,
          footer: true,
        );
        expectNothingCut(tester);
        expect(scrollable(tester), 0);
      });
    }
  });

  group('360 × 640 : rien de coupé, aucun débordement', () {
    final received = parcelBid(
      status: 'HANDED_OVER',
      confirmationCode: '123456',
      trackingToken: 'jeton',
      shopping: parcelView(
        state: ShoppingState.received,
        orders: [parcelOrder(number: 'ZR48201937')],
        reception: ShoppingReception(
          receivedAt: DateTime(2037, 12, 31),
          weightKg: 1.5,
          conform: true,
        ),
      ),
    );
    final longNames = parcelBid(
      travelerName: 'Mamadou-Abdoulaye Traoré',
      recipientName: 'Aminata-Fatoumata Coulibaly',
      trackingToken: 'jeton',
      shopping: parcelView(
        merchantName: 'Zalando Lounge Privé Outlet',
        merchantCode: null,
      ),
    );
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 1.5]) {
          for (final (name, bid) in [
            ('à commander', parcelBid(trackingToken: 'jeton')),
            ('commandé', orderedParcelBid()),
            ('reçu', received),
            ('noms longs', longNames),
            ('livré', parcelBid(status: 'COMPLETED')),
          ]) {
            testWidgets('$name, ${locale.languageCode}, '
                '${dark ? 'sombre' : 'clair'}, texte × $scale', (tester) async {
              await pumpParcelBody(
                tester,
                bid,
                locale: locale,
                dark: dark,
                textScale: scale,
                size: const Size(360, 640),
                footer: true,
              );
              expectNothingCut(tester);
            });
          }
        }
      }
    }

    testWidgets('pied à 360 : libellés à leur taille normale', (tester) async {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        await pumpParcelBody(
          tester,
          parcelBid(),
          locale: locale,
          size: const Size(360, 640),
          footer: true,
        );
        expectDonyButtonLabelsFit(tester, find.byType(Scaffold));
      }
    });
  });
}
