import 'package:dony/features/external_parcels/bloc/external_parcel_form_cubit.dart'
    show kExternalParcelMinKg;
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';

/// Statuts d'un trajet où le voyageur peut enregistrer un colis hors Yadony
/// (le back accepte la création sur ces trois-là seulement).
const _externalParcelStatuses = {'ACTIVE', 'FULL', 'IN_PROGRESS'};

/// Le statut [tripStatus] du trajet laisse-t-il enregistrer un colis hors
/// Yadony ?
bool externalParcelTripOpen(String tripStatus) =>
    _externalParcelStatuses.contains(tripStatus);

/// La fonction « colis hors Yadony » est-elle allumée pour ce lecteur ? Le back
/// ne sert `externalParcelCount` qu'à l'équipe du trajet et drapeau allumé : le
/// champ absent est le signal « fonction éteinte », `0` est « allumée, aucun
/// colis ».
bool tripExternalParcelsOn(AnnouncementModel trip) =>
    trip.externalParcelCount != null;

/// Le voyageur peut-il ajouter un colis hors Yadony à [trip] ?
///
/// Fonction allumée ([tripExternalParcelsOn]), trajet ACTIVE, FULL ou
/// IN_PROGRESS, pas un trajet dédié (capacité réservée à une négociation,
/// [AnnouncementModel.isDedicated]), et, pour un trajet au kilo, au moins de
/// quoi loger le plus petit colis ([kExternalParcelMinKg]) : le poids d'un
/// colis ne peut pas dépasser [AnnouncementModel.availableKg] (déjà net des
/// colis hors Yadony), le back répondrait 422 `weight-exceeds-capacity` à
/// tout essai. Un trajet en capacité libre (`KG_FREE`, [AnnouncementModel.isKgFree])
/// n'a pas de limite : il reste permis.
///
/// L'app ne lit aucun champ de volume (trajet au m³) : ce cas n'est pas
/// filtré ici, le back le refuse (422 `external-parcel-trip-not-eligible`),
/// erreur affichée par le formulaire.
bool canAddExternalParcel(AnnouncementModel trip) =>
    tripExternalParcelsOn(trip) &&
    externalParcelTripOpen(trip.status) &&
    !trip.isDedicated &&
    (trip.isKgFree || trip.availableKg >= kExternalParcelMinKg);

/// « Rendu à l'expéditeur » est permis (règle du back) : colis enregistré,
/// remis au voyageur ou arrivé. Un colis livré, rendu ou annulé est clos.
bool canReturnExternalParcel(ExternalParcelStatus status) =>
    status == ExternalParcelStatus.atDepartureStore ||
    status == ExternalParcelStatus.withTraveler ||
    status == ExternalParcelStatus.arrived;

/// Statuts d'un trajet pas encore parti, où un colis hors Yadony peut encore
/// être annulé (le back refuse sur IN_PROGRESS et COMPLETED).
const _notDepartedStatuses = {'ACTIVE', 'FULL'};

/// Le trajet n'est pas encore parti ([tripStatus] ACTIVE ou FULL). Statut
/// inconnu (`null`) : faux, l'annulation n'est pas proposée sans preuve.
bool externalTripNotDeparted(String? tripStatus) =>
    tripStatus != null && _notDepartedStatuses.contains(tripStatus);

/// « Annuler le colis » est permis (règle du back) : colis enregistré ou remis
/// au voyageur, et trajet pas encore parti ([externalTripNotDeparted]). Le
/// back rend alors les kilos au trajet.
bool canCancelExternalParcel(
  ExternalParcelStatus status, {
  required String? tripStatus,
}) =>
    (status == ExternalParcelStatus.atDepartureStore ||
        status == ExternalParcelStatus.withTraveler) &&
    externalTripNotDeparted(tripStatus);

/// Colis hors Yadony à bord du trajet : remis au voyageur, pas encore arrivés
/// (`withTraveler`). Ils portent « Arrivé à destination » quand aucun colis
/// Yadony n'est à bord (`tripCanMarkArrived`).
int tripExternalOnBoardCount(Iterable<ExternalParcel> parcels) =>
    parcels.where((p) => p.status == ExternalParcelStatus.withTraveler).length;
