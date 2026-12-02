import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart' show Rect;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

/// Rôle d'une personne invitée dans l'équipe.
enum TeamRole {
  traveler('TRAVELER', 'traveler'),
  storekeeper('STOREKEEPER', 'storekeeper');

  const TeamRole(this.api, this.analytics);

  /// Valeur envoyée au back.
  final String api;

  /// Valeur de la propriété `role` des événements.
  final String analytics;
}

/// Comment la personne est invitée : lien WhatsApp (par défaut) ou pseudo.
enum AddMemberMode { whatsapp, username }

enum InviteStatus { idle, sending, shared, invited, unavailable, failure }

class InviteLinksState extends Equatable {
  const InviteLinksState({
    this.stores = const [],
    this.role = TeamRole.traveler,
    this.storeId,
    this.mode = AddMemberMode.whatsapp,
    this.username = '',
    this.status = InviteStatus.idle,
    this.error,
    this.storeMissing = false,
    this.usernameNotFound = false,
  });

  /// Magasins actifs de la société.
  final List<StoreModel> stores;
  final TeamRole role;

  /// Magasin d'un magasinier ; toujours nul pour un voyageur.
  final String? storeId;
  final AddMemberMode mode;

  /// Pseudo saisi, nettoyé (sans `@`, en minuscules).
  final String username;
  final InviteStatus status;

  /// Refus du serveur ([InviteStatus.failure]).
  final AppException? error;

  /// Magasinier sans magasin choisi au moment d'envoyer.
  final bool storeMissing;

  /// Pseudo inconnu du back : dit sous le champ.
  final bool usernameNotFound;

  bool get canChooseStorekeeper => stores.isNotEmpty;

  bool get sending => status == InviteStatus.sending;

  bool get canInviteByUsername => username.isNotEmpty && !sending;

  String? get storeName =>
      stores.where((s) => s.id == storeId).firstOrNull?.name;

  InviteLinksState copyWith({
    TeamRole? role,
    String? storeId,
    bool clearStore = false,
    AddMemberMode? mode,
    String? username,
    InviteStatus? status,
    AppException? error,
    bool? storeMissing,
    bool? usernameNotFound,
  }) => InviteLinksState(
    stores: stores,
    role: role ?? this.role,
    storeId: clearStore ? null : (storeId ?? this.storeId),
    mode: mode ?? this.mode,
    username: username ?? this.username,
    status: status ?? this.status,
    error: error,
    storeMissing: storeMissing ?? this.storeMissing,
    usernameNotFound: usernameNotFound ?? this.usernameNotFound,
  );

  @override
  List<Object?> get props => [
    stores,
    role,
    storeId,
    mode,
    username,
    status,
    error,
    storeMissing,
    usernameNotFound,
  ];
}

/// Feuille « Ajouter une personne » : rôle (voyageur ou magasinier), magasin
/// d'un magasinier, puis lien d'invitation envoyé par WhatsApp (principal) ou
/// invitation par pseudo.
///
/// Le lien porte un jeton à usage unique : il part dans le message WhatsApp,
/// jamais dans un journal ni dans l'analytics (rôle et canal seulement).
class InviteLinksCubit extends Cubit<InviteLinksState> {
  InviteLinksCubit(
    this._repository,
    this._analytics, {
    required List<StoreModel> stores,
    ContactLinkLauncher? launcher,
    Future<void> Function(String text, Rect? origin)? shareText,
  }) : _launcher = launcher ?? ContactLinkLauncher(),
       _shareText = shareText ?? _systemShare,
       super(InviteLinksState(stores: stores));

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;
  final ContactLinkLauncher _launcher;
  final Future<void> Function(String text, Rect? origin) _shareText;

  /// Feuille de partage du système, ancrée à [origin] : obligatoire sur
  /// iPad, où la feuille s'ouvre en bulle au-dessus du bouton.
  static Future<void> _systemShare(String text, Rect? origin) async {
    await Share.share(text, sharePositionOrigin: origin);
  }

