import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/invite_links_cubit.dart';
import 'package:dony/features/company_stores/bloc/team_bloc.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/screens/team_screen.dart';
import 'package:dony/features/company_stores/presentation/widgets/pending_confirmation_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _cocody = StoreModel(id: 's1', name: 'Abidjan, Cocody');
const _paris = StoreModel(id: 's2', name: 'Paris 18e');

const _moussa = TeamMemberModel(
  id: 'l1',
  username: 'moussa.d',
  firstName: 'Moussa',
  status: 'ACCEPTED',
);
const _ibrahim = TeamMemberModel(id: 'l2', username: 'ibrahim.k');
const _seydou = TeamMemberModel(
  id: 'l3',
  username: 'seydou.b',
  firstName: 'Seydou',
  status: 'ACCEPTED',
  role: 'STOREKEEPER',
  storeId: 's2',
  storeName: 'Paris 18e',
);
const _awa = TeamMemberModel(
  id: 'l4',
  username: 'awa.s',
  firstName: 'Awa',
  status: 'PENDING_CONFIRMATION',
  role: 'STOREKEEPER',
  storeId: 's1',
  storeName: 'Abidjan, Cocody',
);

const _link = ActiveInviteLinkModel(
  id: 'k1',
  role: 'STOREKEEPER',
  storeId: 's1',
  storeName: 'Abidjan, Cocody',
);

