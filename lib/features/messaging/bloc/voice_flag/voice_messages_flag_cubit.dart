import 'dart:async';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Flag PostHog (interrupteur) des messages vocaux (YADO-2249), éteint par
/// défaut : tant qu'il n'est pas allumé, le micro n'est pas proposé. Il ne
/// gouverne que l'envoi : un vocal reçu s'affiche et se lit toujours.
const kVoiceMessagesFlag = 'messages-vocaux';

/// `true` quand le micro est proposé dans la saisie du chat.
///
/// Lu à l'ouverture, puis relu à chaque rechargement des flags
/// ([FeatureFlagsService.reloaded], émis après l'identification PostHog) : un
/// arrêt d'urgence côté PostHog s'applique à la prochaine ouverture d'un fil.
class VoiceMessagesFlagCubit extends Cubit<bool> {
  VoiceMessagesFlagCubit(this._flags) : super(false) {
    _reloadSub = _flags.reloaded.listen((_) => unawaited(load()));
    unawaited(load());
  }

  final FeatureFlagsService _flags;
  StreamSubscription<void>? _reloadSub;

  Future<void> load() async {
    final enabled = await _flags.enabled(kVoiceMessagesFlag);
    if (!isClosed) emit(enabled);
  }

  @override
  Future<void> close() async {
    await _reloadSub?.cancel();
    return super.close();
  }
}
