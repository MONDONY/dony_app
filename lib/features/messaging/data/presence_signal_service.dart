import 'dart:async';

import 'package:dony/features/messaging/data/presence_repository.dart';

/// Envoie « je suis là » tant qu'un compte est connecté et l'app au premier
/// plan. Rien pour un visiteur, rien en arrière-plan.
class PresenceSignalService {
  PresenceSignalService(this._repository);

  /// Le back tient quelqu'un pour en ligne pendant 2 minutes : un signal perdu
  /// ne se voit pas.
  static const interval = Duration(seconds: 50);

  final PresenceRepository _repository;
  bool _signedIn = false;
  bool _foreground = false;
  Timer? _timer;

  /// Ne donner que ce qui change.
  void update({bool? signedIn, bool? foreground}) {
    _signedIn = signedIn ?? _signedIn;
    _foreground = foreground ?? _foreground;
    if (!_signedIn || !_foreground) {
      _stop();
    } else if (_timer == null) {
      _timer = Timer.periodic(interval, (_) => _send());
      _send();
    }
  }

  void dispose() => _stop();

  void _send() => unawaited(_repository.sendSignal());

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }
}
