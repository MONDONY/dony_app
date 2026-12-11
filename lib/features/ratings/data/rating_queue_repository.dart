import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';

/// Résultat d'une lecture de la file des avis à donner.
sealed class RatingQueueResult {
  const RatingQueueResult();
}

/// File lue (éventuellement vide).
final class RatingQueueLoaded extends RatingQueueResult {
  const RatingQueueLoaded(this.requests);

  final List<RatingRequest> requests;
}

/// Route absente (back antérieur à yadony-back #833) : rien à proposer.
final class RatingQueueNotSupported extends RatingQueueResult {
  const RatingQueueNotSupported();
}

/// File d'avis après livraison (yadony-back #833). Toute erreur autre qu'un
/// 404 sort en [AppException].
class RatingQueueRepository {
  const RatingQueueRepository(this._apiClient);

  final ApiClient _apiClient;

  /// `GET /ratings/requests`. Une ligne illisible est écartée sans faire
  /// tomber le reste de la file.
  Future<RatingQueueResult> fetchQueue() async {
    try {
      final response = await _apiClient.dio.get<Object?>('/ratings/requests');
      final data = response.data;
      final requests = <RatingRequest>[];
      if (data is List) {
        for (final row in data) {
          if (row is! Map) continue;
          try {
            requests.add(
              RatingRequest.fromJson(Map<String, dynamic>.from(row)),
            );
          } on FormatException catch (e) {
            _warnDropped(e);
          } on TypeError catch (e) {
            _warnDropped(e);
          }
        }
      }
      return RatingQueueLoaded(requests);
    } catch (e) {
      final error = unwrapDioError(e);
      if (error is NotFoundException) return const RatingQueueNotSupported();
      throw error;
    }
  }

  /// Le type de l'erreur seulement : la ligne porte des noms.
  void _warnDropped(Object error) => AppLog.warn(
    'rating_queue_row_unreadable',
    data: {'error': '${error.runtimeType}'},
  );

  /// `POST /ratings/requests/{id}`. Rend `published` : faux tant que l'autre
  /// partie n'a pas donné son avis (double aveugle). Erreurs métier :
  /// 409 `rating-request-closed`, 422 `rating-tags-invalid`.
  Future<bool> submit(
    String requestId, {
    required int stars,
    required List<String> tags,
    String? comment,
  }) async {
    try {
      final response = await _apiClient.dio.post<Object?>(
        '/ratings/requests/$requestId',
        data: {
          'stars': stars,
          'tags': tags,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );
      final data = response.data;
      return data is Map && data['published'] == true;
    } catch (e) {
      throw unwrapDioError(e);
    }
  }
}
