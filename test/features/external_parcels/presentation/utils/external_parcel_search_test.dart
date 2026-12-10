import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/external_parcel_search.dart';
import 'package:flutter_test/flutter_test.dart';

ExternalParcel _parcel() => ExternalParcel(
  id: 'p1',
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-483920',
  status: ExternalParcelStatus.arrived,
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  test('recherche vide : tout répond', () {
    expect(externalParcelMatches(_parcel(), ''), isTrue);
    expect(externalParcelMatches(_parcel(), '   '), isTrue);
  });

  test('nom du destinataire, casse et accents ignorés', () {
    expect(externalParcelMatches(_parcel(), 'MOUSSA'), isTrue);
    expect(externalParcelMatches(_parcel(), 'ba'), isTrue);
  });

  test('nom de l\'expéditeur', () {
    expect(externalParcelMatches(_parcel(), 'diop'), isTrue);
  });

  test('numéro, avec ou sans tirets ni espaces', () {
    expect(externalParcelMatches(_parcel(), 'DON-HY-4839'), isTrue);
    expect(externalParcelMatches(_parcel(), 'don hy 483920'), isTrue);
    expect(externalParcelMatches(_parcel(), 'donhy4839'), isTrue);
  });

  test('aucun champ ne répond', () {
    expect(externalParcelMatches(_parcel(), 'zzz'), isFalse);
  });

  test('le téléphone n\'est jamais cherché', () {
    expect(externalParcelMatches(_parcel(), '771234'), isFalse);
  });

  test('externalParcelsMatching garde l\'ordre et filtre', () {
    final a = _parcel();
    expect(externalParcelsMatching([a], 'moussa'), [a]);
    expect(externalParcelsMatching([a], 'nope'), isEmpty);
    expect(externalParcelsMatching([a], ''), [a]);
  });
}
