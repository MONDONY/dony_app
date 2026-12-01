import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/utils/map_launcher.dart';
import 'package:dony/core/utils/phone_dialer.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/store_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Un magasin vu par un client (maquettes 8 et 9) : sur la fiche colis de
/// l'expéditeur (lieu de remise, lieu de récupération) et sur le profil public
/// d'une société. Nom, adresse, horaires en clair, pastille « Ouvert · … » ou
/// « Fermé · … », puis « Itinéraire » (toujours) et « Appeler » (seulement si
/// le serveur a donné le téléphone, donc jamais sur le profil public).
///
/// Le numéro n'est jamais écrit sur la carte : il ne sert qu'au composeur.
/// Sans cadre ni fond, comme une ligne d'adresse : le contenant (feuille Lieux,
/// section du profil) fournit la surface. Les deux boutons sont des boutons de
/// contenu, pas des `DonyButton` : ils se posent dans le corps défilant d'une
/// feuille sans contredire la règle du bouton collé en bas.
class StorePlaceCard extends StatelessWidget {
  const StorePlaceCard({
    super.key,
    required this.store,
    this.title,
    this.pill,
    this.dimmed = false,
    this.showCall = true,
    this.padding = const EdgeInsets.all(DonySpacing.md),
  });

  final StoreModel store;

  /// Rôle du lieu au-dessus du nom (« Remise du colis », « Récupération »).
  final String? title;

  /// Pastille d'étape à côté du titre (« Étape en cours », « Remis »).
  final Widget? pill;

  /// Étape qui n'est pas celle du moment : atténuée, mais toujours lisible.
  final bool dimmed;

  /// `false` sur le profil public : aucun bouton d'appel, même si un numéro
  /// arrivait jusque-là.
  final bool showCall;

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final phone = store.phoneE164?.trim();
    final canCall = showCall && phone != null && phone.isNotEmpty;
    final address = store.addressLabel.trim();
    final muted = tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant);

    return Opacity(
      opacity: dimmed ? 0.62 : 1,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(DonyRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: DonyIcon('store', size: 14, color: cs.primary),
                ),
                const SizedBox(width: DonySpacing.sm + DonySpacing.xxs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null || pill != null)
                        Wrap(
                          spacing: DonySpacing.xs,
                          runSpacing: DonySpacing.xxs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (title != null)
                              Text(
                                title!,
                                style: tt.labelMedium?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ?pill,
                          ],
                        ),
                      Text(
                        store.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (address.isNotEmpty) ...[
                        const SizedBox(height: DonySpacing.xxs),
                        Text(address, style: tt.bodyMedium),
                      ],
                      for (final line in storeHoursSummary(
                        l,
                        store.openingHours,
                      )) ...[
                        const SizedBox(height: DonySpacing.xxs),
                        Text(line, style: muted),
                      ],
                      const SizedBox(height: DonySpacing.sm),
                      _StatusPill(
                        key: const Key('store-place-status'),
                        label: storeStatusLabel(l, store),
                        open: store.openNow,
                      ),
                      if (canCall) ...[
                        const SizedBox(height: DonySpacing.sm),
                        Row(
                          key: const Key('store-place-phone'),
                          children: [
                            DonyIcon('phone', size: 16, color: cs.primary),
                            const SizedBox(width: DonySpacing.sm),
                            Expanded(
                              child: Text(
                                storePhoneLabel(phone),
                                style: tt.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: DonySpacing.md),
            Row(
              children: [
                if (canCall) ...[
                  Expanded(
                    child: _placeButton(
                      context,
                      key: const Key('store-place-call'),
                      icon: 'phone',
                      label: l.storePlaceCall,
                      onPressed: () =>
                          unawaited(dialPhoneNumber(context, phone)),
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                ],
                Expanded(
                  child: _placeButton(
                    context,
                    key: const Key('store-place-route'),
                    icon: 'map-pin',
                    label: l.storePlaceRoute,
                    // Sans position lisible (0, 0), l'itinéraire mènerait
                    // en plein océan : le bouton reste inerte.
                    onPressed: store.lat == 0 && store.lng == 0
                        ? null
                        : _openRoute,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openRoute() => unawaited(
    openInMaps(
      getIt<ExternalUrlLauncher>(),
      lat: store.lat,
      lng: store.lng,
      label: store.name,
    ),
  );
}

Widget _placeButton(
  BuildContext context, {
  required Key key,
  required String icon,
  required String label,
  required VoidCallback? onPressed,
}) {
  final cs = Theme.of(context).colorScheme;
  return OutlinedButton.icon(
    key: key,
    onPressed: onPressed,
    icon: DonyIcon(
      icon,
      size: 18,
      color: onPressed == null
          ? cs.onSurface.withValues(alpha: 0.38)
          : cs.primary,
    ),
    label: Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    ),
    style: OutlinedButton.styleFrom(
      foregroundColor: cs.primary,
      disabledForegroundColor: cs.onSurface.withValues(alpha: 0.38),
      side: BorderSide(color: onPressed == null ? cs.outline : cs.primary),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({super.key, required this.label, required this.open});

  final String label;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: open ? cs.successLight : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: open ? cs.success : cs.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
