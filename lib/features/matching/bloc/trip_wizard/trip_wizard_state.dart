import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:equatable/equatable.dart';

/// État du parcours « Publier un trajet » en neuf écrans.
class TripWizardState extends Equatable {
  const TripWizardState({
    required this.step,
    required this.data,
    required this.highlighted,
    required this.attempt,
    required this.isCompany,
    required this.isGpPro,
  });

  /// Écran affiché.
  final TripWizardStep step;

  /// Ce que le voyageur a saisi.
  final TripWizardData data;

  /// Champs à entourer d'orange sur l'écran affiché.
  final Set<TripWizardField> highlighted;

  /// Nombre de « Suivant » refusés depuis l'ouverture. Change à chaque refus,
  /// même si les champs sont les mêmes : l'écran s'en sert pour défiler de
  /// nouveau vers le premier champ manquant.
  final int attempt;

  /// Le compte est une société (écrans 1, 3, 4 et 7 changent).
  final bool isCompany;

  /// Le compte est un GP Pro (une société l'est aussi).
  final bool isGpPro;

  TripWizardState copyWith({
    TripWizardStep? step,
    TripWizardData? data,
    Set<TripWizardField>? highlighted,
    int? attempt,
  }) {
    return TripWizardState(
      step: step ?? this.step,
      data: data ?? this.data,
      highlighted: highlighted ?? this.highlighted,
      attempt: attempt ?? this.attempt,
      isCompany: isCompany,
      isGpPro: isGpPro,
    );
  }

  @override
  List<Object?> get props => [
    step,
    data,
    highlighted,
    attempt,
    isCompany,
    isGpPro,
  ];
}
