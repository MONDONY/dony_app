import 'package:dony/features/rewards/data/models/wheel.dart';

const String kWheelRoute = '/profile/wheel';
const String kWheelRulesRoute = '/profile/wheel/rules';
const String kRewardsRoute = '/profile/rewards';

/// Paramètre `?kind=normal|gold` des deux écrans de la roue.
const String kWheelKindParam = 'kind';

String wheelLocation(WheelKind kind) =>
    '$kWheelRoute?$kWheelKindParam=${kind.wire}';

String wheelRulesLocation(WheelKind kind) =>
    '$kWheelRulesRoute?$kWheelKindParam=${kind.wire}';
