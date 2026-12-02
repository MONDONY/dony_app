import 'dart:async' show unawaited;

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/store_work/bloc/store_recipient_notify.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Colis à livrer au magasin : ce que l'écran affiche, sans téléphone ni nom
/// complet.
class StoreDeliveryArgs {
  const StoreDeliveryArgs({
    required this.storeId,
    required this.bidId,
    required this.number,
    this.recipientShortName,
    this.canNotifyRecipient = false,
  });

  final String storeId;
  final String bidId;

  /// Numéro de suivi « DON-… ».
  final String number;

  /// Prénom et initiale du destinataire (côté arrivée seulement).
  final String? recipientShortName;

  /// « Prévenir par WhatsApp » possible (destinataire sans compte).
  final bool canNotifyRecipient;
}

enum StoreDeliveryStatus {
  editing,
  submitting,

  /// Code faux : [StoreDeliveryState.remainingTries] essais restants.
  wrongCode,

  /// Trois codes faux (ou code expiré) : seul l'expéditeur en crée un
  /// nouveau.
  blocked,

  /// Sans réseau : la livraison exige le réseau, rien n'est mis en file.
  offline,
  failure,
  delivered,
}

class StoreDeliveryState extends Equatable {
  const StoreDeliveryState({
    this.code = '',
    this.status = StoreDeliveryStatus.editing,
    this.remainingTries,
    this.error,
    this.notifying = false,
    this.notifyOutcome,
    this.notifyId = 0,
  });

  /// Chiffres tapés (6 au plus).
  final String code;
  final StoreDeliveryStatus status;
  final int? remainingTries;
  final AppException? error;

  /// Lien WhatsApp en cours de demande.
  final bool notifying;
  final StoreNotifyOutcome? notifyOutcome;

  /// Incrémenté à chaque issue de « Prévenir » : l'écran n'écoute que lui.
  final int notifyId;

  bool get canSubmit =>
      code.length == StoreDeliveryCubit.codeLength &&
      status != StoreDeliveryStatus.submitting &&
      status != StoreDeliveryStatus.blocked &&
      status != StoreDeliveryStatus.delivered;

  /// Saisie possible : ni envoi en cours, ni code bloqué, ni colis livré.
  bool get canType =>
      status != StoreDeliveryStatus.submitting &&
      status != StoreDeliveryStatus.blocked &&
      status != StoreDeliveryStatus.delivered;

  StoreDeliveryState copyWith({
    String? code,
    StoreDeliveryStatus? status,
    int? Function()? remainingTries,
    AppException? Function()? error,
    bool? notifying,
    StoreNotifyOutcome? Function()? notifyOutcome,
    int? notifyId,
  }) => StoreDeliveryState(
    code: code ?? this.code,
    status: status ?? this.status,
    remainingTries: remainingTries != null
        ? remainingTries()
        : this.remainingTries,
    error: error != null ? error() : this.error,
    notifying: notifying ?? this.notifying,
    notifyOutcome: notifyOutcome != null ? notifyOutcome() : this.notifyOutcome,
    notifyId: notifyId ?? this.notifyId,
  );

  @override
  List<Object?> get props => [
    code,
    status,
    remainingTries,
    error,
    notifying,
    notifyOutcome,
    notifyId,
  ];
}

/// Passage 4 au magasin d'arrivée (maquettes 19, 26, 27) : le magasinier tape
/// le code à 6 chiffres du destinataire, confirme dans la feuille « Vous
/// livrez … ? », puis `POST /tracking/{bidId}/confirm-delivery`.
///
/// Jamais en file hors ligne (spec §7) : sans réseau, l'écran le dit et le
/// code reste saisi. Code faux : essais restants (3 au total, spec §6), puis
/// code bloqué, l'expéditeur en crée un nouveau.
class StoreDeliveryCubit extends Cubit<StoreDeliveryState> {
  StoreDeliveryCubit(
    this._tracking,
    this._analytics,
    this.args, {
    ContactLinkLauncher? launcher,
  }) : _launcher = launcher ?? ContactLinkLauncher(),
       super(const StoreDeliveryState());

  final TrackingRepository _tracking;
  final AnalyticsService _analytics;
  final ContactLinkLauncher _launcher;
  final StoreDeliveryArgs args;

  static const codeLength = 6;

  /// Essais du back (`MAX_CODE_ATTEMPTS`) : repli quand la réponse ne dit
  /// pas combien il en reste.
  static const maxTries = 3;

  int _attempts = 0;

