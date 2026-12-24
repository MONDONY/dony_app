import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Enregistre une analytique factice et rend la liste, complétée au fil du
/// test, des étapes d'achat mesurées (`shopping_step_reached`).
List<Object?> recordReachedSteps() {
  ShoppingReachedLog.clear();
  final steps = <Object?>[];
  final analytics = _MockAnalytics();
  when(
    () => analytics.logEvent(any(), properties: any(named: 'properties')),
  ).thenAnswer((call) async {
    if (call.positionalArguments.first != AnalyticsEvents.shoppingStepReached) {
      return;
    }
    final properties = call.namedArguments[#properties] as Map<String, Object>?;
    steps.add(properties?['step']);
  });
  getIt.registerSingleton<AnalyticsService>(analytics);
  return steps;
}
