import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:equatable/equatable.dart';

/// Moments du contrat où l'app sait ouvrir la roue.
abstract final class WheelMomentName {
  static const appOpen = 'APP_OPEN';
  static const parcelAccepted = 'PARCEL_ACCEPTED';
  static const deliveryConfirmed = 'DELIVERY_CONFIRMED';
  static const kycVerified = 'KYC_VERIFIED';
  static const tripPublished = 'TRIP_PUBLISHED';
  static const requestPublished = 'REQUEST_PUBLISHED';
  static const searchNoTripResults = 'SEARCH_NO_TRIP_RESULTS';

  static const signals = {
    parcelAccepted,
    deliveryConfirmed,
    kycVerified,
    tripPublished,
    requestPublished,
    searchNoTripResults,
  };

  /// Le serveur vient peut-être d'accorder des chances : elles peuvent arriver
  /// un instant après l'écran.
  static const granting = {parcelAccepted, deliveryConfirmed, kycVerified};
}

/// Ce que la fenêtre de la roue montre à un moment : une roue à tourner, ou
/// l'objectif qui l'ouvrira.
sealed class WheelOffer extends Equatable {
  const WheelOffer(this.moment);

  final WheelMoment moment;
}

final class WheelPlayOffer extends WheelOffer {
  const WheelPlayOffer(super.moment, this.kind, this.wheel);

  final WheelKind kind;
  final Wheel wheel;

  @override
  List<Object?> get props => [moment, kind, wheel];
}

final class WheelObjectiveOffer extends WheelOffer {
  const WheelObjectiveOffer(super.moment, this.objective);

  final WheelObjective objective;

  @override
  List<Object?> get props => [moment, objective];
}

/// Fenêtre à ouvrir pour [name] dans l'état [overview], `null` si le serveur
/// ne la demande pas, si une limite est atteinte, ou s'il n'y a ni chance ni
/// objectif.
WheelOffer? wheelOfferFor(WheelsOverview? overview, String name) {
  if (overview == null || !overview.modalAllowed) return null;
  final moment = overview.moments.where((m) => m.moment == name).firstOrNull;
  switch (moment?.content) {
    case 'NORMAL' when overview.normal.isReady:
      return WheelPlayOffer(moment!, WheelKind.normal, overview.normal);
    case 'GOLD' when overview.gold.isReady:
      return WheelPlayOffer(moment!, WheelKind.gold, overview.gold);
    case 'OBJECTIVE':
      // Plafond du mois, majorité à confirmer, roue fermée : une chance de
      // plus ne se jouerait pas.
      final status = overview.normal.status;
      if (status != WheelStatus.ready && status != WheelStatus.waiting) {
        return null;
      }
      final type = name == WheelMomentName.tripPublished
          ? WheelObjectiveType.tripFirstParcel
          : WheelObjectiveType.parcelSent;
      final objective = overview.normal.objectives
          .where((o) => o.type == type && !o.done && o.chances > 0)
          .firstOrNull;
      return objective == null ? null : WheelObjectiveOffer(moment!, objective);
    default:
      return null;
  }
}