  void addDigit(String digit) {
    if (!state.canType || !RegExp(r'^\d$').hasMatch(digit)) return;
    // Après un code faux, un nouveau chiffre recommence la saisie.
    final base = state.status == StoreDeliveryStatus.wrongCode
        ? ''
        : state.code;
    if (base.length >= codeLength) return;
    emit(
      state.copyWith(code: base + digit, status: StoreDeliveryStatus.editing),
    );
  }

  void removeDigit() {
    if (!state.canType || state.code.isEmpty) return;
    emit(
      state.copyWith(
        code: state.code.substring(0, state.code.length - 1),
        status: StoreDeliveryStatus.editing,
      ),
    );
  }

  /// Envoie le code, après la feuille de confirmation.
  Future<void> submit() async {
    if (!state.canSubmit) return;
    _attempts++;
    emit(state.copyWith(status: StoreDeliveryStatus.submitting));
    try {
      await _tracking.confirmDelivery(bidId: args.bidId, code: state.code);
      if (isClosed) return;
      _delivered();
    } catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      // Délai dépassé : le back a pu livrer sans que la réponse arrive. Les
      // étapes du colis le disent ; livré, c'est un succès, pas une erreur.
      if (error is TimeoutException && await _deliveredMeanwhile()) {
        if (isClosed) return;
        _delivered();
        return;
      }
      if (isClosed) return;
      _onError(error);
    }
  }

  void _delivered() {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.storeParcelDelivered,
        properties: {'attempt': _attempts},
      ),
    );
    emit(
      state.copyWith(status: StoreDeliveryStatus.delivered, error: () => null),
    );
  }

  /// Étapes relues après un délai dépassé : une étape `ARRIVEE` (remise au
  /// destinataire) dit que la livraison est passée. Lecture en échec : non.
  Future<bool> _deliveredMeanwhile() async {
    try {
      final events = await _tracking.getEvents(args.bidId);
      return events.any((e) => e.stepType == 'ARRIVEE');
    } catch (_) {
      return false;
    }
  }

  void _onError(AppException error) {
    final code = error.code ?? 'unknown';
    switch (code) {
      case 'code-incorrect':
        final remaining = _remainingTries(error);
        _logFailure(code, remaining: remaining);
        emit(
          state.copyWith(
            status: remaining <= 0
                ? StoreDeliveryStatus.blocked
                : StoreDeliveryStatus.wrongCode,
            remainingTries: () => remaining,
            error: () => error,
          ),
        );
      case 'code-blocked' || 'code-expired':
        _logFailure(code, remaining: 0);
        emit(
          state.copyWith(
            status: StoreDeliveryStatus.blocked,
            remainingTries: () => 0,
            error: () => error,
          ),
        );
      default:
        _logFailure(code);
        final offline =
            error is OfflineException ||
            error is TimeoutException ||
            error is NetworkException;
        emit(
          state.copyWith(
            status: offline
                ? StoreDeliveryStatus.offline
                : StoreDeliveryStatus.failure,
            error: () => error,
          ),
        );
    }
  }

  /// Essais restants : extension `remainingAttempts` si le back la donne,
  /// sinon le nombre du message (« 2 tentative(s) restante(s) »), sinon le
  /// décompte local.
  ///
  /// Toujours borné entre 0 et [maxTries] : un chiffre du texte qui n'est
  /// pas un nombre d'essais (« 2026 ») n'affiche jamais « 2026 essais ».
  int _remainingTries(AppException error) {
    final extensions = error is ValidationException ? error.extensions : null;
    final fromBack = extensions?['remainingAttempts'];
    final match = RegExp(r'\d+').firstMatch(error.message);
    final remaining = fromBack is num
        ? fromBack.toInt()
        : match != null
        ? int.tryParse(match.group(0)!) ?? maxTries
        : maxTries - _attempts;
    return remaining.clamp(0, maxTries);
  }

  void _logFailure(String code, {int? remaining}) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.storeDeliveryFailed,
      properties: {'error_code': code, 'remaining': ?remaining},
    ),
  );

  /// « Prévenir par WhatsApp » : l'URL n'est demandée qu'ici, au toucher.
  Future<void> notifyRecipient() async {
    if (!args.canNotifyRecipient || state.notifying) return;
    emit(state.copyWith(notifying: true));
    final outcome = await notifyStoreRecipient(
      tracking: _tracking,
      launcher: _launcher,
      analytics: _analytics,
      storeId: args.storeId,
      bidId: args.bidId,
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        notifying: false,
        notifyOutcome: () => outcome,
        notifyId: state.notifyId + 1,
      ),
    );
  }
}
