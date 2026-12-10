import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/bloc/company_invitations_cubit.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/screens/company_invitations_screen.dart';
import 'package:dony/features/company_stores/presentation/widgets/company_invitation_banner.dart';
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

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

UserModel _user(bool verified) => UserModel(
  id: 'u1',
  roles: const ['SENDER'],
  kycStatus: verified ? 'VERIFIED' : 'NOT_STARTED',
  status: 'ACTIVE',
);

const _keeper = CompanyInvitationModel(
  linkId: 'l1',
  companyName: 'ETS KONE',
  role: 'STOREKEEPER',
  storeName: 'Abidjan, Cocody',
);
const _traveler = CompanyInvitationModel(
  linkId: 'l2',
  companyName: 'Diallo Fret',
);

void main() {
  setUpAll(loadAppFonts);
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    getIt.registerFactory<CompanyInvitationsCubit>(
      () => CompanyInvitationsCubit(repo, analytics),
    );
  });

  tearDown(() async => getIt.reset());

  Future<void> pump(
    WidgetTester tester, {
    bool kycVerified = true,
    Locale locale = AppL10n.fr,
    double width = 390,
    AuthBloc? auth,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => Scaffold(
            body: ListView(
              children: [
                CompanyInvitationBannerHost(kycVerified: kycVerified),
                const Text('reste de Moi'),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/profile/invitations',
          builder: (_, state) => BlocProvider(
            create: (_) => CompanyInvitationsCubit(repo, analytics)..load(),
            child: CompanyInvitationsScreen(
              openLinkId: state.uri.queryParameters['linkId'],
              // Avec un AuthBloc : lecture en direct, comme le routeur.
              kycVerified: auth == null ? kycVerified : null,
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    final app = MaterialApp.router(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
    await tester.pumpWidget(
      auth == null
          ? app
          : BlocProvider<AuthBloc>.value(value: auth, child: app),
    );
    await tester.pumpAndSettle();
  }

  group('invitation_banner_shows_pending_count', () {
    testWidgets('une invitation : nom de la société', (tester) async {
      when(() => repo.listInvitations()).thenAnswer((_) async => [_keeper]);
      await pump(tester);
      expect(
        find.byKey(const Key('company-invitation-banner')),
        findsOneWidget,
      );
      expect(find.text(fr.inviteTitle('ETS KONE')), findsOneWidget);
    });

    testWidgets('plusieurs : le nombre', (tester) async {
      when(
        () => repo.listInvitations(),
      ).thenAnswer((_) async => [_keeper, _traveler]);
      await pump(tester);
      expect(find.text(fr.invitationBannerMany(2)), findsOneWidget);
      await tester.tap(find.byKey(const Key('company-invitation-banner')));
      await tester.pumpAndSettle();
      expect(find.text(fr.invitationsTitle), findsOneWidget);
      expect(find.text(fr.inviteTitle('Diallo Fret')), findsOneWidget);
    });

    testWidgets('aucune invitation : Moi inchangé, aucun vide', (tester) async {
      when(() => repo.listInvitations()).thenAnswer((_) async => []);
      await pump(tester);
      expect(find.byKey(const Key('company-invitation-banner')), findsNothing);
      expect(tester.getTopLeft(find.text('reste de Moi')).dy, 0);
    });

    testWidgets('back ancien (404) : bannière absente, aucune erreur', (
      tester,
    ) async {
      when(
        () => repo.listInvitations(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      await pump(tester);
      expect(find.byKey(const Key('company-invitation-banner')), findsNothing);
      expect(find.text(fr.commonLoadError), findsNothing);
      expect(tester.getTopLeft(find.text('reste de Moi')).dy, 0);
    });

    testWidgets('cubit non enregistré : rien', (tester) async {
      await getIt.reset();
      await pump(tester);
      expect(find.byKey(const Key('company-invitation-banner')), findsNothing);
      verifyNever(() => repo.listInvitations());
    });
  });

  testWidgets('storekeeper_without_kyc_sees_identity_notice', (tester) async {
    when(() => repo.listInvitations()).thenAnswer((_) async => [_keeper]);
    await pump(tester, kycVerified: false);
    await tester.tap(find.byKey(const Key('company-invitation-banner')));
    await tester.pumpAndSettle();
    expect(
      find.text(fr.inviteRoleStorekeeperAt('Abidjan, Cocody')),
      findsWidgets,
    );
    expect(find.byKey(const Key('invitation-kyc-notice')), findsOneWidget);
    expect(find.text(fr.invitationStorekeeperKycNotice), findsOneWidget);
    // L'acceptation reste possible.
    final accept = tester.widget<DonyButton>(
      find.byKey(const Key('invitation-accept')),
    );
    expect(accept.onPressed, isNotNull);
  });

  testWidgets('voyageur, ou magasinier vérifié : pas de note d’identité', (
    tester,
  ) async {
    when(() => repo.listInvitations()).thenAnswer((_) async => [_traveler]);
    await pump(tester, kycVerified: false);
    await tester.tap(find.byKey(const Key('company-invitation-banner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invitation-kyc-notice')), findsNothing);
  });

  testWidgets('old_back_without_role_defaults_to_traveler_label (feuille)', (
    tester,
  ) async {
    final old = CompanyInvitationModel.fromJson(const {
      'id': 'l9',
      'companyName': 'Ancienne Société',
      'status': 'INVITED',
    });
    when(() => repo.listInvitations()).thenAnswer((_) async => [old]);
    await pump(tester);
    await tester.tap(find.byKey(const Key('company-invitation-banner')));
    await tester.pumpAndSettle();
    expect(find.text(fr.teamRoleTraveler), findsOneWidget);
    expect(find.text(fr.inviteBodyTraveler), findsOneWidget);
  });

  testWidgets(
    'accept_refuse_update_state (écran) : accepter ferme la feuille',
    (tester) async {
      when(() => repo.listInvitations()).thenAnswer((_) async => [_keeper]);
      when(() => repo.acceptInvitation('l1')).thenAnswer((_) async {});
      await pump(tester);
      await tester.tap(find.byKey(const Key('company-invitation-banner')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('invitation-accept')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invitation-accept')), findsNothing);
      expect(find.byKey(const Key('company-invitation-banner')), findsNothing);
      expect(find.text(fr.invitationAcceptedMessage), findsOneWidget);
      verify(() => repo.acceptInvitation('l1')).called(1);
    },
  );

  // Revue finale : sans valeur figée, l'écran lit l'identité en direct
  // (retour de la vérification sans quitter l'écran), comme l'aperçu.
  testWidgets('identité lue en direct : vérifiée au retour, plus de note', (
    tester,
  ) async {
    when(() => repo.listInvitations()).thenAnswer((_) async => [_keeper]);
    final auth = _MockAuthBloc();
    final states = StreamController<AuthState>();
    addTearDown(() => unawaited(states.close()));
    whenListen(
      auth,
      states.stream,
      initialState: AuthAuthenticated(_user(false)),
    );
    await pump(tester, auth: auth);
    final router = GoRouter.of(tester.element(find.text('reste de Moi')));
    unawaited(router.push('/profile/invitations'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CompanyInvitationTile));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invitation-kyc-notice')), findsOneWidget);
    Navigator.of(
      tester.element(find.byKey(const Key('invitation-kyc-notice'))),
    ).pop();
    await tester.pumpAndSettle();

    states.add(AuthAuthenticated(_user(true)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CompanyInvitationTile));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invitation-kyc-notice')), findsNothing);
    expect(find.byKey(const Key('invitation-accept')), findsOneWidget);
  });

  testWidgets('notification : ?linkId= ouvre la feuille de l’invitation', (
    tester,
  ) async {
    when(
      () => repo.listInvitations(),
    ).thenAnswer((_) async => [_keeper, _traveler]);
    await pump(tester);
    final router = GoRouter.of(tester.element(find.text('reste de Moi')));
    unawaited(router.push('/profile/invitations?linkId=l2'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invitation-refuse')), findsOneWidget);
    expect(find.text(fr.inviteBodyTraveler), findsWidgets);
  });

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('360 dp, ${locale.languageCode} : feuille sur une ligne', (
      tester,
    ) async {
      when(() => repo.listInvitations()).thenAnswer((_) async => [_keeper]);
      await pump(tester, locale: locale, width: 360, kycVerified: false);
      await tester.tap(find.byKey(const Key('company-invitation-banner')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final label in [l.inviteAccept, l.inviteRefuse]) {
        final button = find.widgetWithText(DonyButton, label);
        expect(button, findsOneWidget, reason: label);
        expect(tester.getSize(button).height, lessThan(64), reason: label);
      }
    });
  }
}
