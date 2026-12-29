import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/bloc/home_route_cubit.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/home_route_row.dart';
import 'package:dony/features/home/presentation/widgets/home_route_section.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_fonts.dart';

const _parisAbidjan = HomeRoute(
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  source: HomeRouteSource.recent,
);

const _lyonBamako = HomeRoute(
  departureCity: 'Lyon',
  arrivalCity: 'Bamako',
  source: HomeRouteSource.request,
);

AnnouncementModel _trip(
  int i, {
  String from = 'Paris',
  String to = 'Abidjan',
  String? departureFlag,
  String? arrivalFlag,
  String name = 'Awa K.',
  double kg = 23,
  String capacityUnit = 'SUITCASE_23KG',
  double price = 10,
  String currency = 'EUR',
}) => AnnouncementModel(
  id: 'trip-$i',
  travelerId: 'traveler-$i',
  departureCity: from,
  arrivalCity: to,
  departureFlag: departureFlag,
  arrivalFlag: arrivalFlag,
  departureDate: DateTime(2027, 1, 2 + i),
  availableKg: kg,
  totalKg: kg,
  capacityUnit: capacityUnit,
  pricePerKg: price,
  currency: currency,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
  traveler: TravelerProfile(
    id: 'traveler-$i',
    displayName: name,
    averageRating: 4.9,
    totalTrips: 31,
  ),
);

PackageRequestSearchItem _parcel(
  int i, {
  bool dated = true,
  double? net,
  double? gross,
  int reviews = 6,
  String category = 'Vêtements',
  double weightKg = 4,
  String currency = 'EUR',
}) => PackageRequestSearchItem(
  id: 'parcel-$i',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  desiredDate: dated ? DateTime(2027, 1, 2 + i) : null,
  dateToleranceDays: 0,
  weightKg: weightKg,
  currency: currency,
  parcelSize: ParcelSize.small,
  categories: [category],
  targetPriceEur: net,
  grossPriceEur: gross,
  sender: SenderPublicProfile(
    id: 'sender-$i',
    displayName: 'Aïcha B.',
    averageRating: 4.8,
    totalRatings: reviews,
    kycVerified: true,
  ),
);

HomeRouteState _trips(
  int loaded, {
  int? total,
  bool expanded = false,
  HomeRoute route = _parisAbidjan,
}) => HomeRouteState(
  status: HomeRouteStatus.ready,
  route: route,
  trips: [for (var i = 0; i < loaded; i++) _trip(i)],
  total: total ?? loaded,
  expanded: expanded,
);

HomeRouteState _parcels(List<PackageRequestSearchItem> items, {int? total}) =>
    HomeRouteState(
      mode: SearchMode.parcels,
      status: HomeRouteStatus.ready,
      route: HomeRoute(
        departureCity: 'Paris',
        arrivalCity: 'Abidjan',
        source: HomeRouteSource.trip,
        departureDate: DateTime(2027, 1, 2),
      ),
      parcels: items,
      total: total ?? items.length,
    );

HomeRouteState _empty({bool alertActive = false}) => HomeRouteState(
  status: HomeRouteStatus.ready,
  route: _lyonBamako,
  alertActive: alertActive,
  alternatives: [
    _trip(0, to: 'Bamako', name: 'Seydou T.'),
    _trip(1, from: 'Marseille', to: 'Bamako', name: 'Mariam C.'),
  ],
);

/// Monte la section et rend la liste des gestes reçus.
Future<List<String>> _pump(
  WidgetTester tester,
  HomeRouteState state, {
  Locale locale = AppL10n.fr,
  ThemeData? theme,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(
          children: [
            HomeRouteSection(
              state: state,
              onChange: () => calls.add('change'),
              onTripTap: (trip) => calls.add('trip:${trip.id}'),
              onParcelTap: (parcel) => calls.add('parcel:${parcel.id}'),
              onExpand: () => calls.add('expand'),
              onSeeAll: () => calls.add('seeAll'),
              onCreateAlert: () => calls.add('alert'),
              onPublish: () => calls.add('publish'),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  return calls;
}

/// Nombre de lignes occupées par le texte [text] à l'écran.
int _lineCount(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: find.text(text), matching: find.byType(RichText)),
  );
  return paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
      )
      .map((box) => box.top.round())
      .toSet()
      .length;
}

/// Tous les textes des lignes de la section, tels qu'ils sont peints.
Iterable<RenderParagraph> _rowParagraphs(WidgetTester tester) =>
    tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is HomeRouteTripRow || w is HomeRouteParcelRow,
        ),
        matching: find.byType(RichText),
      ),
    );

