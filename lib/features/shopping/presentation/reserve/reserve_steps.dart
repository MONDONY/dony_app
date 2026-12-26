import 'package:dony/core/customs/customs_value.dart' show readParcelValue;
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/trip_mobile_money_networks_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethodApi;
import 'package:dony/features/matching/data/models/mobile_money_network.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_disclaimer_check.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_parcel_value_field.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_recipient_section.dart'
    show BidLabeledInput;
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_cards.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_price_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _gap = SizedBox(height: DonySpacing.md);

/// Longueur du mot pour le voyageur acceptée par le back.
const int kShoppingReserveWordMax = 280;

/// Ce que les champs de « Réserver » contiennent, gardé d'une étape à l'autre
/// et recopié dans [ShoppingReserveCubit]. Possédé par l'écran, qui l'appelle
/// à [dispose].
class ReserveFields {
  ReserveFields(this._cubit) {
    final state = _cubit.state;
    name = TextEditingController(text: state.who.name);
    phone = TextEditingController(text: state.who.phone);
    section.designatedUsername.value = state.who.username;
    for (final field in _recipient) {
      field.addListener(_onRecipient);
    }
    value.addListener(_onValue);
    customs.addListener(_onCustoms);
  }

  final ShoppingReserveCubit _cubit;

  /// Le proche : son nom et son numéro, ou son compte Yadony.
  late final TextEditingController name;
  late final TextEditingController phone;
  final section = RecipientSectionController();

  /// Valeur de la commande, quand un article n'a pas de prix.
  final value = TextEditingController();

  /// Mot facultatif pour le voyageur : il part avec la demande, jamais gardé
  /// ailleurs que dans ce champ.
  final word = TextEditingController();

  /// Case douane de l'encart partagé : recopiée de l'état et vers lui.
  final customs = ValueNotifier<bool>(false);

  List<ChangeNotifier> get _recipient => [
    name,
    phone,
    section.designatedUsername,
  ];

  void _onRecipient() => _cubit.typeRecipient(
    name: name.text,
    phone: phone.text,
    username: section.username,
  );

  void _onValue() =>
      _cubit.typeValue(readParcelValue(value.text, _cubit.state.currency));

  void _onCustoms() {
    if (customs.value == _cubit.state.customsAccepted) return;
    _cubit.acceptCustoms(accepted: customs.value);
  }

  /// Le numéro s'écrit au format international dès que le champ est quitté.
  void formatPhone() {
    final intl = internationalizeRecipientPhone(
      phone.text,
      _cubit.state.trip.arrivalCountryCode,
    );
    if (kRecipientPhoneE164.hasMatch(intl) && intl != phone.text) {
      phone.text = intl;
    }
  }

  /// Garde le proche saisi dans le carnet, si « Enregistrer » est allumé. Le
  /// carnet ne prend qu'un numéro international, et le champ a pu garder le
  /// focus jusqu'à « Continuer ».
  void saveRecipient() {
    if (_cubit.state.who.isMe) return;
    formatPhone();
    section.maybeSaveManualEntry();
  }

  void dispose() {
    for (final field in _recipient) {
      field.removeListener(_onRecipient);
    }
    name.dispose();
    phone.dispose();
    section.dispose();
    value.dispose();
    word.dispose();
    customs.dispose();
  }
}

/// Contenu d'une étape de « Réserver » : la question, « 1 sur 4 », puis ce
/// qu'elle demande.
class ReserveStepView extends StatelessWidget {
  const ReserveStepView({
    super.key,
    required this.state,
    required this.fields,
    this.createRecipientBloc,
  });

  final ShoppingReserveState state;
  final ReserveFields fields;

  /// Override de test du carnet.
  final RecipientBloc Function()? createRecipientBloc;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Question(state: state),
      _gap,
      switch (state.step) {
        ShoppingReserveStep.parcel => _ParcelStep(state: state, fields: fields),
        ShoppingReserveStep.recipient => _RecipientStep(
          state: state,
          fields: fields,
          createRecipientBloc: createRecipientBloc,
        ),
        ShoppingReserveStep.method => _MethodStep(state: state),
        ShoppingReserveStep.review => _ReviewStep(state: state, fields: fields),
      },
    ],
  );
}

