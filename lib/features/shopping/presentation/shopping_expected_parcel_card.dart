import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/features/shopping/presentation/shopping_reception_flow.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Carte d'un achat en ligne attendu chez le voyageur, sur l'écran de son
/// trajet : la boutique, l'expéditeur (prénom), le numéro de la dernière
/// commande, la date prévue, l'adresse qu'il a choisie pour la recevoir, le
/// lien de suivi du livreur quand il y en a un (`https` seulement, ouvert hors
/// de l'app) et « Je l'ai reçu », qui ouvre la réception du colis.
///
/// Aucune ligne « Confirmer ma présence » ni « Lire le QR » : le colis ne se
/// remet pas en main propre. Le panier du client (capture ou lien) n'est pas
/// montré ici, le voyageur l'a vu en acceptant.
///
/// L'adresse du voyageur est masquée du replay de session et n'est ni
/// journalisée ni mesurée.
class ShoppingExpectedParcelCard extends StatelessWidget {
  const ShoppingExpectedParcelCard({
    super.key,
    required this.bid,
    this.launcher,
  });

  final BidModel bid;

  /// Injecté en test ; sinon celui du conteneur.
  final ExternalUrlLauncher? launcher;

  Future<void> _openTracking(BuildContext context, Uri uri) async {
    final opener =
        launcher ?? getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await opener.open(uri);
    if (opened || !context.mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingOrderTrackingFailed,
      type: DonySnackbarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shopping = bid.shopping;
    if (shopping == null) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final merchant = shopping.merchantName.trim();
    final sender = firstNameOf(bid.senderName);
    final lastOrder = shopping.orders.isEmpty ? null : shopping.orders.last;
    final orderNumber = lastOrder?.orderNumber.trim() ?? '';
    final tracking = lastOrder == null
        ? null
        : shoppingOrderTrackingUri(lastOrder);
    final date = shoppingExpectedArrival(shopping);
    final address = shopping.receptionAddress;
    return DonyCard(
      key: Key('shopping-expected-card-${bid.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.lg),
                ),
                child: Center(
                  child: DonyIcon('store', color: cs.onSecondaryContainer),
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  merchant.isEmpty
                      ? l.shoppingRequestTitleBare
                      : l.shoppingTripCardTitle(merchant),
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          Container(
            padding: const EdgeInsets.all(DonySpacing.md),
            decoration: BoxDecoration(
              color: donyInsetCardColor(context),
              borderRadius: BorderRadius.circular(DonyRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DonySpacing.sm,
              children: [
                if (sender.isNotEmpty)
                  _Line(icon: 'user', text: l.shoppingTripSender(sender)),
                if (orderNumber.isNotEmpty)
                  _Line(
                    icon: 'tag',
                    text: l.shoppingTripOrderNumber(orderNumber),
                  ),
                if (date != null)
                  _Line(
                    icon: 'calendar',
                    text: l.shoppingTripExpectedOn(
                      shoppingEstimatedDayLabel(l, date),
                    ),
                  ),
                if (address != null)
                  DonyReplayMask(
                    child: _AddressLine(
                      key: Key('shopping-expected-address-${bid.id}'),
                      address: address,
                    ),
                  ),
                if (tracking != null)
                  DonyPressable(
                    key: Key('shopping-expected-tracking-${bid.id}'),
                    onTap: () => unawaited(_openTracking(context, tracking)),
                    child: Semantics(
                      button: true,
                      label: l.shoppingOrderOpenTracking,
                      excludeSemantics: true,
                      child: _Line(
                        icon: 'external-link',
                        text: l.shoppingTripTrackingLabel,
                        color: cs.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.base),
          DonyButton(
            key: Key('shopping-expected-receive-${bid.id}'),
            label: l.shoppingReceiveCta,
            onPressed: () => unawaited(
              openShoppingReception(
                context,
                bid,
                announcementId: bid.announcementId,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne « icône, texte » de l'encadré de la carte.
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text, this.color});

  final String icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final tint = color ?? cs.onSurface;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: DonyIcon(icon, size: 18, color: tint),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            text,
            style: tt.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: tint,
            ),
          ),
        ),
      ],
    );
  }
}

/// L'adresse choisie par le voyageur, une ligne par champ : nom du lieu,
/// rue, complément, code postal et ville.
class _AddressLine extends StatelessWidget {
  const _AddressLine({super.key, required this.address});

  final ShoppingReceptionAddress address;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final label = address.label?.trim() ?? '';
    final lines = [
      address.street.trim(),
      address.extra?.trim() ?? '',
      address.cityLine,
    ].where((line) => line.isNotEmpty).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: DonyIcon('house', size: 18, color: cs.onSurface),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label.isNotEmpty)
                Text(
                  label,
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
              for (final line in lines)
                Text(
                  line,
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
