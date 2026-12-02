import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum InviteAcceptStatus {
  /// Rien de lu.
  initial,

  /// Aperçu en cours de lecture.
  loading,

  /// Aperçu affiché : « Accepter » / « Refuser ».
  preview,

  /// Lien expiré, déjà utilisé, annulé ou absent : un seul écran (25).
  invalid,

  /// Aperçu illisible (réseau) : « Réessayer », le jeton reste gardé.
  failure,

  /// Accepté : « En attente de la société » (écran 24).
  accepted,

  /// Refusé par la personne : l'écran se ferme.
  refused,

  /// Plus rien à faire (déjà dans l'équipe, son propre lien) : message
  /// puis fermeture.
  closed,
}

class InviteAcceptState extends Equatable {
  const InviteAcceptState({
    this.status = InviteAcceptStatus.loading,
    this.preview,
    this.accepting = false,
    this.error,
    this.errorId = 0,
    this.kycRequestId = 0,
    this.unavailable = false,
  });

  final InviteAcceptStatus status;
  final InvitePreviewModel? preview;

  /// « Accepter » envoyé, réponse attendue.
  final bool accepting;

  /// Dernière erreur (aperçu illisible, acceptation refusée). Jamais un
  /// message construit avec le jeton : le catalogue d'erreurs lit le code.
  final AppException? error;

  /// Change à chaque échec passager de l'acceptation (message à afficher).
  final int errorId;

  /// Change quand le back demande la vérification d'identité (422
  /// `kyc-required`) : l'écran ouvre la vérification, qui revient ici.
  final int kycRequestId;

  /// Lien invalide parce que le back ne propose pas la fonction (404 sans
  /// code) : texte neutre, pas « Demandez un nouveau lien ».
  final bool unavailable;

  InviteAcceptState copyWith({
    InviteAcceptStatus? status,
    bool? accepting,
    AppException? Function()? error,
    int? errorId,
    int? kycRequestId,
    bool? unavailable,
  }) => InviteAcceptState(
    status: status ?? this.status,
    preview: preview,
    accepting: accepting ?? this.accepting,
    error: error != null ? error() : this.error,
    errorId: errorId ?? this.errorId,
    kycRequestId: kycRequestId ?? this.kycRequestId,
    unavailable: unavailable ?? this.unavailable,
  );

  @override
  List<Object?> get props => [
    status,
    preview,
    accepting,
    error,
    errorId,
    kycRequestId,
    unavailable,
  ];
}

/// Aperçu et acceptation d'un lien d'invitation d'équipe (écrans 20 à 25).
///
/// Le jeton ne vit que dans [PendingInviteTokenStore] : il n'est jamais
/// dans l'état, une analytics, un journal ni une erreur affichée. Toute
/// réponse « lien invalide » (410, quel que soit son code, ou fonction
/// absente) donne le même écran, et efface le jeton ; l'acceptation et le
/// refus l'effacent aussi.
class InviteAcceptCubit extends Cubit<InviteAcceptState> {
  InviteAcceptCubit(this._repository, this._store, this._analytics)
    : super(const InviteAcceptState(status: InviteAcceptStatus.initial));

  final CompanyStoresRepository _repository;
  final PendingInviteTokenStore _store;
  final AnalyticsService _analytics;

  /// Jeton lu par [load] : celui de l'aperçu affiché. Hors de l'état (jamais
  /// imprimé). [accept] et [refuse] s'en servent, jamais du store, qu'un
  /// second lien a pu remplacer entre-temps.
  String? _token;

  @override
  void emit(InviteAcceptState state) {
    if (!isClosed) super.emit(state);
  }

  String get _role =>
      (state.preview?.isStorekeeper ?? false) ? 'storekeeper' : 'traveler';

  void _log(String event, Map<String, Object> properties) =>
      unawaited(_analytics.logEvent(event, properties: properties));

  /// Lit l'aperçu du lien gardé. Rappelé au retour de la vérification
  /// d'identité.
  Future<void> load() async {
    emit(const InviteAcceptState());
    await _store.ready;
    final token = _store.current;
    _token = token;
    if (token == null) {
      _invalid('missing');
      return;
    }
    try {
      final preview = await _repository.previewInvite(token);
      emit(
        InviteAcceptState(status: InviteAcceptStatus.preview, preview: preview),
      );
      _log(AnalyticsEvents.companyInvitePreviewViewed, {'role': _role});
    } catch (e) {
      if (_isInvalid(e)) {
        _invalid(e is StoresUnavailableException ? 'unavailable' : 'invalid');
        return;
      }
      final error = unwrapDioError(e);
      emit(InviteAcceptState(status: InviteAcceptStatus.failure, error: error));
      _log(AnalyticsEvents.companyInviteFailed, {
        'stage': 'preview',
        'error_code': error.code ?? 'unknown',
      });
    }
  }

