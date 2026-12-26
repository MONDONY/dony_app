import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_event.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_state.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConversationListBloc
    extends Bloc<ConversationListEvent, ConversationListState> {
  final ConversationRepository _repository;
  final FirestoreChatRepository _firestoreRepo;
  final AnalyticsService? _analytics;

  StreamSubscription<Map<String, int>>? _unreadSub;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<BlockChange>? _blockSub;
  StreamSubscription<void>? _newMessageSub;

  // Relecture après un nouveau message : l'aperçu, l'ordre et les nouvelles
  // conversations ne viennent que de l'API.
  final Duration _newMessageReloadDelay;
  Timer? _reloadTimer;

  /// Derniers non-lus reçus de Firestore, `null` avant la première valeur.
  /// Gardés d'un abonnement à l'autre : chaque chargement se réabonne et
  /// reçoit de nouveau la valeur courante, qui n'est pas un nouveau message.
  Map<String, int>? _lastUnread;

  List<ConversationModel>? _loaded;
  List<ConversationModel> _archived = [];

  // Préservés entre les rechargements pour ne pas perdre le filtre actif.
  ConversationFilter _currentFilter = ConversationFilter.active;
  String _currentSearchQuery = '';

  /// UID Firebase de l'utilisateur courant, injectable pour les tests.
  final String Function() _currentUid;

  /// [blockEvents] reste nullable pour les tests unitaires qui n'ont pas besoin
  /// des blocages ; la DI en fournit toujours une instance.
  ///
  /// [newMessages] : un message vient d'arriver, ou sa notification d'être
  /// touchée (`NotificationService.newMessageStream`). La relecture attend
  /// [newMessageReloadDelay] : une rafale n'en lance qu'une, et l'expéditeur a
  /// le temps d'enregistrer l'aperçu, écrit après le message.
  ConversationListBloc(
    this._repository,
    this._firestoreRepo, {
    BlockEventsService? blockEvents,
    Stream<void>? newMessages,
    Duration newMessageReloadDelay = const Duration(seconds: 1),
    String Function()? currentUid,
    AnalyticsService? analytics,
  }) : _analytics = analytics,
       _newMessageReloadDelay = newMessageReloadDelay,
       _currentUid =
           currentUid ?? (() => FirebaseAuth.instance.currentUser?.uid ?? ''),
       super(const ConversationListInitial()) {
    on<ConversationsLoadRequested>(_onLoad);
    on<ConversationsUnreadUpdated>(_onUnreadUpdated);
    on<ConversationDeleteRequested>(_onDelete);
    on<ConversationRemovedLocally>(_onRemovedLocally);
    on<ConversationFilterChanged>(_onFilterChanged);
    on<ConversationArchiveRequested>(_onArchive);
    on<ConversationUnarchiveRequested>(_onUnarchive);
    on<ConversationNotificationsMuteToggled>(_onMuteToggled);
    on<ConversationNotificationsMuteSynced>(_onMuteSynced);
    on<ConversationsBatchArchiveRequested>(_onBatchArchive);
    on<ConversationsBatchUnarchiveRequested>(_onBatchUnarchive);
    on<ConversationsBatchDeleteRequested>(_onBatchDelete);

    // Ce Bloc est un singleton GetIt (jamais fermé via BlocProvider.value) :
    // sans ce listener, _unreadSub survit à un signOut() et Firestore renvoie
    // permission-denied dès qu'il tente de lire userMeta/{ancien-uid}.
    try {
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user == null) {
          unawaited(_unreadSub?.cancel());
          _unreadSub = null;
          _reloadTimer?.cancel();
          _lastUnread = null;
        }
      });
    } catch (_) {
      // Firebase not available (e.g. in tests) — skip auth-state subscription
    }

    // Un blocage retire les conversations du bloqué côté serveur, un déblocage
    // les rend à nouveau visibles : dans les deux sens la liste en mémoire est
    // périmée, on la redemande.
    _blockSub = blockEvents?.changes.listen((_) {
      if (!isClosed) {
        add(const ConversationsLoadRequested());
      }
    });

    _newMessageSub = newMessages?.listen((_) => _scheduleReload());
  }

  /// Relit la liste après un nouveau message. Sans effet tant qu'elle n'a
  /// jamais été ouverte : l'écran la charge lui-même au montage.
  void _scheduleReload() {
    if (_loaded == null || isClosed) return;
    _reloadTimer?.cancel();
    _reloadTimer = Timer(_newMessageReloadDelay, () {
      if (!isClosed) add(const ConversationsLoadRequested());
    });
  }

  /// Non-lus en hausse : un message est arrivé, même sans notification reçue
  /// application ouverte (arrière-plan, sourdine, notifications refusées).
  void _reloadIfUnreadGrew(Map<String, int> unread) {
    final previous = _lastUnread;
    _lastUnread = unread;
    if (previous == null) return;
    if (unread.entries.any((e) => e.value > (previous[e.key] ?? 0))) {
      _scheduleReload();
    }
  }

  Future<void> _onLoad(
    ConversationsLoadRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    // Squelette au premier chargement seulement : ensuite (retour d'une
    // conversation, onglet retapé, blocage), la liste reste affichée pendant
    // le rechargement. L'émettre à chaque fois remplaçait la liste par le
    // squelette et la ramenait tout en haut (FLUTTER-PF).
    if (_loaded == null) {
      emit(const ConversationListLoading());
    }
    var listComplete = false;
    try {
      final page = await _repository.getConversationPage();
      final conversations = page.items;
      listComplete = page.isComplete;
      List<ConversationModel> archived = [];
      try {
        archived = await _repository.getArchivedConversations();
      } catch (_) {
        // Archives non critiques — échec silencieux
      }
      _loaded = conversations;
      _archived = archived;
      emit(
        ConversationListLoaded(
          conversations,
          archivedConversations: archived,
          filter: _currentFilter,
          searchQuery: _currentSearchQuery,
        ),
      );
    } catch (e) {
      // Une liste déjà affichée reste à l'écran : un rechargement silencieux
      // raté (hors ligne au retour d'une conversation) ne la remplace pas par
      // un écran d'erreur.
      if (_loaded == null) {
        emit(ConversationListError(unwrapDioError(e)));
      }
      return;
    }

    try {
      await _unreadSub?.cancel();
      final uid = _currentUid();
      // Nettoyage des compteurs orphelins seulement sur une liste complète :
      // appelé avec une seule page, il remettait à zéro les non-lus de tous
      // les fils hors de cette page. Nouveaux messages, filtre « Non lus » et
      // badge de l'onglet disparaissaient ensemble.
      if (uid.isNotEmpty && listComplete) {
        final validIds = _loaded!
            .map((c) => c.firestoreConversationId)
            .where((id) => id.isNotEmpty)
            .toSet();
        // Nettoyage secondaire non attendu : un échec (hors ligne, Firestore
        // indisponible) ne doit jamais devenir une erreur non gérée.
        unawaited(
          _firestoreRepo
              .cleanupOrphanUnreadCounters(
                currentUserUid: uid,
                validFirestoreIds: validIds,
              )
              .catchError((Object _) {}),
        );
      }
      if (uid.isNotEmpty) {
        _unreadSub = _firestoreRepo
            .perConversationUnreadStream(uid)
            .listen(
              (map) => add(ConversationsUnreadUpdated(map)),
              onError: (_) {
                // Session invalidée entre-temps (ex: signOut concurrent) — pas d'état d'erreur bloquant.
              },
            );
      }
    } catch (_) {
      // Firebase not available (e.g. in tests) — skip stream subscription
    }
  }

  void _onUnreadUpdated(
    ConversationsUnreadUpdated event,
    Emitter<ConversationListState> emit,
  ) {
    final conversations = _loaded;
    if (conversations == null) {
      return;
    }
    _reloadIfUnreadGrew(event.unreadMap);
    final updated = conversations.map((c) {
      final count = event.unreadMap[c.firestoreConversationId] ?? 0;
      return c.copyWith(hasUnread: count > 0, unreadCount: count);
    }).toList();
    _loaded = updated;
    emit(
      ConversationListLoaded(
        updated,
        archivedConversations: _archived,
        filter: _currentFilter,
        searchQuery: _currentSearchQuery,
      ),
    );
  }

  Future<void> _onDelete(
    ConversationDeleteRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    String firestoreConvId = '';
    for (final c in _loaded ?? const <ConversationModel>[]) {
      if (c.id == event.conversationId) {
        firestoreConvId = c.firestoreConversationId;
        break;
      }
    }

    _removeFromLoaded(event.conversationId, emit);

    if (firestoreConvId.isNotEmpty) {
      try {
        final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
        if (uid.isNotEmpty) {
          await _firestoreRepo.markConversationRead(firestoreConvId, uid);
        }
      } catch (_) {}
    }

    try {
      await _repository.deleteConversation(event.conversationId);
    } catch (_) {
      add(const ConversationsLoadRequested());
    }
  }

  void _onRemovedLocally(
    ConversationRemovedLocally event,
    Emitter<ConversationListState> emit,
  ) {
    _removeFromLoaded(event.conversationId, emit);
  }

  void _onFilterChanged(
    ConversationFilterChanged event,
    Emitter<ConversationListState> emit,
  ) {
    _currentFilter = event.filter;
    _currentSearchQuery = event.searchQuery;
    // Fields already updated — _onLoad will emit with the new values when ready.
    if (state is ConversationListLoaded) {
      emit(
        (state as ConversationListLoaded).copyWithFilter(
          filter: event.filter,
          searchQuery: event.searchQuery,
        ),
      );
    }
  }

  Future<void> _onArchive(
    ConversationArchiveRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    if (_loaded == null) {
      return;
    }
    final conv = _loaded!
        .where((c) => c.id == event.conversationId)
        .firstOrNull;
    if (conv != null) {
      _archived = [..._archived, conv];
    }
    _removeFromLoaded(event.conversationId, emit);
    try {
      await _repository.archiveConversation(event.conversationId);
    } catch (_) {
      add(const ConversationsLoadRequested());
    }
  }

  Future<void> _onUnarchive(
    ConversationUnarchiveRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    final conv = _archived
        .where((c) => c.id == event.conversationId)
        .firstOrNull;
    if (conv == null) {
      return;
    }
    _archived = _archived.where((c) => c.id != event.conversationId).toList();
    _loaded = [conv, ...(_loaded ?? [])];
    emit(
      ConversationListLoaded(
        _loaded!,
        archivedConversations: _archived,
        filter: _currentFilter,
        searchQuery: _currentSearchQuery,
      ),
    );
    try {
      await _repository.unarchiveConversation(event.conversationId);
    } catch (_) {
      add(const ConversationsLoadRequested());
    }
  }

  /// Statut de sourdine actuel du fil, actif ou archivé, `null` s'il n'est
  /// pas en mémoire.
  bool? _mutedOf(String id) {
    for (final c in [...?_loaded, ..._archived]) {
      if (c.id == id) return c.notificationsMuted;
    }
    return null;
  }

  /// Pose [muted] sur le fil [id] dans les deux listes et émet l'état.
  void _applyMuted(
    String id,
    bool muted,
    Emitter<ConversationListState> emit, {
    ConversationMuteFeedback? feedback,
  }) {
    List<ConversationModel> patch(List<ConversationModel> list) => [
      for (final c in list)
        c.id == id ? c.copyWith(notificationsMuted: muted) : c,
    ];
    if (_loaded != null) _loaded = patch(_loaded!);
    _archived = patch(_archived);
    if (_loaded == null) return;
    emit(
      ConversationListLoaded(
        _loaded!,
        archivedConversations: _archived,
        filter: _currentFilter,
        searchQuery: _currentSearchQuery,
        muteFeedback: feedback,
      ),
    );
  }

  Future<void> _onMuteToggled(
    ConversationNotificationsMuteToggled event,
    Emitter<ConversationListState> emit,
  ) async {
    final current = _mutedOf(event.conversationId);
    if (current == null) return;
    final target = !current;
    _applyMuted(event.conversationId, target, emit);
    try {
      if (target) {
        await _repository.muteConversationNotifications(event.conversationId);
      } else {
        await _repository.unmuteConversationNotifications(event.conversationId);
      }
    } catch (e) {
      // Ancien back (404/405), 403 ou réseau : on remet l'état d'avant.
      _applyMuted(
        event.conversationId,
        current,
        emit,
        feedback: ConversationMuteFeedback(
          muted: target,
          error: unwrapDioError(e),
        ),
      );
      return;
    }
    unawaited(
      _analytics?.logEvent(
        target
            ? AnalyticsEvents.conversationNotificationsMuted
            : AnalyticsEvents.conversationNotificationsUnmuted,
        properties: const {'source': 'list'},
      ),
    );
    _applyMuted(
      event.conversationId,
      target,
      emit,
      feedback: ConversationMuteFeedback(muted: target),
    );
  }

  void _onMuteSynced(
    ConversationNotificationsMuteSynced event,
    Emitter<ConversationListState> emit,
  ) {
    final current = _mutedOf(event.conversationId);
    if (current == null || current == event.muted) return;
    _applyMuted(event.conversationId, event.muted, emit);
  }

  // ── Actions groupées (sélection multiple, FLUTTER-M4) ──────────────────────

  void _emitLists(
    Emitter<ConversationListState> emit, {
    ConversationBatchFeedback? feedback,
  }) {
    if (_loaded == null) return;
    emit(
      ConversationListLoaded(
        _loaded!,
        archivedConversations: _archived,
        filter: _currentFilter,
        searchQuery: _currentSearchQuery,
        batchFeedback: feedback,
      ),
    );
  }

  /// Archive le lot : retrait optimiste de la liste active, puis remise en
  /// place des fils que le serveur n'a pas archivés.
  Future<void> _onBatchArchive(
    ConversationsBatchArchiveRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    final ids = event.conversationIds.toSet();
    final loaded = _loaded;
    if (loaded == null || ids.isEmpty) return;
    final moved = loaded.where((c) => ids.contains(c.id)).toList();
    if (moved.isEmpty) return;
    final movedIds = {for (final c in moved) c.id};
    _loaded = loaded.where((c) => !movedIds.contains(c.id)).toList();
    _archived = [..._archived.where((c) => !movedIds.contains(c.id)), ...moved];
    _emitLists(emit);

    final BatchConversationResult result;
    try {
      result = await _repository.archiveConversations(movedIds.toList());
    } catch (e) {
      _archived = _archived.where((c) => !movedIds.contains(c.id)).toList();
      _loaded = ConversationRepository.sortByLastMessage([
        ...?_loaded,
        ...moved,
      ]);
      _emitLists(
        emit,
        feedback: ConversationBatchFeedback(
          action: ConversationBatchAction.archive,
          failedCount: moved.length,
          error: unwrapDioError(e),
        ),
      );
      return;
    }
    final failed = result.failed.toSet();
    if (failed.isNotEmpty) {
      _archived = _archived.where((c) => !failed.contains(c.id)).toList();
      _loaded = ConversationRepository.sortByLastMessage([
        ...?_loaded,
        ...moved.where((c) => failed.contains(c.id)),
      ]);
    }
    _logBatch(AnalyticsEvents.conversationsBatchArchived, result);
    _emitLists(
      emit,
      feedback: ConversationBatchFeedback(
        action: ConversationBatchAction.archive,
        succeededIds: result.succeeded,
        failedCount: failed.length,
      ),
    );
  }

  /// Désarchive le lot : les fils reviennent dans la liste active, ceux que
  /// le serveur refuse restent aux archives.
  Future<void> _onBatchUnarchive(
    ConversationsBatchUnarchiveRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    final ids = event.conversationIds.toSet();
    if (_loaded == null || ids.isEmpty) return;
    final moved = _archived.where((c) => ids.contains(c.id)).toList();
    if (moved.isEmpty) return;
    final movedIds = {for (final c in moved) c.id};
    _archived = _archived.where((c) => !movedIds.contains(c.id)).toList();
    _loaded = ConversationRepository.sortByLastMessage([
      ...moved,
      ..._loaded!.where((c) => !movedIds.contains(c.id)),
    ]);
    _emitLists(emit);

    void restore(Set<String> failed) {
      _loaded = _loaded!.where((c) => !failed.contains(c.id)).toList();
      _archived = [..._archived, ...moved.where((c) => failed.contains(c.id))];
    }

    final BatchConversationResult result;
    try {
      result = await _repository.unarchiveConversations(movedIds.toList());
    } catch (e) {
      restore(movedIds);
      _emitLists(
        emit,
        feedback: ConversationBatchFeedback(
          action: ConversationBatchAction.unarchive,
          failedCount: moved.length,
          error: unwrapDioError(e),
          isUndo: event.isUndo,
        ),
      );
      return;
    }
    final failed = result.failed.toSet();
    if (failed.isNotEmpty) restore(failed);
    _logBatch(
      AnalyticsEvents.conversationsBatchUnarchived,
      result,
      extra: {'undo': event.isUndo},
    );
    _emitLists(
      emit,
      feedback: ConversationBatchFeedback(
        action: ConversationBatchAction.unarchive,
        succeededIds: result.succeeded,
        failedCount: failed.length,
        isUndo: event.isUndo,
      ),
    );
  }

  /// Supprime le lot, actif ou archivé. Les non-lus des fils sont remis à
  /// zéro avant l'appel, comme pour la suppression unitaire.
  Future<void> _onBatchDelete(
    ConversationsBatchDeleteRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    final ids = event.conversationIds.toSet();
    if (_loaded == null || ids.isEmpty) return;
    final fromActive = _loaded!.where((c) => ids.contains(c.id)).toList();
    final fromArchived = _archived.where((c) => ids.contains(c.id)).toList();
    final removed = [...fromActive, ...fromArchived];
    if (removed.isEmpty) return;
    final removedIds = {for (final c in removed) c.id};
    _loaded = _loaded!.where((c) => !removedIds.contains(c.id)).toList();
    _archived = _archived.where((c) => !removedIds.contains(c.id)).toList();
    _emitLists(emit);

    final uid = _currentUid();
    if (uid.isNotEmpty) {
      for (final c in removed) {
        if (c.firestoreConversationId.isEmpty) continue;
        try {
          await _firestoreRepo.markConversationRead(
            c.firestoreConversationId,
            uid,
          );
        } catch (_) {}
      }
    }

    void restore(Set<String> failed) {
      _loaded = ConversationRepository.sortByLastMessage([
        ..._loaded!,
        ...fromActive.where((c) => failed.contains(c.id)),
      ]);
      _archived = [
        ..._archived,
        ...fromArchived.where((c) => failed.contains(c.id)),
      ];
    }

    final BatchConversationResult result;
    try {
      result = await _repository.deleteConversations(removedIds.toList());
    } catch (e) {
      restore(removedIds);
      _emitLists(
        emit,
        feedback: ConversationBatchFeedback(
          action: ConversationBatchAction.delete,
          failedCount: removed.length,
          error: unwrapDioError(e),
        ),
      );
      return;
    }
    final failed = result.failed.toSet();
    if (failed.isNotEmpty) restore(failed);
    _logBatch(AnalyticsEvents.conversationsBatchDeleted, result);
    _emitLists(
      emit,
      feedback: ConversationBatchFeedback(
        action: ConversationBatchAction.delete,
        succeededIds: result.succeeded,
        failedCount: failed.length,
      ),
    );
  }

  void _logBatch(
    String event,
    BatchConversationResult result, {
    Map<String, Object> extra = const {},
  }) {
    unawaited(
      _analytics?.logEvent(
        event,
        properties: {
          'count': result.succeeded.length,
          'failed': result.failed.length,
          ...extra,
        },
      ),
    );
  }

  void _removeFromLoaded(String id, Emitter<ConversationListState> emit) {
    if (_loaded == null) {
      return;
    }
    _loaded = _loaded!.where((c) => c.id != id).toList();
    emit(
      ConversationListLoaded(
        _loaded!,
        archivedConversations: _archived,
        filter: _currentFilter,
        searchQuery: _currentSearchQuery,
      ),
    );
  }

  @override
  Future<void> close() {
    _unreadSub?.cancel();
    _authSub?.cancel();
    _blockSub?.cancel();
    _newMessageSub?.cancel();
    _reloadTimer?.cancel();
    return super.close();
  }
}
