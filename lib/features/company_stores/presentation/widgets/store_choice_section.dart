import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/store_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Section « Mes magasins » en tête d'une feuille d'adresse du formulaire
/// d'un trajet (maquette 7) : une ligne par magasin actif, avec l'état du
/// moment (« Ouvert · jusqu'à 19h ») puis l'adresse. Toucher une ligne la
/// coche ; la feuille la renvoie avec « Confirmer cette adresse ».
///
/// Rien n'est rendu sans magasin : la feuille reste celle d'avant.
class StoreChoiceSection extends StatelessWidget {
  const StoreChoiceSection({
    super.key,
    required this.stores,
    required this.selectedId,
    required this.onSelect,
    required this.color,
  });

  final List<StoreModel> stores;
  final String? selectedId;
  final ValueChanged<StoreModel> onSelect;

  /// Couleur de la feuille (bleu pour la remise, terracotta pour la
  /// livraison), comme ses autres lignes.
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (stores.isEmpty) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      key: const Key('trip-store-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.lg,
            DonySpacing.md,
            DonySpacing.lg,
            DonySpacing.xs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              context.l10n.companyStoresTitle,
              style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ),
        for (final store in stores)
          _StoreRow(
            store: store,
            selected: store.id == selectedId,
            color: color,
            onTap: () => onSelect(store),
          ),
        const Divider(indent: 20, endIndent: 20),
      ],
    );
  }
}

class _StoreRow extends StatelessWidget {
  const _StoreRow({
    required this.store,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final StoreModel store;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final address = store.addressLabel.trim();
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: ListTile(
        key: Key('trip-store-${store.id}'),
        onTap: onTap,
        minVerticalPadding: DonySpacing.sm,
        tileColor: selected ? color.withValues(alpha: 0.05) : null,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(DonyRadius.md),
          ),
          child: DonyIcon('store', size: 18, color: color),
        ),
        title: Text(
          store.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: storeStatusLabel(l, store),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: store.openNow ? cs.success : cs.onSurfaceVariant,
                ),
              ),
              if (address.isNotEmpty) TextSpan(text: ' · $address'),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        trailing: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? color : Colors.transparent,
            border: Border.all(color: selected ? color : cs.outline, width: 2),
          ),
          child: selected
              ? const DonyIcon('check', color: Colors.white, size: 12)
              : null,
        ),
      ),
    );
  }
}