  /// « Accepter ».
  Future<void> accept() async {
    if (state.status != InviteAcceptStatus.preview || state.accepting) return;
    final token = _token;
    if (token == null) {
      _invalid('missing');
      return;
    }
    emit(state.copyWith(accepting: true, error: () => null));
    try {
      await _repository.acceptInvite(token);
      await _forgetToken();
      emit(
        state.copyWith(status: InviteAcceptStatus.accepted, accepting: false),
      );
      _log(AnalyticsEvents.companyInviteAccepted, {'role': _role});
    } catch (e) {
      if (_isInvalid(e)) {
        _invalid(e is StoresUnavailableException ? 'unavailable' : 'invalid');
        return;
      }
      final error = unwrapDioError(e);
      switch (error.code) {
        case 'kyc-required':
          // Le jeton reste gardé : la vérification revient sur l'aperçu.
          emit(
            state.copyWith(
              accepting: false,
              kycRequestId: state.kycRequestId + 1,
            ),
          );
          _log(AnalyticsEvents.companyInviteKycRequired, {'role': _role});
        case 'company-member-exists' || 'invite-self':
          await _forgetToken();
          emit(
            state.copyWith(
              status: InviteAcceptStatus.closed,
              accepting: false,
              error: () => error,
            ),
          );
          _logFailure(error);
        default:
          emit(
            state.copyWith(
              accepting: false,
              error: () => error,
              errorId: state.errorId + 1,
            ),
          );
          _logFailure(error);
      }
    }
  }

  /// « Refuser » : l'écran se ferme tout de suite (jeton de cet aperçu
  /// oublié), puis le refus part au back (`POST …/by-token/{jeton}/refuse`,
  /// 204), qui révoque le lien. Ancien back ou magasins éteints (404), lien
  /// déjà invalide (410), panne ou réseau absent : le refus reste local,
  /// comme avant, sans message d'erreur (le lien expire de lui-même). Le
  /// jeton n'entre jamais dans l'état, une analytics ni un journal.
  Future<void> refuse() async {
    if (state.accepting || _refusing) return;
    _refusing = true;
    final token = _token;
    final role = _role;
    await _forgetToken();
    emit(state.copyWith(status: InviteAcceptStatus.refused));
    // Sans jeton lu (aperçu jamais chargé) : rien à envoyer.
    final outcome = token == null ? 'local' : await _sendRefusal(token);
    _log(AnalyticsEvents.companyInviteRefused, {
      'role': role,
      'outcome': outcome,
    });
  }

  /// `true` dès le premier « Refuser » : un second toucher n'envoie rien.
  bool _refusing = false;

  /// Envoie le refus ; rend l'issue pour l'analytics (`sent`,
  /// `unavailable`, `invalid`, `error`), jamais une erreur.
  Future<String> _sendRefusal(String token) async {
    try {
      await _repository.refuseInvite(token);
      return 'sent';
    } on StoresUnavailableException {
      return 'unavailable';
    } catch (e) {
      return _isInvalid(e) ? 'invalid' : 'error';
    }
  }

  /// « Vérifier mon identité » de l'aperçu (identité non vérifiée) : la
  /// vérification s'ouvre et revient ici, jeton gardé.
  void verifyIdentityTapped() =>
      _log(AnalyticsEvents.companyInviteVerifyTapped, {'role': _role});

  /// Efface le jeton de CET aperçu, jamais celui d'un lien arrivé après.
  Future<void> _forgetToken() async {
    if (_token != null && _store.current == _token) await _store.clear();
  }

  void _logFailure(AppException error) => _log(
    AnalyticsEvents.companyInviteFailed,
    {'stage': 'accept', 'error_code': error.code ?? 'unknown'},
  );

  void _invalid(String reason) {
    // Fonction absente : le lien peut redevenir bon (drapeau allumé plus
    // tard) dans ses 7 jours, le jeton reste gardé.
    if (reason != 'unavailable') unawaited(_forgetToken());
    emit(
      state.copyWith(
        status: InviteAcceptStatus.invalid,
        accepting: false,
        error: () => null,
        unavailable: reason == 'unavailable',
      ),
    );
    _log(AnalyticsEvents.companyInviteInvalid, {'reason': reason});
  }

  /// Lien invalide : tout 410 (expiré, utilisé, annulé : même réponse du
  /// back), le code `invite-link-invalid`, ou un back sans la fonction.
  static bool _isInvalid(Object e) {
    if (e is StoresUnavailableException) return true;
    if (e is DioException && e.response?.statusCode == 410) return true;
    return unwrapDioError(e).code == 'invite-link-invalid';
  }
}
