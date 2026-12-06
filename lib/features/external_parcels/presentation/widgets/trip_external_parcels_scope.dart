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
/// présentée ici, une fois, même après une lecture en échec ; un échec de
/// lecture reste silencieux (le cubit ne change pas `errorVersion`), la liste
/// des colis Yadony s'affiche sans.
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
          current.errorVersion != previous.errorVersion,
      listener: (context, state) => ErrorPresenter.show(context, state.error),
      builder: (context, state) => builder(context, state, cubit),
    );
  }
}

/// Charge les colis hors Yadony d'un trajet quand son détail dit que la
/// fonction est allumée ([tripExternalParcelsOn]) : à la première fiche, puis
/// quand `externalParcelCount` ou `externalParcelKg` change d'une fiche à la
/// suivante. Jamais sur l'égalité entre ce compteur et la longueur de la
/// liste : le compteur exclut les colis annulés, la liste les contient. Les
/// retours de la liste des colis et du formulaire relisent à part
/// (`openTripParcelsList`, `openTripAddExternalParcel`). Fonction éteinte :
/// rien n'est demandé. 404 ([TripExternalParcelsStatus.unavailable]) : on
/// n'insiste pas.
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
  /// Compteurs de la dernière fiche vue (fonction allumée), `null` avant la
  /// première.
  ({int? count, double? kg})? _seen;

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
    final previous = _seen;
    final current = (
      count: trip.externalParcelCount,
      kg: trip.externalParcelKg,
    );
    _seen = current;
    final changed = previous != null && previous != current;
    final status = cubit.state.status;
    final shouldLoad =
        status == TripExternalParcelsStatus.idle ||
        status == TripExternalParcelsStatus.failure ||
        changed;
    if (shouldLoad) cubit.load(widget.announcementId);
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<AnnouncementBloc, AnnouncementState>(
        listener: (_, state) => _check(state),
        child: widget.child,
      );
}
