import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RatingEntryState extends Equatable {
  const RatingEntryState({this.busyBidIds = const {}});

  /// Colis dont le bouton « Noter » attend la lecture de la file.
  final Set<String> busyBidIds;

  @override
  List<Object?> get props => [busyBidIds];
}

/// Boutons « Noter » (singleton) : lit la file une fois par appui et verrouille
/// le colis pendant la lecture, pour qu'un double appui n'ouvre pas deux fois
/// la file ou la feuille. Les boutons montrent le chargement d'après
/// [RatingEntryState.busyBidIds].
class RatingEntryCubit extends Cubit<RatingEntryState> {
  RatingEntryCubit(this._resolver) : super(const RatingEntryState());

  final RatingEntryResolver _resolver;

  bool isBusy(String bidId) => state.busyBidIds.contains(bidId);

  /// La destination du bouton pour [bidId], ou `null` si une lecture est déjà
  /// en cours pour ce colis (appui ignoré).
  Future<RatingEntry?> resolve(String bidId) async {
    if (isBusy(bidId)) return null;
    emit(RatingEntryState(busyBidIds: {...state.busyBidIds, bidId}));
    try {
      return await _resolver.forBid(bidId);
    } finally {
      if (!isClosed) {
        emit(
          RatingEntryState(busyBidIds: {...state.busyBidIds}..remove(bidId)),
        );
      }
    }
  }
}
