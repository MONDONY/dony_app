import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockAnalytics analytics;
  late List<(String, Map<String, Object>?)> logged;

  setUp(() {
    analytics = _MockAnalytics();
    logged = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((call) async {
      logged.add((
        call.positionalArguments.single as String,
        call.namedArguments[#properties] as Map<String, Object>?,
      ));
    });
  });

  ShoppingParcelTabCubit cubit([
    ShoppingParcelTab initial = ShoppingParcelTab.parcel,
  ]) => ShoppingParcelTabCubit(analytics, initial: initial);

  test('s ouvre sur le colis, ou sur l onglet demandé par le lien', () {
    expect(cubit().state, ShoppingParcelTab.parcel);
    expect(
      cubit(ShoppingParcelTab.discussion).state,
      ShoppingParcelTab.discussion,
    );
    expect(logged, isEmpty);
  });

  blocTest<ShoppingParcelTabCubit, ShoppingParcelTab>(
    'chaque onglet touché est mesuré, avec le rôle et rien d autre',
    build: cubit,
    act: (c) => c
      ..select(ShoppingParcelTab.discussion, role: 'sender')
      ..select(ShoppingParcelTab.parcel, role: 'traveler'),
    expect: () => [ShoppingParcelTab.discussion, ShoppingParcelTab.parcel],
    verify: (_) => expect(logged.map((e) => '$e'), [
      '(${AnalyticsEvents.shoppingParcelTabOpened}, '
          '{tab: discussion, role: sender})',
      '(${AnalyticsEvents.shoppingParcelTabOpened}, '
          '{tab: parcel, role: traveler})',
    ]),
  );

  blocTest<ShoppingParcelTabCubit, ShoppingParcelTab>(
    'l onglet déjà ouvert : ni changement ni mesure',
    build: cubit,
    act: (c) => c.select(ShoppingParcelTab.parcel, role: 'sender'),
    expect: () => <ShoppingParcelTab>[],
    verify: (_) => expect(logged, isEmpty),
  );

  blocTest<ShoppingParcelTabCubit, ShoppingParcelTab>(
    'un bouton de la fiche ou le retour change d onglet sans être un toucher '
    'd onglet',
    build: cubit,
    act: (c) => c
      ..show(ShoppingParcelTab.discussion)
      ..show(ShoppingParcelTab.parcel),
    expect: () => [ShoppingParcelTab.discussion, ShoppingParcelTab.parcel],
    verify: (_) => expect(logged, isEmpty),
  );

  test('le retour ramène au colis seulement si l on en vient', () {
    final direct = cubit(ShoppingParcelTab.discussion);
    expect(direct.returnsToParcel, isFalse);
    direct.show(ShoppingParcelTab.parcel);
    expect(direct.returnsToParcel, isFalse);
    direct.show(ShoppingParcelTab.discussion);
    expect(direct.returnsToParcel, isTrue);

    final fromParcel = cubit();
    expect(fromParcel.returnsToParcel, isFalse);
    fromParcel.select(ShoppingParcelTab.discussion, role: 'sender');
    expect(fromParcel.returnsToParcel, isTrue);
  });
}