void main() {
  // Vraies polices : la police de repli des tests élargit chaque lettre et
  // fausserait la mesure des libellés à 360 dp.
  setUpAll(loadAppFonts);
  late _MockRepository repo;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => repo.listMembers(),
    ).thenAnswer((_) async => [_seydou, _moussa, _awa, _ibrahim]);
    when(() => repo.listStores()).thenAnswer((_) async => [_cocody, _paris]);
    when(() => repo.listInviteLinks()).thenAnswer((_) async => [_link]);
    getIt.registerFactoryParam<InviteLinksCubit, List<StoreModel>, void>(
      (stores, _) => InviteLinksCubit(repo, analytics, stores: stores),
    );
  });

  tearDown(() async => getIt.reset());

  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 390,
    bool settle = true,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/profile/team'),
              child: const Text('profil'),
            ),
          ),
        ),
        GoRoute(
          path: '/profile/team',
          builder: (_, _) => BlocProvider(
            create: (_) =>
                TeamBloc(repo, analytics)
                  ..add(const TeamListRequested(trackView: true)),
            child: const TeamScreen(),
          ),
          routes: [
            GoRoute(
              path: ':linkId/activity',
              builder: (_, state) => Scaffold(
                body: Text('activités ${state.pathParameters['linkId']}'),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('profil'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return router;
  }

  testWidgets('pending_confirmation_members_are_first : « À confirmer » en '
      'haut, puis les voyageurs et les magasiniers', (tester) async {
    await pump(tester);

    final pending = find.text('À confirmer (1)');
    final travelers = find.text('Voyageurs (2)');
    final storekeepers = find.text('Magasiniers (1)');
    expect(pending, findsOneWidget);
    expect(travelers, findsOneWidget);
    expect(storekeepers, findsOneWidget);
    expect(
      tester.getTopLeft(pending).dy,
      lessThan(tester.getTopLeft(travelers).dy),
    );
    expect(
      tester.getTopLeft(travelers).dy,
      lessThan(tester.getTopLeft(storekeepers).dy),
    );

    // À confirmer : prénom, rôle et magasin, deux boutons empilés.
    final card = find.byType(PendingConfirmationCard);
    expect(
      find.descendant(of: card, matching: find.text('Awa')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text(
          'A accepté votre lien · Magasinier, Abidjan, Cocody',
        ),
      ),
      findsOneWidget,
    );
    final confirm = find.descendant(
      of: card,
      matching: find.widgetWithText(DonyButton, fr.teamConfirm),
    );
    final reject = find.descendant(
      of: card,
      matching: find.widgetWithText(DonyButton, fr.teamReject),
    );
    expect(
      tester.getTopLeft(confirm).dy,
      lessThan(tester.getTopLeft(reject).dy),
    );
    expect(tester.getSize(confirm).width, tester.getSize(reject).width);

    // Membres : prénom seulement, jamais de nom complet ni de téléphone.
    expect(find.text('Moussa'), findsOneWidget);
    expect(find.text('@moussa.d'), findsOneWidget);
    expect(find.text('Seydou'), findsOneWidget);
    expect(find.text('Paris 18e'), findsOneWidget);
    // Invité par pseudo, pas encore répondu : pseudo et « En attente ».
    expect(find.text('@ibrahim.k'), findsOneWidget);
    expect(find.text(fr.teamMemberInvited), findsOneWidget);
    expect(find.text(fr.teamMemberPendingPill), findsOneWidget);
    // Liens envoyés, avec leur rôle et magasin.
    expect(find.text('Liens envoyés (1)'), findsOneWidget);
    expect(find.text('Lien magasinier · Abidjan, Cocody'), findsOneWidget);
    expect(find.text(fr.companyTeamAdd), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirmer : la personne rejoint son rôle, message de succès', (
    tester,
  ) async {
    when(() => repo.confirmMember('l4')).thenAnswer((_) async {});
    await pump(tester);

    await tester.tap(find.widgetWithText(DonyButton, fr.teamConfirm));
    await tester.pumpAndSettle();

    verify(() => repo.confirmMember('l4')).called(1);
    expect(find.byType(PendingConfirmationCard), findsNothing);
    expect(find.text('Magasiniers (2)'), findsOneWidget);
    expect(find.text(fr.teamDoneConfirmed), findsOneWidget);
  });

  testWidgets('refuser : la demande disparaît', (tester) async {
    when(() => repo.rejectMember('l4')).thenAnswer((_) async {});
    await pump(tester);

    await tester.tap(find.widgetWithText(DonyButton, fr.teamReject));
    await tester.pumpAndSettle();

    verify(() => repo.rejectMember('l4')).called(1);
    expect(find.byType(PendingConfirmationCard), findsNothing);
    expect(find.text('Awa'), findsNothing);
    expect(find.text(fr.teamDoneRejected), findsOneWidget);
  });

  testWidgets('pendant le refus : indicateur sur « Refuser », carte inerte', (
    tester,
  ) async {
    final pending = Completer<void>();
    when(() => repo.rejectMember('l4')).thenAnswer((_) => pending.future);
    await pump(tester);

    await tester.tap(find.widgetWithText(DonyButton, fr.teamReject));
    await tester.pump();

    final buttons = tester
        .widgetList<DonyButton>(
          find.descendant(
            of: find.byType(PendingConfirmationCard),
            matching: find.byType(DonyButton),
          ),
        )
        .toList();
    expect(buttons.singleWhere((b) => b.isLoading).label, fr.teamReject);
    expect(buttons.every((b) => b.onPressed == null), isTrue);
    pending.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('confirm_with_store_not_active_shows_error_and_keeps_pending', (
    tester,
  ) async {
    when(
      () => repo.confirmMember('l4'),
    ).thenThrow(const ConflictException('x', code: 'store-not-active'));
    await pump(tester);

    await tester.tap(find.widgetWithText(DonyButton, fr.teamConfirm));
    await tester.pumpAndSettle();

    expect(find.text(fr.errorStoreNotActiveMessage), findsOneWidget);
    expect(find.byType(PendingConfirmationCard), findsOneWidget);
  });

  testWidgets('magasin archivé d’une demande : le dire et proposer d’en '
      'changer', (tester) async {
    when(() => repo.listStores()).thenAnswer((_) async => [_paris]);
    when(() => repo.changeMemberStore('l4', 's2')).thenAnswer(
      (_) async => const TeamMemberModel(
        id: 'l4',
        firstName: 'Awa',
        status: 'PENDING_CONFIRMATION',
        role: 'STOREKEEPER',
        storeId: 's2',
        storeName: 'Paris 18e',
      ),
    );
    await pump(tester);

    expect(find.text(fr.teamPendingStoreInactive), findsOneWidget);
    await tester.tap(find.text(fr.teamOptionChangeStore));
    await tester.pumpAndSettle();
    expect(find.text(fr.teamStorePickerTitle), findsOneWidget);
    await tester.tap(find.text('Paris 18e').last);
    await tester.pumpAndSettle();

    verify(() => repo.changeMemberStore('l4', 's2')).called(1);
    expect(find.text(fr.teamPendingStoreInactive), findsNothing);
    expect(
      find.text('A accepté votre lien · Magasinier, Paris 18e'),
      findsOneWidget,
    );
  });

  group('remove_member_asks_confirmation', () {
    Future<void> openRemove(WidgetTester tester) async {
      await tester.tap(find.text('Moussa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.teamOptionRemove));
      await tester.pumpAndSettle();
      expect(find.text(fr.teamRemoveTitle('Moussa')), findsOneWidget);
      expect(find.text(fr.teamRemoveMessage), findsOneWidget);
    }

    testWidgets('annulé : rien n’est envoyé', (tester) async {
      await pump(tester);
      await openRemove(tester);

      // « Annuler » existe aussi sur la ligne d'un lien : celui du dialogue.
      await tester.tap(find.text(fr.commonCancel).last);
      await tester.pumpAndSettle();

      verifyNever(() => repo.removeMember(any()));
      expect(find.text('Moussa'), findsOneWidget);
    });

    testWidgets('confirmé : la personne quitte l’équipe', (tester) async {
      when(() => repo.removeMember('l1')).thenAnswer((_) async {});
      await pump(tester);
      await openRemove(tester);

      await tester.tap(find.text(fr.teamRemoveConfirm));
      await tester.pumpAndSettle();

      verify(() => repo.removeMember('l1')).called(1);
      expect(find.text('Moussa'), findsNothing);
      expect(find.text(fr.teamDoneRemoved), findsOneWidget);
    });

    testWidgets('invitation en attente : « Annuler l’invitation », confirmé', (
      tester,
    ) async {
      when(() => repo.removeMember('l2')).thenAnswer((_) async {});
      await pump(tester);

      await tester.tap(find.text('@ibrahim.k'));
      await tester.pumpAndSettle();
      // Pas d'activité pour une invitation pas encore acceptée.
      expect(find.text(fr.teamOptionActivity), findsNothing);
      await tester.tap(find.text(fr.teamOptionCancelInvite));
      await tester.pumpAndSettle();
      expect(find.text(fr.teamCancelInviteTitle('@ibrahim.k')), findsOneWidget);
      await tester.tap(find.text(fr.teamCancelInviteConfirm));
      await tester.pumpAndSettle();

      verify(() => repo.removeMember('l2')).called(1);
      expect(find.text('@ibrahim.k'), findsNothing);
    });
  });

  testWidgets('« Voir ses activités » ouvre l’écran des activités', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Seydou'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fr.teamOptionActivity));
    await tester.pumpAndSettle();

    expect(find.text('activités l3'), findsOneWidget);
  });

  testWidgets('annuler un lien envoyé', (tester) async {
    when(() => repo.revokeInviteLink('k1')).thenAnswer((_) async {});
    await pump(tester);

    await tester.scrollUntilVisible(
      find.text(fr.teamLinkRevoke),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(fr.teamLinkRevoke));
    await tester.pumpAndSettle();

    verify(() => repo.revokeInviteLink('k1')).called(1);
    expect(find.text('Lien magasinier · Abidjan, Cocody'), findsNothing);
    expect(find.text(fr.teamDoneLinkRevoked), findsOneWidget);
  });

  testWidgets('« Annuler » d’un lien envoyé : zone tactile d’au moins 48 px', (
    tester,
  ) async {
    await pump(tester);
    await tester.scrollUntilVisible(
      find.text(fr.teamLinkRevoke),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final button = find.ancestor(
      of: find.text(fr.teamLinkRevoke),
      matching: find.byType(TextButton),
    );
    final size = tester.getSize(button);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });

  testWidgets('équipe vide : dit quoi faire, bouton toujours en bas', (
    tester,
  ) async {
    when(() => repo.listMembers()).thenAnswer((_) async => []);
    when(() => repo.listInviteLinks()).thenAnswer((_) async => []);
    await pump(tester);

    expect(find.text(fr.companyTeamEmptyTitle), findsOneWidget);
    expect(find.text(fr.companyTeamEmptyDescription), findsOneWidget);
    expect(find.text(fr.companyTeamAdd), findsOneWidget);
  });

  testWidgets('chargement : indicateur, bouton désactivé', (tester) async {
    final pending = Completer<List<TeamMemberModel>>();
    when(() => repo.listMembers()).thenAnswer((_) => pending.future);
    await pump(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(CircularProgressIndicator), findsWidgets);
    final add = tester.widget<DonyButton>(
      find.widgetWithText(DonyButton, fr.companyTeamAdd),
    );
    expect(add.onPressed, isNull);
    pending.complete([]);
    await tester.pumpAndSettle();
  });

  testWidgets('erreur : message clair et « Réessayer » qui relit', (
    tester,
  ) async {
    var calls = 0;
    when(() => repo.listMembers()).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const OfflineException();
      return [_moussa];
    });
    await pump(tester);

    expect(find.text(fr.commonLoadError), findsOneWidget);
    await tester.tap(find.text(fr.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('Moussa'), findsOneWidget);
  });

  testWidgets('team_screen_hides_when_unavailable : l’écran se referme', (
    tester,
  ) async {
    when(
      () => repo.listStores(),
    ).thenThrow(const StoresUnavailableException(status: 404));
    await pump(tester);

    expect(find.byType(TeamScreen), findsNothing);
    expect(find.text('profil'), findsOneWidget);
    expect(find.text(fr.commonLoadError), findsNothing);
  });

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('360 dp, ${locale.languageCode} : boutons sur une ligne, '
        'sans réduction', (tester) async {
      await pump(tester, locale: locale, width: 360);

      expect(tester.takeException(), isNull);
      for (final label in [l.companyTeamAdd, l.teamConfirm, l.teamReject]) {
        final button = find.widgetWithText(DonyButton, label);
        expect(button, findsOneWidget, reason: label);
        final fitted = find.descendant(
          of: button,
          matching: find.byWidgetPredicate(
            (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
          ),
        );
        final text = find.descendant(of: button, matching: find.text(label));
        if (fitted.evaluate().isNotEmpty) {
          expect(
            tester.getSize(fitted).width / tester.getSize(text).width,
            closeTo(1, 0.001),
            reason: label,
          );
        }
        expect(tester.getSize(button).height, lessThan(64), reason: label);
      }
    });
  }
}
