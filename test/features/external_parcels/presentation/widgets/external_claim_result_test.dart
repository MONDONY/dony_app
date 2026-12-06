import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_claim_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_claim_result.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helpers/app_fonts.dart';

MyExternalParcel _parcel() => MyExternalParcel(
  id: 'm1',
  trackingNumber: 'DON-77B1MN3P',
  role: ExternalParcelRole.recipient,
  status: ExternalParcelStatus.withTraveler,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureAt: DateTime.utc(2026, 12, 20, 10),
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  counterpartFirstName: 'Khady',
  travelerFirstName: 'Ibrahima',
  trackingUrl: 'https://yadony.com/t/abc',
  steps: const [],
);

ExternalParcelClaimState _state(
  ExternalParcelClaimStatus status, {
  MyExternalParcel? parcel,
  AppException? error,
}) => ExternalParcelClaimState(
  status: status,
  number: 'DON-77B1MN3P',
  parcel: parcel,
  error: error,
);

Future<void> _pump(
  WidgetTester tester,
  ExternalParcelClaimState state, {
  VoidCallback? onOpenParcels,
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ExternalClaimResult(
            state: state,
            onOpenParcels: onOpenParcels ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  testWidgets('idle : rien n\'est affiché', (tester) async {
    await _pump(tester, const ExternalParcelClaimState());
    expect(find.byKey(const Key('external-claim-card')), findsNothing);
    expect(find.byType(DonyButton), findsNothing);
  });

  testWidgets('rattachement en cours : un petit indicateur, aucun texte ni '
      'bouton', (tester) async {
    await _pump(tester, _state(ExternalParcelClaimStatus.claiming));
    expect(find.byKey(const Key('external-claim-claiming')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Text), findsNothing);
    expect(find.byType(DonyButton), findsNothing);
    expect(find.byType(ExternalShipmentCard), findsNothing);
  });

  testWidgets('refus : message de la maquette HY7, pas de bouton', (
    tester,
  ) async {
    await _pump(tester, _state(ExternalParcelClaimStatus.notYours));
    expect(
      find.text(
        'Ce colis n\'est pas lié à votre numéro. Demandez au voyageur de '
        'vérifier le numéro saisi.',
      ),
      findsOneWidget,
    );
    expect(find.byType(DonyButton), findsNothing);
    expect(find.byType(ExternalShipmentCard), findsNothing);
    expect(find.textContaining('Ajouter'), findsNothing);
  });

  testWidgets('trop d\'essais : message de patience, pas de bouton', (
    tester,
  ) async {
    await _pump(tester, _state(ExternalParcelClaimStatus.tooMany));
    expect(
      find.text('Trop d\'essais. Réessayez dans quelques minutes.'),
      findsOneWidget,
    );
    expect(find.byType(DonyButton), findsNothing);
  });

  testWidgets('panne : message d\'erreur du catalogue, pas de bouton', (
    tester,
  ) async {
    await _pump(
      tester,
      _state(
        ExternalParcelClaimStatus.failure,
        error: const OfflineException(),
      ),
    );
    expect(find.byKey(const Key('external-claim-error')), findsOneWidget);
    expect(find.byType(DonyButton), findsNothing);
  });

  testWidgets(
    'fonction éteinte : exactement l\'ancien message « introuvable », '
    'aucun texte nouveau',
    (tester) async {
      await _pump(tester, _state(ExternalParcelClaimStatus.unavailable));
      final shown = find.byKey(const Key('suivi-search-error'));
      expect(shown, findsOneWidget);
      final l = lookupAppLocalizations(const Locale('fr'));
      expect(
        tester.widget<Text>(shown).data,
        ErrorPresenter.resolve(const NotFoundException(), l10n: l).message,
      );
      // Rien d'autre que ce message : ni carte, ni bouton, ni texte du lot.
      expect(find.byType(Text), findsOneWidget);
      expect(find.byType(DonyButton), findsNothing);
      expect(find.byKey(const Key('external-claim-card')), findsNothing);
    },
  );

  testWidgets('rattaché : « Ajouté à vos colis », carte du colis, lien Mes '
      'colis', (tester) async {
    var opened = 0;
    await _pump(
      tester,
      _state(ExternalParcelClaimStatus.claimed, parcel: _parcel()),
      onOpenParcels: () => opened++,
    );
    expect(find.text('Ajouté à vos colis'), findsOneWidget);
    expect(find.byType(ExternalShipmentCard), findsOneWidget);
    expect(find.byType(ExternalBadge), findsOneWidget);
    expect(find.text('Paris'), findsOneWidget);
    expect(find.text('Dakar'), findsOneWidget);
    expect(find.text('Vêtements & tissus · 12 kg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('external-claim-see-parcels')));
    expect(opened, 1);
    await tester.tap(find.byType(ExternalShipmentCard));
    expect(opened, 2);
  });

  testWidgets('rattaché sans colis lisible : titre et lien seulement', (
    tester,
  ) async {
    await _pump(tester, _state(ExternalParcelClaimStatus.claimed));
    expect(find.text('Ajouté à vos colis'), findsOneWidget);
    expect(find.byType(ExternalShipmentCard), findsNothing);
    expect(find.byKey(const Key('external-claim-see-parcels')), findsOneWidget);
  });

  group('360 dp, FR et EN', () {
    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets('${locale.languageCode} : tous les états rendent sans '
          'exception', (tester) async {
        for (final state in [
          _state(ExternalParcelClaimStatus.claiming),
          _state(ExternalParcelClaimStatus.notYours),
          _state(ExternalParcelClaimStatus.tooMany),
          _state(ExternalParcelClaimStatus.unavailable),
          _state(
            ExternalParcelClaimStatus.failure,
            error: const OfflineException(),
          ),
          _state(ExternalParcelClaimStatus.claimed, parcel: _parcel()),
        ]) {
          await _pump(tester, state, locale: locale);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
