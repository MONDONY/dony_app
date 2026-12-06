import 'package:dony/features/matching/data/models/announcement_model.dart';

/// Statuts d'un trajet où le voyageur peut enregistrer un colis hors Yadony
/// (le back accepte la création sur ces trois-là seulement).
const _externalParcelStatuses = {'ACTIVE', 'FULL', 'IN_PROGRESS'};

/// La fonction « colis hors Yadony » est-elle allumée pour ce lecteur ? Le back
/// ne sert `externalParcelCount` qu'à l'équipe du trajet et drapeau allumé : le
/// champ absent est le signal « fonction éteinte », `0` est « allumée, aucun
/// colis ».
bool tripExternalParcelsOn(AnnouncementModel trip) =>
    trip.externalParcelCount != null;

/// Le voyageur peut-il ajouter un colis hors Yadony à [trip] ?
///
/// Fonction allumée ([tripExternalParcelsOn]), trajet ACTIVE, FULL ou
/// IN_PROGRESS, et pas un trajet dédié (capacité réservée à une négociation,
/// [AnnouncementModel.isDedicated]).
///
/// L'app ne lit aucun champ de volume (trajet au m³) : ce cas n'est pas
/// filtré ici, le back le refuse (422 `external-parcel-trip-not-eligible`),
/// erreur affichée par le formulaire.
bool canAddExternalParcel(AnnouncementModel trip) =>
    tripExternalParcelsOn(trip) &&
    _externalParcelStatuses.contains(trip.status) &&
    !trip.isDedicated;
