import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/trip_external_parcels.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:flutter_test/flutter_test.dart';

AnnouncementModel _trip({
  String status = 'ACTIVE',
  int? externalCount = 0,
  double? externalKg,
  String capacityUnit = 'SUITCASE_23KG',
  double reservedKg = 0,
  double availableKg = 20,
}) => AnnouncementModel(
  id: 'a1',
  travelerId: 't1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 20),
  availableKg: availableKg,
  totalKg: 46,
  capacityUnit: capacityUnit,
  reservedKg: reservedKg,
  pricePerKg: 12,
  status: status,
  externalParcelCount: externalCount,
  externalParcelKg: externalKg,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

void main() {
  group('tripExternalParcelsOn', () {
    test('vrai dès que le back sert le compteur, même à zéro', () {
      expect(tripExternalParcelsOn(_trip()), isTrue);
      expect(tripExternalParcelsOn(_trip(externalCount: 4)), isTrue);
    });

    test('faux quand le compteur est absent : fonction éteinte', () {
      expect(tripExternalParcelsOn(_trip(externalCount: null)), isFalse);
    });
  });

  group('canAddExternalParcel', () {
    for (final status in ['ACTIVE', 'FULL', 'IN_PROGRESS']) {
      test('vrai sur un trajet $status au kilo, compteur à zéro', () {
        expect(canAddExternalParcel(_trip(status: status)), isTrue);
      });
    }

    for (final status in ['COMPLETED', 'CANCELLED', 'DRAFT']) {
      test('faux sur un trajet $status', () {
        expect(canAddExternalParcel(_trip(status: status)), isFalse);
      });
    }

    test('faux quand le compteur est absent', () {
      expect(canAddExternalParcel(_trip(externalCount: null)), isFalse);
    });

    test('vrai en kilo libre ou en kilos exacts', () {
      expect(canAddExternalParcel(_trip(capacityUnit: 'KG_FREE')), isTrue);
      expect(canAddExternalParcel(_trip(capacityUnit: 'KG_EXACT')), isTrue);
    });

    test('faux sur un trajet au kilo sans aucun kilo libre', () {
      expect(canAddExternalParcel(_trip(availableKg: 0)), isFalse);
      expect(
        canAddExternalParcel(_trip(availableKg: 0, capacityUnit: 'KG_EXACT')),
        isFalse,
      );
      expect(
        canAddExternalParcel(_trip(availableKg: 0, status: 'FULL')),
        isFalse,
      );
    });

    test('faux sous le plus petit colis accepté (0,1 kg), vrai à 0,1 kg', () {
      expect(canAddExternalParcel(_trip(availableKg: 0.05)), isFalse);
      expect(canAddExternalParcel(_trip(availableKg: 0.1)), isTrue);
    });

    test('un trajet en capacité libre reste permis sans kilo restant', () {
      expect(
        canAddExternalParcel(_trip(availableKg: 0, capacityUnit: 'KG_FREE')),
        isTrue,
      );
    });

    test('faux sur un trajet dédié (capacité réservée à une négociation)', () {
      expect(canAddExternalParcel(_trip(reservedKg: 10)), isFalse);
    });
  });

  group('canReturnExternalParcel', () {
    test('enregistré, remis au voyageur ou arrivé', () {
      for (final s in [
        ExternalParcelStatus.atDepartureStore,
        ExternalParcelStatus.withTraveler,
        ExternalParcelStatus.arrived,
      ]) {
        expect(canReturnExternalParcel(s), isTrue, reason: s.name);
      }
    });

    test('jamais sur un colis clos ou de statut inconnu', () {
      for (final s in [
        ExternalParcelStatus.delivered,
        ExternalParcelStatus.returned,
        ExternalParcelStatus.cancelled,
        ExternalParcelStatus.unknown,
      ]) {
        expect(canReturnExternalParcel(s), isFalse, reason: s.name);
      }
    });
  });

  group('canCancelExternalParcel', () {
    test('enregistré ou remis, trajet pas encore parti (ACTIVE, FULL)', () {
      for (final s in [
        ExternalParcelStatus.atDepartureStore,
        ExternalParcelStatus.withTraveler,
      ]) {
        for (final trip in ['ACTIVE', 'FULL']) {
          expect(
            canCancelExternalParcel(s, tripStatus: trip),
            isTrue,
            reason: '${s.name} / $trip',
          );
        }
      }
    });

    test('jamais une fois le trajet parti ou terminé', () {
      for (final trip in ['IN_PROGRESS', 'COMPLETED', 'CANCELLED', 'DRAFT']) {
        expect(
          canCancelExternalParcel(
            ExternalParcelStatus.withTraveler,
            tripStatus: trip,
          ),
          isFalse,
          reason: trip,
        );
      }
    });

    test('statut du trajet inconnu : pas d\'annulation', () {
      expect(
        canCancelExternalParcel(
          ExternalParcelStatus.withTraveler,
          tripStatus: null,
        ),
        isFalse,
      );
      expect(externalTripNotDeparted(null), isFalse);
    });

    test('jamais sur un colis arrivé, livré, rendu, annulé ou inconnu', () {
      for (final s in [
        ExternalParcelStatus.arrived,
        ExternalParcelStatus.delivered,
        ExternalParcelStatus.returned,
        ExternalParcelStatus.cancelled,
        ExternalParcelStatus.unknown,
      ]) {
        expect(
          canCancelExternalParcel(s, tripStatus: 'ACTIVE'),
          isFalse,
          reason: s.name,
        );
      }
    });
  });
}