class _Question extends StatelessWidget {
  const _Question({required this.state});

  final ShoppingReserveState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            // La question change sous le même bouton : elle se lit d'elle-même.
            liveRegion: true,
            child: Text(
              reserveQuestion(l, state),
              style: tt.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(width: DonySpacing.md),
        Text(
          l.shoppingReserveCount(
            state.step.index + 1,
            ShoppingReserveStep.values.length,
          ),
          style: tt.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Le colis : la liste, le poids, et sa valeur quand un article n'a pas de
/// prix.
class _ParcelStep extends StatelessWidget {
  const _ParcelStep({required this.state, required this.fields});

  final ShoppingReserveState state;
  final ReserveFields fields;

  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<ShoppingReserveCubit>();
    await ShoppingSelectionSheet.edit(
      context,
      merchantKey: state.draft.merchantKey,
    );
    if (!cubit.isClosed) cubit.reloadItems();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShoppingReserveCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReserveListCard(
          state: state,
          onEdit: cubit.listEditable ? () => _edit(context) : null,
        ),
        if (state.items.isNotEmpty) ...[
          _gap,
          ReserveWeightCard(state: state, onWeight: cubit.setWeight),
          if (state.itemsTotal is ShoppingItemsUnpriced) ...[
            _gap,
            BidParcelValueField(
              controller: fields.value,
              currency: state.currency,
              highValue: state.highValue,
              fieldKey: const Key('shopping-reserve-value-field'),
              verticalPadding: DonySpacing.sm,
            ),
          ],
        ],
      ],
    );
  }
}

/// Qui récupère le colis : le client, ou un proche saisi sur place.
class _RecipientStep extends StatelessWidget {
  const _RecipientStep({
    required this.state,
    required this.fields,
    required this.createRecipientBloc,
  });

  final ShoppingReserveState state;
  final ReserveFields fields;
  final RecipientBloc Function()? createRecipientBloc;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ShoppingReserveCubit>();
    final me = state.me;
    final trip = state.trip;
    return DonyReplayMask(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compte sans nom ou sans numéro : seulement un proche.
          if (me != null) ...[
            ReserveChoiceTile(
              key: const Key('shopping-reserve-recipient-me'),
              icon: 'user',
              title: l.shoppingReserveMe(me.label),
              subtitle: me.phone,
              selected: state.who.isMe,
              onTap: cubit.chooseMe,
            ),
            _gap,
            ReserveChoiceTile(
              key: const Key('shopping-reserve-recipient-other'),
              icon: 'users',
              title: l.shoppingReserveSomeoneElse,
              subtitle: l.shoppingReserveSomeoneElseHint,
              selected: !state.who.isMe,
              onTap: cubit.chooseSomeoneElse,
            ),
            _gap,
          ],
          if (!state.who.isMe)
            RecipientSection(
              controller: fields.section,
              nameCtrl: fields.name,
              phoneCtrl: fields.phone,
              fallbackCity: trip.arrivalCity,
              fallbackCountry: trip.arrivalCountryCode,
              allowYadonyUser: true,
              layout: RecipientSectionLayout.chips,
              // Relais de l'override de test (nul en production).
              // ignore: invalid_use_of_visible_for_testing_member
              createBloc: createRecipientBloc,
              children: [
                _Field(
                  fieldKey: const Key('shopping-reserve-recipient-name'),
                  label: l.bidWizardNameLabel,
                  hint: l.bidCreateRecipientNameHint,
                  controller: fields.name,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                ),
                _gap,
                _Field(
                  fieldKey: const Key('shopping-reserve-recipient-phone'),
                  label: l.shoppingPhoneLabel,
                  hint: l.bidCreateRecipientPhoneHint,
                  controller: fields.phone,
                  keyboardType: TextInputType.phone,
                  onFocusLost: fields.formatPhone,
                ),
                _gap,
                ReserveHint(
                  icon: 'smartphone',
                  text: l.shoppingReservePickupCode,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Champ dans son cadre arrondi, libellé au-dessus ; cadre bleu quand on y
/// écrit.
class _Field extends StatefulWidget {
  const _Field({
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onFocusLost,
    this.maxLines = 1,
    this.maxLength,
  });

  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final VoidCallback? onFocusLost;
  final int maxLines;
  final int? maxLength;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!_focus.hasFocus) widget.onFocusLost?.call();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _focus,
      builder: (context, child) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.xs,
          vertical: DonySpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.field),
        ),
        // Peint par-dessus : le champ ne bouge pas quand le cadre épaissit.
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DonyRadius.field),
          border: Border.all(
            color: _focus.hasFocus ? cs.primary : cs.outline,
            width: _focus.hasFocus ? 2 : 1,
          ),
        ),
        child: child,
      ),
      child: BidLabeledInput(
        fieldKey: widget.fieldKey,
        label: widget.label,
        hint: widget.hint,
        controller: widget.controller,
        focusNode: _focus,
        keyboardType: widget.keyboardType,
        textCapitalization: widget.textCapitalization,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
      ),
    );
  }
}

