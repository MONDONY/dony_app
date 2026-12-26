import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// « Votre prix pour le transport » : le prix demandé, à baisser ou à monter.
/// Rend le prix validé.
Future<double?> showReservePriceSheet(
  BuildContext context,
  ShoppingReserveState state,
) {
  final l = context.l10n;
  final price = ValueNotifier<double?>(state.transport);
  return DonyBottomSheet.show<double>(
    context,
    analyticsName: 'shopping/reserve-price',
    maskReplay: true,
    title: l.shoppingProposalPriceTitle,
    stickyBottom: ValueListenableBuilder<double?>(
      valueListenable: price,
      builder: (context, value, _) => DonyButton(
        key: const Key('shopping-reserve-price-validate'),
        label: l.shoppingReservePriceValidate,
        onPressed: value == null || value <= 0
            ? null
            : () => Navigator.of(context).pop(value),
      ),
    ),
    child: _PriceContent(state: state, price: price),
  );
}

class _PriceContent extends StatefulWidget {
  const _PriceContent({required this.state, required this.price});

  final ShoppingReserveState state;

  /// Écrit pendant la saisie : possédé et disposé par ce State.
  final ValueNotifier<double?> price;

  @override
  State<_PriceContent> createState() => _PriceContentState();
}

class _PriceContentState extends State<_PriceContent> {
  late final TextEditingController _text;

  int get _decimals => widget.state.currency.minorUnit;

  /// Un euro, ou cinq cents francs CFA.
  double get _step => _decimals == 0 ? 500 : 1;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: _format(widget.price.value));
  }

  @override
  void dispose() {
    _text.dispose();
    widget.price.dispose();
    super.dispose();
  }

  String _format(double? value) => value == null
      ? ''
      : value.toStringAsFixed(_decimals).replaceAll('.', ',');

  void _onText(String raw) => widget.price.value = parsePriceInput(raw);

  void _move(double delta) {
    final next = (widget.price.value ?? 0) + delta;
    if (next <= 0) return;
    widget.price.value = next;
    _text.text = _format(next);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final asked = widget.state.askedPrice;
    final amountStyle = tt.headlineLarge?.copyWith(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final code = widget.state.trip.currency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<double?>(
          valueListenable: widget.price,
          builder: (context, value, _) => Row(
            children: [
              RoundStepButton(
                key: const Key('shopping-reserve-price-less'),
                iconAsset: 'minus',
                semanticLabel: l.shoppingReservePriceLess,
                filled: false,
                onPressed: (value ?? 0) > _step ? () => _move(-_step) : null,
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                // Montant et devise côte à côte, centrés ensemble.
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: IntrinsicWidth(
                        child: DonyReplayMask(
                          child: TextField(
                            key: const Key('shopping-reserve-price-field'),
                            controller: _text,
                            onChanged: _onText,
                            textAlign: TextAlign.end,
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: _decimals > 0,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(
                                  _decimals > 0
                                      ? r'^\d{0,7}([.,]\d{0,2})?'
                                      : r'^\d{0,9}',
                                ),
                              ),
                            ],
                            style: amountStyle,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              constraints: BoxConstraints(minWidth: 48),
                              contentPadding: EdgeInsets.symmetric(
                                vertical: DonySpacing.sm,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: DonySpacing.xs),
                    Text(widget.state.currency.symbol, style: amountStyle),
                  ],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              RoundStepButton(
                key: const Key('shopping-reserve-price-more'),
                iconAsset: 'plus',
                semanticLabel: l.shoppingReservePriceMore,
                filled: true,
                onPressed: () => _move(_step),
              ),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        if (asked != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: donyInsetCardColor(context),
              borderRadius: BorderRadius.circular(DonyRadius.card),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.shoppingReservePriceAsked,
                      style: tt.bodyMedium,
                    ),
                  ),
                  Text(
                    formatPriceIn(asked, code),
                    key: const Key('shopping-reserve-price-asked'),
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: DonySpacing.md),
        Text(
          l.shoppingReservePriceHint(
            reserveTravelerStart(l, widget.state.trip),
          ),
          style: tt.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
