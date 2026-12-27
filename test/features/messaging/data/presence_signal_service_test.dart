import 'package:dony/features/messaging/data/presence_repository.dart';
import 'package:dony/features/messaging/data/presence_signal_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPresenceRepository extends Mock implements PresenceRepository {}

void main() {
  late _MockPresenceRepository repository;
  late PresenceSignalService service;

  setUp(() {
    repository = _MockPresenceRepository();
    when(repository.sendSignal).thenAnswer((_) async {});
    service = PresenceSignalService(repository);
  });

  void expectSignals(int count) => count == 0
      ? verifyNever(repository.sendSignal)
      : verify(repository.sendSignal).called(count);

  test('connecté et au premier plan : tout de suite puis toutes les 50 s', () {
    fakeAsync((async) {
      service.update(signedIn: true, foreground: true);
      async.elapse(const Duration(seconds: 101));

      expectSignals(3);
      service.dispose();
    });
  });

  test('visiteur ou déconnecté : aucun signal', () {
    fakeAsync((async) {
      service.update(signedIn: false, foreground: true);
      async.elapse(const Duration(minutes: 5));

      expectSignals(0);
      service.dispose();
    });
  });

  test('arrière-plan : arrêt, puis reprise immédiate au retour', () {
    fakeAsync((async) {
      service.update(signedIn: true, foreground: true);
      service.update(foreground: false);
      async.elapse(const Duration(minutes: 5));
      expectSignals(1);

      service.update(foreground: true);
      expectSignals(1);
      service.dispose();
    });
  });

  test('déconnexion : arrêt', () {
    fakeAsync((async) {
      service.update(signedIn: true, foreground: true);
      service.update(signedIn: false);
      async.elapse(const Duration(minutes: 5));

      expectSignals(1);
      service.dispose();
    });
  });

  test('même état répété : pas de second minuteur', () {
    fakeAsync((async) {
      service.update(signedIn: true, foreground: true);
      service.update(signedIn: true, foreground: true);
      async.elapse(const Duration(seconds: 51));

      expectSignals(2);
      service.dispose();
    });
  });

  test('libéré : plus aucun signal', () {
    fakeAsync((async) {
      service.update(signedIn: true, foreground: true);
      service.dispose();
      async.elapse(const Duration(minutes: 5));

      expectSignals(1);
    });
  });
}
