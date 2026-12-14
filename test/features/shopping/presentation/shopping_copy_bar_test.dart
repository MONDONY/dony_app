import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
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

/// Puces de la barre, dans l'ordre, pour l'adresse de test complète.
const _fields = [
  'name',
  'street',
  'extra',
  'postal_code',
  'city',
  'phone',
  'all',
];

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

  group('affichage', () {
    testWidgets('une puce par ligne, dans l ordre (code postal et ville '
        'séparés), puis Téléphone et Tout copier', (tester) async {
      await pump(tester, shoppingTestBid());
      expect(_bar, findsOneWidget);
      final xs = [
        for (final field in _fields) tester.getTopLeft(_chip(field)).dx,
      ];
      for (var i = 1; i < xs.length; i++) {
        expect(xs[i], greaterThan(xs[i - 1]), reason: _fields[i]);
      }
      for (final label in [
        'Nom',
        'Rue',
        'Complément',
        'Code postal',
        'Ville',
        'Téléphone',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Tout copier'), findsOneWidget);
      // L'adresse elle-même n'est pas écrite dans la barre : la carte l'a
      // montrée, la barre ne fait que la copier.
      expect(find.textContaining('Pyrénées'), findsNothing);
      expect(find.textContaining('75020'), findsNothing);
    });

    testWidgets('sans complément : pas de puce Complément', (tester) async {
      await pump(tester, bidWith(address()));
      expect(_chip('extra'), findsNothing);
      expect(_chip('street'), findsOneWidget);
    });

    testWidgets('une puce n apparaît que si sa valeur existe : sans code '
        'postal, pas de puce Code postal ; sans ville, pas de puce Ville', (
      tester,
    ) async {
      await pump(tester, bidWith(address(postalCode: '  ')));
      expect(_chip('postal_code'), findsNothing);
      expect(_chip('city'), findsOneWidget);

      await pump(tester, bidWith(address(city: '')));
      expect(_chip('city'), findsNothing);
      expect(_chip('postal_code'), findsOneWidget);
    });

    testWidgets('no bar without address : adresse pas encore servie ou colis '
        'ordinaire, rien', (tester) async {
      await pump(
        tester,
        shoppingTestBid(shopping: shoppingTestView(receptionAddress: null)),
      );
      expect(_bar, findsNothing);
      expect(tester.takeException(), isNull);

      await pump(
        tester,
        shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
      );
      expect(_bar, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bar is under DonyReplayMask', (tester) async {
      await pump(tester, shoppingTestBid());
      expect(
        find.ancestor(of: _bar, matching: find.byType(DonyReplayMask)),
        findsOneWidget,
      );
    });

    testWidgets('52 dp de haut, chaque puce au moins 44 dp', (tester) async {
      await pump(tester, shoppingTestBid());
      expect(tester.getSize(_bar).height, ShoppingCopyBar.height);
      expect(ShoppingCopyBar.height, 52);
      for (final field in _fields) {
        expect(
          tester.getSize(_chip(field)).height,
          greaterThanOrEqualTo(44),
          reason: field,
        );
      }
    });

    testWidgets('lecteur d écran : seule la puce copiée est une région '
        'vivante', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, shoppingTestBid());
      bool isLive(String field) => tester
          .getSemantics(_chip(field))
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion;
      for (final field in _fields) {
        expect(isLive(field), isFalse, reason: field);
      }
      await tester.tap(_chip('street'));
      await tester.pump();
      expect(isLive('street'), isTrue);
      for (final field in _fields.where((f) => f != 'street')) {
        expect(isLive(field), isFalse, reason: field);
      }
      await tester.pump(const Duration(seconds: 3));
      expect(isLive('street'), isFalse);
      handle.dispose();
    });
  });

  group('copie', () {
    testWidgets('Rue copies the street exactly', (tester) async {
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('street'));
      await tester.pump();

      expect(clipboard, [shoppingTestAddress.street]);
      expect(clipboard.single, '24 rue des Pyrénées');
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      expect(
        find.descendant(of: _chip('street'), matching: find.text('Copié')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2, milliseconds: 100));
      expect(find.text('Copié'), findsNothing);
      expect(find.text('Rue'), findsOneWidget);
    });

    testWidgets('Code postal copie le code postal exact, Ville la ville '
        'seule', (tester) async {
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('postal_code'));
      await tester.pump();
      await tester.tap(_chip('city'));
      await tester.pump();

      expect(clipboard, [
        shoppingTestAddress.postalCode,
        shoppingTestAddress.city,
      ]);
      expect(clipboard, ['75020', 'Paris']);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('chaque ligne copie sa seule valeur', (tester) async {
      await pump(tester, shoppingTestBid());
      for (final field in ['name', 'extra', 'city']) {
        await tester.tap(_chip(field));
        await tester.pump();
      }
      expect(clipboard, ['Moussa Koné', 'Bât. B, 3e étage', 'Paris']);
      // Un seul « Copié » à la fois : celui de la dernière puce touchée.
      expect(find.text('Copié'), findsOneWidget);
      expect(
        find.descendant(of: _chip('city'), matching: find.text('Copié')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Tout copier copies copyAllTextWith(country)', (tester) async {
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('all'));
      await tester.pump();

      expect(clipboard, [
        shoppingTestAddress.copyAllTextWith(country: 'France'),
      ]);
      expect(
        clipboard.single,
        'Moussa Koné\n24 rue des Pyrénées\nBât. B, 3e étage\n75020 Paris\n'
        'France',
      );
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('téléphone', () {
    testWidgets('phone is requested only on tap', (tester) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, shoppingTestBid());
      await tester.pump(const Duration(seconds: 1));
      verifyNever(() => bids.getCounterpartyContact(any()));

      await tester.tap(_chip('phone'));
      await tester.pump();
      await tester.pump();

      verify(() => bids.getCounterpartyContact('bid-shop-1')).called(1);
      expect(clipboard, ['+33612345678']);
      expect(
        find.descendant(of: _chip('phone'), matching: find.text('Copié')),
        findsOneWidget,
      );
      // Le numéro n'est jamais écrit dans la barre.
      expect(find.textContaining('+336'), findsNothing);

      // Second tap : copié de nouveau, sans nouvelle demande au serveur.
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(_chip('phone'));
      await tester.pump();
      verifyNever(() => bids.getCounterpartyContact(any()));
      expect(clipboard, ['+33612345678', '+33612345678']);
      await tester.pump(const Duration(seconds: 3));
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
      await tester.tap(_chip('street'));
      await tester.pump();
      expect(clipboard, ['24 rue des Pyrénées']);

      reply.complete(const ContactPhoneModel(phoneNumber: '+33612345678'));
      await tester.pump();
      await tester.pump();

      // Le presse-papiers garde la rue, dernière puce touchée.
      expect(clipboard, ['24 rue des Pyrénées']);
      expect(
        find.descendant(of: _chip('street'), matching: find.text('Copié')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _chip('phone'), matching: find.text('Copié')),
        findsNothing,
      );
      // Le numéro reçu reste copiable d'un tap, sans nouvelle demande.
      await tester.tap(_chip('phone'));
      await tester.pump();
      expect(clipboard, ['24 rue des Pyrénées', '+33612345678']);
      verify(() => bids.getCounterpartyContact(any())).called(1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('hidden number shows Numéro masqué : voyageur qui ne partage '
        'pas son numéro, aucun appel', (tester) async {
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
      expect(clipboard, isEmpty);
    });

    testWidgets('hidden number shows Numéro masqué : refus '
        'phone-hidden-by-user, puce inerte ensuite', (tester) async {
      when(
        () => bids.getCounterpartyContact(any()),
      ).thenThrow(const ForbiddenException('hidden', kPhoneHiddenByUserCode));
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('phone'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Numéro masqué'), findsOneWidget);
      expect(clipboard, isEmpty);
      expect(tester.takeException(), isNull);

      await tester.tap(_chip('phone'), warnIfMissed: false);
      await tester.pump();
      verify(() => bids.getCounterpartyContact(any())).called(1);
    });

    testWidgets('numéro vide : Numéro masqué, rien copié', (tester) async {
      when(
        () => bids.getCounterpartyContact(any()),
      ).thenAnswer((_) async => const ContactPhoneModel());
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('phone'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Numéro masqué'), findsOneWidget);
      expect(clipboard, isEmpty);
    });

    testWidgets('autre erreur : un message, jamais de dialogue (il fermerait '
        'le clavier), la puce reste utilisable', (tester) async {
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
      await tester.pump();

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(merchantField.hasFocus, isTrue);
      expect(clipboard, isEmpty);

      await tester.tap(_chip('phone'));
      await tester.pump();
      await tester.pump();
      expect(clipboard, ['+33612345678']);
      await tester.pump(const Duration(seconds: 6));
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
    // absorber tout tap hors d'une puce active.
    final spots = <String, Future<Offset> Function(WidgetTester)>{
      'l espace entre deux puces': (tester) async {
        final name = tester.getRect(_chip('name'));
        final street = tester.getRect(_chip('street'));
        expect(street.left - name.right, greaterThan(2));
        return Offset((name.right + street.left) / 2, name.center.dy);
      },
      'la marge gauche': (tester) async {
        final bar = tester.getRect(_bar);
        final name = tester.getRect(_chip('name'));
        expect(name.left - bar.left, greaterThan(4));
        return Offset(bar.left + 3, bar.center.dy);
      },
      'le bord haut': (tester) async {
        final bar = tester.getRect(_bar);
        final name = tester.getRect(_chip('name'));
        expect(name.top - bar.top, greaterThan(2));
        return Offset(name.center.dx, bar.top + 1.5);
      },
    };

    for (final MapEntry(key: spot, value: offsetOf) in spots.entries) {
      testWidgets('tap sur $spot : le champ garde le focus et le clavier', (
        tester,
      ) async {
        await pump(tester, shoppingTestBid());
        expectFieldKeepsKeyboard(tester, 'avant');
        await tester.tapAt(await offsetOf(tester));
        await tester.pump();
        expectFieldKeepsKeyboard(tester, spot);
        expect(clipboard, isEmpty);
      });
    }

    testWidgets('tap sur la puce « Numéro masqué » : le champ garde le focus '
        'et le clavier', (tester) async {
      await pump(tester, shoppingTestBid(travelerPhoneAvailable: false));
      await tester.tap(_chip('phone'), warnIfMissed: false);
      await tester.pump();
      expectFieldKeepsKeyboard(tester, 'numéro masqué');
    });

    testWidgets('tap sur Téléphone en chargement, et double tap : le champ '
        'garde le focus et le clavier', (tester) async {
      final reply = Completer<ContactPhoneModel>();
      when(
        () => bids.getCounterpartyContact(any()),
      ).thenAnswer((_) => reply.future);
      await pump(tester, shoppingTestBid());
      await tester.tap(_chip('phone'));
      await tester.pump();
      // Puce en chargement : sans détecteur actif.
      await tester.tap(_chip('phone'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(_chip('phone'), warnIfMissed: false);
      await tester.pump();
      expectFieldKeepsKeyboard(tester, 'téléphone en chargement');
      verify(() => bids.getCounterpartyContact(any())).called(1);

      reply.complete(const ContactPhoneModel(phoneNumber: '+33612345678'));
      await tester.pump();
      await tester.pump();
      expectFieldKeepsKeyboard(tester, 'numéro reçu');
      expect(clipboard, ['+33612345678']);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('les puces ne prennent jamais le focus : le champ le garde '
        'et le clavier reste ouvert', (tester) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, shoppingTestBid());
      expectFieldKeepsKeyboard(tester, 'avant');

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
        await tester.pump();
        expectFieldKeepsKeyboard(tester, field);
      }
      expect(clipboard, hasLength(_fields.length));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('360 dp : un glissement horizontal fait défiler la barre, « '
        'Tout copier » devient atteignable et le champ garde le focus', (
      tester,
    ) async {
      await pump(tester, shoppingTestBid(), size: const Size(360, 640));
      expectFieldKeepsKeyboard(tester, 'avant');
      final screen = tester.getRect(find.byType(Scaffold));
      // Hors de l'écran au départ : la barre doit défiler pour l'atteindre.
      expect(tester.getRect(_chip('all')).left, greaterThan(screen.right));
      final nameBefore = tester.getRect(_chip('name')).left;

      await tester.drag(_chip('street'), const Offset(-1000, 0));
      await tester.pumpAndSettle();

      expectFieldKeepsKeyboard(tester, 'après le glissement');
      final all = tester.getRect(_chip('all'));
      expect(all.left, greaterThanOrEqualTo(screen.left));
      expect(all.right, lessThanOrEqualTo(screen.right + 0.5));
      expect(tester.getRect(_chip('name')).left, lessThan(nameBefore));
      expect(clipboard, isEmpty, reason: 'un glissement ne copie rien');

      await tester.tap(_chip('all'));
      await tester.pump();
      expect(clipboard, hasLength(1));
      expectFieldKeepsKeyboard(tester, 'après « Tout copier »');
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('aucune puce n est atteignable par le focus (clavier '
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
      // Seul le champ du marchand reste atteignable.
      expect(FocusScope.of(bar).traversalDescendants, contains(merchantField));
    });
  });

  group('mesure', () {
    testWidgets('analytics carry field and surface, never the value', (
      tester,
    ) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, shoppingTestBid());
      for (final field in _fields) {
        await tester.tap(_chip(field));
        await tester.pump();
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 3));

      final events = copiedEvents();
      expect(events, [
        for (final field in _fields)
          {'merchant': 'zara', 'field': field, 'surface': 'keyboard_bar'},
      ]);
      final flat = events.map((e) => e.values.join('|')).join('|');
      for (final leak in [
        'Moussa',
        'Pyrénées',
        '75020',
        'Paris',
        'Bât',
        'France',
        '+336',
        '612345678',
      ]) {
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
      await tester.tap(_chip('all'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(copiedEvents().single, {
        'field': 'all',
        'surface': 'keyboard_bar',
      });
    });

    testWidgets('boutique de la vitrine servie par le back : son code, comme '
        'les mesures de sélection et de colis', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            merchantCode: 'sephora',
            merchantName: 'Sephora',
          ),
        ),
      );
      await tester.tap(_chip('all'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(copiedEvents().single, {
        'merchant': 'sephora',
        'field': 'all',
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
    for (final scale in [1.0, 2.0]) {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        testWidgets('chips fit at 360 dp in ${locale.languageCode}, texte '
            '×$scale : une ligne, jamais rognées, aucun débordement', (
          tester,
        ) async {
          when(() => bids.getCounterpartyContact(any())).thenThrow(
            const ForbiddenException('hidden', kPhoneHiddenByUserCode),
          );
          await pump(
            tester,
            shoppingTestBid(),
            locale: locale,
            size: const Size(360, 640),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);

          /// Libellé de chaque puce [fields] sur une ligne, à sa largeur
          /// naturelle et à sa hauteur entière (jamais rogné), dans la
          /// puce, elle-même entière dans la barre.
          Future<void> expectLabelsFit(List<String> fields) async {
            for (final field in fields) {
              await tester.ensureVisible(_chip(field));
              await tester.pump();
              final labels = find.descendant(
                of: _chip(field),
                matching: find.byType(RichText),
              );
              expect(labels, findsWidgets, reason: field);
              final chip = tester.getRect(_chip(field));
              for (final element in labels.evaluate()) {
                final p = element.renderObject! as RenderParagraph;
                expect(p.didExceedMaxLines, isFalse, reason: field);
                expect(
                  p.getMaxIntrinsicWidth(double.infinity),
                  lessThanOrEqualTo(p.size.width + 0.5),
                  reason: '$field : largeur',
                );
                expect(
                  p.getMinIntrinsicHeight(p.size.width),
                  lessThanOrEqualTo(p.size.height + 0.5),
                  reason: '$field : libellé rogné en hauteur',
                );
                final label = tester.getRect(
                  find.byElementPredicate((e) => identical(e, element)),
                );
                expect(label.top, greaterThanOrEqualTo(chip.top - 0.5));
                expect(label.bottom, lessThanOrEqualTo(chip.bottom + 0.5));
              }
              final bar = tester.getRect(_bar);
              expect(chip.top, greaterThanOrEqualTo(bar.top - 0.5));
              expect(chip.bottom, lessThanOrEqualTo(bar.bottom + 0.5));
              if (scale == 1) {
                expect(chip.height, 44, reason: field);
              } else {
                expect(chip.height, greaterThanOrEqualTo(44), reason: field);
              }
            }
            if (scale == 1) {
              expect(tester.getSize(_bar).height, ShoppingCopyBar.height);
            }
            expect(tester.takeException(), isNull);
          }

          await expectLabelsFit(_fields);

          // États « Copié » et « Numéro masqué » : même règle.
          await tester.ensureVisible(_chip('extra'));
          await tester.pump();
          await tester.tap(_chip('extra'));
          await tester.pump();
          await expectLabelsFit(['extra']);
          await tester.ensureVisible(_chip('phone'));
          await tester.pump();
          await tester.tap(_chip('phone'));
          await tester.pump();
          await tester.pump();
          expect(
            find.descendant(
              of: _chip('phone'),
              matching: find.text(
                locale == AppL10n.fr ? 'Numéro masqué' : 'Number hidden',
              ),
            ),
            findsOneWidget,
          );
          await expectLabelsFit(['phone', 'all']);
          await tester.pump(const Duration(seconds: 3));
        });
      }
    }
  });
}
