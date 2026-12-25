import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart'
    show travelerVisibleTrackingNumber;
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_header_labels.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_tabs.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Barre du haut du colis d'un achat en ligne : « Colis Zara », son numéro de
/// suivi à copier, les [actions] de la fiche, puis les deux onglets.
class ShoppingParcelAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const ShoppingParcelAppBar({
    super.key,
    required this.bid,
    required this.isSender,
    required this.onBack,
    required this.actions,
  });

  final BidModel bid;
  final bool isSender;
  final VoidCallback onBack;
  final List<Widget> actions;

  ShoppingParcelTabs get _tabs =>
      ShoppingParcelTabs(bidId: bid.id, role: isSender ? 'sender' : 'traveler');

  @override
  Size get preferredSize => Size.fromHeight(56 + _tabs.preferredSize.height);

  @override
  Widget build(BuildContext context) => AppBar(
    centerTitle: false,
    scrolledUnderElevation: 0,
    titleSpacing: 0,
    leading: DonyAppBarBackButton(onBack: onBack),
    title: _Title(
      title: shoppingParcelTitle(context.l10n, bid),
      // Le voyageur ne le voit qu'une fois le colis remis.
      number: isSender
          ? bid.trackingNumber?.trim() ?? ''
          : travelerVisibleTrackingNumber(bid) ?? '',
    ),
    actions: withFeedbackButton(actions, true),
    bottom: _tabs,
  );
}

class _Title extends StatelessWidget {
  const _Title({required this.title, required this.number});

  final String title;
  final String number;

  void _copy(BuildContext context) {
    unawaited(Clipboard.setData(ClipboardData(text: number)));
    DonySnackbar.show(
      context,
      message: context.l10n.ticketTrackingNumberCopiedSnackbar,
      type: DonySnackbarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final heading = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: tt.headlineMedium,
    );
    if (number.isEmpty) return heading;
    return DonyReplayMask(
      child: Semantics(
        container: true,
        button: true,
        label: '$title, ${context.l10n.shoppingParcelCopyNumber(number)}',
        excludeSemantics: true,
        onTap: () => _copy(context),
        child: InkWell(
          key: const Key('shopping-parcel-number'),
          onTap: () => _copy(context),
          borderRadius: BorderRadius.circular(DonyRadius.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DonySpacing.xs,
                  children: [
                    Flexible(
                      child: Text(
                        number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          height: 1.3,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    DonyIcon('copy', size: 13, color: cs.onSurfaceVariant),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
