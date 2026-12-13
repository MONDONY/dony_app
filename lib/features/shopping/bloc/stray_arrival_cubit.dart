import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Photos du carton : de 0 à 4 (règle du back, `photoKeys` 0 à 4).
const int kStrayMaxPhotos = 4;

/// Longueur du commentaire (règle du back : 500 caractères).
const int kStrayCommentMax = 500;

/// Codes 409 qui disent que la fiche a changé : le carton est déjà déclaré,
/// ou ne peut plus l'être. La fiche est relue, sans message bloquant.
const _staleCodes = {
  'shopping-stray-already-declared',
  'shopping-stray-not-allowed',
};

enum StrayArrivalPhase { idle, submitting, done, failure }

/// Photo refusée à la lecture (vidéo, fichier illisible) ou dont l'envoi a
/// échoué ([upload]). Un objet neuf à chaque échec : l'écran le montre à
/// chaque fois.
class StrayArrivalPhotoError {
  StrayArrivalPhotoError({required this.upload});

  final bool upload;
}

/// Photo du carton envoyée : chemin local (vignette) et clé
/// `tracking/{bidId}/…` rendue par le back.
class StrayArrivalPhoto {
  const StrayArrivalPhoto({required this.localPath, required this.key});

  final String localPath;
  final String key;
}

/// Déclaration d'un carton arrivé chez le voyageur après l'annulation.
class StrayArrivalState {
  const StrayArrivalState({
    this.phase = StrayArrivalPhase.idle,
    this.photos = const [],
    this.uploadingPath,
    this.comment = '',
    this.bid,
    this.error,
    this.photoError,
  });

  final StrayArrivalPhase phase;

  /// Photos envoyées, dans l'ordre d'ajout (0 à [kStrayMaxPhotos]).
  final List<StrayArrivalPhoto> photos;

  /// Photo en cours d'envoi (chemin local), nulle sinon.
  final String? uploadingPath;
  final String comment;

  /// Fiche rendue par le back une fois le carton déclaré.
  final BidModel? bid;

  /// Refus du back ou panne, en phase [StrayArrivalPhase.failure].
  final AppException? error;
  final StrayArrivalPhotoError? photoError;

  bool get uploading => uploadingPath != null;

  /// Le back dit que la fiche a changé (déjà déclaré, plus déclarable).
  bool get isStale => _staleCodes.contains(error?.code);

  bool get _editable =>
      phase == StrayArrivalPhase.idle || phase == StrayArrivalPhase.failure;

  bool get canAddPhoto =>
      _editable && !uploading && photos.length < kStrayMaxPhotos;

  /// Photos et commentaire sont facultatifs : seul un envoi de photo en cours
  /// ou une déclaration déjà partie retient « Déclarer ». Une fiche périmée
  /// n'a plus rien à envoyer.
  bool get canSubmit => _editable && !uploading && !isStale;

  StrayArrivalState copyWith({
    StrayArrivalPhase? phase,
    List<StrayArrivalPhoto>? photos,
    String? Function()? uploadingPath,
    String? comment,
    BidModel? Function()? bid,
    AppException? Function()? error,
    StrayArrivalPhotoError? Function()? photoError,
  }) => StrayArrivalState(
    phase: phase ?? this.phase,
    photos: photos ?? this.photos,
    uploadingPath: uploadingPath != null ? uploadingPath() : this.uploadingPath,
    comment: comment ?? this.comment,
    bid: bid != null ? bid() : this.bid,
    error: error != null ? error() : this.error,
    photoError: photoError != null ? photoError() : this.photoError,
  );
}

/// « J'ai reçu le carton » (`POST /bids/{id}/shopping/stray-arrival`) : de 0
/// à 4 photos et un commentaire, tous facultatifs. Chaque photo est envoyée
/// dès qu'elle est prise (`uploadReceptionPhoto`, clé `tracking/{bidId}/…`).
/// Un second envoi pendant le premier, ou après la déclaration, est ignoré.
///
/// Mesure `shoppingStrayDeclared` au succès, `shoppingStrayFailed` (avec
/// `error_code`) à tout refus du back ou panne de la déclaration, avec le
/// seul `merchant` : ni photo, ni commentaire, ni adresse, ni message
/// d'erreur ne partent aux analytics ou dans un journal.
class StrayArrivalCubit extends Cubit<StrayArrivalState> {
  StrayArrivalCubit(
    this._repository,
    this._media, {
    AnalyticsService? analytics,
  }) : _analytics = analytics,
       super(const StrayArrivalState());

  final ShoppingRepository _repository;
  final DonyMediaService _media;
  final AnalyticsService? _analytics;

  String _bidId = '';
  String? _merchant;
  bool _picking = false;

  /// Colis [bidId] ; [merchant] est le code de boutique à mesurer (voir
  /// `shoppingMerchantAnalyticsCode`), nul pour une boutique libre.
  void init(String bidId, {String? merchant}) {
    _bidId = bidId;
    _merchant = merchant;
  }

  /// Prend ou choisit une photo puis l'envoie. Rien au-delà de quatre, ni
  /// pendant un envoi.
  Future<void> addPhoto(ImageSource source) async {
    if (_picking || !state.canAddPhoto) return;
    _picking = true;
    final String path;
    try {
      final file = await _media.pick(source: source);
      if (file == null || isClosed) return;
      path = file.path;
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            photoError: () => StrayArrivalPhotoError(upload: false),
          ),
        );
      }
      return;
    } finally {
      _picking = false;
    }
    if (!state.canAddPhoto) return;
    emit(state.copyWith(uploadingPath: () => path, photoError: () => null));
    try {
      final key = await _repository.uploadReceptionPhoto(_bidId, path);
      if (isClosed) return;
      emit(
        state.copyWith(
          photos: [
            ...state.photos,
            StrayArrivalPhoto(localPath: path, key: key),
          ],
          uploadingPath: () => null,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          uploadingPath: () => null,
          photoError: () => StrayArrivalPhotoError(upload: true),
        ),
      );
    }
  }

  void removePhoto(int index) {
    if (!state._editable || index < 0 || index >= state.photos.length) return;
    emit(state.copyWith(photos: [...state.photos]..removeAt(index)));
  }

  void setComment(String comment) {
    if (!state._editable) return;
    emit(state.copyWith(comment: comment));
  }

  /// Déclare le carton. Commentaire sans espaces de bord, 500 caractères au
  /// plus, absent s'il est vide.
  Future<void> submit() async {
    if (!state.canSubmit) return;
    final comment = state.comment.trim();
    // L'erreur d'une photo ratée ne survit pas à la déclaration : son message
    // ne doit jamais passer pour celui de la déclaration.
    emit(
      state.copyWith(
        phase: StrayArrivalPhase.submitting,
        error: () => null,
        photoError: () => null,
      ),
    );
    try {
      final bid = await _repository.declareStray(
        _bidId,
        [for (final p in state.photos) p.key],
        comment.isEmpty
            ? null
            : comment.substring(0, math.min(comment.length, kStrayCommentMax)),
      );
      if (isClosed) return;
      emit(state.copyWith(phase: StrayArrivalPhase.done, bid: () => bid));
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.shoppingStrayDeclared,
          properties: shoppingEventProperties(merchant: _merchant),
        ),
      );
    } catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      emit(
        state.copyWith(phase: StrayArrivalPhase.failure, error: () => error),
      );
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.shoppingStrayFailed,
          properties: shoppingEventProperties(
            merchant: _merchant,
            errorCode: error.code ?? 'unknown',
          ),
        ),
      );
    }
  }
}
