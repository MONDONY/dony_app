import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_company_trips_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

AnnouncementModel _trip(String id) => AnnouncementModel(
  id: id,
  travelerId: 'co',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 11),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 8,
  status: 'ACTIVE',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late _MockAnnouncements repo;

  setUp(() => repo = _MockAnnouncements());

  test('lit les trajets une seule fois', () async {
    when(
      () => repo.getMyAnnouncements(),
    ).thenAnswer((_) async => (announcements: [_trip('t1')], totalElements: 1));
    final cubit = TripWizardCompanyTripsCubit(repo);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.load();

    expect(cubit.state.map((a) => a.id), ['t1']);
    verify(() => repo.getMyAnnouncements()).called(1);
  });

  test('une lecture ratée laisse la liste vide', () async {
    when(() => repo.getMyAnnouncements()).thenThrow(const ServerException());
    final cubit = TripWizardCompanyTripsCubit(repo);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, isEmpty);
  });

  test('une réponse après la fermeture est ignorée', () async {
    when(
      () => repo.getMyAnnouncements(),
    ).thenAnswer((_) async => (announcements: [_trip('t1')], totalElements: 1));
    final cubit = TripWizardCompanyTripsCubit(repo);
    final loading = cubit.load();
    await cubit.close();
    await loading;
    expect(cubit.state, isEmpty);
  });
}
