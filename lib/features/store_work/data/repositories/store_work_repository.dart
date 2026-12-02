import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/data/datasources/store_work_datasource.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';

/// Travail d'un membre d'équipe : ses appartenances et les colis de son
/// magasin.
///
/// Les appartenances viennent de [CompanyStoresRepository] (même route, pas
/// de copie). Fonction absente ([StoresUnavailableException]) : route
/// inconnue du back ou `store-not-found` sur la liste d'un magasin (drapeau
/// éteint, magasin archivé) ; dans les deux cas l'écran se masque.
class StoreWorkRepository {
  StoreWorkRepository(this._datasource, this._companyStores);

  final StoreWorkDatasource _datasource;
  final CompanyStoresRepository _companyStores;

  /// Taille d'une page de « Colis du magasin ».
  static const pageSize = 30;

  Future<List<MembershipModel>> myMemberships() =>
      _companyStores.myMemberships();

  Future<StoreParcelPage> listStoreParcels(
    String storeId, {
    required StoreParcelTab tab,
    String? query,
    int page = 0,
    int size = pageSize,
  }) => CompanyStoresRepository.guardFeature(
    () => _datasource.listStoreParcels(
      storeId,
      tab: tab,
      query: query,
      page: page,
      size: size,
    ),
    storeNotFoundIsAbsent: true,
  );

  /// Nombre de colis d'un onglet (page d'un seul colis, `totalElements`).
  Future<int> parcelCount(String storeId, StoreParcelTab tab) async =>
      (await listStoreParcels(storeId, tab: tab, size: 1)).totalElements;

  /// « Mes trajets à faire » du voyageur d'équipe. Route inconnue d'un back
  /// plus ancien : [StoresUnavailableException] (ligne masquée).
  Future<List<CarrierTripModel>> carrierTrips() =>
      CompanyStoresRepository.guardFeature(_datasource.carrierTrips);

  /// Détail d'un trajet confié. 404 `announcement-not-found` (trajet retiré,
  /// terminé, fonction des magasins éteinte) : l'erreur remonte ; route
  /// inconnue : [StoresUnavailableException].
  Future<CarrierTripDetailModel> carrierTrip(String announcementId) =>
      CompanyStoresRepository.guardFeature(
        () => _datasource.carrierTrip(announcementId),
      );
}
