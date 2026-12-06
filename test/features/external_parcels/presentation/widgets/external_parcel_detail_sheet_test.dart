import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_detail_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/mock_analytics_backend.dart';
import '../../../../helpers/recording_url_launcher.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

final _registered = DateTime.utc(2026, 12, 6, 9, 5);
final _handed = DateTime.utc(2026, 12, 7, 14, 30);

MyExternalParcel _parcel({
  String? trackingUrl = 'https://yadony.com/t/abc',
  String? photoUrl = 'https://cdn.example/p.jpg',
  List<ExternalParcelStep>? steps,
  ExternalParcelRole role = ExternalParcelRole.sender,
}) => MyExternalParcel(
  id: 'm1',
  trackingNumber: 'DON-HY-483920',
  role: role,
  status: ExternalParcelStatus.withTraveler,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureAt: DateTime.utc(2026, 12, 20, 10),
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: photoUrl,
  counterpartFirstName: 'Khady',
  travelerFirstName: 'Ibrahima',
  trackingUrl: trackingUrl,
  steps:
      steps ??
      [
        ExternalParcelStep(
          type: 'CREATED',
          label: 'Libellé du serveur 1',
          occurredAt: _registered,
        ),
        ExternalParcelStep(
          type: 'HANDED_TO_TRAVELER',
          label: 'Libellé du serveur 2',
          occurredAt: _handed,
        ),
        ExternalParcelStep(
          type: 'NEW_TYPE',
          label: 'Étape inédite',
          occurredAt: DateTime.utc(2026, 12, 8, 8),
        ),
      ],
);

