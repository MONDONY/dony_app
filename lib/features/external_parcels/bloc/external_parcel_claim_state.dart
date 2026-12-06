part of 'external_parcel_claim_cubit.dart';

/// Où en est le rattachement d'un colis hors Yadony au compte.
enum ExternalParcelClaimStatus {
  /// Rien à proposer.
  idle,

  /// Le numéro saisi n'est pas un colis Yadony : « Ajouter à mes colis » est
  /// proposé. Rien du colis n'est connu ni montré à ce stade.
  offered,
  claiming,

  /// Rattaché : le colis (de [ExternalParcelClaimState.parcel]) est dans Mes
  /// colis.
  claimed,

  /// 403 `external-parcel-not-yours` : tous les refus du serveur se
  /// ressemblent, il ne dit jamais si le numéro existe.
  notYours,

  /// 429 : trop d'essais.
  tooMany,

  /// 404 : fonction éteinte côté serveur (`feature-disabled`) ou back sans le
  /// lot. Jamais une erreur affichée : l'écran garde son message d'avant.
  unavailable,

  /// Autre panne (hors ligne, serveur) : [ExternalParcelClaimState.error].
  failure,
}

/// D'où vient le rattachement, pour la mesure (`external_parcel_claimed`).
enum ExternalParcelClaimVia {
  /// Numéro saisi dans Suivi.
  number('number'),

  /// Lien de suivi reçu par le destinataire ou l'expéditeur.
  link('link');

  const ExternalParcelClaimVia(this.analyticsName);

  final String analyticsName;
}

class ExternalParcelClaimState extends Equatable {
  const ExternalParcelClaimState({
    this.status = ExternalParcelClaimStatus.idle,
    this.number,
    this.via = ExternalParcelClaimVia.number,
    this.parcel,
    this.error,
  });

  final ExternalParcelClaimStatus status;

  /// Numéro saisi (rattachement par numéro). Jamais mesuré.
  final String? number;
  final ExternalParcelClaimVia via;

  /// Colis rattaché (état [ExternalParcelClaimStatus.claimed]).
  final MyExternalParcel? parcel;

  /// Panne (état [ExternalParcelClaimStatus.failure]).
  final AppException? error;

  @override
  List<Object?> get props => [status, number, via, parcel, error];
}
