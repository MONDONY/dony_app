import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ce que fait « Terminer » sur l'écran de succès d'une livraison scannée.
enum DeliveryRatingTarget {
  /// Pas de notation : la personne qui a scanné n'est pas le voyageur
  /// titulaire de l'annonce (porteur d'une société, magasinier), ou le colis
  /// n'a pas pu être lu.
  none,

  /// La file des avis placée sur le colis.
  queue,

  /// L'ancienne feuille de note (back sans file, colis hors file).
  legacy,
}

class DeliveryRatingState extends Equatable {
  const DeliveryRatingState({this.holder, this.busy = false});

  /// L'utilisateur connecté est le voyageur titulaire de l'annonce ; `null`
  /// tant que le colis n'est pas lu.
  final bool? holder;

  /// « Terminer » attend sa réponse : bouton en chargement, appuis ignorés.
  final bool busy;

  DeliveryRatingState copyWith({bool? holder, bool? busy}) =>
      DeliveryRatingState(
        holder: holder ?? this.holder,
        busy: busy ?? this.busy,
      );

  @override
  List<Object?> get props => [holder, busy];
}

/// Notation proposée après une livraison scannée : seulement au voyageur
/// titulaire de l'annonce (`travelerId` du colis égal à l'utilisateur
/// connecté), jamais au porteur d'une société ni au magasinier qui a scanné
/// pour lui ; le titulaire reçoit alors la demande d'avis par push.
///
/// Le colis est lu dès l'ouverture de l'écran ([prepare], lecture légère par
/// le dépôt existant `GET /bids/{id}`), la file au moment de « Terminer »
/// ([targetFor]) : la demande d'avis n'existe qu'une fois la livraison
/// confirmée.
class DeliveryRatingCubit extends Cubit<DeliveryRatingState> {
  DeliveryRatingCubit(this._bids, this._resolver)
    : super(const DeliveryRatingState());

  final BidRepository _bids;
  final RatingEntryResolver _resolver;

  /// Lecture du colis en cours ou réussie. Un échec n'est pas gardé : le
  /// prochain appui relit le colis.
  Future<bool>? _holder;

  /// Lit le colis une fois pour savoir si [userId] en est le titulaire.
  void prepare({required String bidId, required String? userId}) {
    _holder ??= _lookup(bidId, userId);
  }

  Future<bool> _lookup(String bidId, String? userId) async {
    var holder = false;
    if (userId != null && userId.isNotEmpty) {
      try {
        final bid = await _bids.getBidById(bidId);
        holder = bid.travelerId == userId;
      } catch (_) {
        // Colis illisible : rien n'est proposé cette fois, le push prendra le
        // relais ; l'échec n'est pas gardé en cache.
        _holder = null;
        return false;
      }
    }
    if (!isClosed) emit(state.copyWith(holder: holder));
    return holder;
  }

  /// Ce que fait « Terminer » pour [bidId] ; `null` pour un appui reçu
  /// pendant qu'une réponse est attendue (ignoré).
  Future<DeliveryRatingTarget?> targetFor({
    required String bidId,
    required String? userId,
  }) async {
    if (isClosed || state.busy) return null;
    emit(state.copyWith(busy: true));
    try {
      prepare(bidId: bidId, userId: userId);
      if (!await _holder!) return DeliveryRatingTarget.none;
      return switch (await _resolver.forBid(bidId)) {
        RatingEntry.queue => DeliveryRatingTarget.queue,
        RatingEntry.legacy => DeliveryRatingTarget.legacy,
      };
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }
}
