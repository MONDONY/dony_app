/// Plus petite zone tappable acceptable, en points logiques.
///
/// Le seuil de conformité AA est plus bas (WCAG 2.2, critère 2.5.8 : 24 × 24),
/// et WCAG 2.1 n'en impose aucun. 44 est le seuil de confort, commun aux
/// recommandations Apple et à WCAG 2.5.5 (niveau AAA). C'est un choix de
/// qualité d'usage, pas une obligation.
///
/// À appliquer à la zone tappable, jamais au visuel : une pastille de filtre
/// doit rester fine à l'écran tout en étant facile à viser.
const double kDonyMinTapTarget = 44;

abstract final class DonySpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 48;
  static const double tab = 72;

  // Sizes — icon containers
  static const double icon = 40; // icon container size
  static const double iconSm = 20; // icon size inside container
}

abstract final class DonyRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double iconBtn =
      10; // pill container for icon buttons (AppBar back/close)
  static const double md = 12;
  static const double lg = 14;

  /// Cartes de trajet (recherche, Mes trajets), leur squelette et l'affiche
  /// partagée : leur dessin est figé, il ne suit pas [card].
  static const double tripCard = 16;
  static const double xl = 20;
  static const double field = 24; // champs de formulaire ★
  static const double card = 26; // cards ★
  static const double sheet = 32; // bottom sheets
  static const double button = 999; // boutons ★
  static const double full = 999;
}
