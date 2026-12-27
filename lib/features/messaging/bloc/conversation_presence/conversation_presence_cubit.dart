import 'dart:async';

import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/features/messaging/data/presence_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Présence des interlocuteurs, par identifiant de conversation, relue tant que
/// l'écran est visible ([start], [stop]).
///
/// Sans [conversationId], les fils actifs de la liste ; avec, un seul fil.
class ConversationPresenceCubit
    extends Cubit<Map<String, ConversationPresence>> {
  ConversationPresenceCubit(
    this._repository, {
    String? conversationId,
    DateTime Function()? now,
  }) : _conversationId = conversationId,
       _now = now ?? DateTime.now,
       super(const {});

  static const interval = Duration(seconds: 60);

  /// Sans lecture réussie depuis ce délai, plus personne n'est dit en ligne.
  static const staleAfter = Duration(minutes: 2);

  final PresenceRepository _repository;
  final String? _conversationId;
  final DateTime Function() _now;

  Timer? _timer;
  bool _reading = false;
  DateTime? _lastReadAt;

  void start() {
    if (_timer != null || isClosed) return;
    _clearIfStale();
    _timer = Timer.periodic(interval, (_) => unawaited(_read()));
    unawaited(_read());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _read() async {
    if (_reading) return _clearIfStale();
    _reading = true;
    try {
      final presences = await _repository.fetch(
        conversationId: _conversationId,
      );
      if (isClosed) return;
      _lastReadAt = _now();
      emit(presences);
      if (_repository.readUnsupported) stop();
    } catch (_) {
      if (!isClosed) _clearIfStale();
    } finally {
      _reading = false;
    }
  }

  void _clearIfStale() {
    final lastReadAt = _lastReadAt;
    if (state.isEmpty || lastReadAt == null) return;
    if (_now().difference(lastReadAt) >= staleAfter) emit(const {});
  }

  @override
  Future<void> close() {
    stop();
    return super.close();
  }
}
