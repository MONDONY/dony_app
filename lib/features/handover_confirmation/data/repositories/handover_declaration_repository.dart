import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_result.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';

/// Résultat d'une lecture de la liste « à confirmer ».
sealed class PendingFetch {
  const PendingFetch();
}

/// Liste lue (éventuellement vide).
final class PendingFetchLoaded extends PendingFetch {
  const PendingFetchLoaded(this.items);

  final List<PendingConfirmation> items;
}

/// Service absent : interrupteur du back éteint (404 `feature-disabled`) ou
/// back antérieur à la route. Vaut « rien en attente » et masque les boutons
/// de déclaration.
final class PendingFetchUnavailable extends PendingFetch {
  const PendingFetchUnavailable();
}

/// Déclarations de remise et de livraison (yadony-back #809). Toute erreur
/// sort en [AppException].
class HandoverDeclarationRepository {
  HandoverDeclarationRepository(this._api, this._tracking);

  final ApiClient _api;
  final TrackingRepository _tracking;

  /// `GET /me/pending-confirmations`. Lire la liste la marque comme consultée
  /// côté serveur (validation d'office d'une livraison à 48 h).
  Future<PendingFetch> fetchPending() async {
    try {
      final response = await _api.dio.get<Object?>('/me/pending-confirmations');
      final data = response.data;
      final items = <PendingConfirmation>[
        if (data is List)
          for (final row in data)
            if (row is Map)
              ?PendingConfirmation.fromJson(Map<String, dynamic>.from(row)),
      ];
      return PendingFetchLoaded(items);
    } catch (e) {
      final error = unwrapDioError(e);
      if (error is NotFoundException) return const PendingFetchUnavailable();
      throw error;
    }
  }

  /// `POST /tracking/{bidId}/declarations`.
  Future<DeclarationResult> declare(
    String bidId,
    DeclareAction action, {
    String? photoKey,
  }) => _post('/tracking/$bidId/declarations', {
    'action': action.wire,
    'photoKey': ?photoKey,
  });

  /// `POST /tracking/declarations/{id}/respond`.
  Future<DeclarationResult> respond(
    String declarationId,
    RespondAction action, {
    String? photoKey,
  }) => _post('/tracking/declarations/$declarationId/respond', {
    'action': action.wire,
    'photoKey': ?photoKey,
  });

  /// `POST /tracking/announcements/{announcementId}/declarations/confirm-all` :
  /// tout ou rien, la liste exacte affichée.
  Future<List<DeclarationResult>> confirmAll(
    String announcementId,
    List<String> declarationIds,
  ) async {
    try {
      final response = await _api.dio.post<Object?>(
        '/tracking/announcements/$announcementId/declarations/confirm-all',
        data: {'declarationIds': declarationIds},
      );
      final data = response.data;
      return [
        if (data is List)
          for (final row in data)
            if (row is Map)
              DeclarationResult.fromJson(Map<String, dynamic>.from(row)),
      ];
    } catch (e) {
      throw unwrapDioError(e);
    }
  }

  /// `POST /tracking/declarations/{id}/photo` (204) : photo ajoutée après une
  /// remise déjà confirmée.
  Future<void> attachPhoto(String declarationId, String photoKey) async {
    try {
      await _api.dio.post<Object?>(
        '/tracking/declarations/$declarationId/photo',
        data: {'photoKey': photoKey},
      );
    } catch (e) {
      throw unwrapDioError(e);
    }
  }

  /// Envoie une photo du colis (`POST /storage/upload/tracking`) et rend sa
  /// clé.
  Future<String> uploadPhoto(String bidId, String filePath) async {
    try {
      return await _tracking.uploadTrackingPhoto(bidId, filePath);
    } catch (e) {
      throw unwrapDioError(e);
    }
  }

  Future<DeclarationResult> _post(String path, Map<String, Object> body) async {
    try {
      final response = await _api.dio.post<Object?>(path, data: body);
      final data = response.data;
      return DeclarationResult.fromJson(
        data is Map ? Map<String, dynamic>.from(data) : const {},
      );
    } catch (e) {
      throw unwrapDioError(e);
    }
  }
}
