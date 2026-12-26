import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Messages non lus de la conversation d'un colis, pour la pastille de l'onglet
/// « Discussion ». Muet en cas d'échec : 0, sans message.
///
/// Les compteurs sont rangés par identifiant Firestore, que seule la
/// conversation connaît (une question posée avant la demande garde le sien) :
/// elle est lue une fois, et seulement s'il y a quelque chose de non lu.
class ShoppingParcelUnreadCubit extends Cubit<int> {
  ShoppingParcelUnreadCubit(
    this._conversations,
    this._firestore, {
    required String Function() currentUid,
  }) : _currentUid = currentUid,
       super(0);

  final ConversationRepository _conversations;
  final FirestoreChatRepository _firestore;
  final String Function() _currentUid;

  StreamSubscription<Map<String, int>>? _sub;
  Map<String, int> _counts = const {};
  String? _conversationId;
  bool _reading = false;

  void watch(String bidId) {
    final uid = _currentUid();
    if (uid.isEmpty || _sub != null) return;
    _sub = _firestore.perConversationUnreadStream(uid).listen((counts) {
      _counts = counts;
      if (_conversationId == null && counts.isNotEmpty) {
        unawaited(_identify(bidId));
      }
      _show();
    }, onError: _warn);
  }

  Future<void> _identify(String bidId) async {
    if (_reading) return;
    _reading = true;
    try {
      final conversation = await _conversations.getByBidId(bidId);
      _conversationId = conversation.firestoreConversationId;
      _show();
    } catch (e) {
      _warn(e);
    } finally {
      _reading = false;
    }
  }

  void _show() {
    if (!isClosed) emit(_counts[_conversationId] ?? 0);
  }

  /// Le code de l'erreur, jamais son message.
  void _warn(Object error) => AppLog.warn(
    'shopping.parcel_unread_failed',
    data: {
      'reason': error is FirebaseException
          ? error.code
          : unwrapDioError(error).code ?? 'unknown',
    },
  );

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
