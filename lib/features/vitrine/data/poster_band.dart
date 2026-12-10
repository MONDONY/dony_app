/// Géométrie du bandeau d'affiche, commune au profil public, à l'écran
/// « Placer l'affiche » et à son aperçu : ce que le pro choisit est ce que le
/// client voit.
abstract final class PosterBand {
  /// Hauteur du bandeau avec affiche sur le profil.
  static const double height = 150;

  /// Bas du bandeau recouvert par la carte d'identité blanche.
  static const double cardOverlap = 44;

  /// Hauteur rapportée à la largeur, pour un téléphone de 390 de large.
  static const double ratio = height / 390;

  /// Part du bandeau cachée par la carte.
  static const double hiddenFraction = cardOverlap / height;
}
