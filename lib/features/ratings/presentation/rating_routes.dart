import 'package:dony/core/di/injection.dart';
import 'package:dony/features/ratings/bloc/rating_queue_bloc.dart';
import 'package:dony/features/ratings/presentation/screens/rating_queue_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// File des avis après livraison (« Vos avis à donner »), route absolue hors
/// shell. Paramètres : `focus` (colis dont l'avis passe en tête) et `source`
/// (d'où l'on arrive : `push`, `reminder`, `link`…).
const String kRatingQueueRoute = '/ratings/pending';

/// Source par défaut d'un lien sans `source` (deeplink du back, e-mail).
const String kRatingQueueDefaultSource = 'link';

/// Les sources connues. `source` vient d'une URL (lien profond) et part dans
/// la mesure : toute autre valeur est ramenée à la source par défaut.
const Set<String> _kRatingQueueSources = {
  'scan',
  'push',
  'reminder',
  'app_open',
  'button',
  'received',
  kRatingQueueDefaultSource,
};

String ratingQueueSource(String? raw) =>
    _kRatingQueueSources.contains(raw) ? raw! : kRatingQueueDefaultSource;

/// La route de la file, isolée du routeur pour être montée dans un test. Le
/// [RatingQueueBloc] naît avec l'écran (fabrique GetIt) et l'écran lui demande
/// la file.
GoRoute buildRatingQueueRoute() => GoRoute(
  path: kRatingQueueRoute,
  builder: (context, state) => BlocProvider<RatingQueueBloc>(
    create: (_) => getIt<RatingQueueBloc>(),
    child: RatingQueueScreen(
      focusBidId: state.uri.queryParameters['focus'],
      source: ratingQueueSource(state.uri.queryParameters['source']),
    ),
  ),
);
