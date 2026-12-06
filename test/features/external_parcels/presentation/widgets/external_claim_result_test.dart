import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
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
  VoidCallback? onClaim,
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
            onClaim: onClaim ?? () {},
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
    expect(find.byKey(const Key('external-claim-offer')), findsNothing);
    expect(find.byType(DonyButton), findsNothing);
  });

  testWidgets('proposition : texte et bouton seulement, rien du colis', (
    tester,
  ) async {
    var claimed = 0;
    await _pump(
      tester,
      _state(ExternalParcelClaimStatus.offered),
      onClaim: () => claimed++,
    );
    expect(
      find.text(
        'Ce numéro n\'est pas un colis réservé sur Yadony. S\'il vous a été '
        'confié hors Yadony, ajoutez-le à vos colis.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ajouter à mes colis'), findsOneWidget);
    // Avant le rattachement : ni trajet, ni résumé, ni pastille, ni numéro.
    expect(find.byType(ExternalShipmentCard), findsNothing);
    expect(find.byType(ExternalBadge), findsNothing);
    expect(find.textContaining('Paris'), findsNothing);
    expect(find.textContaining('Dakar'), findsNothing);
    expect(find.textContaining('DON-'), findsNothing);

    await tester.tap(find.byKey(const Key('external-claim-action')));
    expect(claimed, 1);
  });

  testWidgets('rattachement en cours : bouton en chargement, sans appui', (
    tester,
  ) async {
    var claimed = 0;
    await _pump(
      tester,
      _state(ExternalParcelClaimStatus.claiming),
      onClaim: () => claimed++,
    );
    expect(
      tester.widget<DonyButton>(find.byType(DonyButton)).isLoading,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('external-claim-action')));
    expect(claimed, 0);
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
  });

  testWidgets('trop d\'essais : message, le bouton reste pour plus tard', (
    tester,
  ) async {
    await _pump(tester, _state(ExternalParcelClaimStatus.tooMany));
    expect(
      find.text('Trop d\'essais. Réessayez dans quelques minutes.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('external-claim-action')), findsOneWidget);
  });

  testWidgets('panne : message d\'erreur du catalogue, bouton pour réessayer', (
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
    expect(find.byKey(const Key('external-claim-action')), findsOneWidget);
  });

  testWidgets('fonction éteinte : le message d\'avant (numéro introuvable)', (
    tester,
  ) async {
    await _pump(tester, _state(ExternalParcelClaimStatus.unavailable));
    expect(find.byKey(const Key('suivi-search-error')), findsOneWidget);
    expect(find.byType(DonyButton), findsNothing);
    expect(find.byKey(const Key('external-claim-offer')), findsNothing);
  });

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

  group('une ligne à 360 dp, FR et EN', () {
    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets('${locale.languageCode} : bouton sur une ligne, sans '
          'débordement', (tester) async {
        await _pump(
          tester,
          _state(ExternalParcelClaimStatus.offered),
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        final button = find.byKey(const Key('external-claim-action'));
        final label = find.descendant(of: button, matching: find.byType(Text));
        expect(label, findsOneWidget);
        final style = tester.widget<Text>(label).style;
        // Une ligne, à la taille du thème : le libellé tient sans rétrécir.
        expect(
          tester.getSize(label).height,
          lessThanOrEqualTo((style?.fontSize ?? 15) * 1.6),
        );
        expect(tester.getSize(button).height, lessThanOrEqualTo(56));
        expect(
          tester.getSize(label).width,
          lessThanOrEqualTo(tester.getSize(button).width),
        );
      });

      testWidgets('${locale.languageCode} : tous les états rendent sans '
          'exception', (tester) async {
        for (final state in [
          _state(ExternalParcelClaimStatus.notYours),
          _state(ExternalParcelClaimStatus.tooMany),
          _state(ExternalParcelClaimStatus.unavailable),
          _state(ExternalParcelClaimStatus.claimed, parcel: _parcel()),
        ]) {
          await _pump(tester, state, locale: locale);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
