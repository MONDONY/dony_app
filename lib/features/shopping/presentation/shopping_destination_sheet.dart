import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/features/city/presentation/widgets/city_autocomplete_field.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Où faut-il livrer ? » : choix de la ville en tête du Shopping. Rend
/// `null` si la feuille est fermée sans choisir.
///
/// Un bouton valide : le champ rend aussi une ville dès que le texte tapé est
/// son nom exact (« Man » en allant vers « Mankono »), fermer la feuille à ce
/// moment choisirait la mauvaise.
abstract final class ShoppingDestinationSheet {
  static const analyticsName = 'shopping/destination';

  static Future<ShoppingDestination?> show(BuildContext context) {
    final l = context.l10n;
    // Disposé par le State du contenu : la perte du focus, pendant l'animation
    // de sortie, peut encore y écrire.
    final chosen = ValueNotifier<ShoppingDestination?>(null);
    return DonyBottomSheet.show<ShoppingDestination>(
      context,
      title: l.shoppingDestinationUnknown,
      analyticsName: analyticsName,
      wrapper: (child) => BlocProvider<CitySearchBloc>(
        create: (_) => getIt<CitySearchBloc>(),
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<ShoppingDestination?>(
        valueListenable: chosen,
        builder: (context, destination, _) => DonyButton(
          key: const Key('shopping-destination-confirm'),
          label: l.shoppingDestinationConfirm,
          onPressed: destination == null
              ? null
              : () => Navigator.of(context).pop(destination),
        ),
      ),
      child: _DestinationContent(chosen: chosen),
    );
  }
}

class _DestinationContent extends StatefulWidget {
  const _DestinationContent({required this.chosen});

  /// Ville retenue, nulle dès que le texte s'en écarte. Possédée et disposée
  /// par ce contenu.
  final ValueNotifier<ShoppingDestination?> chosen;

  @override
  State<_DestinationContent> createState() => _DestinationContentState();
}

class _DestinationContentState extends State<_DestinationContent> {
  @override
  void dispose() {
    widget.chosen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DonySpacing.xl),
    child: CityAutocompleteField(
      fieldKey: const Key('shopping-destination-field'),
      label: context.l10n.shoppingDestinationField,
      recentRole: CityFieldRole.arrival,
      requireSelection: true,
      onCleared: () => widget.chosen.value = null,
      onSelected: (city) => widget.chosen.value = ShoppingDestination(
        city: city.name,
        countryCode: city.countryCode.isEmpty ? null : city.countryCode,
      ),
    ),
  );
}
