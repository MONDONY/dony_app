import 'package:dony/core/di/injection.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/shopping_parcel_test_helpers.dart';

final _row = find.byKey(const Key('shopping-parcel-dates'));

Finder _step(String name) => find.byKey(Key('shopping-date-$name'));

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async => registerParcelServices());

  tearDown(() => getIt.reset());

  void expectSteps(Map<String, (String, String?)> steps) {
    for (final MapEntry(key: name, value: (label, date)) in steps.entries) {
      expect(
        find.descendant(of: _step(name), matching: find.text(label)),
        findsOneWidget,
        reason: name,
      );
      if (date != null) {
        expect(
          find.descendant(of: _step(name), matching: findPlainText(date)),
          findsOneWidget,
          reason: name,
        );
      }
    }
  }

  testWidgets('D3 : quatre dates sur une rangée, mot pour mot', (tester) async {
    await pumpParcelBody(tester, orderedParcelBid());
    expectSteps({
      'ordered': ('Commandé', '24 déc.'),
      'received': ('Chez Moussa', 'vers le 31'),
      'departure': ('Départ', '5 janv.'),
      'pickup': ('À retirer', 'dès le 6'),
    });
    final tops = {
      for (final name in ['ordered', 'received', 'departure', 'pickup'])
        tester.getTopLeft(_step(name)).dy,
    };
    expect(tops, hasLength(1));
    expect(find.byType(ShoppingTrackLines), findsNothing);
    // Une étape faite, la suivante en cours, lues ainsi.
    expect(
      tester.getSemantics(_step('ordered')),
      isSemantics(label: 'Commandé\n24\u00a0déc.', value: 'Fait'),
    );
  });

  testWidgets('anglais : le mois reste écrit', (tester) async {
    await pumpParcelBody(tester, orderedParcelBid(), locale: AppL10n.en);
    expectSteps({
      'ordered': ('Ordered', 'Dec 24'),
      'received': ("At Moussa's", 'around Dec 31'),
      'departure': ('Departure', 'Jan 5'),
      'pickup': ('Pickup', 'from Jan 6'),
    });
  });

  testWidgets('changement de mois : le mois est écrit', (tester) async {
    await pumpParcelBody(
      tester,
      parcelBid(
        departureDate: DateTime(2038, 1, 31),
        arrivalDate: DateTime(2038, 2),
        shopping: parcelView(
          orders: [parcelOrder()],
          expectedDeliveryDate: DateTime(2038, 1, 3),
        ),
      ),
    );
    expectSteps({
      'received': ('Chez Moussa', 'vers le 3 janv.'),
      'departure': ('Départ', '31 janv.'),
      'pickup': ('À retirer', 'dès le 1 févr.'),
    });
  });

  testWidgets('jamais une date inventée', (tester) async {
    await pumpParcelBody(
      tester,
      parcelBid(
        withArrival: false,
        shopping: parcelView(
          orders: [
            const ShoppingOrder(
              id: 'o',
              orderNumber: 'N',
              amount: 1,
              currency: 'EUR',
            ),
          ],
          expectedDeliveryDate: DateTime.fromMillisecondsSinceEpoch(0),
        ),
      ),
    );
    expectSteps({
      'ordered': ('Commandé', null),
      'received': ('Chez Moussa', 'date à venir'),
      'pickup': ('À retirer', 'après le 5'),
    });
  });

  for (final (status, pickup) in [
    ('HANDED_OVER', 'À retirer'),
    ('IN_TRANSIT', 'À retirer'),
    ('ARRIVED', 'À retirer'),
    ('COMPLETED', 'Retiré'),
    ('DELIVERED', 'Retiré'),
  ]) {
    testWidgets('$status : la rangée suit le colis', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          status: status,
          confirmationCode: '123456',
          shopping: parcelView(orders: [parcelOrder()]),
        ),
      );
      expect(_row, findsOneWidget);
      expectSteps({'pickup': (pickup, null)});
    });
  }

  group('grand texte et noms longs', () {
    /// Aucun mot coupé : chaque ligne d'un texte finit à la fin d'un mot.
    void expectWholeWords(WidgetTester tester, Finder scope) {
      final texts = find.descendant(of: scope, matching: find.byType(RichText));
      expect(texts, findsWidgets);
      for (final element in texts.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        final text = paragraph.text.toPlainText();
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        expect(
          paragraph.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(paragraph.size.width + 0.5),
          reason: 'mot coupé : $text',
        );
      }
    }

    for (final (name, bid, locale, width, scale) in [
      ('D3 à 360', orderedParcelBid(), AppL10n.fr, 360.0, 1.0),
      ('D3 à 360 en anglais', orderedParcelBid(), AppL10n.en, 360.0, 1.0),
      ('texte × 1,5', orderedParcelBid(), AppL10n.fr, 360.0, 1.5),
      ('texte × 1,5 en anglais', orderedParcelBid(), AppL10n.en, 360.0, 1.5),
      (
        'prénom très long',
        parcelBid(
          travelerName: 'Mamadou-Abdoulaye Traoré',
          shopping: parcelView(orders: [parcelOrder()]),
        ),
        AppL10n.fr,
        360.0,
        1.0,
      ),
      (
        'prénom d’un seul tenant',
        parcelBid(
          travelerName: 'Andriamampianina',
          shopping: parcelView(orders: [parcelOrder()]),
        ),
        AppL10n.fr,
        390.0,
        1.0,
      ),
      ('texte × 2', orderedParcelBid(), AppL10n.fr, 360.0, 2.0),
    ]) {
      testWidgets('$name : aucun mot coupé, aucun débordement', (tester) async {
        await pumpParcelBody(
          tester,
          bid,
          locale: locale,
          size: Size(width, 2400),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expectWholeWords(tester, find.byKey(const ValueKey<String>('dates')));
      });
    }

    testWidgets('prénom d’un seul tenant trop large : la liste d’avant', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          travelerName: 'Andriamampianina',
          shopping: parcelView(orders: [parcelOrder()]),
        ),
        size: const Size(360, 1600),
      );
      expect(find.byType(ShoppingTrackLines), findsOneWidget);
      expect(_row, findsNothing);
      expect(find.text('Reçu par Andriamampianina'), findsOneWidget);
    });
  });
}
