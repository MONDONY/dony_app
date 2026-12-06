import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/external_parcels/data/datasources/external_parcel_datasource.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';

/// Code du 409 rendu quand le geste n'est plus permis : le colis a déjà
/// changé d'étape (livré, rendu ou annulé). Défini ici, une seule fois, pour
/// le voyageur (cartes du trajet) et la fenêtre des confirmations.
const kExternalParcelInvalidTransitionCode =
    'external-parcel-invalid-transition';

/// Colis hors Yadony : suivi par le voyageur, rattachement et suivi par
/// l'expéditeur ou le destinataire.
///
/// Seules des [AppException] sortent d'ici : celle posée par l'intercepteur
/// (`mapHttpError`) est relayée telle quelle (codes `external-parcel-not-yours`,
/// `external-parcel-invalid-transition`, `weight-exceeds-capacity`,
/// `feature-disabled`…), jamais réécrite. Une réponse illisible
/// ([FormatException], [TypeError]) devient une [ServerException] de code
/// [invalidPayloadCode] (la réponse est arrivée : jamais présentée comme une
/// panne de connexion).
class ExternalParcelRepository {
  ExternalParcelRepository(this._datasource);

  final ExternalParcelDatasource _datasource;

  /// Code de l'erreur rendue pour une réponse du back illisible.
  static const invalidPayloadCode = 'invalid_payload';

  /// Envoie la photo du colis et rend la `key` à joindre à la création.
  Future<String> uploadPhoto(String announcementId, String path) =>
      _guard(() => _datasource.uploadPhoto(announcementId, path));

  Future<ExternalParcel> create(
    String announcementId,
    ExternalParcelDraft draft,
  ) => _guard(() => _datasource.create(announcementId, draft));

  Future<List<ExternalParcel>> listForTrip(String announcementId) =>
      _guard(() => _datasource.listForTrip(announcementId));

  /// Messages et liens à envoyer. 410 `external-parcel-anonymized` : colis
  /// clos depuis trop longtemps, les contacts ont été effacés.
  Future<ExternalParcelShare> share(String parcelId) =>
      _guard(() => _datasource.share(parcelId));

  /// 409 `external-parcel-invalid-transition` si l'action n'est plus permise.
  Future<ExternalParcel> transition(
    String parcelId,
    ExternalParcelAction action,
  ) => _guard(() => _datasource.transition(parcelId, action));

  Future<ExternalParcel> answerDelivery(
    String parcelId,
    ExternalDeliveryAnswer answer,
  ) => _guard(() => _datasource.answerDelivery(parcelId, answer));

  /// 403 `external-parcel-not-yours` pour tous les refus, 429 si trop
  /// d'essais.
  Future<MyExternalParcel> claimByNumber(String trackingNumber) =>
      _guard(() => _datasource.claimByNumber(trackingNumber));

  /// Rattachement par le jeton du lien de suivi.
  Future<MyExternalParcel> claimByToken(String token) =>
      _guard(() => _datasource.claimByToken(token));

  Future<List<MyExternalParcel>> mine() => _guard(_datasource.mine);

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw unwrapDioError(e);
    } on AppException {
      rethrow;
    } on FormatException {
      throw _invalidPayload();
    } on TypeError {
      throw _invalidPayload();
    }
  }

  static AppException _invalidPayload() =>
      const ServerException('Unexpected server response', invalidPayloadCode);
}
