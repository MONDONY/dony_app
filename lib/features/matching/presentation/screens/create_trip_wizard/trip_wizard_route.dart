import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';

/// Création simple d'un trajet : seule ouverture de `/trips/create` concernée
/// par le test A/B du parcours en étapes. Jamais la modification d'un trajet,
/// ni un trajet verrouillé, ni la négociation d'une demande. Un modèle, un
/// brouillon repris ou le passage par la vérification d'identité restent
/// compatibles.
bool isSimpleTripCreation(CreateTripArgs? args) =>
    args == null ||
    (args.announcement == null &&
        args.lockContext == null &&
        !args.lockCorridorAndDate &&
        args.negotiationBloc == null);

/// `/trips/create` ouvre le parcours en étapes : variante `test`
/// ([useWizard]) et création simple ([isSimpleTripCreation]).
bool shouldUseTripWizard(CreateTripArgs? args, {required bool useWizard}) =>
    useWizard && isSimpleTripCreation(args);
