import 'package:dony/app/router.dart';
import 'package:dony/core/services/replay_privacy.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Réception d'un achat en ligne par le voyageur : route de premier niveau,
/// hors shell, déclarée avant la fiche `/bids/:bidId` qui ne doit pas la
/// masquer, et hors du replay comme toute fiche de colis.
void main() {
  // PosthogObserver (observers du routeur) lit WidgetsBinding.instance.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chemin et motif de la route', () {
    expect(kShoppingReceptionRoute, '/bids/:bidId/shopping/reception');
    expect(shoppingReceptionPath('b-1'), '/bids/b-1/shopping/reception');
  });

  test('/bids/{id}/shopping/reception est résolue par sa propre route', () {
    final match = appRouter.configuration.findMatch(
      Uri.parse(shoppingReceptionPath('bid-9')),
    );
    expect(match.isNotEmpty, isTrue);
    expect((match.matches.last.route as GoRoute).path, kShoppingReceptionRoute);
    expect(match.pathParameters['bidId'], 'bid-9');
  });

  test('déclarée avant /bids/:bidId', () {
    final paths = [
      for (final r in appRouter.configuration.routes.whereType<GoRoute>())
        r.path,
    ];
    final reception = paths.indexOf(kShoppingReceptionRoute);
    final detail = paths.indexOf('/bids/:bidId');
    expect(reception, isNonNegative);
    expect(detail, isNonNegative);
    expect(reception, lessThan(detail));
  });

  test('la fiche /bids/{id} reste résolue par sa route', () {
    final match = appRouter.configuration.findMatch(Uri.parse('/bids/bid-9'));
    expect((match.matches.last.route as GoRoute).path, '/bids/:bidId');
  });

  test('masquée dans le replay', () {
    expect(isReplaySensitivePath(shoppingReceptionPath('bid-9')), isTrue);
  });
}
