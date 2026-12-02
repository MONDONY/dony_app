import 'package:dony/features/company_stores/data/datasources/company_stores_datasource.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

void main() {
  late RecordingApi api;
  late CompanyStoresRepository repo;

  setUp(() {
    api = RecordingApi();
    repo = CompanyStoresRepository(CompanyStoresDatasource(api.client));
  });

  test('voyageurs du trajet : membres voyageurs acceptés seulement', () async {
    api.on('GET', '/company/members', [
      {
        'id': 'l1',
        'memberId': 'u1',
        'username': 'moussa.d',
        'firstName': 'Moussa',
        'status': 'ACCEPTED',
        'role': 'TRAVELER',
      },
      // Ancien back : pas de rôle, c'est un voyageur.
      {
        'id': 'l2',
        'memberId': 'u2',
        'username': 'fanta.t',
        'firstName': '',
        'status': 'ACCEPTED',
      },
      // Magasinier, invité, à confirmer, sans identifiant : écartés.
      {
        'id': 'l3',
        'memberId': 'u3',
        'firstName': 'Seydou',
        'status': 'ACCEPTED',
        'role': 'STOREKEEPER',
        'storeId': 's1',
      },
      {'id': 'l4', 'memberId': 'u4', 'status': 'INVITED'},
      {'id': 'l5', 'memberId': 'u5', 'status': 'PENDING_CONFIRMATION'},
      {'id': 'l6', 'status': 'ACCEPTED'},
    ]);

    final candidates = await repo.listCarrierCandidates();

    expect(candidates, const [
      CarrierCandidateModel(id: 'u1', name: 'Moussa', username: 'moussa.d'),
      CarrierCandidateModel(id: 'u2', name: '@fanta.t', username: 'fanta.t'),
    ]);
    expect(candidates.first.initials, 'M');
  });

  test('route absente (ancien back) : fonction absente', () async {
    api.on('GET', '/company/members', null, status: 404);
    await expectLater(
      repo.listCarrierCandidates(),
      throwsA(isA<StoresUnavailableException>()),
    );
  });

  test('assignCarrier envoie le voyageur, ou null pour le retirer', () async {
    api.on('PUT', '/announcements/ann-1/carrier', null, status: 204);

    await repo.assignCarrier('ann-1', 'u1');
    expect(api.last.method, 'PUT');
    expect(api.last.path, '/announcements/ann-1/carrier');
    expect(api.last.data, {'carrierId': 'u1'});

    await repo.assignCarrier('ann-1', null);
    expect(api.last.data, {'carrierId': null});
  });

  test('candidat construit depuis un membre', () {
    const member = TeamMemberModel(
      id: 'l1',
      memberId: 'u1',
      username: 'awa.s',
      firstName: 'Awa Sow',
      status: 'ACCEPTED',
    );
    final c = CarrierCandidateModel.fromMember(member)!;
    expect(c.name, 'Awa Sow');
    expect(c.initials, 'AS');
    expect(
      CarrierCandidateModel.fromMember(
        const TeamMemberModel(id: 'l', memberId: 'u', status: 'REMOVED'),
      ),
      isNull,
    );
  });
}
