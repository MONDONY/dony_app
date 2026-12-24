import 'dart:typed_data';

import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockAnalytics analytics;
  late List<(String, Map<String, Object>?)> sent;

  setUp(() async {
    ShoppingReachedLog.clear();
    sent = [];
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((call) async {
      sent.add((
        call.positionalArguments.first as String,
        call.namedArguments[#properties] as Map<String, Object>?,
      ));
    });
    await getIt.reset();
    getIt.registerSingleton<AnalyticsService>(analytics);
    // Boîte en mémoire : aucune écriture disque dans la zone de temps factice.
    await Hive.openBox<dynamic>(HiveService.userPrefsBox, bytes: Uint8List(0));
    getIt.registerSingleton<HiveService>(HiveService());
  });

  tearDown(() async {
    ShoppingReachedLog.clear();
    await getIt.reset();
    await Hive.close();
  });

  Future<void> show(
    WidgetTester tester,
    ShoppingReachedStep? step, {
    String bidId = 'bid-1',
    String? code = 'zara',
    String? name,
  }) async {
    await tester.pumpWidget(
      Builder(
        key: UniqueKey(),
        builder: (context) {
          ShoppingReachedLog.log(
            context,
            bidId: bidId,
            step: step,
            merchantCode: code,
            merchantName: name,
          );
          return const SizedBox();
        },
      ),
    );
    await tester.pump();
  }

  List<Object?> steps() => [for (final (_, p) in sent) p?['step']];

  testWidgets('chaque étape franchie part une fois, dans l’ordre, celles '
      'sautées comprises', (tester) async {
    await show(tester, ShoppingReachedStep.agreed);
    await show(tester, ShoppingReachedStep.agreed);
    expect(sent.single.$1, 'shopping_step_reached');
    expect(sent.single.$2, {'merchant': 'zara', 'step': 'agreed'});

    // Le client n’a pas rouvert l’app entre l’accord et la réception.
    await show(tester, ShoppingReachedStep.received);
    expect(steps(), ['agreed', 'booked', 'received']);

    await show(tester, ShoppingReachedStep.booked);
    expect(steps(), hasLength(3), reason: 'jamais en arrière');
    await show(tester, ShoppingReachedStep.agreed, bidId: 'bid-2');
    expect(steps(), hasLength(4));
  });

  testWidgets('aucune étape : rien ; boutique inconnue : jamais son nom', (
    tester,
  ) async {
    await show(tester, null);
    expect(sent, isEmpty);

    await show(
      tester,
      ShoppingReachedStep.agreed,
      code: null,
      name: 'Chez ma cousine',
    );
    expect(sent.single.$2, {'step': 'agreed'});
    await show(
      tester,
      ShoppingReachedStep.agreed,
      bidId: 'bid-2',
      code: null,
      name: 'H&M',
    );
    expect(sent.last.$2, {'merchant': 'hm', 'step': 'agreed'});
  });

  testWidgets('app relancée : un ancien colis rouvert n’est pas remesuré, sa '
      'suite oui', (tester) async {
    await show(tester, ShoppingReachedStep.booked);
    expect(steps(), ['agreed', 'booked']);

    ShoppingReachedLog.forgetSession();
    await show(tester, ShoppingReachedStep.booked);
    expect(steps(), hasLength(2));
    await show(tester, ShoppingReachedStep.delivered);
    expect(steps(), ['agreed', 'booked', 'received', 'delivered']);
  });

  testWidgets('mémoire du téléphone illisible : mesuré quand même, une fois '
      'par session', (tester) async {
    await Hive.close();
    await show(tester, ShoppingReachedStep.agreed);
    await show(tester, ShoppingReachedStep.agreed);
    expect(steps(), ['agreed']);

    await Hive.openBox<dynamic>(HiveService.userPrefsBox, bytes: Uint8List(0));
    await HiveService().userPrefs.put(HiveService.kShoppingReachedSteps, 'x');
    ShoppingReachedLog.forgetSession();
    await show(tester, ShoppingReachedStep.agreed);
    expect(steps(), ['agreed', 'agreed']);
  });

  testWidgets('changement de compte : oublié', (tester) async {
    await show(tester, ShoppingReachedStep.agreed);
    resetShoppingSessionMemory();
    expect(
      HiveService().userPrefs.containsKey(HiveService.kShoppingReachedSteps),
      isFalse,
    );
    await show(tester, ShoppingReachedStep.agreed);
    expect(steps(), ['agreed', 'agreed']);
  });
}
