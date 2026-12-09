import 'dart:async';

import 'package:dony/core/services/analytics_service.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Lecture d'un feature flag, isolée du SDK pour les tests.
abstract interface class FeatureFlagBackend {
  /// Valeur du flag : variante (`String`), booléen, ou `null` si le flag est
  /// inconnu ou pas encore chargé.
  Future<Object?> flag(String key);
}

/// Implémentation PostHog. `getFeatureFlag` envoie aussi
/// `$feature_flag_called`, l'exposition que lit une expérience PostHog.
class PosthogFlagBackend implements FeatureFlagBackend {
  const PosthogFlagBackend();

  @override
  Future<Object?> flag(String key) => Posthog().getFeatureFlag(key);
}

/// Feature flags PostHog, pour les tests A/B.
///
/// Sans mesure active (build sans clé PostHog, consentement refusé ou pas
/// encore donné), aucun flag n'est lu : l'appelant garde son comportement
/// par défaut, et la personne n'entre dans aucune expérience. Une erreur du
/// SDK ou une réponse trop lente donnent le même résultat.
class FeatureFlagsService {
  FeatureFlagsService(
    this._analytics, {
    FeatureFlagBackend backend = const PosthogFlagBackend(),
    Duration timeout = const Duration(seconds: 2),
  }) : _backend = backend,
       _timeout = timeout;

  final AnalyticsService _analytics;
  final FeatureFlagBackend _backend;
  final Duration _timeout;

  /// Variante d'un flag multivarié (`control`, `test`…), ou `null` : mesure
  /// inactive, flag absent, éteint (`false`), booléen, erreur ou délai dépassé.
  Future<String?> variant(String key) async {
    if (!_analytics.isEnabled) return null;
    try {
      final value = await _backend.flag(key).timeout(_timeout);
      return value is String && value.isNotEmpty ? value : null;
    } on Object {
      return null;
    }
  }
}
