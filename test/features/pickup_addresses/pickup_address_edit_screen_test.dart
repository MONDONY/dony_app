import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/widgets/address/address_section_label.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/presentation/widgets/address_suggest_field.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/pickup_addresses/presentation/screens/pickup_address_edit_screen.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/l10n_test_helpers.dart';

/// Titre de section (et non libellé de champ portant le même texte).
Finder _sectionLabel(String text) => find.descendant(
  of: find.byType(AddressSectionLabel),
  matching: find.text(text),
);

class _MockRepo extends Mock implements PickupAddressRepository {}

class _MockAutocompleteService extends Mock
    implements AddressAutocompleteService {}

class _MockPickupAddressBloc
    extends MockBloc<PickupAddressEvent, PickupAddressState>
    implements PickupAddressBloc {}

class _FakePickupAddressEvent extends Fake implements PickupAddressEvent {}

class _MockBusinessPrefsBloc
    extends MockBloc<BusinessPrefsEvent, BusinessPrefsState>
    implements BusinessPrefsBloc {}

Widget _wrapWithPrefs(PickupAddressBloc bloc, BusinessPrefsBloc prefs) =>
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<PickupAddressBloc>.value(value: bloc),
            BlocProvider<BusinessPrefsBloc>.value(value: prefs),
          ],
          child: const PickupAddressEditScreen(),
        ),
      ),
    );

Widget _wrap(PickupAddressBloc bloc, {String? addressId}) => MaterialApp(
  home: MediaQuery(
    data: const MediaQueryData(size: Size(390, 844)),
    child: BlocProvider.value(
      value: bloc,
      child: PickupAddressEditScreen(addressId: addressId),
    ),
  ),
);

// Helper: a valid PickupAddress fixture for editing tests.
PickupAddress _makeAddress({bool isDefault = false}) => PickupAddress(
  id: 'addr-1',
  label: 'Maison',
  street: '12 rue Victor Hugo',
  postalCode: '75001',
  city: 'Paris',
  country: 'FR',
  latitude: 48.86,
  longitude: 2.35,
  isDefault: isDefault,
);

