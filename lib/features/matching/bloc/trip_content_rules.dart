/// Règles des contenus acceptés d'un trajet, partagées par l'ancien
/// formulaire, l'écran modèle et le parcours en étapes. Vivent côté `bloc/`
/// pour que la publication ne dépende d'aucun écran.
library;

/// Libellé de la catégorie « Autre » du catalogue (valeur de donnée).
const kOtherContentLabel = 'Autre'; // i18n-ignore : valeur ContentCategory

/// Contenus acceptés envoyés au back : « Autre » est remplacé par la
/// précision du voyageur (FLUTTER-4G). `null` quand « Autre » est coché sans
/// précision : l'appelant doit bloquer la publication.
List<String>? acceptedContentWithPrecision({
  required Set<String> selected,
  required Set<String> custom,
  required String otherPrecision,
}) {
  final all = {...selected, ...custom};
  if (!all.contains(kOtherContentLabel)) return all.toList();
  // Le back découpe les contenus sur « , » : pas de virgule dans un libellé.
  final precision = otherPrecision
      .replaceAll(',', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (precision.isEmpty) return null;
  return {...all.where((c) => c != kOtherContentLabel), precision}.toList();
}
