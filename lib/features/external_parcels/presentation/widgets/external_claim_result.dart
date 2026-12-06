import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_claim_cubit.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Résultat du rattachement d'un colis hors Yadony sous le champ de Suivi
/// › Suivre un colis (maquette HY7).
///
/// Avant le rattachement, la carte ne montre ni trajet ni résumé du colis :
/// le serveur ne dit jamais si un numéro existe, la proposition n'en laisse
/// rien deviner. Le texte et le bouton « Ajouter à mes colis » suffisent.
/// Le colis (trajet, nature, poids, frise) n'apparaît qu'une fois rattaché.
class ExternalClaimResult extends StatelessWidget {
  const ExternalClaimResult({
    super.key,
    required this.state,
    required this.onClaim,
    required this.onOpenParcels,
  });

  final ExternalParcelClaimState state;

  /// « Ajouter à mes colis » touché.
  final VoidCallback onClaim;

  /// Ouvre Mes colis (`/envois`) : lien et carte du colis rattaché.
  final VoidCallback onOpenParcels;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    return switch (state.status) {
      ExternalParcelClaimStatus.idle => const SizedBox.shrink(),
      // Fonction éteinte ou back sans le lot : le message d'avant, comme si
      // la proposition n'avait jamais existé.
      ExternalParcelClaimStatus.unavailable => Text(
        ErrorPresenter.resolve(const NotFoundException(), l10n: l).message,
        key: const Key('suivi-search-error'),
        style: tt.bodySmall?.copyWith(color: cs.error),
      ),
      ExternalParcelClaimStatus.notYours => _Card(
        key: const Key('external-claim-offer'),
        children: [
          Text(
            l.externalClaimNotYours,
            key: const Key('external-claim-not-yours'),
            style: tt.bodyMedium?.copyWith(color: cs.error, height: 1.45),
          ),
        ],
      ),
      ExternalParcelClaimStatus.claimed => _Claimed(
        state: state,
        onOpenParcels: onOpenParcels,
      ),
      ExternalParcelClaimStatus.offered ||
      ExternalParcelClaimStatus.claiming ||
      ExternalParcelClaimStatus.tooMany ||
      ExternalParcelClaimStatus.failure => _Card(
        key: const Key('external-claim-offer'),
        children: [
          Text(
            l.externalClaimOffer,
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          if (state.status == ExternalParcelClaimStatus.tooMany) ...[
            const SizedBox(height: DonySpacing.sm),
            Text(
              l.externalClaimTooMany,
              key: const Key('external-claim-too-many'),
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
          ],
          if (state.status == ExternalParcelClaimStatus.failure) ...[
            const SizedBox(height: DonySpacing.sm),
            Text(
              ErrorPresenter.resolve(
                state.error ?? const NetworkException(''),
                l10n: l,
              ).message,
              key: const Key('external-claim-error'),
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
          ],
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            key: const Key('external-claim-action'),
            label: l.externalClaimAction,
            iconAsset: 'package',
            isLoading: state.status == ExternalParcelClaimStatus.claiming,
            onPressed: state.status == ExternalParcelClaimStatus.claiming
                ? null
                : onClaim,
          ),
        ],
      ),
    };
  }
}

/// Carte de la proposition : même surface que les cartes de l'onglet.
class _Card extends StatelessWidget {
  const _Card({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// « Ajouté à vos colis », le colis rattaché et le lien vers Mes colis.
class _Claimed extends StatelessWidget {
  const _Claimed({required this.state, required this.onOpenParcels});

  final ExternalParcelClaimState state;
  final VoidCallback onOpenParcels;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final parcel = state.parcel;

    return Column(
      key: const Key('external-claim-claimed'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            DonyIcon('circle-check', size: 20, color: cs.success),
            const SizedBox(width: DonySpacing.xs),
            Expanded(
              child: Text(
                l.externalClaimAdded,
                key: const Key('external-claim-added'),
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        if (parcel != null) ...[
          const SizedBox(height: DonySpacing.md),
          ExternalShipmentCard(parcel: parcel, index: 0, onTap: onOpenParcels),
        ],
        const SizedBox(height: DonySpacing.xs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('external-claim-see-parcels'),
            onPressed: onOpenParcels,
            child: Text(
              l.externalClaimSeeParcels,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ),
      ],
    );
  }
}
