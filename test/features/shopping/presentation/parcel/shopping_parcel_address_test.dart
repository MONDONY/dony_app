import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_help.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/button_label_fit.dart';
import '../../../../helpers/shopping_parcel_test_helpers.dart';

final _sheet = find.byType(BottomSheet);
final _card = find.byKey(const Key('shopping-parcel-delivery'));

Finder _inSheet(String text) =>
    find.descendant(of: _sheet, matching: find.text(text));

void main() {
  late List<LoggedEvent> events;
  String? clipboard;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async {
    DonySnackbar.clearDedup();
    clipboard = null;
    events = await registerParcelServices();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    await getIt.reset();
  });

  List<Object?> copied(String property) => [
    for (final (name, properties) in events)
      if (name == AnalyticsEvents.shoppingAddressCopied) properties?[property],
  ];

  /// Le bouton revient à « Tout copier » ou « Copier » après deux secondes.
  Future<void> settleFeedback(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 3));

  group('carte « Livrer chez Moussa » (D1)', () {
    testWidgets('trois lignes, le numéro pour le livreur, deux boutons', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid());
      for (final text in [
        'Livrer chez Moussa',
        'Moussa Diop',
        '12 rue des Lilas, Bâtiment B',
        '75012 Paris, France',
        'Tout copier',
        'Ligne par ligne',
      ]) {
        expect(
          find.descendant(of: _card, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.descendant(
          of: _card,
          matching: find.text(
            '+33 6 00 00 00 57 pour le livreur',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      // Le mode d'emploi est derrière le « ? ».
      expect(find.byType(ShoppingCopyHelp), findsNothing);
      expect(find.text('Afficher le numéro'), findsNothing);
    });

    testWidgets('sans complément ni numéro donné : le numéro du compte se '
        'demande au toucher', (tester) async {
      final bids = MockParcelBidRepository();
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33611111111'),
      );
      await registerParcelServices(bids: bids);
      await pumpParcelBody(
        tester,
        parcelBid(shopping: parcelView(address: parcelAddressBare)),
      );
      expect(find.text('12 rue des Lilas'), findsOneWidget);
      verifyNever(() => bids.getCounterpartyContact(any()));
      await tester.tap(find.text('Afficher le numéro'));
      await tester.pumpAndSettle();
      expect(find.text('+33611111111'), findsOneWidget);
    });

    testWidgets('voyageur qui masque son numéro : le texte, sans erreur', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          travelerPhoneAvailable: false,
          shopping: parcelView(address: parcelAddressBare),
        ),
      );
      expect(
        find.textContaining('Le voyageur ne partage pas son numéro.'),
        findsOneWidget,
      );
    });

    testWidgets('« Tout copier » : l’adresse entière, mesurée sans sa valeur', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid());
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        clipboard,
        'Moussa Diop\n12 rue des Lilas\nBâtiment B\n75012 Paris\nFrance\n'
        '+33 6 00 00 00 57',
      );
      expect(find.text('Adresse complète copiée'), findsOneWidget);
      expect(copied('field'), ['all']);
      expect(copied('surface'), ['card']);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('« ? » : l’aide à la copie, dans une feuille', (tester) async {
      await pumpParcelBody(tester, parcelBid());
      final help = find.byKey(const Key('shopping-parcel-help'));
      expect(tester.getSize(help).shortestSide, greaterThanOrEqualTo(44));
      expect(find.byTooltip("Aide pour copier l'adresse"), findsOneWidget);
      await tester.tap(help);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: _sheet, matching: find.byType(ShoppingCopyHelp)),
        findsOneWidget,
      );
    });

    testWidgets('deux boutons : côte à côte s’ils tiennent, sinon l’un sous '
        'l’autre, jamais rapetissés', (tester) async {
      final all = find.byKey(const Key('shopping-copy-all'));
      final byLine = find.byKey(const Key('shopping-parcel-by-line'));
      for (final (size, locale, scale, side) in [
        (const Size(390, 1600), AppL10n.fr, 1.0, true),
        (const Size(360, 1600), AppL10n.fr, 1.0, true),
        (const Size(360, 1600), AppL10n.en, 1.0, true),
        (const Size(360, 1600), AppL10n.fr, 1.5, false),
      ]) {
        await pumpParcelBody(
          tester,
          parcelBid(),
          size: size,
          locale: locale,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, _card);
        final sameRow =
            tester.getTopLeft(all).dy == tester.getTopLeft(byLine).dy;
        expect(sameRow, side, reason: '$size $locale $scale');
        expect(tester.getSize(all).height, 44);
      }
    });
  });

  group('feuille « Adresse de Moussa » (D2)', () {
    Future<void> openSheet(WidgetTester tester, {dynamic bid}) async {
      await pumpParcelBody(tester, bid ?? parcelBid());
      await tester.tap(find.byKey(const Key('shopping-parcel-by-line')));
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
    }

    testWidgets('une ligne par champ, code postal et ville séparés', (
      tester,
    ) async {
      await openSheet(tester);
      expect(_inSheet('Adresse de Moussa'), findsOneWidget);
      const rows = {
        'name': ('Nom sur le colis', 'Moussa Diop'),
        'street': ('Rue', '12 rue des Lilas'),
        'extra': ('Complément', 'Bâtiment B'),
        'postal_code': ('Code postal', '75012'),
        'city': ('Ville', 'Paris'),
        'phone': ('Téléphone, pour le livreur', '+33 6 00 00 00 57'),
      };
      var top = 0.0;
      for (final MapEntry(key: field, value: (label, value)) in rows.entries) {
        final row = find.byKey(Key('shopping-address-row-$field'));
        expect(
          find.descendant(of: row, matching: find.text(label)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text(value)),
          findsOneWidget,
        );
        expect(tester.getTopLeft(row).dy, greaterThan(top));
        top = tester.getTopLeft(row).dy;
      }
      // Le pays, qu'aucun champ ne porte, reste lisible.
      expect(_inSheet('France'), findsOneWidget);
    });

    testWidgets('chaque bouton rond copie sa ligne seule et le dit sur place', (
      tester,
    ) async {
      await openSheet(tester);
      for (final (field, value) in [
        ('postal_code', '75012'),
        ('city', 'Paris'),
        ('phone', '+33 6 00 00 00 57'),
      ]) {
        final button = find.byKey(Key('shopping-copy-$field'));
        expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(44));
        await tester.tap(button);
        await tester.pump();
        expect(clipboard, value);
        expect(
          find.descendant(of: button, matching: find.bySemanticsLabel('Copié')),
          findsOneWidget,
        );
        await settleFeedback(tester);
      }
      expect(copied('field'), ['postal_code', 'city', 'phone']);
      expect(copied('surface'), ['sheet', 'sheet', 'sheet']);
    });

    testWidgets('« Tout copier » reste dans le pied et le dit sur place', (
      tester,
    ) async {
      await openSheet(tester);
      final button = find.byKey(const Key('shopping-address-copy-all'));
      expect(
        find.ancestor(of: button, matching: find.byType(DonyBottomSheetFooter)),
        findsOneWidget,
      );
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 100));
      expect(clipboard, startsWith('Moussa Diop\n12 rue des Lilas'));
      expect(
        find.descendant(of: button, matching: find.text('Copié')),
        findsOneWidget,
      );
      expect(copied('field'), ['all']);
      expect(copied('surface'), ['sheet']);
      await settleFeedback(tester);
      expect(
        find.descendant(of: button, matching: find.text('Tout copier')),
        findsOneWidget,
      );
    });

    testWidgets('feuille fermée pendant « Copié » : aucune erreur', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.byKey(const Key('shopping-address-copy-all')));
      await tester.pump();
      Navigator.of(tester.element(_sheet)).pop();
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await settleFeedback(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans numéro donné : celui du compte, au toucher, mesuré '
        'depuis la feuille', (tester) async {
      final bids = MockParcelBidRepository();
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33611111111'),
      );
      events = await registerParcelServices(bids: bids);
      await openSheet(
        tester,
        bid: parcelBid(shopping: parcelView(address: parcelAddressBare)),
      );
      await tester.tap(_inSheet('Afficher le numéro'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: _sheet,
          matching: find.byKey(const Key('shopping-copy-phone')),
        ),
      );
      await tester.pump();
      expect(clipboard, '+33611111111');
      expect(copied('surface'), ['sheet']);
      await settleFeedback(tester);
    });

    testWidgets('prénoms : élision en français, sans prénom', (tester) async {
      for (final (name, title) in [
        ('Awa Sow', "Adresse d'Awa"),
        (null, 'Adresse du voyageur'),
      ]) {
        await openSheet(tester, bid: parcelBid(travelerName: name));
        expect(_inSheet(title), findsOneWidget);
        Navigator.of(tester.element(_sheet)).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('toute la feuille est masquée du replay', (tester) async {
      await openSheet(tester);
      expect(
        find.ancestor(
          of: _inSheet('12 rue des Lilas'),
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
      );
    });

    testWidgets('360 × 640, anglais, texte agrandi : rien ne déborde', (
      tester,
    ) async {
      for (final scale in [1.0, 1.5]) {
        await pumpParcelBody(
          tester,
          parcelBid(),
          size: const Size(360, 640),
          locale: AppL10n.en,
          textScale: scale,
        );
        await tester.ensureVisible(
          find.byKey(const Key('shopping-parcel-by-line')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byKey(const Key('shopping-parcel-by-line')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_inSheet("Moussa's address"), findsOneWidget);
        expectDonyButtonLabelsFit(tester, _sheet);
        Navigator.of(tester.element(_sheet)).pop();
        await tester.pumpAndSettle();
      }
    });
  });

  test('aucune valeur dans un toString', () {
    expect(parcelAddress.toString(), isNot(contains('Lilas')));
    expect(
      const ShoppingReceptionAddress(
        street: 'x',
        postalCode: 'y',
        city: 'z',
        country: 'FR',
        recipientName: 'n',
      ).toString(),
      'ShoppingReceptionAddress(…)',
    );
  });
}
