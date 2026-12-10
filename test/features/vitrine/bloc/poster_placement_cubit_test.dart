import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/bloc/poster_placement_cubit.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockVitrine extends Mock implements MyVitrineCubit {}

void main() {
  late _MockVitrine vitrine;

  setUp(() => vitrine = _MockVitrine());

  PosterPlacementCubit build() => PosterPlacementCubit(
    vitrine: vitrine,
    filePath: '/p.jpg',
    readSize: (_) async => const Size(1000, 2000),
  );

  test('lit la taille de la photo, cadre au milieu par défaut', () async {
    final c = build();
    await c.init();
    expect(c.state.imageSize, const Size(1000, 2000));
    expect(c.state.focalY, 0.5);
  });

  test('glisser déplace le cadre, borné entre 0 et 1', () {
    final c = build()
      ..drag(deltaPx: -1000, travelPx: 200)
      ..drag(deltaPx: 50, travelPx: 200);
    expect(c.state.focalY, closeTo(0.25, 1e-9));
    c.drag(deltaPx: 5000, travelPx: 200);
    expect(c.state.focalY, 1);
    c.drag(deltaPx: 10, travelPx: 0);
    expect(c.state.focalY, 1);
  });

  test('envoi réussi : envoyé ; raté : échec, photo gardée', () async {
    when(
      () => vitrine.submitPoster('/p.jpg', 0.5),
    ).thenAnswer((_) async => true);
    final c = build();
    await c.send();
    expect(c.state.status, PlacementStatus.sent);

    when(
      () => vitrine.submitPoster('/p.jpg', 0.5),
    ).thenAnswer((_) async => false);
    final d = build();
    await d.send();
    expect(d.state.status, PlacementStatus.failed);
    expect(d.state.focalY, 0.5);
  });
}
