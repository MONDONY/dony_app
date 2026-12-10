import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/company_stores/bloc/invite_links_cubit.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/presentation/screens/add_member_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockLauncher extends Mock implements ContactLinkLauncher {}

const _cocody = StoreModel(id: 's1', name: 'Abidjan, Cocody');
const _paris = StoreModel(id: 's2', name: 'Paris 18e');
const _url = 'https://yadony.com/i/TOKEN';

void main() {
  // Vraies polices : la police de repli des tests élargit chaque lettre et
  // fausserait la mesure des libellés à 360 dp.
  setUpAll(loadAppFonts);
  late _MockRepository repo;
  late _MockAnalytics analytics;
  late _MockLauncher launcher;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    launcher = _MockLauncher();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  /// Monte un bouton qui ouvre la feuille ; [result] reçoit sa réponse.
  Future<List<AddMemberResult?>> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 390,
    List<StoreModel> stores = const [_cocody, _paris],
    List<Rect?>? origins,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final results = <AddMemberResult?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await AddMemberSheet.show(
                  context,
                  stores: stores,
                  companyName: 'ETS KONE',
                  createCubit: () => InviteLinksCubit(
                    repo,
                    analytics,
                    stores: stores,
                    launcher: launcher,
                    shareText: (_, origin) async => origins?.add(origin),
                  ),
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    return results;
  }

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('add_member_sheet_whatsapp_is_primary_and_buttons_stacked '
        '(${locale.languageCode}, 360 dp)', (tester) async {
      await pump(tester, locale: locale, width: 360);

      expect(tester.takeException(), isNull);
      final whatsapp = find.widgetWithText(DonyButton, l.teamAddWhatsApp);
      final username = find.widgetWithText(DonyButton, l.teamAddByUsername);
      expect(whatsapp, findsOneWidget);
      expect(username, findsOneWidget);
      // Principal : WhatsApp, en premier ; l'autre est secondaire, dessous,
      // même largeur (empilés, jamais côte à côte).
      expect(
        tester.widget<DonyButton>(whatsapp).variant,
        isNot(DonyButtonVariant.secondary),
      );
      expect(
        tester.widget<DonyButton>(username).variant,
        DonyButtonVariant.secondary,
      );
      expect(
        tester.getTopLeft(whatsapp).dy,
        lessThan(tester.getTopLeft(username).dy),
      );
      expect(tester.getSize(whatsapp).width, tester.getSize(username).width);
      // Les deux restent collés en bas, hors de la zone qui défile.
      for (final button in [whatsapp, username]) {
        expect(
          find.ancestor(
            of: button,
            matching: find.byType(SingleChildScrollView),
          ),
          findsNothing,
        );
        expect(tester.getSize(button).height, lessThan(64));
        final label = tester.widget<DonyButton>(button).label;
        final fitted = find.descendant(
          of: button,
          matching: find.byWidgetPredicate(
            (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
          ),
        );
        final text = find.descendant(of: button, matching: find.text(label));
        expect(
          tester.getSize(fitted).width / tester.getSize(text).width,
          closeTo(1, 0.001),
          reason: label,
        );
      }
      // Les deux rôles en gros blocs, avec leur explication.
      expect(find.text(l.teamRoleTraveler), findsOneWidget);
      expect(find.text(l.teamRoleStorekeeper), findsOneWidget);
      expect(find.text(l.teamAddRoleTravelerHint), findsOneWidget);
      expect(find.text(l.teamAddHowStep1), findsOneWidget);
    });
  }

  testWidgets('magasinier : son magasin à choisir, obligatoire', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text(fr.teamAddStoreTitle), findsNothing);
    await tester.tap(find.text(fr.teamRoleStorekeeper));
    await tester.pumpAndSettle();
    expect(find.text(fr.teamAddStoreTitle), findsOneWidget);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
    expect(find.text('Paris 18e'), findsOneWidget);

    await tester.tap(find.text(fr.teamAddWhatsApp));
    await tester.pumpAndSettle();
    expect(find.text(fr.teamAddStoreMissing), findsOneWidget);
    verifyNever(
      () => repo.createInviteLink(
        role: any(named: 'role'),
        storeId: any(named: 'storeId'),
      ),
    );
  });

  testWidgets('sans magasin : le rôle magasinier dit d’en ajouter un', (
    tester,
  ) async {
    await pump(tester, stores: const []);

    expect(find.text(fr.teamAddNoStoreHint), findsOneWidget);
    await tester.tap(find.text(fr.teamRoleStorekeeper));
    await tester.pumpAndSettle();
    expect(find.text(fr.teamAddStoreTitle), findsNothing);
  });

  testWidgets('« Envoyer par WhatsApp » : lien créé, WhatsApp ouvert, '
      'feuille fermée', (tester) async {
    when(
      () => repo.createInviteLink(role: 'STOREKEEPER', storeId: 's2'),
    ).thenAnswer((_) async => const InviteLinkModel(url: _url, linkId: 'k1'));
    when(() => launcher.open(any())).thenAnswer((_) async => true);
    final results = await pump(tester);

    await tester.tap(find.text(fr.teamRoleStorekeeper));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paris 18e'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fr.teamAddWhatsApp));
    await tester.pumpAndSettle();

    final uri =
        verify(() => launcher.open(captureAny())).captured.single as Uri;
    expect(
      uri.queryParameters['text'],
      fr.teamInviteMessageStorekeeper('ETS KONE', 'Paris 18e', _url),
    );
    expect(results, [AddMemberResult.shared]);
    expect(find.text(fr.teamAddWhatsApp), findsNothing);
  });

  testWidgets('WhatsApp absent : partage ancré au bouton « Envoyer »', (
    tester,
  ) async {
    when(
      () => repo.createInviteLink(role: 'TRAVELER'),
    ).thenAnswer((_) async => const InviteLinkModel(url: _url, linkId: 'k1'));
    when(() => launcher.open(any())).thenAnswer((_) async => false);
    final origins = <Rect?>[];
    await pump(tester, origins: origins);

    final button = find.widgetWithText(DonyButton, fr.teamAddWhatsApp);
    final rect = tester.getRect(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(origins, hasLength(1));
    final origin = origins.single!;
    expect(origin.width, greaterThan(0));
    expect(rect.overlaps(origin), isTrue);
  });

  testWidgets('refus du serveur : message, la feuille reste ouverte', (
    tester,
  ) async {
    when(() => repo.createInviteLink(role: 'TRAVELER')).thenThrow(
      const ConflictException('x', code: 'invite-link-limit-reached'),
    );
    await pump(tester);

    await tester.tap(find.text(fr.teamAddWhatsApp));
    await tester.pumpAndSettle();

    expect(find.text(fr.errorInviteLinkLimitReachedMessage), findsOneWidget);
    expect(find.text(fr.teamAddWhatsApp), findsOneWidget);
  });

  group('par pseudo', () {
    Future<void> openUsername(WidgetTester tester) async {
      await tester.tap(find.text(fr.teamAddByUsername));
      await tester.pumpAndSettle();
      expect(find.text(fr.teamAddUsernameLabel), findsWidgets);
    }

    testWidgets('pseudo inconnu : message sous le champ', (tester) async {
      when(
        () => repo.inviteMember(username: 'inconnu', role: 'TRAVELER'),
      ).thenThrow(const NotFoundException(apiCode: 'user-not-found'));
      await pump(tester);
      await openUsername(tester);

      final invite = find.widgetWithText(DonyButton, fr.teamAddInvite);
      expect(tester.widget<DonyButton>(invite).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'inconnu');
      await tester.pumpAndSettle();
      await tester.tap(invite);
      await tester.pumpAndSettle();

      expect(find.text(fr.teamAddUsernameNotFound), findsOneWidget);
    });

    testWidgets('invitation envoyée : la feuille se ferme', (tester) async {
      when(
        () => repo.inviteMember(username: 'moussa.d', role: 'TRAVELER'),
      ).thenAnswer((_) async => const TeamMemberModel(id: 'l9'));
      final results = await pump(tester);
      await openUsername(tester);

      await tester.enterText(find.byType(TextField), 'moussa.d');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DonyButton, fr.teamAddInvite));
      await tester.pumpAndSettle();

      expect(results, [AddMemberResult.invited]);
    });

    testWidgets('retour à WhatsApp', (tester) async {
      await pump(tester);
      await openUsername(tester);

      await tester.tap(find.text(fr.teamAddBackToWhatsApp));
      await tester.pumpAndSettle();
      expect(find.text(fr.teamAddWhatsApp), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
      testWidgets('360 dp, ${locale.languageCode} : « ${l.teamAddInvite} » '
          'sur une ligne', (tester) async {
        await pump(tester, locale: locale, width: 360);
        await tester.tap(find.text(l.teamAddByUsername));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final button = find.widgetWithText(DonyButton, l.teamAddInvite);
        expect(button, findsOneWidget);
        final fitted = find.descendant(
          of: button,
          matching: find.byWidgetPredicate(
            (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
          ),
        );
        final text = find.descendant(
          of: button,
          matching: find.text(l.teamAddInvite),
        );
        expect(
          tester.getSize(fitted).width / tester.getSize(text).width,
          closeTo(1, 0.001),
        );
      });
    }
  });
}
