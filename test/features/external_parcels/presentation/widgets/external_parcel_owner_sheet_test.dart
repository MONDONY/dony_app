// Feuille de détail d'un colis hors Yadony vue du voyageur : contenu, gestes
// permis selon le statut du colis et celui du trajet (règles du back), pied
// collant, confirmations de « Rendu » et « Annuler », 409, FR et EN à 360 dp.
import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_owner_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/l10n_test_helpers.dart';
import '../../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

ExternalParcel _parcel({
  String id = 'p1',
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  String category = 'VETEMENTS',
  double weightKg = 4.5,
}) => ExternalParcel(
  id: id,
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-$id',
  status: status,
  weightKg: weightKg,
  contentCategory: category,
  photoUrl: null,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

const _deliver = Key('external-parcel-owner-deliver');
const _notify = Key('external-parcel-owner-notify');
const _return = Key('external-parcel-owner-return');
const _cancel = Key('external-parcel-owner-cancel');

void main() {
  late _MockRepository repository;
  late MockAnalyticsBackend backend;
  late TripExternalParcelsCubit cubit;
  var changed = 0;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    registerFallbackValue(ExternalParcelAction.deliver);
  });

  setUp(() {
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
    changed = 0;
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    cubit = TripExternalParcelsCubit(repository, analytics);
    getIt.registerFactoryParam<
      ExternalParcelShareCubit,
      ExternalParcelShareArgs,
      void
    >(
      (args, _) => ExternalParcelShareCubit(
        repository,
        analytics,
        parcelId: args.parcelId,
        arrival: args.arrival,
      ),
    );
  });

  tearDown(() async {
    await cubit.close();
    await getIt.reset();
  });

  /// Ouvre la feuille de [parcel] (déjà dans la liste du cubit) sur un trajet
  /// [tripStatus].
  Future<void> open(
    WidgetTester tester,
    ExternalParcel parcel, {
    String? tripStatus = 'ACTIVE',
    Locale locale = const Locale('fr'),
    Size size = const Size(360, 800),
    List<ExternalParcel>? list,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(
      () => repository.listForTrip('trip-1'),
    ).thenAnswer((_) async => list ?? [parcel]);
    await cubit.load('trip-1');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openExternalParcelOwnerDetail(
                context,
                parcel: parcel,
                cubit: cubit,
                tripStatus: tripStatus,
                onChanged: () => changed++,
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  group('contenu', () {
    testWidgets('nature, poids, numéro, badge, statut, expéditeur et '
        'destinataire avec leur téléphone', (tester) async {
      await open(tester, _parcel());

      expect(find.text('Détail du colis'), findsOneWidget);
      expect(find.text('Vêtements & tissus · 4,5 kg'), findsOneWidget);
      expect(find.text('N° DON-HY-p1'), findsOneWidget);
      expect(find.text('HORS YADONY'), findsOneWidget);
      expect(find.text('Remis au voyageur'), findsOneWidget);
      expect(find.text('Expéditeur'), findsOneWidget);
      expect(
        find.byKey(const Key('external-parcel-owner-sender-name')),
        findsOneWidget,
      );
      expect(find.text('Awa Diop'), findsOneWidget);
      expect(find.text('+33612345678'), findsOneWidget);
      expect(find.text('Destinataire'), findsOneWidget);
      expect(find.text('Moussa Ba'), findsOneWidget);
      expect(find.text('+221771234567'), findsOneWidget);
      // Aucun prix ni paiement sur un colis hors Yadony.
      expect(find.textContaining('€'), findsNothing);
      expect(find.textContaining('FCFA'), findsNothing);
    });

    testWidgets('sans téléphone : seul le nom est montré', (tester) async {
      final p = ExternalParcel(
        id: 'p1',
        announcementId: 'trip-1',
        trackingNumber: 'DON-HY-p1',
        status: ExternalParcelStatus.withTraveler,
        weightKg: 2,
        contentCategory: '',
        photoUrl: null,
        senderName: 'Awa',
        senderPhone: '',
        recipientName: 'Moussa',
        recipientPhone: '',
        createdAt: DateTime.utc(2026, 12, 6),
      );
      await open(tester, p);
      expect(
        find.byKey(const Key('external-parcel-owner-sender-phone')),
        findsNothing,
      );
      expect(find.text('Colis · 2 kg'), findsOneWidget);
    });

    testWidgets('anglais : textes traduits, point décimal', (tester) async {
      enableEnglish();
      await open(tester, _parcel(), locale: const Locale('en'));
      expect(find.text('Parcel details'), findsOneWidget);
      expect(find.text('Clothing & fabrics · 4.5 kg'), findsOneWidget);
      expect(find.text('OUTSIDE YADONY'), findsOneWidget);
      expect(find.text('Sender'), findsOneWidget);
      expect(find.text('Recipient'), findsOneWidget);
    });

    testWidgets('la feuille suit la liste : le statut relu est affiché', (
      tester,
    ) async {
      await open(
        tester,
        _parcel(),
        list: [_parcel(status: ExternalParcelStatus.arrived)],
      );
      expect(find.text('Arrivé'), findsOneWidget);
      expect(find.byKey(_deliver), findsOneWidget);
    });
  });

  group('gestes permis (règles du back)', () {
    Future<void> expectButtons(
      WidgetTester tester, {
      bool deliver = false,
      bool notify = false,
      bool returned = false,
      bool cancel = false,
    }) async {
      expect(find.byKey(_deliver), deliver ? findsOneWidget : findsNothing);
      expect(find.byKey(_notify), notify ? findsOneWidget : findsNothing);
      expect(find.byKey(_return), returned ? findsOneWidget : findsNothing);
      expect(find.byKey(_cancel), cancel ? findsOneWidget : findsNothing);
    }

    testWidgets('enregistré, trajet ACTIVE : rendu et annulation', (
      tester,
    ) async {
      await open(
        tester,
        _parcel(status: ExternalParcelStatus.atDepartureStore),
      );
      await expectButtons(tester, returned: true, cancel: true);
      expect(
        find.byKey(const Key('external-parcel-owner-cancel-unavailable')),
        findsNothing,
      );
    });

    testWidgets('remis au voyageur, trajet FULL : rendu et annulation', (
      tester,
    ) async {
      await open(tester, _parcel(), tripStatus: 'FULL');
      await expectButtons(tester, returned: true, cancel: true);
    });

    for (final status in const ['IN_PROGRESS', 'COMPLETED']) {
      testWidgets('remis au voyageur, trajet $status : rendu seulement, '
          'avec la note « le trajet est parti »', (tester) async {
        await open(tester, _parcel(), tripStatus: status);
        await expectButtons(tester, returned: true);
        expect(
          find.byKey(const Key('external-parcel-owner-cancel-unavailable')),
          findsOneWidget,
        );
      });
    }

    testWidgets('statut du trajet inconnu : jamais d\'annulation, pas de '
        'note', (tester) async {
      await open(tester, _parcel(), tripStatus: null);
      await expectButtons(tester, returned: true);
      expect(
        find.byKey(const Key('external-parcel-owner-cancel-unavailable')),
        findsNothing,
      );
    });

    testWidgets('arrivé : « J\'ai livré », « Prévenir » et rendu ; jamais '
        'd\'annulation, même avant le départ', (tester) async {
      await open(tester, _parcel(status: ExternalParcelStatus.arrived));
      await expectButtons(tester, deliver: true, notify: true, returned: true);
      expect(
        find.byKey(const Key('external-parcel-owner-cancel-unavailable')),
        findsNothing,
      );
    });

    for (final status in const [
      ExternalParcelStatus.delivered,
      ExternalParcelStatus.returned,
      ExternalParcelStatus.cancelled,
      ExternalParcelStatus.unknown,
    ]) {
      testWidgets('${status.name} : colis clos, aucun geste ni pied', (
        tester,
      ) async {
        await open(tester, _parcel(status: status));
        await expectButtons(tester);
        expect(find.byKey(const Key('donyBottomSheetFooter')), findsNothing);
      });
    }

    testWidgets('les boutons sont dans le pied collant, empilés en pleine '
        'largeur, le principal en haut', (tester) async {
      await open(tester, _parcel(status: ExternalParcelStatus.arrived));
      final footer = find.byKey(const Key('donyBottomSheetFooter'));
      expect(footer, findsOneWidget);
      for (final k in [_deliver, _notify, _return]) {
        expect(
          find.descendant(of: footer, matching: find.byKey(k)),
          findsOneWidget,
        );
      }
      final d = tester.getRect(find.byKey(_deliver));
      final n = tester.getRect(find.byKey(_notify));
      final r = tester.getRect(find.byKey(_return));
      expect(d.top, lessThan(n.top));
      expect(n.top, lessThan(r.top));
      expect(d.width, n.width);
      expect(n.width, r.width);
      // Pleine largeur : pas deux boutons côte à côte.
      expect(d.bottom, lessThanOrEqualTo(n.top));
    });
  });

  group('gestes', () {
    testWidgets('« J\'ai livré » : sans confirmation, le geste part, la '
        'feuille se ferme et le trajet est relu', (tester) async {
      when(
        () => repository.transition('p1', ExternalParcelAction.deliver),
      ).thenAnswer(
        (_) async => _parcel(status: ExternalParcelStatus.delivered),
      );
      await open(tester, _parcel(status: ExternalParcelStatus.arrived));

      await tester.tap(find.byKey(_deliver));
      await tester.pumpAndSettle();

      verify(
        () => repository.transition('p1', ExternalParcelAction.deliver),
      ).called(1);
      expect(find.text('Détail du colis'), findsNothing);
      expect(changed, 1);
      expect(cubit.state.parcels.single.status, ExternalParcelStatus.delivered);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelAction, {
          'action': 'deliver',
        }),
      ).called(1);
    });

    testWidgets('« Rendu à l\'expéditeur » : le dialogue demande confirmation, '
        '« Retour » ne fait rien', (tester) async {
      await open(tester, _parcel());

      await tester.tap(find.byKey(_return));
      await tester.pumpAndSettle();
      expect(find.text('Rendre ce colis à l\'expéditeur ?'), findsOneWidget);

      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();

      verifyNever(() => repository.transition(any(), any()));
      expect(find.text('Détail du colis'), findsOneWidget);
      expect(changed, 0);
    });

    testWidgets('« Rendu à l\'expéditeur » confirmé : appel return, feuille '
        'fermée, trajet relu', (tester) async {
      when(
        () => repository.transition('p1', ExternalParcelAction.returnToSender),
      ).thenAnswer((_) async => _parcel(status: ExternalParcelStatus.returned));
      await open(tester, _parcel());

      await tester.tap(find.byKey(_return));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, rendu'));
      await tester.pumpAndSettle();

      verify(
        () => repository.transition('p1', ExternalParcelAction.returnToSender),
      ).called(1);
      expect(find.text('Détail du colis'), findsNothing);
      expect(changed, 1);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelAction, {
          'action': 'return',
        }),
      ).called(1);
    });

    testWidgets('« Annuler le colis » : confirmation, puis appel cancel, '
        'feuille fermée, trajet relu (les kilos changent)', (tester) async {
      when(
        () => repository.transition('p1', ExternalParcelAction.cancel),
      ).thenAnswer(
        (_) async => _parcel(status: ExternalParcelStatus.cancelled),
      );
      await open(tester, _parcel());

      await tester.tap(find.byKey(_cancel));
      await tester.pumpAndSettle();
      expect(find.text('Annuler ce colis ?'), findsOneWidget);
      expect(
        find.textContaining('kilos redeviendront disponibles'),
        findsOneWidget,
      );
      verifyNever(() => repository.transition(any(), any()));

      await tester.tap(find.widgetWithText(FilledButton, 'Annuler le colis'));
      await tester.pumpAndSettle();

      verify(
        () => repository.transition('p1', ExternalParcelAction.cancel),
      ).called(1);
      expect(find.text('Détail du colis'), findsNothing);
      expect(changed, 1);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelAction, {
          'action': 'cancel',
        }),
      ).called(1);
    });

    testWidgets('annulation : « Retour » dans le dialogue garde tout', (
      tester,
    ) async {
      await open(tester, _parcel());
      await tester.tap(find.byKey(_cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      verifyNever(() => repository.transition(any(), any()));
      expect(find.text('Détail du colis'), findsOneWidget);
    });

    testWidgets('409 : message « déjà mis à jour », la liste est relue, la '
        'feuille reste, le trajet n\'est pas relu', (tester) async {
      when(
        () => repository.transition('p1', ExternalParcelAction.cancel),
      ).thenThrow(
        const ConflictException(
          'invalid',
          code: 'external-parcel-invalid-transition',
        ),
      );
      await open(tester, _parcel());
      // Le serveur a fait avancer le colis entre-temps : la relecture après
      // le 409 le rend arrivé.
      when(() => repository.listForTrip('trip-1')).thenAnswer(
        (_) async => [_parcel(status: ExternalParcelStatus.arrived)],
      );

      await tester.tap(find.byKey(_cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Annuler le colis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Colis déjà mis à jour'), findsOneWidget);
      expect(find.text('Détail du colis'), findsOneWidget);
      expect(changed, 0);
      // Relu : le colis est arrivé, la feuille propose les gestes d'un arrivé.
      await tester.pumpAndSettle();
      expect(find.text('Arrivé'), findsOneWidget);
      expect(find.byKey(_cancel), findsNothing);
      expect(find.byKey(_deliver), findsOneWidget);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelActionFailed, {
          'action': 'cancel',
          'error_code': 'external-parcel-invalid-transition',
        }),
      ).called(1);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('geste en cours : boutons éteints, « J\'ai livré » tourne, '
        'un second geste n\'est pas envoyé', (tester) async {
      final gate = Completer<ExternalParcel>();
      when(
        () => repository.transition('p1', ExternalParcelAction.deliver),
      ).thenAnswer((_) => gate.future);
      await open(tester, _parcel(status: ExternalParcelStatus.arrived));

      await tester.tap(find.byKey(_deliver));
      await tester.pump();

      expect(tester.widget<DonyButton>(find.byKey(_deliver)).isLoading, isTrue);
      expect(tester.widget<DonyButton>(find.byKey(_return)).onPressed, isNull);
      expect(tester.widget<DonyButton>(find.byKey(_notify)).onPressed, isNull);

      gate.complete(_parcel(status: ExternalParcelStatus.delivered));
      await tester.pumpAndSettle();
      verify(() => repository.transition(any(), any())).called(1);
    });

    testWidgets('« Prévenir » ouvre la feuille de partage du destinataire', (
      tester,
    ) async {
      when(() => repository.share('p1')).thenAnswer(
        (_) async => const ExternalParcelShare(
          trackingUrl: 'https://yadony.com/t/abc',
          appUrl: 'https://yadony.com/app',
          senderMessage: 'Bonjour Awa',
          recipientArrivalMessage: 'Bonjour Moussa, votre colis est arrivé.',
          senderPhone: '+33612345678',
          recipientPhone: '+221771234567',
        ),
      );
      await open(tester, _parcel(status: ExternalParcelStatus.arrived));

      await tester.tap(find.byKey(_notify));
      await tester.pumpAndSettle();

      expect(find.text('Prévenir le destinataire'), findsOneWidget);
      expect(
        find.text('Bonjour Moussa, votre colis est arrivé.'),
        findsOneWidget,
      );
      verify(() => repository.share('p1')).called(1);
    });
  });

  group('360 dp, FR et EN : libellés sur une ligne, taille normale', () {
    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets('${locale.languageCode} : arrivé (3 gestes) puis '
          'enregistré (2 gestes)', (tester) async {
        enableEnglish();
        for (final (status, keys) in [
          (ExternalParcelStatus.arrived, [_deliver, _notify, _return]),
          (ExternalParcelStatus.atDepartureStore, [_return, _cancel]),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await open(tester, _parcel(status: status), locale: locale);
          expect(tester.takeException(), isNull);
          final heights = <double>[];
          for (final k in keys) {
            final label = find.descendant(
              of: find.byKey(k),
              matching: find.byType(Text),
            );
            expect(label, findsOneWidget);
            final box = tester.renderObject<RenderBox>(label);
            // Une ligne : hauteur d'une ligne de bouton.
            expect(box.size.height, lessThan(24));
            // Pas rétréci par le FittedBox : hauteur rendue = hauteur de
            // mise en page.
            heights.add(
              (tester.getBottomRight(label) - tester.getTopLeft(label)).dy,
            );
            expect(
              (tester.getBottomRight(label) - tester.getTopLeft(label)).dy,
              closeTo(box.size.height, 0.5),
              reason: '${locale.languageCode} $k rétréci',
            );
          }
          // Tous les boutons du pied ont la même police.
          for (final h in heights) {
            expect(h, closeTo(heights.first, 0.5));
          }
          // Fermer la feuille avant la suivante.
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
        }
      });
    }

    testWidgets('le dialogue de rendu et d\'annulation en EN, sans '
        'débordement', (tester) async {
      enableEnglish();
      await open(tester, _parcel(), locale: const Locale('en'));
      await tester.tap(find.byKey(_return));
      await tester.pumpAndSettle();
      expect(find.text('Return this parcel to the sender?'), findsOneWidget);
      expect(find.text('Yes, returned'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_cancel));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this parcel?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
