import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/presentation/utils/trip_external_parcels.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/live_trip.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Suit les colis hors Yadony du trajet pour [builder] : l'état du
/// [TripExternalParcelsCubit] au-dessus de [context] et ce cubit lui-même (pour
/// les gestes). Sans cubit (fonction éteinte, écran qui ne le fournit pas) :
/// l'état de départ, vide, et `null` : l'écran garde son rendu d'avant.
///
/// L'erreur d'un geste (« J'ai livré » refusé, colis déjà avancé) est
/// présentée ici, une fois ; un échec de lecture reste silencieux, la liste des
/// colis Yadony s'affiche sans.
class TripExternalParcelsBuilder extends StatelessWidget {
  const TripExternalParcelsBuilder({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    TripExternalParcelsState state,
    TripExternalParcelsCubit? cubit,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    final cubit = maybeRead<TripExternalParcelsCubit>(context);
    if (cubit == null) {
      return builder(context, const TripExternalParcelsState(), null);
    }
    return BlocConsumer<TripExternalParcelsCubit, TripExternalParcelsState>(
      bloc: cubit,
      listenWhen: (previous, current) =>
          current.error != null &&
          current.errorVersion != previous.errorVersion &&
          current.status != TripExternalParcelsStatus.failure,
      listener: (context, state) => ErrorPresenter.show(context, state.error),
      builder: (context, state) => builder(context, state, cubit),
    );
  }
}

/// Charge les colis hors Yadony d'un trajet quand son détail dit que la
/// fonction est allumée ([tripExternalParcelsOn]) : à la première lecture du
/// détail, puis à chaque relecture où le compteur ne correspond plus à la liste
/// (colis ajouté depuis le formulaire). Fonction éteinte : rien n'est demandé.
/// 404 ([TripExternalParcelsStatus.unavailable]) : on n'insiste pas.
///
/// Se place sous le `AnnouncementBloc` et le [TripExternalParcelsCubit] de
/// l'écran du trajet.
class TripExternalParcelsLoader extends StatefulWidget {
  const TripExternalParcelsLoader({
    super.key,
    required this.announcementId,
    required this.child,
  });

  final String announcementId;
  final Widget child;

  @override
  State<TripExternalParcelsLoader> createState() =>
      _TripExternalParcelsLoaderState();
}

class _TripExternalParcelsLoaderState extends State<TripExternalParcelsLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = maybeRead<AnnouncementBloc>(context);
      if (bloc != null) _check(bloc.state);
    });
  }

  void _check(AnnouncementState state) {
    final trip = tripAnnouncementIn(state, widget.announcementId);
    if (trip == null || !tripExternalParcelsOn(trip)) return;
    final cubit = maybeRead<TripExternalParcelsCubit>(context);
    if (cubit == null) return;
    final s = cubit.state;
    final stale =
        s.status == TripExternalParcelsStatus.loaded &&
        s.parcels.length != trip.externalParcelCount;
    final shouldLoad =
        s.status == TripExternalParcelsStatus.idle ||
        s.status == TripExternalParcelsStatus.failure ||
        stale;
    if (shouldLoad) cubit.load(widget.announcementId);
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<AnnouncementBloc, AnnouncementState>(
        listener: (_, state) => _check(state),
        child: widget.child,
      );
}
