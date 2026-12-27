import 'dart:async';

import 'package:dony/features/messaging/bloc/conversation_presence/conversation_presence_cubit.dart';
import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/features/messaging/data/presence_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPresenceRepository extends Mock implements PresenceRepository {}

final _start = DateTime.utc(2026, 12, 27, 10);

ConversationPresence _online() =>
    ConversationPresence(online: true, lastSeenAt: _start, readAt: _start);

void main() {
  late _MockPresenceRepository repository;

  setUp(() {
    repository = _MockPresenceRepository();
    when(() => repository.readUnsupported).thenReturn(false);
    when(
      () => repository.fetch(conversationId: any(named: 'conversationId')),
    ).thenAnswer((_) async => {'a': _online()});
  });

  ConversationPresenceCubit build(FakeAsync async, {String? conversationId}) =>
      ConversationPresenceCubit(
        repository,
        conversationId: conversationId,
        now: async.getClock(_start).now,
      );

  void expectReads(int count, {String? conversationId}) => verify(
    () => repository.fetch(conversationId: conversationId),
  ).called(count);

  test('lit tout de suite puis toutes les 60 s, jusqu’à stop', () {
    fakeAsync((async) {
      final cubit = build(async, conversationId: 'conv-1')..start();
      async.elapse(const Duration(seconds: 121));
      expect(cubit.state, {'a': _online()});
      expectReads(3, conversationId: 'conv-1');

      cubit.stop();
      async.elapse(const Duration(minutes: 5));
      verifyNever(() => repository.fetch(conversationId: 'conv-1'));
      cubit.close();
    });
  });

  test('start répété : un seul minuteur', () {
    fakeAsync((async) {
      final cubit = build(async)
        ..start()
        ..start();
      async.elapse(const Duration(seconds: 61));

      expectReads(2);
      cubit.close();
    });
  });

  test('coupure réseau : valeur gardée, puis vidée après 2 minutes', () {
    fakeAsync((async) {
      final cubit = build(async)..start();
      async.flushMicrotasks();
      when(() => repository.fetch()).thenAnswer((_) async => throw Exception());

      async.elapse(const Duration(seconds: 61));
      expect(cubit.state, isNotEmpty);
      async.elapse(const Duration(seconds: 60));
      expect(cubit.state, isEmpty);
      cubit.close();
    });
  });

  test('retour après une longue absence : rien de périmé ne réapparaît', () {
    fakeAsync((async) {
      final cubit = build(async)..start();
      async.flushMicrotasks();
      cubit.stop();
      async.elapse(const Duration(minutes: 10));
      final pending = Completer<Map<String, ConversationPresence>>();
      when(() => repository.fetch()).thenAnswer((_) => pending.future);

      cubit.start();

      expect(cubit.state, isEmpty);
      pending.complete({'a': _online()});
      async.flushMicrotasks();
      expect(cubit.state, isNotEmpty);
      cubit.close();
    });
  });

  test('réponse lente : pas de seconde lecture par-dessus', () {
    fakeAsync((async) {
      final pending = Completer<Map<String, ConversationPresence>>();
      when(() => repository.fetch()).thenAnswer((_) => pending.future);
      final cubit = build(async)..start();
      async.elapse(const Duration(seconds: 121));

      expectReads(1);
      cubit.close();
      // Réponse arrivée après la fermeture : ignorée sans erreur.
      pending.complete({'a': _online()});
      async.flushMicrotasks();
    });
  });

  test('ancien back : le minuteur s’arrête', () {
    fakeAsync((async) {
      when(() => repository.fetch()).thenAnswer((_) async => const {});
      final cubit = build(async)..start();
      when(() => repository.readUnsupported).thenReturn(true);
      async.elapse(const Duration(minutes: 5));

      expect(cubit.state, isEmpty);
      expectReads(1);
      cubit.close();
    });
  });
}
