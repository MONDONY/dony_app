import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_amount_input.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Montant entier sans centimes (« 35 € », « 25 000 F CFA »), décimal sinon,
/// dans la devise active.
String _formatPrice(double amount) => CurrencyFormatter.format(
  amount,
  SupportedCurrency.fromCodeOrDefault(ActiveCurrency.current?.code),
  compact: true,
);

/// Feuille d'un objet de la vitrine « Mes prix par article » : le voyageur y
/// tape son prix puis prend l'objet, le garde au nouveau prix ou le retire.
///
/// Règle CLAUDE.md : les [DonyButton] vivent dans `stickyBottom`, jamais dans
/// le `child` scrollable.
abstract final class PriceItemSheet {
  /// [initialRaw] : saisie de départ qui l'emporte sur le prix de l'article et
  /// sur le prix habituel de la route (reprise d'un montant déjà tapé).
  static Future<void> show(
    BuildContext context, {
    required VitrineTile tile,
    String? initialRaw,
  }) {
    final bloc = context.read<PriceGridBloc>();
    final l = context.l10n;
    final sep = NumberFormat.decimalPattern(l.localeName).symbols.DECIMAL_SEP;

    final item = tile.item;
    final routePrice = tile.routePrice;
    final start =
        initialRaw ??
        (item != null
            ? formatPriceInitial(item.unitPriceNet, sep)
            : routePrice != null
            ? formatPriceInitial(routePrice, sep)
            : '');

    // Écrit par le seul pavé numérique : un geste de l'utilisateur, jamais un
    // rappel différé. Libéré à la fermeture, après le dernier build.
    final raw = ValueNotifier<String>(start);

    return DonyBottomSheet.show<void>(
      context,
      analyticsName: 'price-grid/item',
      wrapper: (child) => BlocProvider.value(value: bloc, child: child),
      stickyBottom: _SheetActions(tile: tile, raw: raw, bloc: bloc),
      child: _SheetContent(tile: tile, raw: raw),
    ).whenComplete(() {
      // Report d'une frame : `stickyBottom` écoute encore ce notifier au
      // moment où la feuille se referme, et le libérer dans le même frame
      // ferait échouer son dernier build.
      WidgetsBinding.instance.addPostFrameCallback((_) => raw.dispose());
    });
  }
}

// ── Boutons ──────────────────────────────────────────────────────────────────

class _SheetActions extends StatelessWidget {
  const _SheetActions({
    required this.tile,
    required this.raw,
    required this.bloc,
  });

  final VitrineTile tile;
  final ValueNotifier<String> raw;
  final PriceGridBloc bloc;

  void _submit(BuildContext context, double price) {
    final item = tile.item;
    if (item != null) {
      bloc.add(
        PriceGridItemUpdateRequested(
          itemId: item.id,
          label: item.label,
          unitPriceNet: price,
        ),
      );
    } else {
      bloc.add(
        PriceGridItemAddRequested(
          label: tile.label,
          unitPriceNet: price,
          source: tile.kind != null
              ? 'catalog'
              : (tile.routePrice != null ? 'route_suggestion' : 'custom'),
          catalogKey: tile.kind?.name,
        ),
      );
    }
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _remove(BuildContext context, String itemId) {
    bloc.add(PriceGridItemDeleteRequested(itemId));
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final item = tile.item;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: raw,
          builder: (context, _) {
            final price = parsePriceAmount(raw.value);
            final label = switch ((item != null, price)) {
              (false, null) => l.priceGridTake,
              (false, final p?) => l.priceGridTakeAt(_formatPrice(p)),
              (true, null) => l.priceGridKeep,
              (true, final p?) => l.priceGridKeepAt(_formatPrice(p)),
            };
            return DonyButton(
              key: const Key('price-item-submit'),
              label: label,
              onPressed: price == null ? null : () => _submit(context, price),
            );
          },
        ),
        if (item != null) ...[
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('price-item-remove'),
            label: l.priceGridRemoveItem,
            variant: DonyButtonVariant.destructiveGhost,
            onPressed: () => _remove(context, item.id),
          ),
        ],
      ],
    );
  }
}

// ── Contenu ──────────────────────────────────────────────────────────────────

class _SheetContent extends StatelessWidget {
  const _SheetContent({required this.tile, required this.raw});

  final VitrineTile tile;
  final ValueNotifier<String> raw;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final hint = tile.kind?.hint(l);
    final routePrice = tile.routePrice;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: PriceItemArt(kind: tile.kind, width: 120, height: 96)),
        const SizedBox(height: DonySpacing.md),
        Text(
          tile.label,
          style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        if (hint != null) ...[
          const SizedBox(height: DonySpacing.xs),
          Text(
            hint,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
        // Le prix habituel n'a de sens que tant que l'objet n'est pas pris :
        // un objet pris montre déjà le prix du voyageur.
        if (!tile.taken && routePrice != null) ...[
          const SizedBox(height: DonySpacing.md),
          Center(
            child: Container(
              key: const Key('price-item-route-pill'),
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.md,
                vertical: DonySpacing.xs + 2,
              ),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(DonyRadius.full),
              ),
              child: Text(
                l.priceGridRoutePricePill(_formatPrice(routePrice)),
                style: tt.labelMedium?.copyWith(color: cs.primary),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.base),
        PriceAmountField(raw: raw),
        const SizedBox(height: DonySpacing.base),
      ],
    );
  }
}