  void selectRole(TeamRole role) {
    if (role == TeamRole.storekeeper && !state.canChooseStorekeeper) return;
    final onlyStore = state.stores.length == 1 ? state.stores.single.id : null;
    emit(
      state.copyWith(
        role: role,
        // Un voyageur n'a pas de magasin (le back refuserait) ; un seul
        // magasin : il est déjà choisi.
        storeId: role == TeamRole.storekeeper
            ? (state.storeId ?? onlyStore)
            : null,
        clearStore: role == TeamRole.traveler,
        storeMissing: false,
      ),
    );
  }

  void selectStore(String storeId) =>
      emit(state.copyWith(storeId: storeId, storeMissing: false));

  void showUsername() => emit(state.copyWith(mode: AddMemberMode.username));

  void showWhatsApp() => emit(state.copyWith(mode: AddMemberMode.whatsapp));

  void usernameChanged(String raw) {
    final username = raw.trim().replaceFirst(RegExp('^@+'), '').toLowerCase();
    emit(state.copyWith(username: username, usernameNotFound: false));
  }

  /// Crée un lien d'invitation puis ouvre WhatsApp avec [message] (texte
  /// traduit, construit par l'écran avec l'URL et le magasin). WhatsApp
  /// absent : la feuille de partage du système prend le relais, ancrée à
  /// [origin] (`sharePositionOriginFor` du bouton, lu par l'écran AVANT
  /// l'appel : après l'attente du serveur, le bouton peut avoir disparu).
  Future<void> shareByWhatsApp(
    String Function(String url, String? storeName) message, {
    Rect? origin,
  }) async {
    if (!_readyToSend()) return;
    final role = state.role;
    emit(state.copyWith(status: InviteStatus.sending));
    try {
      final link = await _repository.createInviteLink(
        role: role.api,
        storeId: state.storeId,
      );
      final text = message(link.url, state.storeName);
      var channel = 'whatsapp';
      if (!await _launcher.open(whatsAppShareUri(text))) {
        channel = 'share_sheet';
        await _shareText(text, origin);
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyTeamInviteLinkShared,
          properties: {'role': role.analytics, 'channel': channel},
        ),
      );
      if (!isClosed) emit(state.copyWith(status: InviteStatus.shared));
    } on StoresUnavailableException {
      if (!isClosed) emit(state.copyWith(status: InviteStatus.unavailable));
    } catch (e) {
      final error = unwrapDioError(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyTeamInviteLinkFailed,
          properties: {'error_code': error.code ?? 'unknown'},
        ),
      );
      if (!isClosed) {
        emit(state.copyWith(status: InviteStatus.failure, error: error));
      }
    }
  }

  /// Invite par pseudo : pas de confirmation à faire ensuite, la personne
  /// rejoint l'équipe dès qu'elle accepte.
  Future<void> inviteByUsername() async {
    if (!state.canInviteByUsername || !_readyToSend()) return;
    final role = state.role;
    emit(state.copyWith(status: InviteStatus.sending));
    try {
      await _repository.inviteMember(
        username: state.username,
        role: role.api,
        storeId: state.storeId,
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyTeamMemberInvited,
          properties: {'role': role.analytics},
        ),
      );
      if (!isClosed) emit(state.copyWith(status: InviteStatus.invited));
    } on StoresUnavailableException {
      if (!isClosed) emit(state.copyWith(status: InviteStatus.unavailable));
    } catch (e) {
      final error = unwrapDioError(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyTeamInviteFailed,
          properties: {'error_code': error.code ?? 'unknown'},
        ),
      );
      if (isClosed) return;
      if (error.code == 'user-not-found') {
        emit(state.copyWith(status: InviteStatus.idle, usernameNotFound: true));
      } else {
        emit(state.copyWith(status: InviteStatus.failure, error: error));
      }
    }
  }

  /// Un magasinier part toujours avec son magasin : sinon rien n'est envoyé
  /// et le choix du magasin est signalé.
  bool _readyToSend() {
    if (state.sending) return false;
    if (state.role == TeamRole.storekeeper && state.storeId == null) {
      emit(state.copyWith(storeMissing: true, status: InviteStatus.idle));
      return false;
    }
    return true;
  }
}
