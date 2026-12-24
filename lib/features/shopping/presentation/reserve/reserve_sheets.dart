import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod, BidPaymentMethodApi;
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_recipient_section.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Choix d'une feuille de « Réserver » : icône, titre, précision, rond.
class ReserveChoiceTile extends StatelessWidget {
  const ReserveChoiceTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sub = subtitle;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DonyRadius.card),
          side: BorderSide(
            color: selected ? cs.primary : cs.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.sm,
              ),
              child: Row(
                children: [
                  DonyIcon(
                    icon,
                    size: 22,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (sub != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            sub,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// « Comment payer le transport ? » : les moyens du trajet, choisis ici car
/// le voyageur les voit avant d'accepter. Rend le moyen validé.
Future<BidPaymentMethod?> showReserveMethodSheet(
  BuildContext context,
  ShoppingReserveState state,
) {
  final l = context.l10n;
  // Écrit par un geste seulement : disposé à la fermeture.
  final chosen = ValueNotifier<BidPaymentMethod?>(state.method);
  final trip = state.trip;
  final transport = state.transport;
  return DonyBottomSheet.show<BidPaymentMethod>(
    context,
    analyticsName: 'shopping/reserve-method',
    maskReplay: true,
    title: l.shoppingReserveMethodTitle,
    stickyBottom: Builder(
      builder: (context) => DonyButton(
        key: const Key('shopping-reserve-method-validate'),
        label: l.shoppingReserveValidate,
        onPressed: () => Navigator.of(context).pop(chosen.value),
      ),
    ),
    child: ValueListenableBuilder<BidPaymentMethod?>(
      valueListenable: chosen,
      builder: (context, value, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DonySpacing.sm,
        children: [
          for (final m in state.methods)
            ReserveChoiceTile(
              key: Key('shopping-reserve-method-${m.apiValue}'),
              icon: switch (m) {
                BidPaymentMethod.cash => 'banknote',
                BidPaymentMethod.mobileMoney => 'smartphone',
                _ => 'credit-card',
              },
              title: switch (m) {
                BidPaymentMethod.cash => l.shoppingCashMethodLabel,
                BidPaymentMethod.mobileMoney => l.paymentMethodMobileMoney,
                _ => l.paymentMethodCard,
              },
              subtitle: switch (m) {
                BidPaymentMethod.cash =>
                  transport == null
                      ? null
                      : l.shoppingReserveMethodCashHint(
                          formatPriceIn(transport, trip.currency),
                          trip.arrivalCity,
                        ),
                BidPaymentMethod.mobileMoney =>
                  l.shoppingReserveMethodMobileMoneyHint,
                _ => l.shoppingReserveMethodCardHint(
                  reserveTravelerMid(l, trip),
                ),
              },
              selected: value == m,
              onTap: () => chosen.value = m,
            ),
          const SizedBox(height: DonySpacing.xs),
          DonyStatusBanner(
            type: DonyStatusBannerType.info,
            iconAsset: 'info',
            message: l.shoppingReserveMethodNote(
              reserveTravelerStart(l, trip),
              reserveMerchant(l, state),
            ),
          ),
        ],
      ),
    ),
  ).whenComplete(chosen.dispose);
}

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

/// « Qui récupère le colis à Abidjan ? » : le client lui-même ([me], nul sans
/// nom ou sans numéro) ou un proche. Rend la personne validée.
Future<ShoppingRecipient?> showReserveRecipientSheet(
  BuildContext context,
  ShoppingReserveState state, {
  required ShoppingRecipient? me,
  RecipientBloc Function()? createRecipientBloc,
}) {
  final l = context.l10n;
  final chosen = ValueNotifier<ShoppingRecipient?>(null);
  VoidCallback? save;
  return DonyBottomSheet.show<ShoppingRecipient>(
    context,
    analyticsName: 'shopping/reserve-recipient',
    maskReplay: true,
    title: l.shoppingReserveWhoTitle(state.trip.arrivalCity),
    stickyBottom: ValueListenableBuilder<ShoppingRecipient?>(
      valueListenable: chosen,
      builder: (context, value, _) => DonyButton(
        key: const Key('shopping-reserve-recipient-validate'),
        label: l.shoppingReserveValidate,
        onPressed: value == null
            ? null
            : () {
                save?.call();
                Navigator.of(context).pop(value);
              },
      ),
    ),
    child: _RecipientContent(
      state: state,
      me: me,
      chosen: chosen,
      onSaveReady: (callback) => save = callback,
      createRecipientBloc: createRecipientBloc,
    ),
  );
}

class _RecipientContent extends StatefulWidget {
  const _RecipientContent({
    required this.state,
    required this.me,
    required this.chosen,
    required this.onSaveReady,
    required this.createRecipientBloc,
  });

  final ShoppingReserveState state;
  final ShoppingRecipient? me;

  /// Personne prête à être validée, nulle sinon. Écrite pendant la saisie :
  /// possédée et disposée par ce State.
  final ValueNotifier<ShoppingRecipient?> chosen;

  /// Donne au bouton de quoi garder la personne dans le carnet, quand
  /// « Enregistrer » est resté allumé.
  final ValueChanged<VoidCallback> onSaveReady;
  final RecipientBloc Function()? createRecipientBloc;

  @override
  State<_RecipientContent> createState() => _RecipientContentState();
}

class _RecipientContentState extends State<_RecipientContent> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _account = ValueNotifier<bool>(false);
  final _section = RecipientSectionController();
  late final ValueNotifier<bool> _me;

  String get _phoneIntl => internationalizeRecipientPhone(
    _phone.text,
    widget.state.trip.arrivalCountryCode,
  );

  @override
  void initState() {
    super.initState();
    final current = widget.state.recipient;
    // Rien de choisi encore : « Moi » est montré d'abord sans être supposé,
    // le client qui n'est pas dans le pays d'arrivée choisit un proche.
    _me = ValueNotifier<bool>(current?.isMe ?? false);
    if (current != null && !current.isMe) {
      _name.text = current.name ?? '';
      _phone.text = current.phone ?? '';
      _account.value = current.username != null;
      _section.designatedUsername.value = current.username;
    }
    for (final l in _sources) {
      l.addListener(_recompute);
    }
    _recompute();
    widget.onSaveReady(() {
      if (_me.value) return;
      // Le carnet n'enregistre qu'un numéro international, et le champ a pu
      // garder le focus jusqu'à « Valider ».
      _formatPhone();
      _section.maybeSaveManualEntry();
    });
  }

  List<Listenable> get _sources => [
    _name,
    _phone,
    _account,
    _section.designatedUsername,
    _me,
  ];

  @override
  void dispose() {
    for (final l in _sources) {
      l.removeListener(_recompute);
    }
    _name.dispose();
    _phone.dispose();
    _account.dispose();
    _section.dispose();
    _me.dispose();
    widget.chosen.dispose();
    super.dispose();
  }

  void _recompute() => widget.chosen.value = _current();

  ShoppingRecipient? _current() {
    if (_me.value) return widget.me;
    if (_section.username case final String username) {
      return ShoppingRecipient.account(username);
    }
    if (_account.value) return null;
    final name = _name.text.trim();
    final phone = _phoneIntl;
    if (name.isEmpty || !kRecipientPhoneE164.hasMatch(phone)) return null;
    return ShoppingRecipient.person(name: name, phone: phone);
  }

  /// Le numéro s'écrit au format international dès que le champ est quitté.
  void _formatPhone() {
    final intl = _phoneIntl;
    if (kRecipientPhoneE164.hasMatch(intl) && intl != _phone.text) {
      _phone.text = intl;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final me = widget.me;
    return ValueListenableBuilder<bool>(
      valueListenable: _me,
      builder: (context, isMe, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (me != null) ...[
            ReserveChoiceTile(
              key: const Key('shopping-reserve-recipient-me'),
              icon: 'user',
              title: l.shoppingReserveMe(me.label),
              subtitle: me.phone,
              selected: isMe,
              onTap: () => _me.value = true,
            ),
            const SizedBox(height: DonySpacing.sm),
            ReserveChoiceTile(
              key: const Key('shopping-reserve-recipient-other'),
              icon: 'users',
              title: l.shoppingReserveSomeoneElse,
              subtitle: null,
              selected: !isMe,
              onTap: () => _me.value = false,
            ),
            const SizedBox(height: DonySpacing.base),
          ],
          if (!isMe) ...[
            BidRecipientSection(
              recipient: _section,
              nameCtrl: _name,
              phoneCtrl: _phone,
              yadonyAccount: _account,
              fallbackCity: widget.state.trip.arrivalCity,
              fallbackCountry: widget.state.trip.arrivalCountryCode,
              onPhoneFocusLost: _formatPhone,
              // ignore: invalid_use_of_visible_for_testing_member
              createRecipientBloc: widget.createRecipientBloc,
            ),
          ],
        ],
      ),
    );
  }
}
