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
/// Le rattachement est tenté tout de suite après un 404 de la recherche sur un
/// numéro `DON-…` : aucune proposition, aucun bouton, aucun texte qui annonce
/// la fonction tant qu'elle n'a pas abouti (éteinte côté serveur, le rendu est
/// celui d'avant). Le serveur ne dit jamais si un numéro existe : le colis
/// (trajet, nature, poids, frise) n'apparaît qu'une fois rattaché.
class ExternalClaimResult extends StatelessWidget {
  const ExternalClaimResult({
    super.key,
    required this.state,
    required this.onOpenParcels,
  });

  final ExternalParcelClaimState state;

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
        key: const Key('external-claim-card'),
        children: [
          Text(
            // Texte neutre : il couvre aussi la faute de frappe sur un numéro
            // de colis Yadony payé. Un lien ouvert n'a pas de « numéro saisi ».
            state.via == ExternalParcelClaimVia.link
                ? l.externalClaimNotYoursLink
                : l.externalClaimNotYours,
            key: const Key('external-claim-not-yours'),
            style: tt.bodyMedium?.copyWith(color: cs.error, height: 1.45),
          ),
        ],
      ),
      ExternalParcelClaimStatus.claimed => _Claimed(
        state: state,
        onOpenParcels: onOpenParcels,
      ),
      // Rattachement en cours : un petit indicateur discret, jamais un texte
      // qui annonce la fonction (elle peut être éteinte côté serveur).
      ExternalParcelClaimStatus.claiming => const Padding(
        key: Key('external-claim-claiming'),
        padding: EdgeInsets.symmetric(vertical: DonySpacing.sm),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      ExternalParcelClaimStatus.tooMany => Text(
        l.externalClaimTooMany,
        key: const Key('external-claim-too-many'),
        style: tt.bodySmall?.copyWith(color: cs.error),
      ),
      ExternalParcelClaimStatus.failure => Text(
        ErrorPresenter.resolve(
          state.error ?? const NetworkException(''),
          l10n: l,
        ).message,
        key: const Key('external-claim-error'),
        style: tt.bodySmall?.copyWith(color: cs.error),
      ),
    };
  }
}

/// Carte du refus : même surface que les cartes de l'onglet.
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
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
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
