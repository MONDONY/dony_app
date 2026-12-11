import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/l10n/l10n.dart';

/// Ce que veut dire chaque étoile, pour la personne qui note ([role]).
///
/// Le voyageur ([RaterRole.traveler]) note l'expéditeur, l'expéditeur
/// ([RaterRole.sender]) note le voyageur : les corps de texte diffèrent, les
/// titres sont les mêmes. Une valeur hors de 1..5 rend des chaînes vides
/// (le sélecteur d'étoiles est borné, comme `ratingStarLabel`).
({String title, String body}) ratingMeaning(
  AppLocalizations l,
  RaterRole role,
  int stars,
) {
  return switch (role) {
    RaterRole.traveler => switch (stars) {
      1 => (
        title: l.ratingMeaningTraveler1Title,
        body: l.ratingMeaningTraveler1Body,
      ),
      2 => (
        title: l.ratingMeaningTraveler2Title,
        body: l.ratingMeaningTraveler2Body,
      ),
      3 => (
        title: l.ratingMeaningTraveler3Title,
        body: l.ratingMeaningTraveler3Body,
      ),
      4 => (
        title: l.ratingMeaningTraveler4Title,
        body: l.ratingMeaningTraveler4Body,
      ),
      5 => (
        title: l.ratingMeaningTraveler5Title,
        body: l.ratingMeaningTraveler5Body,
      ),
      _ => (title: '', body: ''),
    },
    RaterRole.sender => switch (stars) {
      1 => (
        title: l.ratingMeaningSender1Title,
        body: l.ratingMeaningSender1Body,
      ),
      2 => (
        title: l.ratingMeaningSender2Title,
        body: l.ratingMeaningSender2Body,
      ),
      3 => (
        title: l.ratingMeaningSender3Title,
        body: l.ratingMeaningSender3Body,
      ),
      4 => (
        title: l.ratingMeaningSender4Title,
        body: l.ratingMeaningSender4Body,
      ),
      5 => (
        title: l.ratingMeaningSender5Title,
        body: l.ratingMeaningSender5Body,
      ),
      _ => (title: '', body: ''),
    },
  };
}
