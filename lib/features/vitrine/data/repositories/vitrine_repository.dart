import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/vitrine/data/models/my_vitrine.dart';

/// Serveur sans « Ma vitrine » (404 ou 405) : l'écran dit « Bientôt ».
class VitrineUnavailableException implements Exception {
  const VitrineUnavailableException();
}

/// Vitrine du GP Pro connecté : affiche de couverture et phrase d'accroche.
class VitrineRepository {
  VitrineRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<MyVitrine> get() =>
      _read(() => _apiClient.dio.get<dynamic>('/me/vitrine'));

  /// Envoie une affiche à vérifier, placée à [focalY] dans le bandeau.
  Future<MyVitrine> uploadPoster(String filePath, double focalY) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: 'poster.jpg'),
      'focalY': focalY.clamp(0.0, 1.0).toStringAsFixed(3),
    });
    return _read(
      () => _apiClient.dio.post<dynamic>('/me/vitrine/poster', data: form),
    );
  }

  /// Phrase d'accroche ; vide efface.
  Future<MyVitrine> setTagline(String? value) {
    final text = value?.trim();
    return _read(
      () => _apiClient.dio.put<dynamic>(
        '/me/vitrine/tagline',
        data: {'tagline': text == null || text.isEmpty ? null : text},
      ),
    );
  }

  Future<MyVitrine> _read(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final data = response.data;
      return MyVitrine.fromJson(
        data is Map<String, dynamic> ? data : const <String, dynamic>{},
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      // Route inconnue du serveur : 405, ou 404 sans code ou `not-found`.
      final problem = _problemCode(e);
      if (code == 405 ||
          (code == 404 && (problem == null || problem == 'not-found'))) {
        throw const VitrineUnavailableException();
      }
      rethrow;
    }
  }

  static String? _problemCode(DioException e) {
    final data = e.response?.data;
    if (data is! Map) return null;
    final code = data['code'];
    if (code is String && code.isNotEmpty) return code;
    final type = data['type'];
    if (type is String && type.isNotEmpty) return type.split('/').last;
    return null;
  }
}
