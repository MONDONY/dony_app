import 'package:dony/l10n/l10n.dart';

/// Les sept objets de la vitrine « Mes prix par article », dans l'ordre où ils
/// s'affichent. `kind.name` sert de valeur analytics.
enum PriceItemKind {
  suitcase23,
  suitcase32,
  bag10,
  mediumBox,
  phone,
  laptop,
  tv,
}

/// Visuel d'une carte « hors vitrine » (article libre).
const String kParcelAsset = 'assets/price_items/parcel.svg';

extension PriceItemKindX on PriceItemKind {
  /// Nom de l'objet, aussi enregistré comme libellé de l'article.
  String label(AppLocalizations l) => switch (this) {
    PriceItemKind.suitcase23 => l.priceItemSuitcase23,
    PriceItemKind.suitcase32 => l.priceItemSuitcase32,
    PriceItemKind.bag10 => l.priceItemBag10,
    PriceItemKind.mediumBox => l.priceItemMediumBox,
    PriceItemKind.phone => l.priceItemPhone,
    PriceItemKind.laptop => l.priceItemLaptop,
    PriceItemKind.tv => l.priceItemTv,
  };

  /// Précision affichée sous le nom (taille, contenu).
  String hint(AppLocalizations l) => switch (this) {
    PriceItemKind.suitcase23 => l.priceItemSuitcase23Hint,
    PriceItemKind.suitcase32 => l.priceItemSuitcase32Hint,
    PriceItemKind.bag10 => l.priceItemBag10Hint,
    PriceItemKind.mediumBox => l.priceItemMediumBoxHint,
    PriceItemKind.phone => l.priceItemPhoneHint,
    PriceItemKind.laptop => l.priceItemLaptopHint,
    PriceItemKind.tv => l.priceItemTvHint,
  };

  /// Unité du prix, après le montant (« par valise »).
  String unit(AppLocalizations l) => switch (this) {
    PriceItemKind.suitcase23 ||
    PriceItemKind.suitcase32 => l.priceItemUnitSuitcase,
    PriceItemKind.bag10 => l.priceItemUnitBag,
    PriceItemKind.mediumBox => l.priceItemUnitBox,
    PriceItemKind.phone => l.priceItemUnitPhone,
    PriceItemKind.laptop => l.priceItemUnitLaptop,
    PriceItemKind.tv => l.priceItemUnitTv,
  };

  /// Chemin du dessin de l'objet.
  String get asset => switch (this) {
    PriceItemKind.suitcase23 => 'assets/price_items/suitcase23.svg',
    PriceItemKind.suitcase32 => 'assets/price_items/suitcase32.svg',
    PriceItemKind.bag10 => 'assets/price_items/bag10.svg',
    PriceItemKind.mediumBox => 'assets/price_items/medium_box.svg',
    PriceItemKind.phone => 'assets/price_items/phone.svg',
    PriceItemKind.laptop => 'assets/price_items/laptop.svg',
    PriceItemKind.tv => 'assets/price_items/tv.svg',
  };
}

/// Les dix idées d'articles proposées à l'ajout d'un article libre.
List<String> priceIdeas(AppLocalizations l) => [
  l.priceIdeaRiceBag,
  l.priceIdeaTablet,
  l.priceIdeaShoes,
  l.priceIdeaDocuments,
  l.priceIdeaSmallBox,
  l.priceIdeaLargeBox,
  l.priceIdeaConsole,
  l.priceIdeaFoodParcel,
  l.priceIdeaBicycle,
  l.priceIdeaTyre,
];
