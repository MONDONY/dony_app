import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_context_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RatingRequest request({String? photoUrl}) => RatingRequest(
    id: 'r1',
    raterRole: RaterRole.sender,
    otherPartyId: 'u2',
    otherPartyName: 'Moussa D.',
    identityVerified: true,
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime.utc(2026, 12, 12),
    parcelCount: 2,
    totalWeightKg: 7.5,
    lastDeliveredAt: DateTime.utc(2026, 12, 14),
    expiresAt: DateTime.utc(2026, 12, 28),
    bidIds: const ['b1', 'b2'],
    photoUrl: photoUrl,
  );

  Future<void> pump(
    WidgetTester tester,
    RatingRequest r, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: RatingContextCard(request: r)),
      ),
    );
    await tester.pump();
  }

  for (final brightness in Brightness.values) {
    testWidgets('avec photo du colis (${brightness.name}) : image et liseré', (
      tester,
    ) async {
      await pump(
        tester,
        request(photoUrl: 'https://img.test/colis.jpg'),
        brightness: brightness,
      );

      final image = tester.widget<DonyImage>(find.byType(DonyImage));
      expect(image.url, 'https://img.test/colis.jpg');
      expect(image.width, 56);
      final frame = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(DonyImage),
              matching: find.byType(Container),
            )
            .first,
      );
      final border = (frame.foregroundDecoration! as BoxDecoration).border!;
      final base = brightness == Brightness.light ? Colors.black : Colors.white;
      expect((border as Border).top.color, base.withValues(alpha: 0.1));
    });
  }

  testWidgets('photo vide : pictogramme, pas d\'image', (tester) async {
    await pump(tester, request(photoUrl: ''));
    expect(find.byType(DonyImage), findsNothing);
  });
}