/// Nombre de lignes occupées par [part] dans [paragraph] : 2 pour un mot coupé
/// en son milieu.
int _partLineCount(RenderParagraph paragraph, String part) {
  final start = paragraph.text.toPlainText().indexOf(part);
  return paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + part.length),
      )
      .map((box) => box.top.round())
      .toSet()
      .length;
}

void main() {
  setUpAll(loadAppFonts);

  group('titre', () {
    testWidgets('route, nombre de départs et origine', (tester) async {
      final calls = await _pump(tester, _trips(5));

      expect(find.textContaining('Paris'), findsOneWidget);
      expect(find.textContaining('Abidjan'), findsOneWidget);
      expect(find.textContaining('🇫🇷'), findsOneWidget);
      expect(find.textContaining('🇨🇮'), findsOneWidget);
      expect(find.text('5 départs · recherche récente'), findsOneWidget);

      await tester.tap(find.text('Changer'));
      expect(calls, ['change']);
      expect(
        tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(kDonyMinTapTarget),
      );
    });

    testWidgets("préfère les drapeaux de l'annonce chargée", (tester) async {
      await _pump(
        tester,
        HomeRouteState(
          status: HomeRouteStatus.ready,
          route: const HomeRoute(
            departureCity: 'Rennes',
            arrivalCity: 'Ouagadougou',
            source: HomeRouteSource.alert,
          ),
          trips: [
            _trip(
              0,
              from: 'Rennes',
              to: 'Ouagadougou',
              departureFlag: '🇫🇷',
              arrivalFlag: '🇧🇫',
            ),
          ],
          total: 1,
        ),
      );

      expect(find.textContaining('🇫🇷'), findsOneWidget);
      expect(find.textContaining('🇧🇫'), findsOneWidget);
      expect(find.text('1 départ · votre alerte'), findsOneWidget);
    });

    testWidgets('ville sans drapeau connu : le nom seul', (tester) async {
      await _pump(
        tester,
        const HomeRouteState(
          status: HomeRouteStatus.ready,
          route: HomeRoute(
            departureCity: 'Rennes',
            arrivalCity: 'Ouagadougou',
            source: HomeRouteSource.recent,
          ),
        ),
      );

      final title = tester.widget<Text>(find.textContaining('Rennes')).data!;
      expect(title, startsWith('Rennes'));
      expect(title, endsWith('Ouagadougou'));
    });

    testWidgets("est un en-tête au lecteur d'écran", (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _trips(1));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Paris vers Abidjan')),
        isSemantics(isHeader: true),
      );
      handle.dispose();
    });
  });

  testWidgets('cachée : rien', (tester) async {
    await _pump(tester, const HomeRouteState());

    expect(
      tester.getSize(find.byType(HomeRouteSection, skipOffstage: false)).height,
      0,
    );
    expect(find.byType(Text, skipOffstage: false), findsNothing);
  });

  testWidgets('chargement : la route et 3 squelettes, sans nombre', (
    tester,
  ) async {
    await _pump(
      tester,
      const HomeRouteState(
        status: HomeRouteStatus.loading,
        route: _parisAbidjan,
      ),
    );

    expect(find.textContaining('Abidjan'), findsOneWidget);
    expect(find.text('Changer'), findsOneWidget);
    expect(find.byType(HomeRouteRowSkeleton), findsNWidgets(3));
    expect(find.textContaining('départ'), findsNothing);
    expect(find.text('Créer une alerte'), findsNothing);
  });

  group('départs', () {
    testWidgets('5 départs : 3 lignes et un bouton qui déplie', (tester) async {
      final calls = await _pump(tester, _trips(5));

      expect(find.byType(HomeRouteTripRow), findsNWidgets(3));
      await tester.tap(find.text('Voir les 5 départs'));
      expect(calls, ['expand']);
    });

    testWidgets('dépliés : les 5 lignes, plus de bouton', (tester) async {
      await _pump(tester, _trips(5, expanded: true));

      expect(find.byType(HomeRouteTripRow), findsNWidgets(5));
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('3 départs : aucun bouton', (tester) async {
      await _pump(tester, _trips(3));

      expect(find.byType(HomeRouteTripRow), findsNWidgets(3));
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('24 départs dépliés, 20 chargés : « Voir tout »', (
      tester,
    ) async {
      final calls = await _pump(
        tester,
        _trips(20, total: 24, expanded: true),
        size: const Size(390, 2600),
      );

      expect(find.byType(HomeRouteTripRow), findsNWidgets(20));
      await tester.tap(find.text('Voir tout'));
      expect(calls, ['seeAll']);
    });

    testWidgets('rien à déplier mais un reste au serveur : « Voir tout »', (
      tester,
    ) async {
      final calls = await _pump(tester, _trips(2, total: 9));

      expect(find.byType(HomeRouteTripRow), findsNWidgets(2));
      await tester.tap(find.text('Voir tout'));
      expect(calls, ['seeAll']);
    });

    testWidgets('une ligne : date, nom, capacité, note et prix', (
      tester,
    ) async {
      final calls = await _pump(tester, _trips(1));

      expect(find.text('sam.'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('janv.'), findsOneWidget);
      expect(find.text('Awa K.'), findsOneWidget);
      expect(find.text('1 valise 23 kg'), findsOneWidget);
      expect(find.text('4.9 · 31 trajets'), findsOneWidget);
      expect(find.textContaining('/kg'), findsOneWidget);

      await tester.tap(find.text('Awa K.'));
      expect(calls, ['trip:trip-0']);
    });

    testWidgets("la ligne est un seul bouton au lecteur d'écran", (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final calls = await _pump(tester, _trips(1));

      final node = tester.getSemantics(find.byType(HomeRouteTripRow));
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      expect(node.label, contains('samedi 2 janvier'));
      expect(node.label, contains('Awa K.'));
      expect(node.label, contains('1 valise 23 kg'));
      expect(node.label, contains('/kg'));
      expect(node.label, contains('Note 4,9 sur 5, 31 trajets'));
      expect(node.childrenCount, 0);

      node.owner!.performAction(node.id, SemanticsAction.tap);
      expect(calls, ['trip:trip-0']);
      handle.dispose();
    });

    testWidgets("la note au lecteur d'écran, en anglais", (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _trips(1), locale: AppL10n.en);

      final node = tester.getSemantics(find.byType(HomeRouteTripRow));
      expect(node.label, contains('Rated 4.9 out of 5, 31 trips'));
      handle.dispose();
    });
  });

  group('route vide', () {
    testWidgets('alerte, publication et alternatives', (tester) async {
      final calls = await _pump(tester, _empty());

      expect(
        find.text('Aucun départ · votre dernière demande'),
        findsOneWidget,
      );
      expect(find.text('Aucun voyageur sur ce trajet'), findsOneWidget);
      expect(
        find.text('De nouveaux trajets sont publiés chaque jour.'),
        findsOneWidget,
      );
      expect(find.text('Aussi vers Bamako'), findsOneWidget);
      expect(find.byType(HomeRouteTripRow), findsNWidgets(2));
      expect(find.text('Marseille → Bamako'), findsOneWidget);
      expect(find.text('Mariam C. · 1 valise 23 kg'), findsOneWidget);

      final alert = tester.getRect(
        find.widgetWithText(DonyButton, 'Créer une alerte'),
      );
      final publish = tester.getRect(
        find.widgetWithText(DonyButton, 'Publier ma demande'),
      );
      expect(alert.bottom, lessThanOrEqualTo(publish.top));
      expect(alert.width, publish.width);

      await tester.tap(find.text('Créer une alerte'));
      await tester.tap(find.text('Publier ma demande'));
      await tester.tap(find.text('Marseille → Bamako'));
      expect(calls, ['alert', 'publish', 'trip:trip-1']);
    });

    testWidgets('alerte active : plus de « Créer une alerte »', (tester) async {
      await _pump(tester, _empty(alertActive: true));

      expect(find.text('Alerte active'), findsOneWidget);
      expect(
        find.text("Vous serez prévenu dès qu'un voyageur propose ce trajet."),
        findsOneWidget,
      );
      expect(find.text('Créer une alerte'), findsNothing);
      expect(find.text('Publier ma demande'), findsOneWidget);
      expect(find.text('Aussi vers Bamako'), findsOneWidget);
    });

    testWidgets('sans alternative : pas de titre « Aussi vers »', (
      tester,
    ) async {
      await _pump(
        tester,
        const HomeRouteState(status: HomeRouteStatus.ready, route: _lyonBamako),
      );

      expect(find.textContaining('Aussi vers'), findsNothing);
    });

    testWidgets('mode colis : « Publier mon trajet », sans alternatives', (
      tester,
    ) async {
      final calls = await _pump(tester, _parcels(const []));

      expect(
        find.text('Aucun colis · votre départ du sam. 2 janv.'),
        findsOneWidget,
      );
      expect(
        find.text("Aucune demande d'envoi pour le moment"),
        findsOneWidget,
      );
      expect(find.text('Publier ma demande'), findsNothing);
      expect(find.textContaining('Aussi vers'), findsNothing);
      await tester.tap(find.text('Créer une alerte'));
      await tester.tap(find.text('Publier mon trajet'));
      expect(calls, ['alert', 'publish']);
    });
  });

  group('colis', () {
    testWidgets('4 colis : 3 lignes et « Voir les 4 colis »', (tester) async {
      final calls = await _pump(
        tester,
        _parcels([for (var i = 0; i < 4; i++) _parcel(i)]),
      );

      expect(
        find.text('4 colis · votre départ du sam. 2 janv.'),
        findsOneWidget,
      );
      expect(find.byType(HomeRouteParcelRow), findsNWidgets(3));
      await tester.tap(find.text('Voir les 4 colis'));
      await tester.tap(find.text('4 kg · Vêtements').first);
      expect(calls, ['seeAll', 'parcel:parcel-0']);
    });

    testWidgets('3 colis : aucun bouton', (tester) async {
      await _pump(tester, _parcels([for (var i = 0; i < 3; i++) _parcel(i)]));

      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('une ligne : date souhaitée, expéditeur, avis et budget', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _parcels([_parcel(0, net: 40, gross: 45)]));

      expect(find.text('sam.'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.textContaining('avant'), findsNothing);
      expect(find.text('Aïcha B.'), findsOneWidget);
      expect(find.text('4.8 · 6 avis'), findsOneWidget);
      // Ce que touche le voyageur, jamais le brut à côté.
      expect(find.text('Vous recevez'), findsOneWidget);
      expect(find.textContaining('40'), findsOneWidget);
      expect(find.textContaining('45'), findsNothing);

      final node = tester.getSemantics(find.byType(HomeRouteParcelRow));
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      expect(node.label, contains('samedi 2 janvier'));
      expect(node.label, contains('Aïcha B.'));
      expect(node.label, contains('4 kg · Vêtements'));
      expect(node.label, contains('Vous recevez 40'));
      expect(node.label, contains('Note 4,8 sur 5, 6 avis'));
      handle.dispose();
    });

    testWidgets('sans budget : « Budget libre »', (tester) async {
      await _pump(tester, _parcels([_parcel(0)]));

      expect(find.text('Budget libre'), findsOneWidget);
      expect(find.text('Vous recevez'), findsNothing);
    });

    testWidgets('expéditeur sans avis : pas de note de 0', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _parcels([_parcel(0, reviews: 0)]));

      expect(find.text('- · 0 avis'), findsOneWidget);
      final node = tester.getSemantics(find.byType(HomeRouteParcelRow));
      expect(node.label, contains('0 avis'));
      expect(node.label, isNot(contains('Note')));
      handle.dispose();
    });

    testWidgets('contenu long : entier, sur deux lignes', (tester) async {
      await _pump(
        tester,
        _parcels([_parcel(0, net: 40, category: 'Documents & administratif')]),
      );

      const title = '4 kg · Documents & administratif';
      expect(_lineCount(tester, title), 2);
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.descendant(
                of: find.text(title),
                matching: find.byType(RichText),
              ),
            )
            .didExceedMaxLines,
        isFalse,
      );
    });

    testWidgets('sans date : calendrier et « Date flexible »', (tester) async {
      await _pump(tester, _parcels([_parcel(0, dated: false)]));

      expect(find.text('Aïcha B. · Date flexible'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'calendar'),
        findsOneWidget,
      );
      expect(find.text('janv.'), findsNothing);
    });
  });

  group('petit écran, texte à 130 %', () {
    const long = HomeRoute(
      departureCity: 'Saint-Denis',
      arrivalCity: 'Ouagadougou',
      source: HomeRouteSource.recent,
    );
    AnnouncementModel longTrip(int i) => _trip(
      i,
      from: 'Saint-Denis',
      to: 'Ouagadougou',
      departureFlag: '🇫🇷',
      arrivalFlag: '🇧🇫',
      name: 'Marie-Antoinette Ouédraogo',
      price: 6500,
      currency: 'XOF',
    );
    final states = {
      'départs': HomeRouteState(
        status: HomeRouteStatus.ready,
        route: long,
        trips: [for (var i = 0; i < 5; i++) longTrip(i)],
        total: 5,
      ),
      'vide': HomeRouteState(
        status: HomeRouteStatus.ready,
        route: long,
        alternatives: [longTrip(0), longTrip(1)],
      ),
      'colis': _parcels([
        for (var i = 0; i < 4; i++) _parcel(i, net: 40, dated: i > 0),
      ]),
      'chargement': const HomeRouteState(
        status: HomeRouteStatus.loading,
        route: long,
      ),
    };

    for (final (locale, change) in [
      (AppL10n.fr, 'Changer'),
      (AppL10n.en, 'Change'),
    ]) {
      for (final MapEntry(key: name, value: state) in states.entries) {
        testWidgets('$name en ${locale.languageCode}', (tester) async {
          await _pump(
            tester,
            state,
            locale: locale,
            size: const Size(360, 800),
            textScale: 1.3,
          );

          expect(tester.takeException(), isNull);
          expect(_lineCount(tester, change), 1);
          // « Changer » ne recouvre pas le titre.
          final title = find.textContaining(state.route!.departureCity).first;
          expect(
            tester.getRect(title).right,
            lessThanOrEqualTo(tester.getRect(find.byType(TextButton)).left),
          );
        });
      }

      testWidgets('titre long entier sur deux lignes, '
          '${locale.languageCode}', (tester) async {
        await _pump(
          tester,
          states['départs']!,
          locale: locale,
          size: const Size(360, 800),
          textScale: 1.3,
        );

        final paragraph = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: find.textContaining('Ouagadougou').first,
                matching: find.byType(RichText),
              )
              .first,
        );
        expect(paragraph.didExceedMaxLines, isFalse);
      });
    }
  });

  group('lignes lisibles à 360 dp, prix en F CFA', () {
    AnnouncementModel cfa(int i, {String from = 'Paris'}) => _trip(
      i,
      from: from,
      to: 'Ouagadougou',
      name: 'Marie-Antoinette K.',
      price: 6500,
      currency: 'XOF',
    );
    final states = {
      'départs': HomeRouteState(
        status: HomeRouteStatus.ready,
        route: _parisAbidjan,
        trips: [cfa(0), cfa(1)],
        total: 2,
      ),
      'alternatives': HomeRouteState(
        status: HomeRouteStatus.ready,
        route: _lyonBamako,
        alternatives: [
          cfa(0),
          cfa(1, from: 'Saint-Denis'),
        ],
      ),
      'colis': _parcels([
        _parcel(
          0,
          weightKg: 2,
          category: 'Documents & administratif',
          net: 26500,
          currency: 'XOF',
        ),
        _parcel(
          1,
          weightKg: 8,
          category: 'Cosmétiques',
          net: 26500,
          currency: 'XOF',
        ),
        _parcel(2, dated: false),
      ]),
    };

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final scale in [1.0, 1.3]) {
        for (final MapEntry(key: name, value: state) in states.entries) {
          testWidgets('$name, ${locale.languageCode}, ${scale * 100} %', (
            tester,
          ) async {
            await _pump(
              tester,
              state,
              locale: locale,
              size: const Size(360, 800),
              textScale: scale,
            );

            expect(tester.takeException(), isNull);
            final paragraphs = _rowParagraphs(tester).toList();
            for (final p in paragraphs) {
              final text = p.text.toPlainText();
              expect(p.didExceedMaxLines, isFalse, reason: text);
              for (final word in text.split(' ')) {
                expect(_partLineCount(p, word), 1, reason: '$word ($text)');
              }
            }
            final single = paragraphs.where((p) {
              final text = p.text.toPlainText();
              return text.contains('CFA') || text.startsWith('4.');
            }).toList();
            expect(
              single,
              hasLength(state.mode.isTrips ? 4 : 5),
              reason: 'une note par ligne, un prix par ligne chiffrée',
            );
            for (final p in single) {
              final text = p.text.toPlainText();
              expect(_partLineCount(p, text), 1, reason: text);
            }
            // Le prix passe sous le chevron sans le toucher.
            for (final price
                in find.textContaining('CFA').evaluate().toList()) {
              final rect = tester.getRect(find.byWidget(price.widget));
              for (final icon
                  in find
                      .byWidgetPredicate(
                        (w) => w is DonyIcon && w.name == 'chevron-right',
                      )
                      .evaluate()) {
                final chevron = tester.getRect(find.byWidget(icon.widget));
                expect(rect.overlaps(chevron), isFalse);
              }
            }
            // « Vous recevez » et son montant sur la même ligne.
            final caption = locale == AppL10n.fr
                ? 'Vous recevez'
                : 'You receive';
            for (final row in find.byType(HomeRouteParcelRow).evaluate()) {
              final label = find.descendant(
                of: find.byWidget(row.widget),
                matching: find.text(caption),
              );
              if (label.evaluate().isEmpty) continue;
              final amount = find.descendant(
                of: find.byWidget(row.widget),
                matching: find.textContaining('CFA'),
              );
              expect(
                tester.getCenter(label).dy,
                closeTo(tester.getCenter(amount).dy, 1),
              );
            }
          });
        }
      }
    }
  });

  group('place du prix', () {
    const beside = 'à droite';
    const below = 'dessous';

    /// Place du prix de chaque ligne, dans l'ordre : comparée à la note, dont
    /// le bas est au-dessus d'un prix posé dessous.
    List<String> places(WidgetTester tester, Type row) => [
      for (final element in find.byType(row).evaluate())
        () {
          Rect rect(Pattern text) => tester.getRect(
            find.descendant(
              of: find.byWidget(element.widget),
              matching: find.textContaining(text),
            ),
          );
          final price = rect(RegExp('/kg|€|CFA|Budget libre'));
          final rating = rect(RegExp('trajets|avis'));
          if (price.top >= rating.bottom) {
            // Aligné sur la note, au bord gauche du texte.
            expect(price.left, lessThan(rating.left));
            return below;
          }
          expect(price.left, greaterThan(rating.left));
          return beside;
        }(),
    ];

    double rowHeight(WidgetTester tester) =>
        tester.getSize(find.byType(HomeRouteTripRow).first).height;

    AnnouncementModel cfa(int i, {String currency = 'XOF'}) =>
        _trip(i, name: 'Marie-Antoinette K.', price: 6500, currency: currency);

    testWidgets('360 et 375 dp en euros : à droite, même hauteur qu\'à 390', (
      tester,
    ) async {
      await _pump(tester, _trips(3));
      final height = rowHeight(tester);
      expect(places(tester, HomeRouteTripRow), List.filled(3, beside));

      for (final width in [360.0, 375.0]) {
        await _pump(tester, _trips(3), size: Size(width, 800));
        expect(
          places(tester, HomeRouteTripRow),
          List.filled(3, beside),
          reason: '$width dp',
        );
        expect(rowHeight(tester), height, reason: '$width dp');
        for (final p in _rowParagraphs(tester)) {
          expect(p.didExceedMaxLines, isFalse);
        }
      }
    });

    for (final width in [360.0, 390.0]) {
      for (final currency in ['XOF', 'XAF']) {
        testWidgets('${width.round()} dp, un prix en $currency : dessous pour '
            'tout le bloc', (tester) async {
          await _pump(
            tester,
            HomeRouteState(
              status: HomeRouteStatus.ready,
              route: _parisAbidjan,
              trips: [
                _trip(0),
                cfa(1, currency: currency),
                _trip(2),
              ],
              total: 3,
            ),
            size: Size(width, 800),
          );

          expect(places(tester, HomeRouteTripRow), List.filled(3, below));
          for (final p in _rowParagraphs(tester)) {
            expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
          }
        });
      }
    }

    testWidgets('un prix en F CFA replié ne compte pas', (tester) async {
      HomeRouteState state({required bool expanded}) => HomeRouteState(
        status: HomeRouteStatus.ready,
        route: _parisAbidjan,
        trips: [_trip(0), _trip(1), _trip(2), cfa(3)],
        total: 4,
        expanded: expanded,
      );

      await _pump(tester, state(expanded: false));
      expect(places(tester, HomeRouteTripRow), List.filled(3, beside));

      await _pump(tester, state(expanded: true));
      expect(places(tester, HomeRouteTripRow), List.filled(4, below));
    });

    testWidgets('texte à 130 % : dessous', (tester) async {
      for (final width in [360.0, 390.0]) {
        await _pump(tester, _trips(2), size: Size(width, 800), textScale: 1.3);
        expect(places(tester, HomeRouteTripRow), List.filled(2, below));
      }
    });

    testWidgets('colis en euros, 360 et 390 dp : à droite', (tester) async {
      for (final width in [360.0, 390.0]) {
        await _pump(
          tester,
          _parcels([
            _parcel(0, net: 40, category: 'Documents & administratif'),
            _parcel(1),
          ]),
          size: Size(width, 800),
        );
        expect(places(tester, HomeRouteParcelRow), List.filled(2, beside));
        for (final p in _rowParagraphs(tester)) {
          expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
        }
      }
    });

    testWidgets('le squelette a la hauteur de la ligne', (tester) async {
      for (final width in [360.0, 390.0]) {
        await _pump(tester, _trips(1), size: Size(width, 800));
        final row = rowHeight(tester);
        await _pump(
          tester,
          const HomeRouteState(
            status: HomeRouteStatus.loading,
            route: _parisAbidjan,
          ),
          size: Size(width, 800),
        );
        final skeleton = tester
            .getSize(find.byType(HomeRouteRowSkeleton).first)
            .height;
        expect(skeleton, closeTo(row, 2), reason: '$width dp');
      }
    });
  });

  testWidgets('thème sombre : chaque état sans exception', (tester) async {
    for (final state in [
      _trips(5),
      _empty(),
      _empty(alertActive: true),
      _parcels([_parcel(0, dated: false), _parcel(1, net: 40)]),
    ]) {
      await _pump(tester, state, theme: AppTheme.dark());
      expect(tester.takeException(), isNull);
      final cs = Theme.of(
        tester.element(find.byType(HomeRouteSection)),
      ).colorScheme;
      expect(cs.brightness, Brightness.dark);
      final title = tester.widget<Text>(find.textContaining('→').first);
      expect(title.style?.color, cs.onSurface);
    }
  });
}
