import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart'
    show kWeightStep, snapWeight;
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Photos de la réception : une au moins, quatre au plus (règle du back,
/// `photoKeys` 1 à 4).
const int kShoppingReceptionMaxPhotos = 4;

/// Poids réel le plus petit proposé : un pas du compteur. Le back accepte
/// 0,1 kg, le compteur avance par [kWeightStep].
const double kShoppingReceptionMinWeightKg = kWeightStep;

/// Poids réel le plus grand : sous la colonne du back (`NUMERIC(6,2)`).
const double kShoppingReceptionMaxWeightKg = 999.5;

/// Case unique d'un achat sans liste d'articles (capture du panier seule).
const String kShoppingReceptionContent = 'content'; // i18n-ignore

/// Longueur du mot laissé à l'expéditeur (règle du back : 500 caractères).
const int kShoppingProblemCommentMax = 500;

/// Poids réel au pas de [kWeightStep], entre le minimum et le maximum.
double shoppingReceptionWeight(double kg) {
  if (!kg.isFinite) return kShoppingReceptionMinWeightKg;
  return snapWeight(
    kg,
  ).clamp(kShoppingReceptionMinWeightKg, kShoppingReceptionMaxWeightKg);
}

/// Photo de réception envoyée : chemin local (vignette) et clé
/// `tracking/{bidId}/…` rendue par le back.
class ShoppingReceptionPhoto {
  const ShoppingReceptionPhoto({required this.localPath, required this.key});

  final String localPath;
  final String key;
}

/// Photo refusée à la lecture (vidéo, fichier illisible) ou dont l'envoi a
/// échoué ([upload]). Un objet neuf à chaque échec : l'écran le montre à
/// chaque fois.
class ShoppingReceptionPhotoError {
  ShoppingReceptionPhotoError({required this.upload});

  final bool upload;
}

/// Saisie de la réception d'un achat en ligne par le voyageur.
class ShoppingReceptionState {
  const ShoppingReceptionState({
    this.photos = const [],
    this.uploadingPath,
    this.weightKg = kShoppingReceptionMinWeightKg,
    this.plannedWeightKg = 0,
    this.weighed = false,
    this.checklist = const [],
    this.checked = const {},
    this.problem = false,
    this.reason,
    this.comment = '',
    this.submitting = false,
    this.result,
    this.error,
  });

  /// Photos envoyées, dans l'ordre d'ajout.
  final List<ShoppingReceptionPhoto> photos;

  /// Photo en cours d'envoi (chemin local), nulle sinon.
  final String? uploadingPath;
  final double weightKg;

  /// Poids prévu du colis, affiché sous le compteur.
  final double plannedWeightKg;

  /// Le voyageur a pesé le colis. Avant : rien n'est affirmé, [weightKg] n'est
  /// que le poids prévu.
  final bool weighed;

  /// Ce qu'il doit cocher en ouvrant le colis : un identifiant par article, ou
  /// [kShoppingReceptionContent] sans liste d'articles.
  final List<String> checklist;
  final Set<String> checked;

  /// « Il y a un problème » touché : motif et mot, au lieu de la vérification.
  final bool problem;
  final ShoppingProblemReason? reason;
  final String comment;
  final bool submitting;

  /// Fiche du colis rendue par le back après la réception.
  final BidModel? result;

  /// `AppException` du back, ou [ShoppingReceptionPhotoError].
  final Object? error;

  List<String> get photoKeys => [for (final p in photos) p.key];

  bool get uploading => uploadingPath != null;

  /// Une saisie est encore possible : ni envoi en cours, ni réception déjà
  /// enregistrée.
  bool get editable => !submitting && result == null;

  bool get canAddPhoto =>
      editable && !uploading && photos.length < kShoppingReceptionMaxPhotos;

  bool get itemsDone => checklist.every(checked.contains);
  bool get photosDone => photos.isNotEmpty && !uploading;

  /// Vérification : tout coché, une photo au moins, colis pesé. Problème : une
  /// photo au moins et un motif.
  bool get canSubmit =>
      editable &&
      photosDone &&
      (problem ? reason != null : itemsDone && weighed);

  ShoppingReceptionState copyWith({
    List<ShoppingReceptionPhoto>? photos,
    String? Function()? uploadingPath,
    double? weightKg,
    double? plannedWeightKg,
    bool? weighed,
    List<String>? checklist,
    Set<String>? checked,
    bool? problem,
    ShoppingProblemReason? Function()? reason,
    String? comment,
    bool? submitting,
    BidModel? Function()? result,
    Object? Function()? error,
  }) => ShoppingReceptionState(
    photos: photos ?? this.photos,
    uploadingPath: uploadingPath != null ? uploadingPath() : this.uploadingPath,
    weightKg: weightKg ?? this.weightKg,
    plannedWeightKg: plannedWeightKg ?? this.plannedWeightKg,
    weighed: weighed ?? this.weighed,
    checklist: checklist ?? this.checklist,
    checked: checked ?? this.checked,
    problem: problem ?? this.problem,
    reason: reason != null ? reason() : this.reason,
    comment: comment ?? this.comment,
    submitting: submitting ?? this.submitting,
    result: result != null ? result() : this.result,
    error: error != null ? error() : this.error,
  );
}

/// Réception d'un achat en ligne par le voyageur
/// (`POST /bids/{id}/shopping/reception`) : une à quatre photos, poids réel
/// au pas de 0,5 kg, conforme ou problème (motif obligatoire, mot facultatif).
///
/// Trois gestes, rien n'est fait d'avance : cocher ce qui est dans le colis,
/// une photo, le peser. Le contenu coché reste sur le téléphone : le back
/// reçoit la conformité, comme avant.
///
/// Le colis est posé une fois par [init] : photos et réception partent
/// pour lui seul. Chaque photo est envoyée dès qu'elle est prise
/// (`uploadReceptionPhoto`, clé `tracking/{bidId}/…`) ; l'envoi de la
/// réception attend la fin des envois. Un second envoi pendant le premier, ou
/// après une réception enregistrée, est ignoré (double tap).
///
/// Un problème se signale sans peser : le poids prévu part alors marqué « pas
/// pesé », et aucun poids réel n'est enregistré.
///
/// Mesures à l'envoi : `shoppingReceptionConfirmed` (conforme),
/// `shoppingReceptionProblem` (avec le motif en énumération) ou
/// `shoppingReceptionFailed` (`error_code`), avec `merchant` (code de
/// boutique, voir [init]), `weight` (seulement s'il a pesé) et `conform`. Jamais ni photo, ni adresse,
/// ni commentaire dans un journal ou une mesure.
class ShoppingReceptionCubit extends Cubit<ShoppingReceptionState> {
  ShoppingReceptionCubit(
    this._repository,
    this._media, {
    AnalyticsService? analytics,
  }) : _analytics = analytics,
       super(const ShoppingReceptionState());

  final ShoppingRepository _repository;
  final DonyMediaService _media;
  final AnalyticsService? _analytics;

  String _bidId = '';
  String? _merchant;
  bool _picking = false;

  /// Colis [bidId], poids prévu [plannedWeightKg] : le compteur partira de ce
  /// poids, au pas de 0,5 kg, 0,5 kg au moins. [itemIds] : articles à cocher.
  /// [merchant] : code de boutique à mesurer (`shoppingMerchantAnalyticsCode`),
  /// nul pour une boutique libre.
  void init(
    double plannedWeightKg, {
    required String bidId,
    List<String> itemIds = const [],
    String? merchant,
  }) {
    _bidId = bidId;
    _merchant = merchant;
    emit(
      state.copyWith(
        plannedWeightKg: plannedWeightKg,
        weightKg: shoppingReceptionWeight(plannedWeightKg),
        checklist: itemIds.isEmpty
            ? const [kShoppingReceptionContent]
            : itemIds,
      ),
    );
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
            error: () => ShoppingReceptionPhotoError(upload: false),
          ),
        );
      }
      return;
    } finally {
      _picking = false;
    }
    if (!state.canAddPhoto) return;
    emit(state.copyWith(uploadingPath: () => path, error: () => null));
    try {
      final key = await _repository.uploadReceptionPhoto(_bidId, path);
      if (isClosed) return;
      emit(
        state.copyWith(
          photos: [
            ...state.photos,
            ShoppingReceptionPhoto(localPath: path, key: key),
          ],
          uploadingPath: () => null,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          uploadingPath: () => null,
          error: () => ShoppingReceptionPhotoError(upload: true),
        ),
      );
    }
  }

  void removePhoto(int index) {
    if (!state.editable || index < 0 || index >= state.photos.length) return;
    emit(state.copyWith(photos: [...state.photos]..removeAt(index)));
  }

  /// Poids réel, ramené au pas de 0,5 kg et à 0,5 kg au moins : le colis est
  /// pesé.
  void setWeight(double kg) {
    if (!state.editable) return;
    emit(state.copyWith(weightKg: shoppingReceptionWeight(kg), weighed: true));
  }

  /// « Il y a un problème », ou retour à la vérification. La saisie reste.
  void setProblem({required bool problem}) {
    if (!state.editable) return;
    emit(state.copyWith(problem: problem));
  }

  void setReason(ShoppingProblemReason reason) {
    if (!state.editable) return;
    emit(state.copyWith(reason: () => reason));
  }

  void setComment(String comment) {
    if (!state.editable) return;
    emit(state.copyWith(comment: comment));
  }

  /// Coche ou décoche ce qui est dans le colis.
  void toggle(String id) {
    if (!state.editable) return;
    final checked = {...state.checked};
    if (!checked.remove(id)) checked.add(id);
    emit(state.copyWith(checked: checked));
  }

  /// Envoie la réception du colis posé par [init]. Conforme : ni motif ni
  /// commentaire. Non conforme : motif et mot (sans espaces de bord, 500
  /// caractères au plus, absent s'il est vide).
  Future<void> submit() async {
    if (!state.canSubmit) return;
    final conform = !state.problem;
    final comment = state.comment.trim();
    final input = ShoppingReceptionInput(
      photoKeys: state.photoKeys,
      weightKg: state.weightKg,
      conform: conform,
      weighed: state.weighed,
      problemReason: conform ? null : state.reason,
      problemComment: conform || comment.isEmpty
          ? null
          : comment.substring(
              0,
              math.min(comment.length, kShoppingProblemCommentMax),
            ),
    );
    emit(state.copyWith(submitting: true, error: () => null));
    try {
      final bid = await _repository.confirmReception(_bidId, input);
      if (isClosed) return;
      emit(state.copyWith(submitting: false, result: () => bid));
      unawaited(
        _analytics?.logEvent(
          conform
              ? AnalyticsEvents.shoppingReceptionConfirmed
              : AnalyticsEvents.shoppingReceptionProblem,
          properties: shoppingEventProperties(
            merchant: _merchant,
            weight: state.weighed ? input.weightKg : null,
            conform: conform,
            reason: input.problemReason,
          ),
        ),
      );
    } catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      emit(state.copyWith(submitting: false, error: () => error));
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.shoppingReceptionFailed,
          properties: shoppingEventProperties(
            merchant: _merchant,
            conform: conform,
            errorCode: error.code ?? 'unknown',
          ),
        ),
      );
    }
  }
}