void main() {
  late MockAnalyticsBackend backend;
  late RecordingUrlLauncher launcher;
  late MyExternalParcelsCubit cubit;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() {
    backend = MockAnalyticsBackend();
    launcher = RecordingUrlLauncher();
    DonySnackbar.clearDedup();
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    cubit = MyExternalParcelsCubit(_MockRepository(), analytics);
  });

  tearDown(() => cubit.close());

  Future<void> open(
    WidgetTester tester,
    MyExternalParcel parcel, {
    Locale locale = const Locale('fr'),
    double width = 360,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const Key('open'),
              onPressed: () => openExternalParcelDetail(
                context,
                parcel,
                cubit: cubit,
                launcher: ExternalUrlLauncher(launcher: launcher),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  final button = find.byKey(const Key('external-shipment-open-tracking'));

  testWidgets('titre, photo, nature et poids, trajet, numéro, parties', (
    tester,
  ) async {
    await open(tester, _parcel());

    expect(find.byType(CachedNetworkImage), findsOneWidget);
    expect(find.text('Colis hors Yadony'), findsOneWidget);
    expect(find.text('Vêtements & tissus · 12 kg'), findsOneWidget);
    expect(find.text('Paris → Dakar'), findsOneWidget);
    expect(find.text('N° DON-HY-483920'), findsOneWidget);
    expect(find.text('Pour Khady'), findsOneWidget);
    expect(find.text('Transporté par Ibrahima'), findsOneWidget);
    expect(find.textContaining('€'), findsNothing);
  });

  testWidgets('rôle destinataire : « De Khady »', (tester) async {
    await open(tester, _parcel(role: ExternalParcelRole.recipient));
    expect(find.text('De Khady'), findsOneWidget);
  });

  testWidgets('étapes en heure locale, libellés du catalogue puis du serveur', (
    tester,
  ) async {
    await open(tester, _parcel());

    final fmt = DateFormat.yMMMd('fr').add_Hm();
    expect(find.text('Enregistré'), findsOneWidget);
    expect(find.text('Remis au voyageur'), findsOneWidget);
    // Type inconnu de cette version : le libellé du serveur.
    expect(find.text('Étape inédite'), findsOneWidget);
    expect(find.text('Libellé du serveur 1'), findsNothing);
    expect(find.text(fmt.format(_registered.toLocal())), findsOneWidget);
    expect(find.text(fmt.format(_handed.toLocal())), findsOneWidget);
  });

  testWidgets('les six types d\'étape du back ont leur libellé de l\'app', (
    tester,
  ) async {
    ExternalParcelStep step(String type, int day) => ExternalParcelStep(
      type: type,
      label: 'Serveur $type',
      occurredAt: DateTime.utc(2026, 12, day, 9),
    );
    await open(
      tester,
      _parcel(
        steps: [
          step('CREATED', 1),
          step('HANDED_TO_TRAVELER', 2),
          step('ARRIVED', 3),
          step('DELIVERED', 4),
          step('RETURNED', 5),
          step('CANCELLED', 6),
          // Ancien nom, inconnu du back : le libellé du serveur.
          step('HANDED_OVER', 7),
        ],
      ),
    );
    for (final label in [
      'Enregistré',
      'Remis au voyageur',
      'Arrivé',
      'Livré',
      "Rendu à l'expéditeur",
      'Annulé',
      'Serveur HANDED_OVER',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.textContaining('Serveur HANDED_TO'), findsNothing);
  });

  testWidgets('aucune étape : message', (tester) async {
    await open(tester, _parcel(steps: const []));
    expect(
      find.text('Aucune étape enregistrée pour le moment.'),
      findsOneWidget,
    );
  });

  testWidgets('« Ouvrir le suivi » est dans le pied collant, hors du '
      'défilement', (tester) async {
    await open(tester, _parcel());

    expect(find.text('Ouvrir le suivi'), findsOneWidget);
    // Garde-fou : le contenu, lui, est bien dans le défilement.
    expect(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.text('Étapes'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(SingleChildScrollView), matching: button),
      findsNothing,
    );
  });

  testWidgets('« Ouvrir le suivi » ouvre trackingUrl dans le navigateur '
      'externe et se mesure', (tester) async {
    installUrlLauncher(launcher, addTearDown);
    await open(tester, _parcel());

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(launcher.urls, ['https://yadony.com/t/abc']);
    expect(launcher.modes.single, PreferredLaunchMode.externalApplication);
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelTrackingOpened, {
        'role': 'sender',
        'opened': true,
      }),
    ).called(1);
  });

  testWidgets('ouverture refusée : message court, mesuré comme échec', (
    tester,
  ) async {
    launcher.result = false;
    installUrlLauncher(launcher, addTearDown);
    await open(tester, _parcel());

    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("Impossible d'ouvrir le suivi"), findsOneWidget);
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelTrackingOpened, {
        'role': 'sender',
        'opened': false,
      }),
    ).called(1);
  });

  testWidgets('sans lien de suivi : pas de bouton', (tester) async {
    await open(tester, _parcel(trackingUrl: null));
    expect(button, findsNothing);
    expect(find.text('Ouvrir le suivi'), findsNothing);
  });

  testWidgets('sans photo : pas d\'image, rien ne casse', (tester) async {
    await open(tester, _parcel(photoUrl: null));
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('l\'ouverture est mesurée (rôle, statut), sans donnée '
      'personnelle', (tester) async {
    await open(tester, _parcel());
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelDetailOpened, {
        'role': 'sender',
        'status': 'WITH_TRAVELER',
      }),
    ).called(1);
  });

  for (final locale in const [Locale('fr'), Locale('en')]) {
    testWidgets('360 dp en ${locale.languageCode} : bouton sur une ligne, '
        'sans débordement', (tester) async {
      AppL10n.debugEnglishEnabled = true;
      addTearDown(() => AppL10n.debugEnglishEnabled = null);
      await open(tester, _parcel(), locale: locale);

      expect(tester.takeException(), isNull);
      final text = find.descendant(of: button, matching: find.byType(Text));
      final box = tester.getSize(text.first);
      final style = tester.widget<Text>(text.first).style;
      // Une ligne : la hauteur du texte ne dépasse pas une ligne de 14-15 px.
      expect(box.height, lessThan((style?.fontSize ?? 15) * 1.8));
      expect(tester.getRect(button).right, lessThanOrEqualTo(360));
    });
  }

  testWidgets('anglais : « Open tracking », « Carried by Ibrahima »', (
    tester,
  ) async {
    AppL10n.debugEnglishEnabled = true;
    addTearDown(() => AppL10n.debugEnglishEnabled = null);
    await open(tester, _parcel(), locale: const Locale('en'));
    expect(find.text('Open tracking'), findsOneWidget);
    expect(find.text('Carried by Ibrahima'), findsOneWidget);
    expect(find.text('For Khady'), findsOneWidget);
  });
}