/// Le paiement du transport : les moyens que le voyageur accepte sur ce
/// trajet, jamais d'autres, puis le prix.
class _MethodStep extends StatelessWidget {
  const _MethodStep({required this.state});

  final ShoppingReserveState state;

  Future<void> _offer(BuildContext context) async {
    final cubit = context.read<ShoppingReserveCubit>();
    final price = await showReservePriceSheet(context, state);
    if (price != null && !cubit.isClosed) cubit.offerPrice(price);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ShoppingReserveCubit>();
    final trip = state.trip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.methods.isNotEmpty) ...[
          Text(
            l.shoppingReserveMethodsOf(reserveTravelerMid(l, trip)),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          _gap,
        ],
        BlocBuilder<TripMobileMoneyNetworksCubit, List<MobileMoneyNetwork>>(
          builder: (context, networks) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final method in state.methods) ...[
                ReserveChoiceTile(
                  key: Key('shopping-reserve-method-${method.apiValue}'),
                  icon: reserveMethodIcon(method),
                  title: reserveMethodTitle(l, method),
                  subtitle: reserveMethodHint(l, method, trip, networks),
                  selected: state.method == method,
                  onTap: () => cubit.setMethod(method),
                ),
                _gap,
              ],
            ],
          ),
        ),
        ReservePriceCard(state: state, onOffer: () => _offer(context)),
        _gap,
        ReserveHint(icon: 'shield-check', text: l.shoppingReserveNothingNow),
        if (ReserveCashNote.shownFor(state)) ...[
          _gap,
          ReserveCashNote(state: state),
        ],
      ],
    );
  }
}

/// La relecture : trois lignes à corriger d'un toucher, le total, un mot
/// facultatif pour le voyageur, et la case douane au-delà de 500 €.
class _ReviewStep extends StatelessWidget {
  const _ReviewStep({required this.state, required this.fields});

  final ShoppingReserveState state;
  final ReserveFields fields;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ReserveReviewCard(
        state: state,
        onCorrect: context.read<ShoppingReserveCubit>().correct,
      ),
      if (state.items.isNotEmpty) ...[_gap, ReserveTotalCard(state: state)],
      if (ReserveCashNote.shownFor(state)) ...[
        _gap,
        ReserveCashNote(state: state),
      ],
      _gap,
      _Field(
        fieldKey: const Key('shopping-reserve-word'),
        label: context.l10n.shoppingReserveWord(
          reserveTravelerMid(context.l10n, state.trip),
        ),
        hint: '',
        controller: fields.word,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        maxLines: 4,
        maxLength: kShoppingReserveWordMax,
      ),
      if (state.highValue) ...[
        _gap,
        BidDisclaimerCheck(
          accepted: fields.customs,
          currency: state.currency,
          highValue: true,
        ),
      ],
    ],
  );
}
