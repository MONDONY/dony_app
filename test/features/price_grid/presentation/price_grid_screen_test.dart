import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/features/price_grid/presentation/price_grid_screen.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/commission_grid_test_doubles.dart';
import '../../../helpers/currency_test_doubles.dart';
import '../../../helpers/l10n_test_helpers.dart';

class _MockPriceGridBloc extends MockBloc<PriceGridEvent, PriceGridState>
    implements PriceGridBloc {}

const _suitcase = PriceGridItemModel(
  id: 'a1',
  label: 'Valise 23 kg',
  unitPriceNet: 150,
  unitPriceDisplay: 157.5,
  position: 1,
);

/// Article enregistré par l'ancienne feuille sous un nom de catégorie.
const _legacyOther = PriceGridItemModel(
  id: 'a2',
  label: 'Autre',
  unitPriceNet: 12,
  unitPriceDisplay: 12.6,
  position: 2,
);

const _legacyPhones = PriceGridItemModel(
  id: 'a3',
  label: 'Téléphone & électronique',
  unitPriceNet: 15,
  unitPriceDisplay: 15.75,
  position: 3,
);

/// Bloc simulé dans [state], dont `whenIdle` répond tout de suite (réussi).
/// [states] permet de pousser d'autres états une fois l'écran affiché ;
/// [saving] dit si un enregistrement est en cours (aucun par défaut).
_MockPriceGridBloc _blocWith(
  PriceGridState state, {
  Stream<PriceGridState>? states,
  ValueNotifier<bool>? saving,
}) {
  final bloc = _MockPriceGridBloc();
  whenListen(
    bloc,
    states ?? const Stream<PriceGridState>.empty(),
    initialState: state,
  );
  when(() => bloc.whenIdle()).thenAnswer((_) async => true);
  final notifier = saving ?? ValueNotifier<bool>(false);
  if (saving == null) addTearDown(notifier.dispose);
  when(() => bloc.saving).thenReturn(notifier);
  return bloc;
}

