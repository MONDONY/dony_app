import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// Autorisation du micro, telle que l'écran doit la traiter.
enum MicPermission {
  granted,

  /// Refusée cette fois : un nouveau tap peut la redemander.
  denied,

  /// Refusée pour de bon (réglage système, ou iOS après un premier refus) :
  /// seul le réglage du téléphone la rend.
  permanentlyDenied,
}

/// Un message vocal enregistré : le fichier M4A lu en mémoire (le fichier
/// temporaire est supprimé) et sa durée réelle.
class VoiceRecording {
  const VoiceRecording(this.bytes, this.durationMs);

  final Uint8List bytes;
  final int durationMs;
}

/// Enregistrement du micro, isolé du plugin pour les tests.
abstract interface class VoiceRecorderService {
  Future<MicPermission> ensurePermission();

  /// Démarre l'enregistrement dans un fichier temporaire (AAC, M4A). Lève si
  /// le micro est pris (appel en cours) ou indisponible.
  Future<void> start();

  /// Durée écoulée, émise régulièrement pendant l'enregistrement.
  Stream<Duration> get elapsed;

  /// Émis quand le système arrête l'enregistrement de son propre chef (appel
  /// entrant, autre app qui prend le micro) : ce qui a été capté est partiel,
  /// l'appelant l'abandonne.
  Stream<void> get interrupted;

  /// Arrête et rend l'enregistrement. `null` si rien n'a été capté. Le fichier
  /// temporaire est supprimé.
  Future<VoiceRecording?> stop();

  /// Abandonne l'enregistrement et supprime le fichier temporaire.
  Future<void> cancel();

  Future<void> openSettings();

  Future<void> dispose();
}

/// Implémentation `record` : AAC-LC, 64 kbit/s, 44,1 kHz, mono. Une minute
/// pèse alors environ 0,5 Mo, très en dessous des 2 Mo que le back accepte.
class RecordVoiceRecorderService implements VoiceRecorderService {
  RecordVoiceRecorderService({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  static const _tick = Duration(milliseconds: 200);

  final AudioRecorder _recorder;
  final _elapsed = StreamController<Duration>.broadcast();
  final _interrupted = StreamController<void>.broadcast();
  final _stopwatch = Stopwatch();
  Timer? _timer;
  StreamSubscription<RecordState>? _stateSub;
  String? _path;
  bool _stopping = false;

  @override
  Stream<Duration> get elapsed => _elapsed.stream;

  @override
  Stream<void> get interrupted => _interrupted.stream;

  @override
  Future<MicPermission> ensurePermission() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return MicPermission.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return MicPermission.permanentlyDenied;
    }
    status = await Permission.microphone.request();
    if (status.isGranted) return MicPermission.granted;
    return status.isPermanentlyDenied || status.isRestricted
        ? MicPermission.permanentlyDenied
        : MicPermission.denied;
  }

  @override
  Future<void> start() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
    _path = path;
    _stopping = false;
    // Encodeur (AAC-LC) et fréquence (44,1 kHz) sont les valeurs par défaut du
    // plugin : seuls le débit et le mono sont choisis ici.
    await _recorder.start(
      const RecordConfig(bitRate: 64000, numChannels: 1),
      path: path,
    );
    _stopwatch
      ..reset()
      ..start();
    _timer = Timer.periodic(_tick, (_) => _elapsed.add(_stopwatch.elapsed));
    // Le plugin repasse hors « enregistrement » seul quand le système lui
    // reprend le micro : ce n'est pas notre arrêt (_stopping).
    await _stateSub?.cancel();
    _stateSub = _recorder.onStateChanged().listen((state) {
      if (state == RecordState.stop && !_stopping && _timer != null) {
        _stopTicking();
        _interrupted.add(null);
      }
    });
  }

  @override
  Future<VoiceRecording?> stop() async {
    _stopping = true;
    _stopTicking();
    final durationMs = _stopwatch.elapsedMilliseconds;
    final path = await _recorder.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    try {
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : VoiceRecording(bytes, durationMs);
    } finally {
      await _delete(file);
    }
  }

  @override
  Future<void> cancel() async {
    _stopping = true;
    _stopTicking();
    final path = _path;
    _path = null;
    try {
      await _recorder.cancel();
    } on Object {
      // Rien ne tournait : le fichier éventuel est supprimé ci-dessous.
    }
    if (path != null) await _delete(File(path));
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  @override
  Future<void> dispose() async {
    _stopTicking();
    await _stateSub?.cancel();
    await _recorder.dispose();
    await _elapsed.close();
    await _interrupted.close();
  }

  void _stopTicking() {
    _timer?.cancel();
    _timer = null;
    _stopwatch.stop();
  }

  Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on Object {
      // Fichier temporaire : le système le videra.
    }
  }
}
