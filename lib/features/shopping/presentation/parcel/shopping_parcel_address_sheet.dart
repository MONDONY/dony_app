import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show elidesFrenchDe, firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_bar.dart'
    show shoppingCopyBarLines;
import 'package:dony/features/shopping/presentation/shopping_copy_help.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_site_bar.dart'
    show ShoppingAddressSheet;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Feuille « Adresse de Moussa » : une ligne par champ, code postal et ville
/// séparés comme chez les marchands, un bouton rond de copie par ligne, et
/// « Tout copier » dans le pied. Chaque copie se dit sur place et se mesure par
/// son seul champ (`shopping_address_copied`, `surface: sheet`).
abstract final class ShoppingParcelAddressSheet {
  /// Rien à ouvrir si le back ne sert pas l'adresse.
  static Future<void> show(
    BuildContext context, {
    required BidModel bid,
  }) async {
    final address = bid.shopping?.receptionAddress;
    if (address == null) return;
    final l = context.l10n;
    final first = firstNameOf(bid.travelerName);
    await DonyBottomSheet.show<void>(
      context,
      maskReplay: true,
      analyticsName: ShoppingAddressSheet.analyticsName,
      title: first.isEmpty
          ? l.shoppingParcelAddressTitleBare
          : l.shoppingParcelAddressTitle(
              elidesFrenchDe(first) ? 'yes' : 'no',
              first,
            ),
      stickyBottom: _CopyAll(bid: bid),
      child: _Lines(bid: bid, address: address),
    );
  }

  /// « ? » : comment coller l'adresse chez le marchand.
  static Future<void> showHelp(BuildContext context) =>
      DonyBottomSheet.show<void>(
        context,
        title: context.l10n.shoppingParcelCopyHelp,
        child: const ShoppingCopyHelp(),
      );
}

class _Lines extends StatelessWidget {
  const _Lines({required this.bid, required this.address});

  final BidModel bid;
  final ShoppingReceptionAddress address;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lines = shoppingCopyBarLines(address);
    final phoneGiven = lines.any((l) => l.field == ShoppingCopyField.phone);
    final country = shoppingCountryLabel(l, address);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, line) in lines.indexed) ...[
          if (i > 0) const Divider(height: 1),
          _Row(
            bid: bid,
            line: line,
            // Le pays n'a pas de champ chez les marchands : il se lit sous la
            // ville, et part avec « Tout copier ».
            note: line.field == ShoppingCopyField.city ? country : null,
          ),
        ],
        if (!phoneGiven) ...[
          const Divider(height: 1),
          const SizedBox(height: DonySpacing.sm),
          ShoppingTravelerPhone(bid: bid, surface: ShoppingCopySurface.sheet),
        ],
      ],
    );
  }
}

/// Une ligne : libellé, valeur, et le bouton rond qui ne copie qu'elle.
class _Row extends StatelessWidget {
  const _Row({required this.bid, required this.line, this.note});

  final BidModel bid;
  final ShoppingCopyLine line;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final small = tt.bodySmall?.copyWith(
      color: cs.onSurfaceVariant,
      height: 1.35,
      letterSpacing: 0,
    );
    final label = switch (line.field) {
      ShoppingCopyField.name => l.shoppingConsentNameLabel,
      ShoppingCopyField.street => l.shoppingDeliveryStreetLabel,
      ShoppingCopyField.extra => l.shoppingDeliveryExtraLabel,
      ShoppingCopyField.postalCode => l.shoppingCopyChipPostalCode,
      ShoppingCopyField.city => l.shoppingCopyChipCity,
      ShoppingCopyField.phone => l.shoppingParcelPhoneRow,
      ShoppingCopyField.all => l.shoppingCopyAll,
    };
    return Padding(
      key: Key('shopping-address-row-${line.field.wire}'),
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: small),
                Text(line.value, style: tt.titleLarge),
                if (note case final note?) Text(note, style: small),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          ShoppingCopyPill(
            key: Key('shopping-copy-${line.field.wire}'),
            text: line.value,
            fieldLabel: label,
            round: true,
            onCopied: () => logShoppingAddressCopied(
              bid,
              line.field,
              ShoppingCopySurface.sheet,
            ),
          ),
        ],
      ),
    );
  }
}

/// « Tout copier » du pied, qui devient « Copié » pendant deux secondes.
class _CopyAll extends StatelessWidget {
  const _CopyAll({required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ShoppingCopyFeedback(
      onCopy: () => copyShoppingAddress(
        context,
        bid,
        surface: ShoppingCopySurface.sheet,
        notify: false,
      ),
      builder: (context, {required copied, required copy}) => Semantics(
        liveRegion: true,
        child: DonyButton(
          key: const Key('shopping-address-copy-all'),
          label: copied ? l.shoppingCopied : l.shoppingCopyAll,
          iconAsset: copied ? 'check' : 'copy',
          onPressed: copy,
        ),
      ),
    );
  }
}
