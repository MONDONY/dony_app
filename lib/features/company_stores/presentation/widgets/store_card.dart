import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/store_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

enum _StoreAction { edit, archive }

/// Carte d'un magasin dans « Mes magasins » (maquette 2) : nom, adresse,
/// horaires en clair, téléphone s'il existe, puis l'état du moment
/// (« Ouvert · jusqu'à 18h ») et le nombre de magasiniers quand le serveur le
/// donne. Toucher la carte ouvre la modification ; le menu ⋮ propose aussi
/// « Archiver ».
class StoreCard extends StatelessWidget {
  const StoreCard({
    super.key,
    required this.store,
    required this.onEdit,
    required this.onArchive,
    this.archiving = false,
    this.busy = false,
  });

  final StoreModel store;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  /// Archivage de CE magasin en cours : carte inerte, indicateur à la place
  /// du menu.
  final bool archiving;

  /// Un archivage est en cours (ce magasin ou un autre) : menus inertes.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final phone = store.phoneE164?.trim();
    final storekeepers = store.storekeeperCount;

    return DonyCard(
      onTap: archiving ? null : onEdit,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.sm,
        DonySpacing.xs,
        DonySpacing.base,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DonyIconContainer(
                iconAsset: 'store',
                backgroundColor: cs.primaryContainer,
                iconColor: cs.primary,
                borderRadius: DonyRadius.sm,
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  store.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleLarge,
                ),
              ),
              if (archiving)
                const SizedBox(
                  width: kDonyMinTapTarget,
                  height: kDonyMinTapTarget,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else
                _StoreMenu(
                  enabled: !busy,
                  onSelected: (action) => switch (action) {
                    _StoreAction.edit => onEdit(),
                    _StoreAction.archive => onArchive(),
                  },
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: DonySpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.addressLabel.trim().isNotEmpty) ...[
                  const SizedBox(height: DonySpacing.sm),
                  _InfoLine(icon: 'map-pin', text: store.addressLabel),
                ],
                for (final line in storeHoursSummary(
                  l,
                  store.openingHours,
                )) ...[
                  const SizedBox(height: DonySpacing.xs),
                  _InfoLine(icon: 'clock', text: line),
                ],
                if (phone != null && phone.isNotEmpty) ...[
                  const SizedBox(height: DonySpacing.xs),
                  _InfoLine(icon: 'phone', text: storePhoneLabel(phone)),
                ],
                const SizedBox(height: DonySpacing.md),
                Wrap(
                  spacing: DonySpacing.xs + 2,
                  runSpacing: DonySpacing.xs + 2,
                  children: [
                    _Pill(
                      label: storeStatusLabel(l, store),
                      background: store.openNow
                          ? cs.successLight
                          : cs.surfaceContainerHighest,
                      foreground: store.openNow
                          ? cs.success
                          : cs.onSurfaceVariant,
                    ),
                    if (storekeepers != null)
                      _Pill(
                        label: l.storeStorekeepers(storekeepers),
                        background: storekeepers == 0
                            ? cs.warningLight
                            : cs.primaryContainer,
                        foreground: storekeepers == 0 ? cs.warning : cs.primary,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle? mutedStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyMedium
      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DonyIcon(icon, size: 16, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(child: Text(text, style: StoreCard.mutedStyle(context))),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StoreMenu extends StatelessWidget {
  const _StoreMenu({required this.enabled, required this.onSelected});

  final bool enabled;
  final ValueChanged<_StoreAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return PopupMenuButton<_StoreAction>(
      enabled: enabled,
      tooltip: l.storeOptions,
      icon: DonyIcon('ellipsis-vertical', color: cs.onSurfaceVariant, size: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _StoreAction.edit,
          child: Row(
            children: [
              const DonyIcon('square-pen', size: 18),
              const SizedBox(width: DonySpacing.sm),
              Text(l.commonEdit),
            ],
          ),
        ),
        PopupMenuItem(
          value: _StoreAction.archive,
          child: Row(
            children: [
              DonyIcon('archive', size: 18, color: cs.error),
              const SizedBox(width: DonySpacing.sm),
              Text(l.storeArchive, style: TextStyle(color: cs.error)),
            ],
          ),
        ),
      ],
    );
  }
}
