import 'package:dony/core/di/injection.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_detail_body.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/shopping_parcel_test_helpers.dart';

/// L'écran du colis choisit la fiche : un seul écran pour le client d'un achat
/// réservé, la fiche commune partout ailleurs.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
  });

  setUp(() async => registerParcelServices());

  tearDown(() => getIt.reset());

  /// L'écran relève le colis tant qu'il est monté.
  Future<void> leave(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  testWidgets('client, à commander : la nouvelle fiche et son pied', (
    tester,
  ) async {
    await pumpParcelScreen(tester, parcelBid());
    expect(find.byType(ShoppingParcelBody), findsOneWidget);
    expect(find.byType(SenderDetailBody), findsNothing);
    expect(find.text('Commander chez Zara'), findsOneWidget);
    expect(find.text("C'est commandé"), findsOneWidget);
    expect(inParcelLine('payment', 'Transport payé'), findsOneWidget);
    await leave(tester);
  });

  for (final status in ['HANDED_OVER', 'IN_TRANSIT', 'ARRIVED', 'COMPLETED']) {
    testWidgets('client, $status : la nouvelle fiche', (tester) async {
      await pumpParcelScreen(
        tester,
        parcelBid(status: status, confirmationCode: '123456'),
      );
      expect(find.byType(ShoppingParcelBody), findsOneWidget);
      await leave(tester);
    });
  }

  testWidgets('client, demande en attente ou annulée : la fiche d’avant', (
    tester,
  ) async {
    await pumpParcelScreen(
      tester,
      parcelBid(
        status: 'CANCELLED',
        shopping: parcelView(state: ShoppingState.closed),
      ),
    );
    expect(find.byType(SenderDetailBody), findsOneWidget);
    expect(find.byType(ShoppingParcelBody), findsNothing);
    await leave(tester);
  });

  testWidgets('client, colis ordinaire : la fiche d’avant', (tester) async {
    await pumpParcelScreen(
      tester,
      parcelBid(parcelKind: 'STANDARD', withShopping: false),
    );
    expect(find.byType(SenderDetailBody), findsOneWidget);
    expect(find.byType(ShoppingParcelBody), findsNothing);
    await leave(tester);
  });

  testWidgets('voyageur : sa fiche, inchangée', (tester) async {
    await pumpParcelScreen(tester, orderedParcelBid(), asTraveler: true);
    expect(find.byType(TravelerDetailBody), findsOneWidget);
    expect(find.byType(ShoppingParcelBody), findsNothing);
    await leave(tester);
  });
}
