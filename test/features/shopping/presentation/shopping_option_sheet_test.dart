// Réglage « Je reçois des achats en ligne » : feuille partagée, ligne de
// l'écran du trajet, carte du récapitulatif de publication.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/presentation/reception_address_fields.dart';
import 'package:dony/features/shopping/presentation/shopping_option_publish_card.dart';
import 'package:dony/features/shopping/presentation/shopping_option_row.dart';
import 'package:dony/features/shopping/presentation/shopping_option_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_option_test_helpers.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

/// Compte du voyageur, avec son numéro vérifié.
const _account = UserModel(
  id: 'trav-1',
  firstName: 'Moussa',
  lastName: 'Koné',
  phoneNumber: '+33612345678',
  roles: ['TRAVELER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
);

final _save = find.byKey(const Key('shopping-option-save'));
final _disable = find.byKey(const Key('shopping-option-disable'));
final _row = find.byKey(const Key('shopping-option-row'));
final _card = find.byKey(const Key('shopping-option-publish-card'));
final _switch = find.byKey(const Key('shopping-option-switch'));

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

AnnouncementModel _trip({
  String status = 'ACTIVE',
  TransportMode mode = TransportMode.plane,
  double price = 10,
  List<String>? refused,
  StoreModel? store,
}) => AnnouncementModel(
  id: 'trip-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: DateTime(2027, 1, 20),
  availableKg: 10,
  totalKg: 20,
  pricePerKg: price,
  status: status,
  transportMode: mode,
  refusedTypes: refused,
  departureStore: store,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

void main() {
  late ShoppingOptionFakes fakes;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
  });

  setUp(() async {
    await getIt.reset();
    DonySnackbar.clearDedup();
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(true);
    fakes = registerShoppingOptionFakes();
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 1000),
    UserModel? user,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
        builder: (context, child) {
          if (user == null) return child!;
          final auth = _MockAuthBloc();
          when(() => auth.state).thenReturn(AuthAuthenticated(user));
          return BlocProvider<AuthBloc>.value(value: auth, child: child);
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> touch(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, Finder button) =>
      tester.widget<DonyButton>(button).onPressed != null;

  group('feuille', () {
    late List<TripShoppingOption?> results;

    Future<void> open(
      WidgetTester tester, {
      TripShoppingOption current = const TripShoppingOption(),
      String? tripId = 'trip-1',
      List<String> refused = const [],
      Locale locale = AppL10n.fr,
      Size size = const Size(400, 1000),
      UserModel? user,
    }) async {
      results = [];
      await pump(
        tester,
        user: user,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await ShoppingOptionSheet.show(
                context,
                current: current,
                tripId: tripId,
                example: 'Exemple : 1,5 kg = 15 € pour vous',
                refusedTypes: refused,
              ),
            ),
            child: const Text('ouvrir'),
          ),
        ),
        locale: locale,
        size: size,
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('jamais réglée : adresse par défaut, nom à écrire, 5 kg ; '
        '« Activer » enregistre et ferme', (tester) async {
      await open(tester);
      expect(find.text('Je reçois des achats en ligne'), findsOneWidget);
      expect(find.text('Où recevoir les colis ?'), findsOneWidget);
      expect(
        find.text(
          'Seul le client dont vous acceptez la commande voit ces infos.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('24 rue des Pyrénées'), findsOneWidget);
      expect(find.text('Exemple : 1,5 kg = 15 € pour vous'), findsOneWidget);
      expect(tester.widget<DonyButton>(_save).label, 'Activer');
      expect(enabled(tester, _save), isFalse);
      expect(_disable, findsNothing);
      // Les boutons vivent dans le pied collant.
      expect(
        find.ancestor(of: _save, matching: find.byType(SingleChildScrollView)),
        findsNothing,
      );

      await tester.enterText(_field('shopping-consent-name'), 'Moussa Koné');
      await tester.pumpAndSettle();
      expect(enabled(tester, _save), isTrue);
      await touch(tester, _save);

      expect(results.single, readyShoppingOption);
      verify(
        () => fakes.shopping.saveTripOption('trip-1', readyShoppingOption),
      ).called(1);
    });

    testWidgets('déjà allumée : son adresse, son nom et son poids repris ; '
        '« Désactiver » l\'éteint', (tester) async {
      await open(
        tester,
        current: const TripShoppingOption(
          enabled: true,
          maxKg: 8,
          pickupAddressId: 'addr-2',
          address: ShoppingReceptionAddress(
            label: 'Bureau',
            street: '8 avenue de France',
            postalCode: '75013',
            city: 'Paris',
            country: 'FR',
            recipientName: 'M. Koné',
          ),
          recipientName: 'M. Koné',
        ),
      );
      expect(find.textContaining('8 avenue de France'), findsOneWidget);
      expect(find.text('M. Koné'), findsOneWidget);
      expect(tester.widget<DonyButton>(_save).label, 'Enregistrer');
      await touch(tester, find.byKey(const Key('bid-weight-increment')));
      await touch(tester, _save);
      expect(results.single?.maxKg, 8.5);
      expect(results.single?.pickupAddressId, 'addr-2');
    });

    group('numéro à appeler pour la livraison', () {
      TripShoppingOption setting({String? phone}) => TripShoppingOption(
        enabled: true,
        maxKg: 5,
        pickupAddressId: 'addr-1',
        address: readyShoppingOption.address,
        recipientName: 'Moussa Koné',
        phone: phone,
      );

      testWidgets('jamais réglée : numéro du compte proposé, enregistré', (
        tester,
      ) async {
        await open(tester, user: _account);
        expect(deliveryPhoneText(tester), '+33612345678');
        await touch(tester, _save);
        expect(results.single?.phone, '+33612345678');
      });

      testWidgets('jamais réglée, numéro masqué : champ vide', (tester) async {
        setPhoneHidden(hidden: true);
        await open(tester, user: _account);
        expect(deliveryPhoneText(tester), isEmpty);
        await touch(tester, _save);
        expect(results.single, readyShoppingOption);
      });

      testWidgets('déjà réglée : son numéro repris ; laissé vide, il le '
          'reste', (tester) async {
        await open(
          tester,
          current: setting(phone: '+33700000000'),
          user: _account,
        );
        expect(deliveryPhoneText(tester), '+33700000000');
        await tester.ensureVisible(deliveryPhoneField);
        await tester.enterText(deliveryPhoneField, '');
        await tester.pumpAndSettle();
        await touch(tester, _save);
        expect(results.single?.phone, isNull);

        await open(tester, current: setting(), user: _account);
        expect(deliveryPhoneText(tester), isEmpty);
      });

      testWidgets('incomplet : rien ne s’enregistre', (tester) async {
        await open(tester, current: setting(), user: _account);
        await tester.ensureVisible(deliveryPhoneField);
        await tester.enterText(deliveryPhoneField, '12');
        await tester.pumpAndSettle();
        expect(enabled(tester, _save), isFalse);
      });
    });

    testWidgets('« Désactiver » : éteinte, réglage gardé', (tester) async {
      await open(tester, current: readyShoppingOption);
      await touch(tester, _disable);
      expect(results.single?.enabled, isFalse);
      expect(results.single?.pickupAddressId, 'addr-1');
    });

    testWidgets('contenus refusés sur le trajet rappelés', (tester) async {
      await open(tester, refused: const ['ELECTRONICS']);
      expect(find.byKey(const Key('shopping-option-refused')), findsOneWidget);
    });

    testWidgets('adresse supprimée entre-temps (404) : elle quitte le choix, '
        'le message s\'affiche, un nouvel essai passe', (tester) async {
      var calls = 0;
      when(() => fakes.shopping.saveTripOption(any(), any())).thenAnswer((
        i,
      ) async {
        if (calls++ == 0) {
          throw const NotFoundException(
            apiCode: 'shopping-pickup-address-not-found',
          );
        }
        return i.positionalArguments[1] as TripShoppingOption;
      });
      await open(tester, current: readyShoppingOption);
      await touch(tester, _save);
      expect(find.byKey(const Key('shopping-option-error')), findsOneWidget);
      expect(
        find.byKey(const Key('shopping-consent-address-addr-1')),
        findsNothing,
      );
      expect(find.textContaining('8 avenue de France'), findsOneWidget);
      await touch(tester, _save);
      expect(results.single?.pickupAddressId, 'addr-2');
    });

    testWidgets('carnet illisible : l\'adresse réglée reste choisie, rien à '
        'ressaisir', (tester) async {
      when(() => fakes.addresses.getAll()).thenThrow(const OfflineException());
      await open(tester, current: readyShoppingOption);
      expect(find.textContaining('24 rue des Pyrénées'), findsOneWidget);
      expect(find.byKey(const Key('shopping-consent-street')), findsNothing);
      await touch(tester, find.byKey(const Key('bid-weight-increment')));
      await touch(tester, _save);
      expect(results.single?.maxKg, 5.5);
      expect(results.single?.pickupAddressId, 'addr-1');
      verifyNever(() => fakes.addresses.create(any()));
    });

    testWidgets('adresse choisie : le complément se lit aussi', (tester) async {
      when(() => fakes.addresses.getAll()).thenAnswer(
        (_) async => const [
          PickupAddress(
            id: 'addr-1',
            label: 'Maison',
            street: '24 rue des Pyrénées',
            floorApartment: 'Bât. C, code 45B12',
            postalCode: '75020',
            city: 'Paris',
            country: 'FR',
            isDefault: true,
          ),
        ],
      );
      await open(tester, current: readyShoppingOption);
      expect(
        find.descendant(
          of: find.byKey(const Key('shopping-consent-saved-address')),
          matching: find.text('Bât. C, code 45B12'),
        ),
        findsOneWidget,
      );
    });

    for (final locale in const [AppL10n.fr, Locale('en')]) {
      testWidgets('${locale.languageCode} à 360 dp : « Code postal » tient sur '
          'une ligne', (tester) async {
        final l = lookupAppLocalizations(locale);
        await open(tester, locale: locale, size: const Size(360, 900));
        await touch(
          tester,
          find.byKey(const Key('shopping-consent-new-address')),
        );
        final label = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const Key('shopping-consent-postal')),
            matching: find.textContaining(
              l.pickupAddressPostalFieldLabel,
              findRichText: true,
            ),
          ),
        );
        expect(
          label.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(label.size.width + 0.5),
        );
      });
    }

    testWidgets('complément d\'adresse : jamais plus long que ce que le carnet '
        'accepte', (tester) async {
      await open(tester);
      await touch(
        tester,
        find.byKey(const Key('shopping-consent-new-address')),
      );
      final extra = _field('shopping-consent-extra');
      await tester.enterText(
        extra,
        'Bâtiment C, escalier 2, 4e étage gauche, code 45B12',
      );
      await tester.pump();
      expect(
        tester.widget<EditableText>(extra).controller.text,
        hasLength(kPickupAddressExtraMaxLength),
      );
    });

    testWidgets('fermée pendant l\'enregistrement : impossible, puis elle se '
        'ferme seule', (tester) async {
      final answer = Completer<TripShoppingOption>();
      when(
        () => fakes.shopping.saveTripOption(any(), any()),
      ).thenAnswer((_) => answer.future);
      await open(tester, current: readyShoppingOption);
      await tester.ensureVisible(_save);
      await tester.tap(_save);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Où recevoir les colis ?'), findsOneWidget);
      answer.complete(readyShoppingOption);
      await tester.pumpAndSettle();
      expect(results.single, readyShoppingOption);
      expect(tester.takeException(), isNull);
    });

    for (final locale in const [AppL10n.fr, Locale('en')]) {
      testWidgets('${locale.languageCode} à 360 dp : aucun débordement', (
        tester,
      ) async {
        await open(
          tester,
          current: readyShoppingOption,
          locale: locale,
          size: const Size(360, 740),
          refused: const ['ELECTRONICS', 'FOOD'],
        );
        expect(tester.takeException(), isNull);
        _expectLabelsFit(tester);
        // Libellé du compteur entier, à côté des deux boutons.
        final label = tester.renderObject<RenderParagraph>(
          find.text(lookupAppLocalizations(locale).shoppingOptionMaxWeight),
        );
        expect(label.didExceedMaxLines, isFalse);
      });
    }
  });

  group('ligne de l\'écran du trajet', () {
    void serve(TripShoppingOption option) => when(
      () => fakes.shopping.tripOption('trip-1'),
    ).thenAnswer((_) async => option);

    test('proposée sur un trajet en avion ouvert, pour un compte qui voit le '
        'Shopping', () {
      expect(ShoppingOptionRow.shows(_trip()), isTrue);
      expect(ShoppingOptionRow.shows(_trip(status: 'DRAFT')), isTrue);
      expect(ShoppingOptionRow.shows(_trip(status: 'IN_PROGRESS')), isFalse);
      expect(ShoppingOptionRow.shows(_trip(mode: TransportMode.car)), isFalse);
      expect(
        ShoppingOptionRow.shows(
          _trip(
            store: const StoreModel(id: 's1', name: 'Barbès'),
          ),
        ),
        isFalse,
      );
      setShoppingAccountFlag(false);
      expect(ShoppingOptionRow.shows(_trip()), isFalse);
    });

    testWidgets('éteinte : ce qu\'il pourrait gagner ; allumée depuis la '
        'feuille : son réglage', (tester) async {
      serve(readyShoppingOption.withEnabled(enabled: false));
      await pump(tester, ShoppingOptionRow(trip: _trip()));
      expect(find.textContaining('Exemple : 1,5 kg = 15'), findsOneWidget);

      await touch(tester, _row);
      await touch(tester, _save);
      expect(find.text('Maison, 5 kg maximum'), findsOneWidget);
      expect(find.text('Option enregistrée.'), findsOneWidget);
    });

    testWidgets('sans prix au kilo : pas d\'exemple inventé', (tester) async {
      serve(const TripShoppingOption());
      await pump(tester, ShoppingOptionRow(trip: _trip(price: 0)));
      expect(find.textContaining('Exemple'), findsNothing);
      expect(find.textContaining('Un client commande chez'), findsOneWidget);
    });

    testWidgets('adresse supprimée : à choisir de nouveau', (tester) async {
      serve(
        const TripShoppingOption(enabled: true, recipientName: 'Moussa Koné'),
      );
      await pump(tester, ShoppingOptionRow(trip: _trip()));
      expect(find.text('Choisissez une adresse de réception'), findsOneWidget);
    });

    testWidgets('le nom de l\'adresse reste sous le masque du replay', (
      tester,
    ) async {
      serve(readyShoppingOption);
      await pump(tester, ShoppingOptionRow(trip: _trip()));
      expect(
        find.ancestor(
          of: find.text('Maison, 5 kg maximum'),
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
      );
    });

    testWidgets('back sans la route, ou trajet fermé aux achats : rien', (
      tester,
    ) async {
      when(
        () => fakes.shopping.tripOption('trip-1'),
      ).thenThrow(const NotFoundException());
      await pump(tester, ShoppingOptionRow(trip: _trip()));
      expect(_row, findsNothing);

      serve(const TripShoppingOption(available: false));
      await pump(
        tester,
        ShoppingOptionRow(key: const Key('autre'), trip: _trip()),
      );
      expect(_row, findsNothing);
    });
  });

  group('carte du récapitulatif de publication', () {
    late ShoppingOptionDraftCubit draft;

    Future<void> card(
      WidgetTester tester,
      TripShoppingOption? option, {
      TransportMode? mode = TransportMode.plane,
      bool store = false,
      Locale locale = AppL10n.fr,
      Size size = const Size(400, 1000),
    }) async {
      draft = getIt<ShoppingOptionDraftCubit>();
      addTearDown(draft.close);
      if (option != null) draft.changed(option);
      await pump(
        tester,
        BlocProvider<ShoppingOptionDraftCubit>.value(
          value: draft,
          child: ShoppingOptionPublishCard(
            transportMode: mode,
            hasDepartureStore: store,
            netPricePerKg: 10,
            currency: SupportedCurrency.eur,
            refusedTypes: const [],
          ),
        ),
        locale: locale,
        size: size,
      );
    }

    testWidgets('déjà réglée une fois : allumée d\'un geste, sans feuille', (
      tester,
    ) async {
      await card(tester, readyShoppingOption.withEnabled(enabled: false));
      expect(find.textContaining('Exemple : 1,5 kg = 15'), findsOneWidget);
      // Même style que les interrupteurs voisins du récapitulatif.
      expect(
        tester.widget<Switch>(_switch).activeThumbColor,
        Theme.of(tester.element(_switch)).colorScheme.primary,
      );
      await touch(tester, _switch);
      expect(draft.state?.ready, isTrue);
      expect(find.text('Maison, 5 kg maximum'), findsOneWidget);
      expect(_save, findsNothing);
      await touch(tester, _switch);
      expect(draft.state?.enabled, isFalse);
      // Rien ne part avant la publication.
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
    });

    testWidgets('jamais réglée : l\'interrupteur ouvre la feuille ; fermée, '
        'il reste éteint', (tester) async {
      await card(tester, const TripShoppingOption());
      await touch(tester, _switch);
      expect(find.text('Où recevoir les colis ?'), findsOneWidget);
      await touch(tester, find.byTooltip('Fermer'));
      expect(draft.state?.enabled, isFalse);

      await touch(tester, _switch);
      await tester.enterText(_field('shopping-consent-name'), 'Moussa Koné');
      await tester.pumpAndSettle();
      await touch(tester, _save);
      expect(draft.state, readyShoppingOption);
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
    });

    testWidgets('autre mode, départ en magasin, réglage pas lu ou compte sans '
        'Shopping : rien', (tester) async {
      await card(tester, readyShoppingOption, mode: TransportMode.car);
      expect(_card, findsNothing);
      await card(tester, readyShoppingOption, store: true);
      expect(_card, findsNothing);
      await card(tester, null);
      expect(_card, findsNothing);
      setShoppingAccountFlag(false);
      await card(tester, readyShoppingOption);
      expect(_card, findsNothing);
    });

    for (final locale in const [AppL10n.fr, Locale('en')]) {
      testWidgets('${locale.languageCode} à 360 dp : aucun débordement', (
        tester,
      ) async {
        await card(
          tester,
          readyShoppingOption,
          locale: locale,
          size: const Size(320, 700),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

/// Aucun libellé de `DonyButton` rapetissé par son `FittedBox`.
void _expectLabelsFit(WidgetTester tester) {
  for (final button in tester.widgetList<DonyButton>(find.byType(DonyButton))) {
    final label = find.descendant(
      of: find.byWidget(button),
      matching: find.text(button.label),
    );
    if (label.evaluate().isEmpty) continue;
    final fitted = find.ancestor(of: label, matching: find.byType(FittedBox));
    if (fitted.evaluate().isEmpty) continue;
    expect(
      tester.getSize(label).width,
      lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
      reason: button.label,
    );
  }
}
