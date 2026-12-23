import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/features/city/presentation/widgets/city_autocomplete_field.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Où faut-il livrer ? » : choix de la ville en tête du Shopping. La ville
/// touchée ferme la feuille, sans bouton de plus. Rend `null` si la feuille
/// est fermée sans choisir.
abstract final class ShoppingDestinationSheet {
  static const analyticsName = 'shopping/destination';

  static Future<ShoppingDestination?> show(BuildContext context) =>
      DonyBottomSheet.show<ShoppingDestination>(
        context,
        title: context.l10n.shoppingDestinationUnknown,
        analyticsName: analyticsName,
        child: const _DestinationContent(),
      );
}

class _DestinationContent extends StatelessWidget {
  const _DestinationContent();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DonySpacing.xl),
    child: CityAutocompleteField(
      fieldKey: const Key('shopping-destination-field'),
      label: context.l10n.shoppingDestinationField,
      recentRole: CityFieldRole.arrival,
      requireSelection: true,
      onSelected: (city) => Navigator.of(context).pop(
        ShoppingDestination(
          city: city.name,
          countryCode: city.countryCode.isEmpty ? null : city.countryCode,
        ),
      ),
    ),
  );
}
