import 'dart:async';
import 'dart:io';

import 'package:dony/features/messaging/data/voice_recorder_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:record/record.dart';

class _MockAudioRecorder extends Mock implements AudioRecorder {}

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.dir);

  final String dir;

  @override
  Future<String?> getTemporaryPath() async => dir;
}

/// Enregistreur `record` (YADO-2249) : fichier temporaire, permission du micro,
/// interruption par le système. Le plugin et le dossier temporaire sont
/// simulés.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const permissionChannel = MethodChannel(
    'flutter.baseflow.com/permissions/methods',
  );
  // PermissionStatus.index : 0 denied, 1 granted, 2 restricted, 4 permanentlyDenied.
  const denied = 0;
  const granted = 1;
  const restricted = 2;
  const permanentlyDenied = 4;

  late _MockAudioRecorder recorder;
  late Directory tmp;
  late StreamController<RecordState> states;
  late RecordVoiceRecorderService service;
  late int statusNow;
  late int statusAfterRequest;
  late int requests;

  setUpAll(() => registerFallbackValue(const RecordConfig()));

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('voice_test_');
    PathProviderPlatform.instance = _FakePathProvider(tmp.path);
    recorder = _MockAudioRecorder();
    states = StreamController<RecordState>.broadcast();
    when(() => recorder.onStateChanged()).thenAnswer((_) => states.stream);
    when(() => recorder.dispose()).thenAnswer((_) async {});
    service = RecordVoiceRecorderService(recorder: recorder);
    statusNow = denied;
    statusAfterRequest = granted;
    requests = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
          switch (call.method) {
            case 'checkPermissionStatus':
              return statusNow;
            case 'requestPermissions':
              requests++;
              final permissions = (call.arguments as List).cast<int>();
              return {for (final p in permissions) p: statusAfterRequest};
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
    await states.close();
    if (tmp.existsSync()) await tmp.delete(recursive: true);
  });

  group('ensurePermission', () {
    test('déjà accordée : aucune demande', () async {
      statusNow = granted;

      expect(await service.ensurePermission(), MicPermission.granted);
      expect(requests, 0);
    });

    test(
      'refus définitif ou restreint : aucune demande, réglage seul',
      () async {
        statusNow = permanentlyDenied;
        expect(
          await service.ensurePermission(),
          MicPermission.permanentlyDenied,
        );
        statusNow = restricted;
        expect(
          await service.ensurePermission(),
          MicPermission.permanentlyDenied,
        );
        expect(requests, 0);
      },
    );

    test('jamais demandée : le système la demande, accordée', () async {
      expect(await service.ensurePermission(), MicPermission.granted);
      expect(requests, 1);
    });

    test(
      'demandée et refusée une fois : denied, un nouveau tap la redemande',
      () async {
        statusAfterRequest = denied;
        expect(await service.ensurePermission(), MicPermission.denied);
      },
    );

    test('demandée puis refusée pour de bon : permanentlyDenied', () async {
      statusAfterRequest = permanentlyDenied;
      expect(await service.ensurePermission(), MicPermission.permanentlyDenied);
    });
  });

  group('enregistrement', () {
    Future<String> startWithFile(List<int> content) async {
      late String path;
      when(() => recorder.start(any(), path: any(named: 'path'))).thenAnswer((
        inv,
      ) async {
        path = inv.namedArguments[#path] as String;
        await File(path).writeAsBytes(content);
      });
      await service.start();
      return path;
    }

    test(
      'start : fichier .m4a dans le dossier temporaire, débit 64 kbit/s, mono',
      () async {
        final path = await startWithFile([1]);

        expect(path, startsWith(tmp.path));
        expect(path, endsWith('.m4a'));
        final config =
            verify(
                  () => recorder.start(captureAny(), path: any(named: 'path')),
                ).captured.single
                as RecordConfig;
        expect(config.bitRate, 64000);
        expect(config.numChannels, 1);
        await service.cancel();
      },
    );

    test(
      'stop : octets lus, fichier temporaire supprimé, durée mesurée',
      () async {
        final path = await startWithFile([9, 8, 7]);
        when(() => recorder.stop()).thenAnswer((_) async => path);

        final recording = await service.stop();

        expect(recording!.bytes, [9, 8, 7]);
        expect(recording.durationMs, greaterThanOrEqualTo(0));
        expect(File(path).existsSync(), isFalse);
      },
    );

    test(
      'stop : le plugin ne rend pas de chemin, repli sur celui du départ',
      () async {
        final path = await startWithFile([5]);
        when(() => recorder.stop()).thenAnswer((_) async => null);

        expect((await service.stop())!.bytes, [5]);
        expect(File(path).existsSync(), isFalse);
      },
    );

    test('stop : fichier vide ou absent → rien de capté', () async {
      final path = await startWithFile([]);
      when(() => recorder.stop()).thenAnswer((_) async => path);
      expect(await service.stop(), isNull);
      expect(File(path).existsSync(), isFalse);

      when(
        () => recorder.stop(),
      ).thenAnswer((_) async => '${tmp.path}/absent.m4a');
      await startWithFile([1]);
      expect(await service.stop(), isNull);
    });

    test('stop sans enregistrement : null', () async {
      when(() => recorder.stop()).thenAnswer((_) async => null);

      expect(await service.stop(), isNull);
    });

    test(
      'cancel : plugin annulé et fichier supprimé, même si le plugin lève',
      () async {
        final path = await startWithFile([1, 2]);
        when(
          () => recorder.cancel(),
        ).thenAnswer((_) async => throw StateError('rien ne tourne'));

        await service.cancel();

        expect(File(path).existsSync(), isFalse);
      },
    );

    test('openSettings et dispose ne plantent pas', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(permissionChannel, (call) async => true);

      await service.openSettings();
      await service.dispose();

      verify(() => recorder.dispose()).called(1);
    });
  });

  group('interruption par le système', () {
    test(
      'le plugin s’arrête seul pendant l’enregistrement : interrupted émis',
      () async {
        await (() async {
          when(
            () => recorder.start(any(), path: any(named: 'path')),
          ).thenAnswer((_) async {});
          await service.start();
        })();
        final interrupted = expectLater(service.interrupted, emits(anything));

        states.add(RecordState.stop);

        await interrupted;
        await service.cancel();
      },
    );

    test('notre propre arrêt n’est pas une interruption', () async {
      when(
        () => recorder.start(any(), path: any(named: 'path')),
      ).thenAnswer((_) async {});
      when(() => recorder.stop()).thenAnswer((_) async => null);
      await service.start();
      var emitted = 0;
      final sub = service.interrupted.listen((_) => emitted++);

      await service.stop();
      states.add(RecordState.stop);
      await pumpEventQueue();

      expect(emitted, 0);
      await sub.cancel();
    });
  });

  test('le chrono émet toutes les 200 ms pendant l’enregistrement', () {
    fakeAsync((async) {
      when(
        () => recorder.start(any(), path: any(named: 'path')),
      ).thenAnswer((_) async {});
      final ticks = <Duration>[];
      service.elapsed.listen(ticks.add);
      unawaited(service.start());
      async.flushMicrotasks();

      async.elapse(const Duration(milliseconds: 650));

      expect(ticks, hasLength(3));
      unawaited(service.cancel());
      async.flushMicrotasks();
    });
  });
}
