import 'dart:async';

import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Mesure des étapes d'un achat en ligne franchies sans geste du client
/// (`shopping_step_reached`) : l'accord, la réservation, la réception et le
/// retrait sont l'œuvre du voyageur, et un entonnoir ne suit qu'une personne.
///
/// Mesurées à l'écran du client, une fois par colis et par étape sur ce
/// téléphone, dans l'ordre ; une étape sautée (l'app n'a pas été rouverte entre
/// deux) part avec la suivante. La dernière étape de chaque colis est gardée
/// (`HiveService.kShoppingReachedSteps`) : sans elle, rouvrir un ancien colis
/// remettrait la personne au début de l'entonnoir. Jamais l'identifiant du
/// colis ni un nom dans la mesure.
abstract final class ShoppingReachedLog {
  static Map<String, int>? _session;

  static Map<String, int> get _seen => _session ??= _read();

  static Box<dynamic>? get _box {
    try {
      return getItSafe<HiveService>()?.userPrefs;
    } catch (_) {
      return null;
    }
  }

  /// Ce que le téléphone a gardé ; vide s'il ne répond pas, la mémoire de
  /// session suffit alors.
  static Map<String, int> _read() {
    try {
      final saved = _box?.get(HiveService.kShoppingReachedSteps);
      if (saved is! Map) return {};
      return {
        for (final MapEntry(:key, :value) in saved.entries)
          if (key is String && value is int) key: value,
      };
    } catch (_) {
      return {};
    }
  }

  static void _write(Future<void> Function(Box<dynamic> box) change) {
    final box = _box;
    if (box == null) return;
    try {
      unawaited(change(box).catchError((Object _) {}));
    } catch (_) {
      // Boîte fermée entre-temps : la mémoire de session suffit.
    }
  }

  /// Oublie ce qui a été mesuré : déconnexion ou changement de compte.
  static void clear() {
    _session = {};
    _write((box) => box.delete(HiveService.kShoppingReachedSteps));
  }

  /// Comme une app relancée.
  @visibleForTesting
  static void forgetSession() => _session = null;

  /// Émet après l'image les étapes de [bidId] jusqu'à [step] pas encore
  /// mesurées. [merchantName] : seule la boutique connue de ce nom est dite.
  static void log(
    BuildContext context, {
    required String bidId,
    required ShoppingReachedStep? step,
    String? merchantCode,
    String? merchantName,
  }) {
    if (step == null || (_seen[bidId] ?? -1) >= step.index) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final from = (_seen[bidId] ?? -1) + 1;
      if (!context.mounted || from > step.index) return;
      _seen[bidId] = step.index;
      _write(
        (box) => box.put(HiveService.kShoppingReachedSteps, Map.of(_seen)),
      );
      final merchant =
          shoppingVitrineAnalyticsCode(merchantCode) ??
          shoppingMerchantAnalyticsCode(name: merchantName);
      for (var i = from; i <= step.index; i++) {
        unawaited(
          getItSafe<AnalyticsService>()?.logEvent(
            AnalyticsEvents.shoppingStepReached,
            properties: {
              ...shoppingEventProperties(merchant: merchant),
              'step': ShoppingReachedStep.values[i].name,
            },
          ),
        );
      }
    });
  }
}