/// Ouvre l'écran par-dessus une page de départ, comme `context.push` de
/// l'app, pour que « Terminé » ait où revenir.
Future<void> _open(
  WidgetTester tester,
  PriceGridBloc bloc, {
  List<PriceGridSuggestion> suggestions = const [],
  Size size = const Size(420, 1400),
  ThemeData? theme,
  double textScale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(
        path: '/start',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => context.push('/grid'),
              child: const Text('Page de départ'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/grid',
        builder: (_, _) => BlocProvider<PriceGridBloc>.value(
          value: bloc,
          child: PriceGridScreen(suggestions: suggestions),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      theme: theme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
  await tester.tap(find.text('Page de départ'));
  if (settle) {
    // Les cartes apparaissent en fondu (flutter_animate) : laisser finir.
    await tester.pumpAndSettle();
  } else {
    // Squelette : sa pulsation ne s'arrête jamais, pumpAndSettle bouclerait.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// Texte égal à [expected], espaces insécables (formats de prix) comptés comme
/// des espaces.
Finder _text(String expected) => find.byWidgetPredicate(
  (w) => w is Text && _plain(w.data) == _plain(expected),
);

String _plain(String? s) => (s ?? '').replaceAll(RegExp(r'[  ]'), ' ');

DonyButton _doneButton(WidgetTester tester) =>
    tester.widget<DonyButton>(find.byKey(const Key('price-grid-done')));

String _count(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('price-grid-count'))).data!;

/// Libellé du [DonyButton] de clé [key].
Finder _buttonLabel(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(Text));

/// Échelle à laquelle un texte est réellement peint : 1 s'il est à sa taille
/// normale, moins si le `FittedBox` de [DonyButton] l'a rétréci. `getSize`
/// donne la taille de mise en page, `getRect` celle peinte à l'écran.
double _paintedScale(WidgetTester tester, Finder text) =>
    tester.getRect(text).width / tester.getSize(text).width;

void main() {
  setUpAll(() {
    // mocktail exige une valeur de repli pour capturer les events du BLoC.
    registerFallbackValue(const PriceGridLoadRequested());
  });

  group('PriceGridScreen : états', () {
    testWidgets('état initial : demande le chargement', (tester) async {
      final bloc = _blocWith(const PriceGridInitial());
      await _open(tester, bloc, settle: false);

      verify(() => bloc.add(any(that: isA<PriceGridLoadRequested>())));
    });

    testWidgets('chargement : 8 cartes squelette, titre déjà là', (
      tester,
    ) async {
      await _open(tester, _blocWith(const PriceGridLoading()), settle: false);

      expect(find.byKey(const Key('price-tile-skeleton')), findsNWidgets(8));
      expect(find.text('Mes prix par article'), findsOneWidget);
      expect(find.byKey(const Key('price-grid-done')), findsNothing);
    });

    testWidgets('erreur de chargement : vue d\'erreur, jamais le message '
        'brut, Réessayer relance', (tester) async {
      final bloc = _blocWith(
        const PriceGridError(NetworkException('detail technique brut')),
      );
      await _open(tester, bloc, settle: false);
      await tester.pump(const Duration(seconds: 5));

      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('detail technique brut'), findsNothing);
      expect(find.byType(PriceItemTile), findsNothing);

      clearInteractions(bloc);
      await tester.tap(find.text('Réessayer'));
      verify(
        () => bloc.add(any(that: isA<PriceGridLoadRequested>())),
      ).called(1);
    });
  });

  group('PriceGridScreen : vitrine', () {
    testWidgets('grille vide : 7 objets + Autre chose, « Aucun article pour '
        'l\'instant »', (tester) async {
      await _open(tester, _blocWith(const PriceGridLoaded([])));

      expect(find.byType(PriceItemTile), findsNWidgets(7));
      expect(find.text('Autre chose'), findsOneWidget);
      expect(find.text('Mes prix par article'), findsOneWidget);
      expect(
        find.text('Touchez ce que vous prenez, puis fixez votre prix.'),
        findsOneWidget,
      );
      expect(_count(tester), 'Aucun article pour l\'instant');
      // Rien n'est pris : aucune coche, aucun prix.
      expect(find.byKey(const Key('price-tile-check')), findsNothing);
      // Plus aucune trace de l'ancien éditeur.
      expect(find.text('Nouvelle étiquette'), findsNothing);
      expect(find.text('Réordonner'), findsNothing);
      expect(find.text('Ajouter ces prix'), findsNothing);
    });

    testWidgets('article enregistré « Valise 23 kg » à 150 : carte prise, prix '
        '150 €, compteur 1', (tester) async {
      await _open(tester, _blocWith(const PriceGridLoaded([_suitcase])));

      final card = find.byKey(const ValueKey('price-tile-a1'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: _text('150 €')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byKey(const Key('price-tile-check')),
        ),
        findsOneWidget,
      );
      // L'article a pris la carte de l'objet : toujours 7 objets, aucun en
      // double hors vitrine.
      expect(find.byType(PriceItemTile), findsNWidgets(7));
      expect(
        _count(tester),
        '1 article à votre prix · valable sur tous vos trajets',
      );
    });

    testWidgets('anciens articles « Autre » et « Téléphone & électronique » '
        'affichés tels quels en cartes hors vitrine', (tester) async {
      await _open(
        tester,
        _blocWith(const PriceGridLoaded([_legacyOther, _legacyPhones])),
      );

      // Nom brut, jamais traduit ni rattaché à « Téléphone ».
      expect(find.text('Autre'), findsOneWidget);
      expect(find.text('Téléphone & électronique'), findsOneWidget);
      expect(find.byType(PriceItemTile), findsNWidgets(9));
      expect(find.byKey(const Key('price-tile-check')), findsNWidgets(2));
      expect(
        _count(tester),
        '2 articles à votre prix · valables sur tous vos trajets',
      );
    });

    testWidgets('prix de route : carte pas prise de plus, catégorie cachée, '
        'rien ajouté sans toucher', (tester) async {
      final bloc = _blocWith(const PriceGridLoaded([]));
      await _open(
        tester,
        bloc,
        suggestions: const [
          PriceGridSuggestion(label: 'Vélo', unitPriceNet: 30),
          PriceGridSuggestion(label: 'Autre', unitPriceNet: 10),
          PriceGridSuggestion(label: 'Valise 23 kg', unitPriceNet: 60),
        ],
      );

      expect(find.text('Vélo'), findsOneWidget);
      expect(find.text('Autre'), findsNothing);
      expect(find.byType(PriceItemTile), findsNWidgets(8));
      expect(find.byKey(const Key('price-tile-check')), findsNothing);
      verifyNever(
        () => bloc.add(any(that: isA<PriceGridSuggestionsAddRequested>())),
      );
      verifyNever(() => bloc.add(any(that: isA<PriceGridItemAddRequested>())));
    });

    testWidgets('toucher une carte ouvre sa feuille ; toucher Autre chose '
        'ouvre la sienne', (tester) async {
      await _open(
        tester,
        _blocWith(const PriceGridLoaded([])),
        size: const Size(420, 2000),
      );

      await tester.tap(find.byKey(const ValueKey('price-tile-suitcase23')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('price-item-submit')), findsOneWidget);
      expect(find.text('Valise de soute standard'), findsOneWidget);

      Navigator.of(
        tester.element(find.byKey(const Key('price-item-submit'))),
        rootNavigator: true,
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('price-item-submit')), findsNothing);

      await tester.tap(find.byKey(const Key('price-tile-other')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('price-other-submit')), findsOneWidget);
      expect(
        find.text('Écrivez ce que vous prenez, puis votre prix.'),
        findsOneWidget,
      );
    });

    testWidgets('carte prise : la feuille propose de garder ou retirer', (
      tester,
    ) async {
      await _open(
        tester,
        _blocWith(const PriceGridLoaded([_suitcase])),
        size: const Size(420, 2000),
      );

      await tester.tap(find.byKey(const ValueKey('price-tile-a1')));
      await tester.pumpAndSettle();

      expect(_text('Garder à 150 €'), findsOneWidget);
      expect(find.text('Retirer cet article'), findsOneWidget);
    });
  });

  group('PriceGridScreen : bas d\'écran', () {
    testWidgets('frais de service : phrase sans grille', (tester) async {
      await _open(tester, _blocWith(const PriceGridLoaded([_suitcase])));

      expect(
        find.text(
          'Yadony ajoute ses frais de service au prix que vous saisissez. '
          'Vous encaissez exactement votre montant.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('frais de service : sous grille, dit qui paie', (tester) async {
      useTestCommissionGrid();
      await _open(tester, _blocWith(const PriceGridLoaded([_suitcase])));

      expect(find.textContaining('payés par l\'expéditeur'), findsOneWidget);
    });

    testWidgets('Terminé attend whenIdle puis revient', (tester) async {
      final idle = Completer<bool>();
      final bloc = _blocWith(const PriceGridLoaded([_suitcase]));
      when(bloc.whenIdle).thenAnswer((_) => idle.future);
      await _open(tester, bloc);

      await tester.tap(find.byKey(const Key('price-grid-done')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Un enregistrement est en cours : l'écran reste, le bouton patiente,
      // et un second toucher ne dépile rien de plus.
      expect(find.byType(PriceGridScreen), findsOneWidget);
      expect(
        tester
            .widget<DonyButton>(find.byKey(const Key('price-grid-done')))
            .isLoading,
        isTrue,
      );
      await tester.tap(find.byKey(const Key('price-grid-done')));
      await tester.pump();
      verify(bloc.whenIdle).called(1);

      idle.complete(true);
      await tester.pumpAndSettle();

      expect(find.byType(PriceGridScreen), findsNothing);
      expect(find.text('Page de départ'), findsOneWidget);
    });

    testWidgets('Terminé, enregistrement refusé : la vitrine reste, le bouton '
        'redevient actif', (tester) async {
      final idle = Completer<bool>();
      final bloc = _blocWith(const PriceGridLoaded([_suitcase]));
      when(bloc.whenIdle).thenAnswer((_) => idle.future);
      await _open(tester, bloc);

      await tester.tap(find.byKey(const Key('price-grid-done')));
      await tester.pump();
      idle.complete(false);
      await tester.pumpAndSettle();

      // La carte a repris son état et le message s'affiche ici : partir
      // ferait croire que le prix est enregistré.
      expect(find.byType(PriceGridScreen), findsOneWidget);
      expect(_doneButton(tester).isLoading, isFalse);

      // Un nouveau toucher repart pour un tour.
      await tester.tap(find.byKey(const Key('price-grid-done')));
      await tester.pumpAndSettle();
      verify(bloc.whenIdle).called(2);
      expect(find.byType(PriceGridScreen), findsOneWidget);
    });

    testWidgets('Terminé, feuille ouverte pendant l\'attente : la feuille '
        'reste ouverte, le bouton redevient actif', (tester) async {
      final idle = Completer<bool>();
      final bloc = _blocWith(const PriceGridLoaded([_suitcase]));
      when(bloc.whenIdle).thenAnswer((_) => idle.future);
      await _open(tester, bloc, size: const Size(420, 2000));

      await tester.tap(find.byKey(const Key('price-grid-done')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('price-tile-a1')));
      // Le bouton « Terminé » tourne : pumpAndSettle n'en finirait pas.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('price-item-submit')), findsOneWidget);

      idle.complete(true);
      await tester.pumpAndSettle();

      // `pop` aurait fermé la feuille à la place de l'écran.
      expect(find.byKey(const Key('price-item-submit')), findsOneWidget);
      expect(find.byType(PriceGridScreen), findsOneWidget);
      expect(_doneButton(tester).isLoading, isFalse);
    });

    testWidgets('erreur d\'action : message affiché, la vitrine reste, '
        'Terminé ne bloque pas', (tester) async {
      final states = StreamController<PriceGridState>();
      addTearDown(states.close);
      final bloc = _blocWith(
        const PriceGridLoaded([_suitcase]),
        states: states.stream,
      );
      await _open(tester, bloc);

      // Ce que fait `_mutate` quand le serveur refuse : l'erreur, puis la
      // grille d'avant. Une image est peinte entre les deux : la vitrine ne
      // doit jamais céder la place à la vue d'erreur de chargement.
      states.add(const PriceGridError(NetworkException('refus brut')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('connexion'), findsWidgets);
      expect(find.text('refus brut'), findsNothing);
      expect(find.byType(PriceItemTile), findsNWidgets(7));
      expect(find.text('Réessayer'), findsNothing);
      expect(find.byKey(const Key('price-grid-done')), findsOneWidget);

      states.add(const PriceGridLoaded([_suitcase]));
      await tester.pump();
      expect(find.byType(PriceItemTile), findsNWidgets(7));

      // Laisser partir le message avant de quitter.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('price-grid-done')));
      await tester.pumpAndSettle();

      expect(find.byType(PriceGridScreen), findsNothing);
    });
  });

  group('PriceGridScreen : retour pendant un enregistrement', () {
    testWidgets('retour Android : l\'écran reste, geste iOS coupé, puis il '
        'revient à la fin, une seule fois', (tester) async {
      final saving = ValueNotifier<bool>(false);
      addTearDown(saving.dispose);
      final idle = Completer<bool>();
      final bloc = _blocWith(
        const PriceGridLoaded([_suitcase]),
        saving: saving,
      );
      when(bloc.whenIdle).thenAnswer((_) => idle.future);
      await _open(tester, bloc);

      saving.value = true;
      await tester.pump();
      final route = ModalRoute.of(tester.element(find.byType(Scaffold).last))!;
      // `doNotPop` : le geste de retour d'iOS est désactivé.
      expect(route.popDisposition, RoutePopDisposition.doNotPop);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PriceGridScreen), findsOneWidget);
      verify(bloc.whenIdle).called(1);

      saving.value = false;
      idle.complete(true);
      await tester.pumpAndSettle();

      expect(find.byType(PriceGridScreen), findsNothing);
      expect(find.text('Page de départ'), findsOneWidget);
    });

    testWidgets('retour de la barre : attend aussi la fin', (tester) async {
      final saving = ValueNotifier<bool>(true);
      addTearDown(saving.dispose);
      final idle = Completer<bool>();
      final bloc = _blocWith(
        const PriceGridLoaded([_suitcase]),
        saving: saving,
      );
      when(bloc.whenIdle).thenAnswer((_) => idle.future);
      await _open(tester, bloc);

      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(PriceGridScreen), findsOneWidget);

      saving.value = false;
      idle.complete(false);
      await tester.pumpAndSettle();

      // Le retour a été demandé : il part, même après un refus (le message
      // s'affiche sur l'écran précédent).
      expect(find.byType(PriceGridScreen), findsNothing);
      expect(find.text('Page de départ'), findsOneWidget);
    });

    testWidgets('sans enregistrement en cours : le retour part tout de suite', (
      tester,
    ) async {
      final bloc = _blocWith(const PriceGridLoaded([_suitcase]));
      await _open(tester, bloc);

      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();

      expect(find.byType(PriceGridScreen), findsNothing);
      verifyNever(bloc.whenIdle);
    });
  });

  group('PriceGridScreen : tailles et thèmes', () {
    for (final english in [false, true]) {
      testWidgets('360 dp, ${english ? 'EN' : 'FR'}, XOF : aucun débordement, '
          'libellés sur une ligne à taille normale', (tester) async {
        if (english) useEnglish();
        registerCurrencyPreference('XOF');
        // Vraies polices et vrai thème : la police de repli des tests (un
        // carré par caractère) est bien plus large que Plus Jakarta Sans.
        await loadAppFonts();
        await _open(
          tester,
          _blocWith(const PriceGridLoaded([])),
          suggestions: [
            PriceGridSuggestion(
              label: english ? '23 kg suitcase' : 'Valise 23 kg',
              unitPriceNet: 25000,
            ),
          ],
          size: const Size(360, 780),
          theme: AppTheme.light(),
        );
        expect(tester.takeException(), isNull);

        // Feuille de l'objet, montant de la route déjà mis : 25 000 F CFA.
        await tester.tap(find.byKey(const ValueKey('price-tile-suitcase23')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        const submit = Key('price-item-submit');
        const done = Key('price-grid-done');
        expect(
          _plain(tester.widget<DonyButton>(find.byKey(submit)).label),
          english ? 'Add for 25 000 F CFA' : 'Je prends à 25 000 F CFA',
        );
        expect(
          tester.widget<Text>(_buttonLabel(done)).data,
          english ? 'Done' : 'Terminé',
        );

        // Ni rétréci par le FittedBox du bouton, ni plus petit que le libellé
        // court « Terminé » / « Done », peint de la même façon.
        expect(_paintedScale(tester, _buttonLabel(submit)), closeTo(1, 1e-6));
        expect(_paintedScale(tester, _buttonLabel(done)), closeTo(1, 1e-6));
        expect(
          tester.getRect(_buttonLabel(submit)).height,
          tester.getRect(_buttonLabel(done)).height,
        );
        // Une seule ligne : le bouton garde sa hauteur.
        expect(tester.getSize(find.byKey(submit)).height, 54);
      });
    }

    testWidgets('la mesure voit bien un libellé rétréci (garde-fou du test)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await loadAppFonts();
      const key = Key('long');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: DonyButton(
                  key: key,
                  label: 'Je prends à 25 000 F CFA ' * 3,
                  onPressed: () {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(_paintedScale(tester, _buttonLabel(key)), lessThan(0.9));
    });

    testWidgets('mode sombre et texte à 1,5 : aucun débordement', (
      tester,
    ) async {
      await loadAppFonts();
      await _open(
        tester,
        _blocWith(const PriceGridLoaded([_suitcase, _legacyPhones])),
        size: const Size(360, 780),
        theme: AppTheme.dark(),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);

      // Faire défiler jusqu'à la dernière rangée (« Autre chose »).
      await tester.dragUntilVisible(
        find.byKey(const Key('price-tile-other')),
        find.byType(CustomScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        _paintedScale(tester, _buttonLabel(const Key('price-grid-done'))),
        closeTo(1, 1e-6),
      );
    });

    testWidgets('anglais : titre, sous-titre et compteur traduits', (
      tester,
    ) async {
      useEnglish();
      await _open(tester, _blocWith(const PriceGridLoaded([])));

      expect(find.text('My prices per item'), findsOneWidget);
      expect(find.text('Tap what you carry, then set your price.'), findsOne);
      expect(_count(tester), 'No items yet');
      expect(find.text('Something else'), findsOneWidget);
    });
  });
}
