import 'package:dony/core/di/injection.dart';
import 'package:dony/features/ratings/bloc/rating_entry_cubit.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/features/ratings/presentation/rating_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Source de la file ouverte par un bouton « Noter » existant.
const String kRatingQueueButtonSource = 'button';

/// Route de la file des avis placée sur [bidId], avec sa [source].
String ratingQueueLocation({String? focusBidId, required String source}) => Uri(
  path: kRatingQueueRoute,
  queryParameters: {'focus': ?focusBidId, 'source': source},
).toString();

RatingEntryResolver? _appResolver() => getIt.isRegistered<RatingEntryResolver>()
    ? getIt<RatingEntryResolver>()
    : null;

RatingEntryCubit? _appEntryCubit() =>
    getIt.isRegistered<RatingEntryCubit>() ? getIt<RatingEntryCubit>() : null;

/// Construit un bouton « Noter » d'après la lecture en cours pour [bidId] :
/// `busy` vrai pendant que la file est lue (bouton en chargement).
class RatingEntryBusyBuilder extends StatelessWidget {
  const RatingEntryBusyBuilder({
    super.key,
    required this.bidId,
    required this.builder,
  });

  final String? bidId;
  final Widget Function(BuildContext context, bool busy) builder;

  @override
  Widget build(BuildContext context) {
    final cubit = _appEntryCubit();
    final id = bidId;
    if (cubit == null || id == null) return builder(context, false);
    return BlocBuilder<RatingEntryCubit, RatingEntryState>(
      bloc: cubit,
      buildWhen: (a, b) =>
          a.busyBidIds.contains(id) != b.busyBidIds.contains(id),
      builder: (context, state) =>
          builder(context, state.busyBidIds.contains(id)),
    );
  }
}

/// Bouton « Noter » d'un colis : la file des avis placée sur [bidId] quand
/// une demande d'avis le contient, sinon [legacy] (ancienne feuille : colis
/// retourné, absence, back sans file, file illisible).
Future<void> openRatingForBid(
  BuildContext context, {
  required String bidId,
  required Future<void> Function() legacy,
  String source = kRatingQueueButtonSource,
}) async {
  final router = GoRouter.maybeOf(context);
  final cubit = _appEntryCubit();
  final RatingEntry? entry;
  if (router == null || cubit == null) {
    entry = RatingEntry.legacy;
  } else {
    // Un second appui pendant la lecture est ignoré (verrou par colis).
    entry = await cubit.resolve(bidId);
  }
  if (entry == null || !context.mounted) return;
  switch (entry) {
    case RatingEntry.queue:
      await router!.push<void>(
        ratingQueueLocation(focusBidId: bidId, source: source),
      );
    case RatingEntry.legacy:
      await legacy();
  }
}

/// « Reçu » de l'expéditeur sur une livraison déclarée : la file des avis
/// placée sur [bidId] (source `received`), si le back sert la file. Rien sur
/// un back ancien : l'ancien chemin propose la note au retour dans l'app.
Future<void> openRatingQueueAfterReceived(
  void Function(String location) push,
  String bidId,
) async {
  final resolver = _appResolver();
  if (resolver == null || !await resolver.queueAvailable()) return;
  push(ratingQueueLocation(focusBidId: bidId, source: 'received'));
}
