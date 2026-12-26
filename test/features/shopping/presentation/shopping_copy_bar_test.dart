import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

Finder _chip(String field) => find.byKey(Key('shopping-copy-bar-$field'));

final _bar = find.byKey(const Key('shopping-copy-bar'));

final _copy = find.byKey(const Key('shopping-copy-bar-copy'));
final _current = find.byKey(const Key('shopping-copy-bar-current'));

/// Lignes de la barre, dans l'ordre, pour l'adresse de test complète.
const _fields = ['name', 'street', 'extra', 'postal_code', 'city', 'phone'];

void main() {
  late _MockBidRepository bids;
  late _MockAnalytics analytics;
  late List<String> clipboard;
  late List<String> haptics;
  late FocusNode merchantField;

  setUpAll(loadAppFonts);

  setUp(() async {
    bids = _MockBidRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    DonySnackbar.clearDedup();
    await getIt.reset();
    getIt
      ..registerFactory<ContactRevealBloc>(() => ContactRevealBloc(bids))
      ..registerSingleton<AnalyticsService>(analytics);
  });

  tearDown(() => getIt.reset());

  /// La ligne en cours affiche [label] et [value].
  void expectCurrent(String label, String value) {
    for (final text in [label, value]) {
      expect(
        find.descendant(of: _current, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
  }

  bool isDone(WidgetTester tester, String field) => find
      .descendant(of: _chip(field), matching: find.byType(DonyIcon))
      .evaluate()
      .isNotEmpty;

  Future<void> tapCopy(WidgetTester tester) async {
    await tester.tap(_copy);
    await tester.pump();
    // La rangée défile jusqu'à la ligne suivante.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Monte la barre sous un champ qui a le focus, comme le champ du
  /// marchand dans la WebView : le clavier est ouvert. Le tout sous
  /// `DonyKeyboardScope`, comme dans `app.dart` (un tap qui ne tombe sur
  /// aucun détecteur y retire le focus). Écran large par défaut : toutes
  /// les puces sont visibles sans faire défiler la barre.
  Future<void> pump(
    WidgetTester tester,
    BidModel bid, {
    Locale locale = AppL10n.fr,
    Size size = const Size(1000, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    clipboard = [];
    haptics = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        } else if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    merchantField = FocusNode();
    addTearDown(merchantField.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: DonyKeyboardScope(child: child!),
        ),
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: Center(
                  child: TextField(
                    key: const Key('merchant-field'),
                    focusNode: merchantField,
                    autofocus: true,
                  ),
                ),
              ),
              ShoppingCopyBar(bid: bid),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  List<Map<String, Object?>> copiedEvents() => verify(
    () => analytics.logEvent(
      AnalyticsEvents.shoppingAddressCopied,
      properties: captureAny(named: 'properties'),
    ),
  ).captured.cast<Map<String, Object?>>();

  ShoppingReceptionAddress address({
    String postalCode = '75011',
    String city = 'Paris',
    String? extra,
  }) => ShoppingReceptionAddress(
    street: '3 rue Oberkampf',
    extra: extra,
    postalCode: postalCode,
    city: city,
    country: 'FR',
    recipientName: 'Moussa Koné',
  );

  BidModel bidWith(ShoppingReceptionAddress a) =>
      shoppingTestBid(shopping: shoppingTestView(receptionAddress: a));

  group('une ligne à la fois', () {
    testWidgets('la première ligne attend, sa valeur en clair, toutes les '
        'lignes en pastilles dans l ordre', (tester) async {
      await pump(tester, shoppingTestBid());
      expect(_bar, findsOneWidget);
      expectCurrent('Nom sur le colis', 'Moussa Koné');
      final xs = [
        for (final field in _fields) tester.getTopLeft(_chip(field)).dx,
      ];
      for (var i = 1; i < xs.length; i++) {
        expect(xs[i], greaterThan(xs[i - 1]), reason: _fields[i]);
      }
      expect(_fields.where((f) => isDone(tester, f)), isEmpty);
    });

    testWidgets('copier coche la ligne et amène la suivante toute seule', (
      tester,
    ) async {
      await pump(tester, shoppingTestBid());
      await tapCopy(tester);
      expect(clipboard, ['Moussa Koné']);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      expect(isDone(tester, 'name'), isTrue);
      expectCurrent('Rue', '24 rue des Pyrénées');

      await tapCopy(tester);
      expect(clipboard.last, '24 rue des Pyrénées');
      expectCurrent('Complément', 'Bât. B, 3e étage');
      await tapCopy(tester);
      // La rue copiée puis le complément : le code postal est proposé.
      expectCurrent('Code postal', '75020');
      await tapCopy(tester);
      expectCurrent('Ville', 'Paris');
    });

    testWidgets('complément vide : la ligne est sautée', (tester) async {
      await pump(tester, bidWith(address()));
      expect(_chip('extra'), findsNothing);
      await tapCopy(tester);
      await tapCopy(tester);
      expectCurrent('Code postal', '75011');
    });

    testWidgets('une ligne n existe que si elle a une valeur', (tester) async {
      await pump(tester, bidWith(address(postalCode: '  ')));
      expect(_chip('postal_code'), findsNothing);
      expect(_chip('city'), findsOneWidget);
      await pump(tester, bidWith(address(city: '')));
      expect(_chip('city'), findsNothing);
      expect(_chip('postal_code'), findsOneWidget);
    });

    testWidgets('dernière ligne copiée : « Adresse complète », plus rien à '
        'copier', (tester) async {
      await pump(tester, shoppingTestBid(travelerPhoneAvailable: false));
      for (var i = 0; i < 5; i++) {
        await tapCopy(tester);
      }
      expect(clipboard, [
        'Moussa Koné',
        '24 rue des Pyrénées',
        'Bât. B, 3e étage',
        '75020',
        'Paris',
      ]);
      expectCurrent('Adresse complète', 'Téléphone : donnez le vôtre');
      expect(_copy, findsNothing);
    });

    testWidgets('numéro du voyageur copié lui aussi : rien à ajouter', (
      tester,
    ) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, shoppingTestBid());
      for (var i = 0; i < 6; i++) {
        await tapCopy(tester);
      }
      expect(clipboard.last, '+33612345678');
      expectCurrent('Adresse complète', 'Vous pouvez payer la boutique');
    });

    testWidgets('une ligne déjà copiée se rappelle : elle revient sans être '
        'copiée, puis la suite reprend là où elle manque', (tester) async {
      await pump(tester, shoppingTestBid());
      await tapCopy(tester);
      await tapCopy(tester);
      await tester.tap(_chip('name'));
      await tester.pump();
      expectCurrent('Nom sur le colis', 'Moussa Koné');
      expect(clipboard, hasLength(2), reason: 'rappeler ne copie rien');

      await tapCopy(tester);
      expect(clipboard, ['Moussa Koné', '24 rue des Pyrénées', 'Moussa Koné']);
      expectCurrent('Complément', 'Bât. B, 3e étage');
    });

    testWidgets('une ligne laissée de côté revient avant « Adresse '
        'complète »', (tester) async {
      await pump(tester, shoppingTestBid(travelerPhoneAvailable: false));
      await tester.tap(_chip('city'));
      await tester.pump();
      await tapCopy(tester);
      expect(clipboard, ['Paris']);
      expectCurrent('Nom sur le colis', 'Moussa Koné');
    });

    testWidgets('clavier fermé puis rouvert : la copie reprend où elle en '
        'était', (tester) async {
      final open = ValueNotifier(true);
      addTearDown(open.dispose);
      await pump(tester, shoppingTestBid());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: open,
              builder: (context, visible, _) => Visibility(
                visible: visible,
                maintainState: true,
                child: ShoppingCopyBar(bid: shoppingTestBid()),
              ),
            ),
          ),
        ),
      );
      await tapCopy(tester);
      open.value = false;
      await tester.pump();
      expect(_bar, findsNothing);
      open.value = true;
      await tester.pump();
      expect(isDone(tester, 'name'), isTrue);
      expectCurrent('Rue', '24 rue des Pyrénées');
    });

    testWidgets('adresse pas encore servie ou colis ordinaire : rien', (
      tester,
    ) async {
      await pump(
        tester,
        shoppingTestBid(shopping: shoppingTestView(receptionAddress: null)),
      );
      expect(_bar, findsNothing);
      await pump(
        tester,
        shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
      );
      expect(_bar, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la barre, valeur comprise, est masquée du replay', (
      tester,
    ) async {
      await pump(tester, shoppingTestBid());
      expect(
        find.ancestor(of: _bar, matching: find.byType(DonyReplayMask)),
        findsOneWidget,
      );
      expect(
        find.ancestor(of: _current, matching: find.byType(DonyReplayMask)),
        findsOneWidget,
      );
    });

    testWidgets('lecteur d écran : la ligne en cours s annonce, une ligne '
        'copiée le dit', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, shoppingTestBid());
      await tapCopy(tester);
      expect(
        tester.getSemantics(_chip('name')),
        isSemantics(label: 'Nom, déjà copié', isButton: true),
      );
      expect(
        tester.getSemantics(_chip('street')),
        isSemantics(label: 'Rue', isButton: true, isSelected: true),
      );
      handle.dispose();
    });
  });

  group('téléphone', () {
    testWidgets('donné pour la livraison : en clair, dernière ligne, copié '
        'sans rien demander au serveur', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          // Celui du compte est masqué : celui-ci est choisi exprès.
          travelerPhoneAvailable: false,
          shopping: shoppingTestView(
            receptionAddress: shoppingTestAddressWithPhone,
          ),
        ),
      );
      expect(find.text('Numéro masqué'), findsNothing);
      final xs = [
        for (final field in _fields) tester.getTopLeft(_chip(field)).dx,
      ];
      expect(xs, [...xs]..sort());

      for (var i = 0; i < 5; i++) {
        await tapCopy(tester);
      }
      expectCurrent('Téléphone', '+33700000000');
      await tapCopy(tester);
      expect(clipboard.last, '+33700000000');
      expect(isDone(tester, 'phone'), isTrue);
      expectCurrent('Adresse complète', 'Vous pouvez payer la boutique');
      verifyNever(() => bids.getCounterpartyContact(any()));
    });

    testWidgets('demandé au serveur au tap sur « Copier » seulement, puis '
        'copié et affiché', (tester) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('phone'));
      await tester.pump(const Duration(seconds: 1));
      expectCurrent('Téléphone', "S'affiche à la copie");
      verifyNever(() => bids.getCounterpartyContact(any()));

      await tapCopy(tester);
      verify(() => bids.getCounterpartyContact('bid-shop-1')).called(1);
      expect(clipboard, ['+33612345678']);
      expect(isDone(tester, 'phone'), isTrue);

      // Rappelé : copié de nouveau, sans nouvelle demande au serveur.
      await tester.tap(_chip('phone'));
      await tester.pump();
      expectCurrent('Téléphone', '+33612345678');
      await tapCopy(tester);
      verifyNever(() => bids.getCounterpartyContact(any()));
      expect(clipboard, ['+33612345678', '+33612345678']);
    });

    testWidgets('numéro arrivé après une autre copie : il n écrase pas la '
        'copie la plus récente', (tester) async {
      final reply = Completer<ContactPhoneModel>();
      when(
        () => bids.getCounterpartyContact(any()),
      ).thenAnswer((_) => reply.future);
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('phone'));
      await tester.pump();
      await tester.tap(_copy);
      await tester.pump();
      await tester.tap(_chip('street'));
      await tester.pump();
      expect(tester.widget<DonyButton>(_copy).isLoading, isFalse);
      await tester.tap(_copy);
      await tester.pump();
      expect(clipboard, ['24 rue des Pyrénées']);

      reply.complete(const ContactPhoneModel(phoneNumber: '+33612345678'));
      await tester.pump();
      await tester.pump();
      expect(clipboard, ['24 rue des Pyrénées']);
      expect(isDone(tester, 'phone'), isFalse);
      verify(() => bids.getCounterpartyContact(any())).called(1);
    });

    testWidgets('voyageur qui ne partage pas son numéro : pastille inerte, '
        'aucun appel, la ligne est sautée', (tester) async {
      await pump(tester, shoppingTestBid(travelerPhoneAvailable: false));
      expect(
        find.descendant(
          of: _chip('phone'),
          matching: find.text('Numéro masqué'),
        ),
        findsOneWidget,
      );
      await tester.tap(_chip('phone'), warnIfMissed: false);
      await tester.pump();
      verifyNever(() => bids.getCounterpartyContact(any()));
      expectCurrent('Nom sur le colis', 'Moussa Koné');
    });

    for (final (name, reply) in <(String, ContactPhoneModel Function())>[
      (
        'refus phone-hidden-by-user',
        () => throw const ForbiddenException('hidden', kPhoneHiddenByUserCode),
      ),
      ('numéro vide', () => const ContactPhoneModel()),
    ]) {
      testWidgets('$name : « Numéro masqué », rien copié, la copie passe à la '
          'ligne qui manque', (tester) async {
        when(
          () => bids.getCounterpartyContact(any()),
        ).thenAnswer((_) async => reply());
        await pump(tester, shoppingTestBid());
        await tester.tap(_chip('phone'));
        await tester.pump();
        await tapCopy(tester);
        expect(find.text('Numéro masqué'), findsOneWidget);
        expect(clipboard, isEmpty);
        expectCurrent('Nom sur le colis', 'Moussa Koné');
        for (var i = 0; i < 5; i++) {
          await tapCopy(tester);
        }
        expectCurrent('Adresse complète', 'Téléphone : donnez le vôtre');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('autre erreur : un message, jamais de dialogue (il fermerait '
        'le clavier), un nouvel essai marche', (tester) async {
      var calls = 0;
      when(() => bids.getCounterpartyContact(any())).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          // Code de gravité « critique » : ErrorPresenter ouvrirait un
          // dialogue.
          throw const ForbiddenException(
            'x',
            'supplement-payment-creation-failed',
          );
        }
        return const ContactPhoneModel(phoneNumber: '+33612345678');
      });
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('phone'));
      await tester.pump();
      await tapCopy(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(merchantField.hasFocus, isTrue);
      expect(clipboard, isEmpty);

      // Le message parti, le bouton répond de nouveau.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await tapCopy(tester);
      expect(clipboard, ['+33612345678']);
    });
  });

  group('focus du champ du marchand', () {
    void expectFieldKeepsKeyboard(WidgetTester tester, String reason) {
      expect(merchantField.hasPrimaryFocus, isTrue, reason: reason);
      expect(tester.testTextInput.isVisible, isTrue, reason: reason);
    }

    // Preuve discriminante : sous `DonyKeyboardScope` (monté autour de toute
    // l'app), un tap qui ne tombe sur aucun détecteur retire le focus, et
    // sur Android la WebView le perd, le clavier se ferme. La barre doit
    // absorber tout tap hors d'un bouton actif.
    final spots = <String, Offset Function(WidgetTester)>{
      'l espace entre deux pastilles': (tester) {
        final name = tester.getRect(_chip('name'));
        final street = tester.getRect(_chip('street'));
        expect(street.left - name.right, greaterThan(2));
        return Offset((name.right + street.left) / 2, name.center.dy);
      },
      'la marge gauche': (tester) {
        final bar = tester.getRect(_bar);
        return Offset(bar.left + 3, bar.center.dy);
      },
      'la valeur de la ligne': (tester) => tester.getCenter(_current),
      'le bord haut': (tester) {
        final bar = tester.getRect(_bar);
        return Offset(bar.center.dx, bar.top + 1.5);
      },
    };
    for (final MapEntry(key: spot, value: offsetOf) in spots.entries) {
      testWidgets('tap sur $spot : le champ garde le focus et le clavier', (
        tester,
      ) async {
        await pump(tester, shoppingTestBid());
        expectFieldKeepsKeyboard(tester, 'avant');
        await tester.tapAt(offsetOf(tester));
        await tester.pump();
        expectFieldKeepsKeyboard(tester, spot);
        expect(clipboard, isEmpty);
      });
    }

    testWidgets('pastilles, « Copier », numéro en chargement et numéro '
        'masqué : le champ garde le focus et le clavier', (tester) async {
      final reply = Completer<ContactPhoneModel>();
      when(
        () => bids.getCounterpartyContact(any()),
      ).thenAnswer((_) => reply.future);
      await pump(tester, shoppingTestBid());
      for (final field in _fields) {
        expect(
          find.ancestor(
            of: _chip(field),
            matching: find.byWidgetPredicate(
              (w) => w is ExcludeFocus && w.excluding,
            ),
          ),
          findsOneWidget,
          reason: field,
        );
        await tester.tap(_chip(field));
        await tester.pump();
        expectFieldKeepsKeyboard(tester, field);
        await tester.tap(_copy);
        await tester.pump();
        expectFieldKeepsKeyboard(tester, 'copier $field');
      }
      // Numéro en cours de demande : le bouton ne répond plus.
      await tester.tap(_copy, warnIfMissed: false);
      await tester.pump();
      expectFieldKeepsKeyboard(tester, 'numéro en chargement');
      verify(() => bids.getCounterpartyContact(any())).called(1);
      reply.completeError(
        const ForbiddenException('hidden', kPhoneHiddenByUserCode),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(_chip('phone'), warnIfMissed: false);
      await tester.pump();
      expectFieldKeepsKeyboard(tester, 'numéro masqué');
    });

    testWidgets('aucun bouton n est atteignable par le focus (clavier '
        'physique, Tab)', (tester) async {
      await pump(tester, shoppingTestBid());
      final bar = tester.element(_bar);
      bool insideBar(BuildContext context) {
        var inside = false;
        context.visitAncestorElements((e) {
          inside = identical(e, bar);
          return !inside;
        });
        return inside;
      }

      final reachable = FocusScope.of(bar).traversalDescendants
          .where((n) => n.context != null && insideBar(n.context!))
          .toList();
      expect(reachable, isEmpty);
      expect(FocusScope.of(bar).traversalDescendants, contains(merchantField));
    });
  });

  group('mesure', () {
    testWidgets('le champ et la surface, jamais la valeur', (tester) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, shoppingTestBid());
      for (final _ in _fields) {
        await tapCopy(tester);
      }
      final events = copiedEvents();
      expect(events, [
        for (final field in _fields)
          {'merchant': 'zara', 'field': field, 'surface': 'keyboard_bar'},
      ]);
      final flat = events.map((e) => e.values.join('|')).join('|');
      for (final leak in ['Moussa', 'Pyrénées', '75020', 'Bât', '+336']) {
        expect(flat, isNot(contains(leak)), reason: leak);
      }
    });

    testWidgets('boutique libre : aucun merchant', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            merchantCode: null,
            merchantName: 'Chez Awa Diop',
          ),
        ),
      );
      await tapCopy(tester);
      expect(copiedEvents().single, {
        'field': 'name',
        'surface': 'keyboard_bar',
      });
    });
  });

  test('les lignes à copier ne montrent jamais leur valeur dans toString', () {
    final lines = shoppingCopyLines(shoppingTestAddress);
    expect(lines.map((l) => l.field), [
      ShoppingCopyField.name,
      ShoppingCopyField.street,
      ShoppingCopyField.extra,
      ShoppingCopyField.city,
    ]);
    expect(lines.map((l) => l.value), [
      'Moussa Koné',
      '24 rue des Pyrénées',
      'Bât. B, 3e étage',
      '75020 Paris',
    ]);
    final barLines = shoppingCopyBarLines(shoppingTestAddress);
    expect(barLines.map((l) => l.field.wire), [
      'name',
      'street',
      'extra',
      'postal_code',
      'city',
    ]);
    expect(barLines.map((l) => l.value), [
      'Moussa Koné',
      '24 rue des Pyrénées',
      'Bât. B, 3e étage',
      '75020',
      'Paris',
    ]);
    final printed = [...lines, ...barLines].map((l) => '$l').join('|');
    for (final leak in ['Moussa', 'Pyrénées', 'Bât', '75020', 'Paris']) {
      expect(printed, isNot(contains(leak)), reason: leak);
    }
  });

  group('360 dp', () {
    void expectWhole(WidgetTester tester) {
      for (final element
          in find
              .descendant(of: _current, matching: find.byType(RichText))
              .evaluate()) {
        final p = element.renderObject! as RenderParagraph;
        expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
      }
    }

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : ligne du téléphone en entier', (
        tester,
      ) async {
        await pump(
          tester,
          shoppingTestBid(),
          locale: locale,
          size: const Size(360, 640),
        );
        for (var i = 0; i < 5; i++) {
          await tapCopy(tester);
        }
        expect(isDone(tester, 'city'), isTrue);
        expectWhole(tester);
      });
    }

    for (final scale in [1.0, 2.0]) {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        testWidgets('${locale.languageCode}, texte ×$scale : pastilles et '
            'bouton entiers, la ligne en cours reste à l écran', (
          tester,
        ) async {
          await pump(
            tester,
            shoppingTestBid(travelerPhoneAvailable: false),
            locale: locale,
            size: const Size(360, 640),
            textScale: scale,
          );
          final screen = tester.getRect(find.byType(Scaffold));
          for (final field in ['name', 'street', 'extra', 'postal_code']) {
            expect(tester.takeException(), isNull, reason: field);
            final chip = tester.getRect(_chip(field));
            expect(chip.left, greaterThanOrEqualTo(-0.5), reason: field);
            expect(chip.right, lessThanOrEqualTo(screen.right + 0.5));
            expect(chip.height, greaterThanOrEqualTo(44), reason: field);
            for (final element
                in find
                    .descendant(
                      of: _chip(field),
                      matching: find.byType(RichText),
                    )
                    .evaluate()) {
              final p = element.renderObject! as RenderParagraph;
              expect(p.didExceedMaxLines, isFalse, reason: field);
            }
            await tapCopy(tester);
          }
          await tapCopy(tester);
          // Numéro caché : ce qu'il faut donner à la place, en entier.
          if (scale == 1) expectWhole(tester);
          if (scale == 1) {
            // Deux rangées, pas plus : la page du marchand garde sa place.
            expect(tester.getSize(_bar).height, lessThanOrEqualTo(116));
          }
        });
      }
    }
  });
}
