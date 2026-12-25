import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_address_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:dony/l10n/rich_text.dart';
import 'package:flutter/material.dart';

/// « Livrer chez Moussa », à commander : l'adresse en trois lignes, le numéro
/// pour le livreur, « Tout copier » et « Ligne par ligne »
/// ([ShoppingParcelAddressSheet]). Le mode d'emploi est derrière le « ? ».
///
/// Sans numéro donné pour la livraison, celui du compte se demande au toucher
/// ([ShoppingTravelerPhone]). Masquée du replay, jamais journalisée.
class ShoppingParcelAddress extends StatelessWidget {
  const ShoppingParcelAddress({
    super.key,
    required this.bid,
    required this.address,
  });

  final BidModel bid;
  final ShoppingReceptionAddress address;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final phone = address.phone?.trim() ?? '';
    final line = tt.titleMedium?.copyWith(color: cs.onSurface);
    return DonyReplayMask(
      child: DonyCard(
        key: const Key('shopping-parcel-delivery'),
        padding: const EdgeInsets.only(bottom: DonySpacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: DonySpacing.base,
                end: DonySpacing.xs,
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: DonyIcon('house', size: 20, color: cs.primary),
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Text(
                      l.shoppingDeliverTo(shoppingTravelerMid(l, bid)),
                      style: tt.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('shopping-parcel-help'),
                    tooltip: l.shoppingParcelCopyHelp,
                    constraints: const BoxConstraints.tightFor(
                      width: kDonyMinTapTarget,
                      height: kDonyMinTapTarget,
                    ),
                    onPressed: () =>
                        unawaited(ShoppingParcelAddressSheet.showHelp(context)),
                    icon: DonyIcon('circle-help', size: 20, color: cs.primary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final text in _lines(l)) Text(text, style: line),
                  const SizedBox(height: DonySpacing.sm),
                  if (phone.isEmpty)
                    ShoppingTravelerPhone(bid: bid)
                  else
                    _DriverPhone(phone: phone),
                  const SizedBox(height: DonySpacing.md),
                  _CopyButtons(bid: bid),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Nom ; rue et complément ; code postal, ville et pays. Une ligne vide est
  /// sautée.
  List<String> _lines(AppLocalizations l) {
    String join(List<String?> parts) => [
      for (final part in parts)
        if (part != null && part.trim().isNotEmpty) part.trim(),
    ].join(', ');
    return [
      join([address.recipientName]),
      join([address.street, address.extra]),
      join([address.cityLine, shoppingCountryLabel(l, address)]),
    ].where((line) => line.isNotEmpty).toList();
  }
}

/// « +33 6 00 00 00 57 pour le livreur », le numéro en gras.
class _DriverPhone extends StatelessWidget {
  const _DriverPhone({required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        ExcludeSemantics(child: DonyIcon('phone', size: 16, color: cs.primary)),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: emphasizedSpans(
                context.l10n.shoppingDealForDriver(phone),
                phone,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

/// « Tout copier » et « Ligne par ligne », jamais rapetissés : côte à côte, sans
/// leurs icônes sur un écran étroit, et l'un sous l'autre en texte agrandi.
class _CopyButtons extends StatelessWidget {
  const _CopyButtons({required this.bid});

  final BidModel bid;

  /// Icône (18) et écart (4) d'un [DonyButton].
  static const double _icon = 18 + DonySpacing.xs;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    DonyButton all({required bool icon}) => DonyButton(
      key: const Key('shopping-copy-all'),
      label: l.shoppingCopyAll,
      iconAsset: icon ? 'copy' : null,
      compact: true,
      flat: true,
      onPressed: () => copyShoppingAddress(context, bid),
    );
    DonyButton byLine({required bool icon}) => DonyButton(
      key: const Key('shopping-parcel-by-line'),
      label: l.shoppingParcelCopyByLine,
      iconAsset: icon ? 'list' : null,
      variant: DonyButtonVariant.secondary,
      compact: true,
      onPressed: () =>
          unawaited(ShoppingParcelAddressSheet.show(context, bid: bid)),
    );
    final allWidth = _textWidth(context, l.shoppingCopyAll);
    final byLineWidth = _textWidth(context, l.shoppingParcelCopyByLine);
    return LayoutBuilder(
      builder: (context, space) {
        final spare = space.maxWidth - DonySpacing.sm - allWidth - byLineWidth;
        final icon = spare >= 2 * _icon;
        if (spare < 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DonySpacing.sm,
            children: [all(icon: true), byLine(icon: true)],
          );
        }
        return Row(
          spacing: DonySpacing.sm,
          children: [
            SizedBox(
              width: allWidth + spare / 2,
              child: all(icon: icon),
            ),
            Expanded(child: byLine(icon: icon)),
          ],
        );
      },
    );
  }

  /// Largeur d'un bouton sans icône : son libellé et ses marges. Un pixel de
  /// plus : la mesure et la mise en page n'arrondissent pas toujours pareil.
  static double _textWidth(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: Theme.of(context).textTheme.labelLarge),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + 2 * DonySpacing.base + 1;
  }
}