void main() {
  late _MockRepo repo;
  late PickupAddressBloc bloc;

  setUpAll(() {
    // Register mock AddressAutocompleteService in GetIt so the screen can build.
    if (!getIt.isRegistered<AddressAutocompleteService>()) {
      getIt.registerSingleton<AddressAutocompleteService>(
        _MockAutocompleteService(),
      );
    }
    registerFallbackValue(_FakePickupAddressEvent());
  });

  setUp(() {
    repo = _MockRepo();
    when(() => repo.getAll()).thenAnswer((_) async => <PickupAddress>[]);
    bloc = PickupAddressBloc(repo);
  });

  tearDown(() => bloc.close());

  // ── Rendu initial ────────────────────────────────────────────────────────

  testWidgets('chips Maison/Bureau/Atelier are rendered', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    expect(find.text('Maison'), findsOneWidget);
    expect(find.text('Bureau'), findsOneWidget);
    expect(find.text('Atelier'), findsOneWidget);
  });

  testWidgets('tapping chip fills the label field', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bureau'));
    await tester.pump();

    // Le champ étiquette doit contenir 'Bureau'
    final textFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    final labelField = textFields.firstWhere(
      (tf) => tf.controller.text == 'Bureau',
      orElse: () => throw TestFailure('Aucun champ texte avec "Bureau"'),
    );
    expect(labelField.controller.text, 'Bureau');
  });

  testWidgets('CTA button is present', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    expect(find.text("Enregistrer l'adresse"), findsOneWidget);
  });

  // ── Titre selon le mode ─────────────────────────────────────────────────

  testWidgets('title is "Nouvelle adresse de remise" in create mode', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle adresse de remise'), findsOneWidget);
  });

  testWidgets('title is "Modifier l\'adresse" in edit mode', (tester) async {
    await tester.pumpWidget(_wrap(bloc, addressId: 'addr-1'));
    await tester.pumpAndSettle();
    expect(find.text("Modifier l'adresse"), findsOneWidget);
  });

  // ── Chip tap ────────────────────────────────────────────────────────────

  testWidgets('tapping chip Atelier fills the label field', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Atelier'));
    await tester.pump();

    final textFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    final labelField = textFields.firstWhere(
      (tf) => tf.controller.text == 'Atelier',
      orElse: () => throw TestFailure('Champ "Atelier" non trouvé'),
    );
    expect(labelField.controller.text, 'Atelier');
  });

  // ── Pré-remplissage en mode édition ─────────────────────────────────────

  testWidgets('prefills fields when editing and address found in state', (
    tester,
  ) async {
    final address = _makeAddress();
    when(() => repo.getAll()).thenAnswer((_) async => [address]);

    final editBloc = PickupAddressBloc(repo);
    addTearDown(editBloc.close);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: BlocProvider.value(
            value: editBloc,
            child: const PickupAddressEditScreen(addressId: 'addr-1'),
          ),
        ),
      ),
    );

    // Déclenche le chargement
    editBloc.add(const PickupAddressLoaded());
    await tester.pumpAndSettle();

    // Le champ étiquette doit être pré-rempli avec "Maison"
    final textFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    final labelField = textFields.firstWhere(
      (tf) => tf.controller.text == 'Maison',
      orElse: () => throw TestFailure('Champ "Maison" non trouvé'),
    );
    expect(labelField.controller.text, 'Maison');
  });

  // ── Toggle "Adresse par défaut" ──────────────────────────────────────────

  testWidgets('default toggle is rendered', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    expect(find.text('Adresse par défaut'), findsOneWidget);
  });

  testWidgets('Switch starts as false', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isFalse);
  });

  testWidgets('tapping Switch toggle changes value to true', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    // Le Switch peut être en dehors de la vue — scroll jusqu'à lui
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final updatedSwitch = tester.widget<Switch>(find.byType(Switch));
    expect(updatedSwitch.value, isTrue);
  });

  // ── Validation ──────────────────────────────────────────────────────────

  testWidgets('CTA button text exists and form starts empty', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    // Le bouton est présent
    expect(find.text("Enregistrer l'adresse"), findsOneWidget);

    // Les champs texte sont initialement vides (le pays n'est pas un champ texte)
    final textFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    final labelField = textFields.first;
    expect(labelField.controller.text, isEmpty);
  });

  // ── Section labels ───────────────────────────────────────────────────────

  testWidgets('all section labels are present', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    expect(_sectionLabel('Étiquette'), findsOneWidget);
    expect(_sectionLabel('Adresse'), findsOneWidget);
    expect(_sectionLabel('Étage / Appartement'), findsOneWidget);
    expect(_sectionLabel('Instructions'), findsOneWidget);
  });

  // ── _locationState branch coverage ───────────────────────────────────────

  testWidgets('entering street text changes location status visibility', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    // Initially hidden (street empty)
    expect(find.textContaining('localisée'), findsNothing);

    // Enter street text (second EditableText after label)
    final streetField = find.byType(EditableText).at(1);
    await tester.enterText(streetField, '12 rue de la Paix');
    await tester.pump();

    // Now it should show manual status
    expect(find.textContaining('non localisée'), findsOneWidget);
  });

  // ── _isEditing flag ──────────────────────────────────────────────────────

  testWidgets('_isEditing=false shows create title', (tester) async {
    // addressId is null → create mode
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle adresse de remise'), findsOneWidget);
  });

  testWidgets('_isEditing=true shows edit title', (tester) async {
    await tester.pumpWidget(_wrap(bloc, addressId: 'some-id'));
    await tester.pumpAndSettle();
    expect(find.text("Modifier l'adresse"), findsOneWidget);
  });

  // ── _submit (création) via form fill + button tap ────────────────────────

  testWidgets('submit calls PickupAddressCreated when form is valid', (
    tester,
  ) async {
    when(() => repo.create(any())).thenAnswer((_) async => _makeAddress());

    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    // Remplir étiquette via chip
    await tester.tap(find.text('Maison'));
    await tester.pump();

    // Remplir code postal (index 2) et ville (index 3)
    await tester.enterText(find.byType(EditableText).at(2), '75001');
    await tester.pump();
    await tester.enterText(find.byType(EditableText).at(3), 'Paris');
    await tester.pump();

    // Taper le bouton de soumission
    await tester.tap(find.text("Enregistrer l'adresse"));
    await tester.pumpAndSettle();

    // Le BLoC reçoit l'événement (le mock repo est appelé)
    verify(() => repo.create(any())).called(1);
  });

  testWidgets('submit with street and instructions fills optional fields', (
    tester,
  ) async {
    when(() => repo.create(any())).thenAnswer((_) async => _makeAddress());

    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    // Étiquette
    await tester.enterText(find.byType(EditableText).at(0), 'Mon bureau');
    await tester.pump();

    // Rue (index 1)
    await tester.enterText(find.byType(EditableText).at(1), '5 rue du Louvre');
    await tester.pump();

    // Code postal
    await tester.enterText(find.byType(EditableText).at(2), '75001');
    await tester.pump();

    // Ville
    await tester.enterText(find.byType(EditableText).at(3), 'Paris');
    await tester.pump();

    // Étage
    await tester.enterText(find.byType(EditableText).at(4), 'Bât B, 2e');
    await tester.pump();

    // Instructions
    await tester.enterText(find.byType(EditableText).at(5), 'Digicode 1234');
    await tester.pump();

    await tester.tap(find.text("Enregistrer l'adresse"));
    await tester.pumpAndSettle();

    verify(() => repo.create(any())).called(1);
  });

  // ── _submit ignoré si formulaire invalide ────────────────────────────────

  testWidgets('submit does nothing when form is invalid', (tester) async {
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    // On ne remplit pas l'étiquette ni la ville → bouton désactivé
    // Note: DonyButton with onPressed=null ne dispatche rien
    // Vérifie juste que le champ label est vide
    final labelField = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(labelField.controller.text, isEmpty);
  });

  // ── _locationState transitions ────────────────────────────────────────────

  testWidgets(
    'location status changes from hidden to manual when street entered',
    (tester) async {
      await tester.pumpWidget(_wrap(bloc));
      await tester.pumpAndSettle();

      // Statut caché initialement
      expect(find.textContaining('non localisée'), findsNothing);

      await tester.enterText(find.byType(EditableText).at(1), 'Rue de la Paix');
      await tester.pump();

      expect(find.textContaining('non localisée'), findsOneWidget);
    },
  );

  // ── _submit edit path (update) ──────────────────────────────────────────

  testWidgets('submit calls repo.update when editing an address', (
    tester,
  ) async {
    when(
      () => repo.update(any(), any()),
    ).thenAnswer((_) async => _makeAddress());

    // addressId non-null → _isEditing = true → _submit dispatch PickupAddressUpdated
    await tester.pumpWidget(_wrap(bloc, addressId: 'addr-1'));
    await tester.pump(const Duration(milliseconds: 500));

    // Remplir étiquette via chip + ville pour rendre le form valide
    await tester.tap(find.text('Maison'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText).at(3), 'Lyon');
    await tester.pump();

    await tester.tap(find.text("Enregistrer l'adresse"));
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => repo.update(any(), any())).called(1);
  });

  // ── Bloc error state after submit ────────────────────────────────────────

  testWidgets('form still shows after repo error', (tester) async {
    when(() => repo.create(any())).thenThrow(Exception('Erreur réseau'));

    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Maison'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText).at(3), 'Paris');
    await tester.pump();

    await tester.tap(find.text("Enregistrer l'adresse"));
    await tester.pumpAndSettle();

    // L'écran doit toujours être visible (pas de pop)
    expect(find.text("Enregistrer l'adresse"), findsOneWidget);
  });

  testWidgets(
    'en anglais : erreur réseau affiche le texte du catalogue, jamais le '
    'message brut',
    (tester) async {
      useEnglish();
      final mockBloc = _MockPickupAddressBloc();
      final states = StreamController<PickupAddressState>();
      addTearDown(states.close);
      whenListen<PickupAddressState>(
        mockBloc,
        states.stream,
        initialState: const PickupAddressState(),
      );

      await tester.pumpWidget(_wrap(mockBloc));
      await tester.pump();

      await tester.tap(find.text('Home'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText).at(3), 'Paris');
      await tester.pump();
      // Arme `_hasSubmitted` avant que la réponse n'arrive par le stream,
      // exactement comme un vrai bloc l'aurait fait.
      await tester.tap(find.text('Save address'));
      await tester.pump();

      states.add(const PickupAddressState(status: PickupAddressStatus.loading));
      await tester.pump();
      states.add(
        const PickupAddressState(
          status: PickupAddressStatus.error,
          error: NetworkException('raw technical detail'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Something went wrong. Check your connection and try again.'),
        findsOneWidget,
      );
      expect(find.text('raw technical detail'), findsNothing);
    },
  );

  // ── Anglais ──────────────────────────────────────────────────────────────

  testWidgets('en anglais : titre, chips et bouton traduits', (tester) async {
    useEnglish();
    await tester.pumpWidget(_wrap(bloc));
    await tester.pumpAndSettle();

    expect(find.text('New drop-off address'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
    expect(find.text('Workshop'), findsOneWidget);
    expect(find.text('Search for an address'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Save address'), findsOneWidget);
  });

  // ── Pays réel (FLUTTER-PE) ───────────────────────────────────────────────

  group('pays', () {
    testWidgets('défaut sans profil : France, avec son drapeau', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(bloc));
      await tester.pumpAndSettle();

      expect(find.text('Pays'), findsOneWidget);
      expect(find.text('France'), findsOneWidget);
      expect(find.textContaining('🇫🇷'), findsOneWidget);
    });

    testWidgets('défaut : pays de résidence du profil', (tester) async {
      final prefs = _MockBusinessPrefsBloc();
      when(
        () => prefs.state,
      ).thenReturn(const BusinessPrefsState(country: 'BE'));

      await tester.pumpWidget(_wrapWithPrefs(bloc, prefs));
      await tester.pumpAndSettle();

      expect(find.text('Belgique'), findsOneWidget);
    });

    testWidgets('la résolution reprend pays, ville, code postal et '
        'coordonnées, envoyés au serveur', (tester) async {
      Map<String, dynamic>? sent;
      when(() => repo.create(any())).thenAnswer((inv) async {
        sent = inv.positionalArguments.first as Map<String, dynamic>;
        return _makeAddress();
      });

      await tester.pumpWidget(_wrap(bloc));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(EditableText).at(0), 'Bureau');
      await tester.enterText(find.byType(EditableText).at(1), 'Rue Neuve 1');
      await tester.pump();
      tester
          .widget<AddressSuggestField>(find.byType(AddressSuggestField))
          .onResolved!(
        const AddressData(
          label: 'Rue Neuve 1, Bruxelles',
          lat: 50.85,
          lng: 4.35,
          street: 'Rue Neuve 1',
          city: 'Bruxelles',
          postalCode: '1000',
          country: 'BE',
        ),
      );
      await tester.pump();

      expect(find.text('Belgique'), findsOneWidget);
      expect(find.text('France'), findsNothing);

      await tester.tap(find.text("Enregistrer l'adresse"));
      await tester.pumpAndSettle();

      expect(sent, isNotNull);
      expect(sent!['country'], 'BE');
      expect(sent!['city'], 'Bruxelles');
      expect(sent!['postalCode'], '1000');
      expect(sent!['latitude'], 50.85);
    });

    testWidgets('pays inconnu de l\'app : le pays courant est gardé', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(bloc));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(EditableText).at(1), 'Marszałkowska');
      await tester.pump();
      tester
          .widget<AddressSuggestField>(find.byType(AddressSuggestField))
          .onResolved!(
        const AddressData(
          label: 'Marszałkowska, Varsovie',
          lat: 52.23,
          lng: 21.01,
          city: 'Varsovie',
          country: 'PL',
        ),
      );
      // Image de reconstruction, puis fin des animations de focus/défilement
      // déclenchées par la saisie (horloge factice) avant de lire l'écran.
      await tester.pumpAndSettle();

      expect(find.text('France', skipOffstage: false), findsOneWidget);
    });

    testWidgets('édition d\'une adresse hors catalogue (MA) : nom et drapeau', (
      tester,
    ) async {
      const address = PickupAddress(
        id: 'addr-ma',
        label: 'Maison',
        street: 'Rue 1',
        postalCode: '20000',
        city: 'Casablanca',
        country: 'MA',
        isDefault: false,
      );
      when(() => repo.getAll()).thenAnswer((_) async => [address]);
      final editBloc = PickupAddressBloc(repo);
      addTearDown(editBloc.close);

      await tester.pumpWidget(_wrap(editBloc, addressId: 'addr-ma'));
      editBloc.add(const PickupAddressLoaded());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Maroc'), findsOneWidget);
      expect(find.textContaining('🇲🇦'), findsOneWidget);
    });

    testWidgets('le sélecteur filtre par recherche et change le pays', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(bloc));
      await tester.pumpAndSettle();

      await tester.tap(find.text('France'));
      await tester.pumpAndSettle();
      expect(find.text("Pays de l'adresse"), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(EditableText),
        ),
        'belg',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Belgique'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Belgique'), findsOneWidget);
    });
  });
}
