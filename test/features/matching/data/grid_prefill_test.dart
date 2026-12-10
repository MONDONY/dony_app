import 'package:dony/features/matching/data/grid_prefill.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:flutter_test/flutter_test.dart';

AnnouncementModel _trip({
  String pricingMode = 'MIXED',
  List<AnnouncementGridItemModel> items = const [
    AnnouncementGridItemModel(
      id: 'g1',
      label: 'Téléphone',
      unitPriceDisplay: 42,
    ),
    AnnouncementGridItemModel(
      id: 'g2',
      label: ' Document ',
      unitPriceDisplay: 10,
    ),
  ],
}) => AnnouncementModel(
  id: 'a1',
  travelerId: 't1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 17),
  availableKg: 18,
  totalKg: 23,
  pricePerKg: 8,
  status: 'ACTIVE',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  pricingMode: pricingMode,
  priceGridItems: items,
);

void main() {
  test('relie les articles choisis à la grille du trajet, sans casse', () {
    final p = GridPrefill.of(_trip(), {'téléphone': 2, 'Document': 1});
    expect(p.quantities, {'g1': 2, 'g2': 1});
    expect(p.missing, isEmpty);
    expect(p.allAccepted, isTrue);
  });

  test('un article absent de la grille du trajet est signalé', () {
    final p = GridPrefill.of(_trip(), {'Téléphone': 1, 'Ordinateur': 1});
    expect(p.quantities, {'g1': 1});
    expect(p.missing, ['Ordinateur']);
    expect(p.allAccepted, isFalse);
  });

  test('trajet au kilo seulement : tout est signalé, rien n est rempli', () {
    final p = GridPrefill.of(_trip(pricingMode: 'KG'), {'Téléphone': 1});
    expect(p.quantities, isEmpty);
    expect(p.missing, ['Téléphone']);
  });

  test('sans article choisi : rien à remplir, rien à signaler', () {
    final p = GridPrefill.of(_trip(), const {});
    expect(p.quantities, isEmpty);
    expect(p.missing, isEmpty);
    expect(p.allAccepted, isTrue);
  });
}
