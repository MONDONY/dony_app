import 'dart:async';

import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Libellés du catalogue des contenus de colis (`content_categories`), pour
/// l'écran 5 du parcours « Publier un trajet ».
///
/// Fourni au niveau du parcours : le catalogue est lu une fois, et le
/// va-et-vient entre les écrans ne le relit pas. L'état démarre sur le
/// catalogue embarqué ([fallbackCatalog]) : l'écran n'attend jamais le réseau
/// et un échec de lecture laisse ce catalogue (le dépôt le renvoie déjà).
///
/// L'état est la liste des libellés : c'est la valeur envoyée au serveur ;
/// l'affichage passe par `contentCategoryDisplayName`.
class TripWizardContentCatalogCubit extends Cubit<List<String>> {
  TripWizardContentCatalogCubit(this._repository)
    : super(fallbackCatalog.map((c) => c.label).toList());

  final IContentCategoryRepository _repository;

  bool _requested = false;

  /// Lit le catalogue. Une seule fois : les appels suivants ne font rien.
  Future<void> load() async {
    if (_requested) return;
    _requested = true;
    try {
      final categories = await _repository.getCategories();
      if (isClosed || categories.isEmpty) return;
      emit(categories.map((c) => c.label).toList());
    } catch (_) {
      // Le catalogue embarqué reste affiché : le formulaire n'est jamais
      // bloqué par cette lecture.
    }
  }
}
