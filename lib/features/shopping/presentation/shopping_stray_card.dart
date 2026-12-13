import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/stray_arrival_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Carte « Un carton est arrivé ? » de la fiche du voyageur : l'achat en ligne
/// a été annulé, mais le carton est quand même arrivé chez lui. « J'ai reçu
/// le carton » ouvre [StrayArrivalSheet].
///
/// Affichée seulement quand le back dit que la déclaration est possible
/// (`shopping.strayDeclarable`). Jamais pour un colis ordinaire.
class ShoppingStrayCard extends StatelessWidget {
  const ShoppingStrayCard({super.key, required this.bid});

  final BidModel bid;

  static bool shows(BidModel bid) =>
      bid.isShopping && (bid.shopping?.strayDeclarable ?? false);

  @override
  Widget build(BuildContext context) {
    if (!shows(bid)) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      key: const Key('shopping-stray-card'),
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: DonyIcon(
                  'inbox',
                  size: 22,
                  color: cs.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  l.shoppingStrayCardTitle,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          Text(
            l.shoppingStrayCardBody(shoppingSenderMid(l, bid)),
            style: tt.bodyMedium,
          ),
          const SizedBox(height: DonySpacing.base),
          DonyButton(
            key: const Key('shopping-stray-cta'),
            label: l.shoppingStrayCta,
            onPressed: () => unawaited(openStrayArrival(context, bid)),
          ),
        ],
      ),
    );
  }
}

/// « J'ai reçu le carton » : ouvre la feuille, puis remplace la fiche par la
/// réponse du back (`BidDetailReplaced`) et le dit. Un refus 409 (carton déjà
/// déclaré, ou plus déclarable) relit la fiche, sans message bloquant pour
/// « déjà déclaré ».
///
/// La suite part du contexte du navigateur racine, qui survit à la feuille et
/// à la carte (elle disparaît dès que la fiche est remplacée).
Future<void> openStrayArrival(BuildContext context, BidModel bid) async {
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
  final bids = context.read<BidBloc?>();
  final host = Navigator.of(context, rootNavigator: true).context;
  final outcome = await StrayArrivalSheet.show(context, bid);
  switch (outcome) {
    case null:
      return;
    case StrayArrivalDone(bid: final declared):
      bids?.add(BidDetailReplaced(declared));
      if (!host.mounted) return;
      final l = host.l10n;
      DonySnackbar.show(
        host,
        message: l.shoppingStrayDoneSnack(shoppingSenderMid(l, declared)),
        type: DonySnackbarType.success,
      );
    case StrayArrivalStale(:final error):
      bids?.add(BidDetailRequested(bid.id));
      if (error != null && host.mounted) {
        await ErrorPresenter.show(host, error);
      }
  }
}
