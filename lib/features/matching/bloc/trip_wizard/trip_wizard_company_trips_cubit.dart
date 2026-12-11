import 'dart:async';

import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Derniers trajets de la société, pour proposer en tête les porteurs déjà
/// partis sur la route (« Qui fait ce voyage ? », écran 1 du parcours
/// « Publier un trajet »).
///
/// Fourni au niveau du parcours (compte société seulement) : lus une fois,
/// le va-et-vient entre les écrans ne les relit pas. Une lecture ratée ne
/// bloque rien : la liste reste vide, l'écran propose « La société » et
/// l'équipe, sans récents.
class TripWizardCompanyTripsCubit extends Cubit<List<AnnouncementModel>> {
  TripWizardCompanyTripsCubit(this._repository) : super(const []);

  final AnnouncementRepository _repository;

  bool _requested = false;

  /// Lit les trajets. Une seule fois : les appels suivants ne font rien.
  Future<void> load() async {
    if (_requested) return;
    _requested = true;
    try {
      final mine = await _repository.getMyAnnouncements();
      if (isClosed) return;
      emit(mine.announcements);
    } catch (_) {
      // Pas de récents : l'équipe reste proposée.
    }
  }
}
