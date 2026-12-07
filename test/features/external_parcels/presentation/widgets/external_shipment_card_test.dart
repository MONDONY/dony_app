import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../../../helpers/app_fonts.dart';

MyExternalParcel _parcel({
  ExternalParcelRole role = ExternalParcelRole.sender,
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  String departureCity = 'Paris',
  String arrivalCity = 'Dakar',
  String? counterpart = 'Khady',
  String? traveler = 'Ibrahima',
  double weightKg = 12,
  DateTime? departureAt,
}) => MyExternalParcel(
  id: 'm1',
  trackingNumber: 'DON-HY-483920',
  role: role,
  status: status,
  departureCity: departureCity,
  arrivalCity: arrivalCity,
  departureAt: departureAt ?? DateTime.utc(2026, 12, 20, 10),
  weightKg: weightKg,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  counterpartFirstName: counterpart,
  travelerFirstName: traveler,
  trackingUrl: 'https://yadony.com/t/abc',
  steps: const [],
);

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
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
        body: Padding(padding: const EdgeInsets.all(16), child: card),
      ),
    ),
  );
  // Draine l'animation d'entrée (flutter_animate).
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  testWidgets('maquette HY9, expéditeur : badge, trajet, nature et poids, '
      '« Pour Khady », voyageur, frise', (tester) async {
    await _pump(
      tester,
      ExternalShipmentCard(parcel: _parcel(), index: 0, onTap: () {}),
    );

    expect(find.byType(ExternalBadge), findsOneWidget);
    expect(find.text('HORS YADONY'), findsOneWidget);
    expect(find.text('Paris'), findsOneWidget);
    expect(find.text('Dakar'), findsOneWidget);
    expect(find.text('Vêtements & tissus · 12 kg'), findsOneWidget);
    expect(find.text('Pour Khady'), findsOneWidget);
    expect(find.text('Ibrahima'), findsOneWidget);
    expect(find.byType(ShipmentStepper), findsOneWidget);
    expect(
      tester.widget<ShipmentStepper>(find.byType(ShipmentStepper)).currentStep,
      2,
    );
    expect(find.text('Remis au voyageur'), findsOneWidget);
  });

  testWidgets('destinataire : « De Moussa »', (tester) async {
    await _pump(
      tester,
      ExternalShipmentCard(
        parcel: _parcel(
          role: ExternalParcelRole.recipient,
          counterpart: 'Moussa',
        ),
        index: 0,
        onTap: () {},
      ),
    );
    expect(find.text('De Moussa'), findsOneWidget);
    expect(find.text('Pour Moussa'), findsNothing);
  });

  testWidgets('sans prénom de l\'autre partie ni voyageur : lignes absentes', (
    tester,
  ) async {
    await _pump(
      tester,
      ExternalShipmentCard(
        parcel: _parcel(counterpart: null, traveler: null),
        index: 0,
        onTap: () {},
      ),
    );
    expect(find.textContaining('Pour'), findsNothing);
    expect(find.byType(DonyAvatar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la frise suit l\'étape : 1 enregistré, 3 arrivé, 4 livré', (
    tester,
  ) async {
    for (final (status, step) in [
      (ExternalParcelStatus.atDepartureStore, 1),
      (ExternalParcelStatus.arrived, 3),
      (ExternalParcelStatus.delivered, 4),
    ]) {
      await _pump(
        tester,
        ExternalShipmentCard(
          parcel: _parcel(status: status),
          index: 0,
          onTap: () {},
        ),
      );
      expect(
        tester
            .widget<ShipmentStepper>(find.byType(ShipmentStepper))
            .currentStep,
        step,
        reason: status.name,
      );
    }
  });

  testWidgets('rendu ou annulé : pas de frise, l\'étape est écrite', (
    tester,
  ) async {
    await _pump(
      tester,
      ExternalShipmentCard(
        parcel: _parcel(status: ExternalParcelStatus.returned),
        index: 0,
        onTap: () {},
      ),
    );
    expect(find.byType(ShipmentStepper), findsNothing);
    expect(find.text("Rendu à l'expéditeur"), findsOneWidget);
  });

  testWidgets('aucun prix, paiement, annulation, avis ni litige', (
    tester,
  ) async {
    await _pump(
      tester,
      ExternalShipmentCard(
        parcel: _parcel(status: ExternalParcelStatus.arrived),
        index: 0,
        onTap: () {},
      ),
    );
    expect(find.byType(DonyButton), findsNothing);
    for (final word in ['€', 'FCFA', 'Payer', 'Annuler', 'avis', 'litige']) {
      expect(find.textContaining(word, findRichText: true), findsNothing);
    }
  });

  testWidgets('toucher la carte appelle onTap', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      ExternalShipmentCard(parcel: _parcel(), index: 0, onTap: () => taps++),
    );
    await tester.tap(find.byType(ExternalShipmentCard));
    expect(taps, 1);
  });

  for (final locale in const [Locale('fr'), Locale('en')]) {
    testWidgets('360 dp en ${locale.languageCode} : aucun débordement, badge '
        'sur une ligne', (tester) async {
      AppL10n.debugEnglishEnabled = true;
      addTearDown(() => AppL10n.debugEnglishEnabled = null);
      await _pump(
        tester,
        ExternalShipmentCard(
          parcel: _parcel(
            departureCity: 'Saint-Denis de la Réunion',
            arrivalCity: 'Ouagadougou',
            counterpart: 'Marie-Antoinette',
            traveler: 'Mamadou-Lamine',
            status: ExternalParcelStatus.arrived,
          ),
          index: 0,
          onTap: () {},
        ),
        locale: locale,
      );
      expect(tester.takeException(), isNull);
      final badge = tester.getSize(find.byType(ExternalBadge));
      final line =
          (Theme.of(
            tester.element(find.byType(ExternalBadge)),
          ).textTheme.labelSmall!.fontSize ??
          11);
      expect(badge.height, lessThan(line * 3));
      expect(
        tester.getRect(find.byType(ExternalShipmentCard)).right,
        lessThanOrEqualTo(360),
      );
    });
  }

  testWidgets('anglais : « For Khady », badge « OUTSIDE YADONY »', (
    tester,
  ) async {
    AppL10n.debugEnglishEnabled = true;
    addTearDown(() => AppL10n.debugEnglishEnabled = null);
    await _pump(
      tester,
      ExternalShipmentCard(parcel: _parcel(), index: 0, onTap: () {}),
      locale: const Locale('en'),
    );
    expect(find.text('For Khady'), findsOneWidget);
    expect(find.text('OUTSIDE YADONY'), findsOneWidget);
  });
}
