import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/presentation/utils/trip_external_parcels.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/live_trip.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_bid_answer.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_todo.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_todo_tiles.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/tracking/bloc/trip_depart_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Blocs de l'écran du trajet dont dépend « À traiter » :
/// trajet relu, colis du trajet, compte de paiement par carte, « Je pars ».
/// Chacun peut manquer (tests, écran sans ce bloc) : la valeur de départ
/// tient alors lieu de donnée.
class TripTodoBlocs {
  const TripTodoBlocs({
    required this.announcement,
    required this.bids,
    required this.stripe,
    required this.depart,
    this.externalParcels,
  });

  /// Les blocs fournis au-dessus de [context] (`maybeRead`).
  factory TripTodoBlocs.of(BuildContext context) => TripTodoBlocs(
    announcement: maybeRead<AnnouncementBloc>(context),
    bids: maybeRead<BidBloc>(context),
    stripe: maybeRead<StripeAccountBloc>(context),
    depart: maybeRead<TripDepartCubit>(context),
    externalParcels: maybeRead<TripExternalParcelsCubit>(context),
  );

  final AnnouncementBloc? announcement;
  final BidBloc? bids;
  final StripeAccountBloc? stripe;
  final TripDepartCubit? depart;

  /// Colis hors Yadony du trajet, fourni quand l'écran le porte (fonction
  /// allumée). Absent : aucun colis hors Yadony à bord.
  final TripExternalParcelsCubit? externalParcels;

  /// Repose ces blocs au-dessus de [content], le contenu d'un sheet ouvert sur
  /// le navigateur racine (`wrapper` de `DonyBottomSheet.show`). Tout sheet qui
  /// utilise [TripTodoLive] passe par ici : un bloc suivi mais pas reposé
  /// empêche le sheet de se construire.
  Widget provide(Widget content) {
    final providers = [
      if (announcement case final b?)
        BlocProvider<AnnouncementBloc>.value(value: b),
      if (bids case final b?) BlocProvider<BidBloc>.value(value: b),
      if (stripe case final b?) BlocProvider<StripeAccountBloc>.value(value: b),
      if (depart case final b?) BlocProvider<TripDepartCubit>.value(value: b),
      if (externalParcels case final b?)
        BlocProvider<TripExternalParcelsCubit>.value(value: b),
    ];
    return providers.isEmpty
        ? content
        : MultiBlocProvider(providers: providers, child: content);
  }
}

/// Dernières données connues de « À traiter » du trajet.
class TripTodoLiveData {
  const TripTodoLiveData({
    required this.trip,
    required this.bids,
    required this.departed,
    required this.stripe,
    this.externalOnBoard = 0,
  });

  /// Dernier trajet relu par l'écran, à défaut celui de départ.
  final AnnouncementModel trip;

  /// Derniers colis chargés (`BidListLoaded`), `null` tant que la liste n'a
  /// jamais répondu. Un rechargement (`BidLoading`, erreur) garde la
  /// dernière liste : les demandes ne retombent pas sur `pendingBidCount`,
  /// que le détail ne sert pas.
  final List<BidModel>? bids;
  final bool departed;
  final StripeAccountState stripe;

  /// Colis hors Yadony à bord du trajet (`withTraveler`), derniers connus du
  /// [TripExternalParcelsCubit] ; 0 sans le cubit (fonction éteinte), tant
  /// que sa liste n'a pas répondu, ou sur un back qui ne la sert pas.
  final int externalOnBoard;

  bool get cardReady => tripCardPaymentsReady(stripe);

  /// File « À traiter » de ces données ([tripTodoFor]) à l'heure de
  /// [tripTodoNow], sans les demandes que le voyageur vient de traiter
  /// depuis l'écran ([answered], [tripBidsAfterAnswers]). Source unique de
  /// la section, du pied, de la pastille du billet, de la ligne Colis et des
  /// sheets.
  List<TripTodoItem> todo({Set<String> answered = const {}}) => tripTodoFor(
    trip: trip,
    bids: tripBidsAfterAnswers(bids, answered),
    isOwner: true,
    now: tripTodoNow(),
    departed: departed,
    stripe: stripe,
    externalOnBoard: externalOnBoard,
  );
}

/// Rend [builder] avec les dernières données connues des tuiles « À
/// traiter » de [trip]. Chaque bloc présent dans [blocs] est suivi, et seuls
/// ses états porteurs de données reconstruisent : un chargement ou une
/// erreur garde les dernières valeurs, l'écran et ses sheets ne clignotent
/// pas. Un bloc absent laisse la valeur de départ.
///
/// La section « À traiter » de l'écran et les sheets de ses tuiles s'en
/// servent tous deux : une tuile affichée et son sheet voient exactement les
/// mêmes données (le sheet ne se referme pas seul à l'ouverture).
class TripTodoLive extends StatelessWidget {
  const TripTodoLive({
    super.key,
    required this.trip,
    required this.blocs,
    this.initialBids,
    required this.builder,
  });

  /// Trajet de départ, remplacé par le dernier relu par l'écran (même id).
  final AnnouncementModel trip;
  final TripTodoBlocs blocs;

  /// Derniers colis connus de l'appelant, tant que le `BidBloc` n'en porte
  /// pas : un sheet ouvert pendant un rechargement de l'écran part des
  /// colis de la tuile touchée au lieu de retomber sur `pendingBidCount`.
  final List<BidModel>? initialBids;
  final Widget Function(BuildContext context, TripTodoLiveData live) builder;

  @override
  Widget build(BuildContext context) {
    return followBloc<AnnouncementBloc, AnnouncementState, AnnouncementModel>(
      present: blocs.announcement != null,
      select: (s) => tripAnnouncementIn(s, trip.id),
      builder: (context, current) =>
          followBloc<BidBloc, BidState, List<BidModel>>(
            present: blocs.bids != null,
            select: (s) => s is BidListLoaded ? s.bids : null,
            builder: (context, bids) =>
                followBloc<
                  StripeAccountBloc,
                  StripeAccountState,
                  StripeAccountState
                >(
                  present: blocs.stripe != null,
                  // Chargement ou erreur : le dernier statut connu reste.
                  select: (s) => s is StripeAccountReady ? s : null,
                  builder: (context, stripe) =>
                      followBloc<TripDepartCubit, TripDepartState, bool>(
                        present: blocs.depart != null,
                        select: (s) => s.departed,
                        builder: (context, departed) =>
                            followBloc<
                              TripExternalParcelsCubit,
                              TripExternalParcelsState,
                              int
                            >(
                              present: blocs.externalParcels != null,
                              // Liste connue (ou qui ne viendra pas) : une
                              // relecture ou un échec garde le dernier compte.
                              select: (s) => s.settled
                                  ? tripExternalOnBoardCount(s.parcels)
                                  : null,
                              builder: (context, externalOnBoard) => builder(
                                context,
                                TripTodoLiveData(
                                  trip: current ?? trip,
                                  bids: bids ?? initialBids,
                                  departed: departed ?? false,
                                  stripe:
                                      stripe ?? const StripeAccountInitial(),
                                  externalOnBoard: externalOnBoard ?? 0,
                                ),
                              ),
                            ),
                      ),
                ),
          ),
    );
  }
}
