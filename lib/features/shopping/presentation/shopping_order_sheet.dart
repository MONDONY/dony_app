import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show isValidShoppingCartUrl, kShoppingCartUrlMaxLength;
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_price_input.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Longueur maximale d'un numéro de commande acceptée par le back.
const int kShoppingOrderNumberMaxLength = 80;

/// Ouvre la feuille de commande depuis la fiche du colis, puis remplace la
/// fiche de l'écran par celle rendue par le back ([BidDetailReplaced]) : la
/// commande apparaît tout de suite, sans attendre le relevé suivant. Rend cette
/// fiche, nulle si rien n'a été enregistré.
Future<BidModel?> openShoppingOrderSheet(
  BuildContext context,
  BidModel bid, {
  ShoppingOrder? editing,
}) async {
  // Lu avant la feuille : elle vit sur le navigateur racine, et le pied qui
  // l'ouvre disparaît dès que la commande est enregistrée.
  final bids = context.read<BidBloc?>();
  final updated = await ShoppingOrderSheet.show(
    context,
    bid: bid,
    editing: editing,
  );
  if (updated != null) bids?.add(BidDetailReplaced(updated));
  return updated;
}

/// Feuille « C'est commandé ? » : l'expéditeur dit en un geste qu'il a passé
/// commande chez le marchand. La capture de la confirmation et le numéro sont
/// facultatifs : ils s'ajoutent plus tard, sur la même commande.
///
/// Le montant part toujours avec la commande (le back l'exige) : repris de la
/// valeur du colis et montré sur une ligne, « Modifier » le corrige. Sans
/// valeur connue, son champ s'ouvre et devient nécessaire. « Plus de détails
/// (facultatif) », replié, porte la date annoncée par la boutique dans sa
/// confirmation (vide tant qu'elle n'en a pas donné : l'app garde alors son
/// estimation) et le lien de suivi (`https` seulement).
///
/// Une commande existante ([editing]) s'ouvre dépliée, sous le titre « Votre
/// commande [marchand] », pour la compléter, la corriger ou la retirer.
///
/// « Oui, c'est commandé » et « Pas encore » (« Enregistrer » et « Supprimer
/// la commande » en modification) sont dans le pied collant ; les contrôleurs de texte vivent dans le `State` du
/// contenu. Rend la fiche du colis à jour, ou `null` si la feuille est
/// fermée sans rien enregistrer. Feuille masquée dans le replay, aucune
/// mesure du numéro ni du montant.
abstract final class ShoppingOrderSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/order';

  static Future<BidModel?> show(
    BuildContext context, {
    required BidModel bid,
    ShoppingOrder? editing,
    Future<String?> Function()? pickCapture,
  }) {
    final l = context.l10n;
    final merchant = bid.shopping?.merchantName.trim() ?? '';
    VoidCallback? submit;
    VoidCallback? remove;
    // Disposé par le State du contenu, jamais en `whenComplete` : la feuille
    // reste affichée pendant son animation de sortie.
    final canSubmit = ValueNotifier<bool>(false);
    return DonyBottomSheet.show<BidModel>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: editing == null
          ? l.shoppingOrderConfirmTitle
          : merchant.isEmpty
          ? l.shoppingOrderSheetTitleBare
          : l.shoppingOrderSheetTitle(merchant),
      subtitle: editing != null
          ? l.shoppingOrderSheetSubtitle(shoppingTravelerStart(l, bid))
          : merchant.isEmpty
          ? l.shoppingOrderConfirmSubtitleBare(shoppingTravelerMid(l, bid))
          : l.shoppingOrderConfirmSubtitle(
              shoppingTravelerMid(l, bid),
              merchant,
            ),
      wrapper: (child) => BlocProvider<ShoppingOrderCubit>(
        create: (_) => getIt<ShoppingOrderCubit>(),
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<bool>(
        valueListenable: canSubmit,
        builder: (_, enabled, _) =>
            BlocBuilder<ShoppingOrderCubit, ShoppingOrderState>(
              builder: (footerContext, state) {
                final busy =
                    state is ShoppingOrderUploading ||
                    state is ShoppingOrderSubmitting ||
                    state is ShoppingOrderDone;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DonyButton(
                      key: const Key('shopping-order-save'),
                      label: editing == null
                          ? l.shoppingOrderConfirmYes
                          : l.commonSave,
                      isLoading: busy,
                      onPressed: busy || !enabled ? null : () => submit?.call(),
                    ),
                    if (editing == null) ...[
                      const SizedBox(height: DonySpacing.xs),
                      DonyButton(
                        key: const Key('shopping-order-not-yet'),
                        label: l.shoppingOrderConfirmNo,
                        variant: DonyButtonVariant.ghost,
                        onPressed: busy
                            ? null
                            : () => Navigator.of(footerContext).pop(),
                      ),
                    ] else ...[
                      const SizedBox(height: DonySpacing.sm),
                      DonyButton(
                        key: const Key('shopping-order-delete'),
                        label: l.shoppingOrderDelete,
                        variant: DonyButtonVariant.destructiveGhost,
                        onPressed: busy ? null : () => remove?.call(),
                      ),
                    ],
                  ],
                );
              },
            ),
      ),
      child: _ShoppingOrderForm(
        bid: bid,
        editing: editing,
        pickCapture: pickCapture,
        canSubmit: canSubmit,
        onSubmitReady: (fn) => submit = fn,
        onDeleteReady: (fn) => remove = fn,
      ),
    );
  }
}

class _ShoppingOrderForm extends StatefulWidget {
  const _ShoppingOrderForm({
    required this.bid,
    required this.editing,
    required this.pickCapture,
    required this.canSubmit,
    required this.onSubmitReady,
    required this.onDeleteReady,
  });

  final BidModel bid;
  final ShoppingOrder? editing;
  final Future<String?> Function()? pickCapture;
  final ValueNotifier<bool> canSubmit;
  final void Function(VoidCallback) onSubmitReady;
  final void Function(VoidCallback) onDeleteReady;

  @override
  State<_ShoppingOrderForm> createState() => _ShoppingOrderFormState();
}

class _ShoppingOrderFormState extends State<_ShoppingOrderForm> {
  final _number = TextEditingController();
  final _amount = TextEditingController();
  final _tracking = TextEditingController();
  final _expanded = ValueNotifier<bool>(false);

  /// Le montant s'écrit dans son champ (sinon : une ligne et « Modifier »).
  final _amountOpen = ValueNotifier<bool>(false);
  final _date = ValueNotifier<DateTime?>(null);

  /// Capture jointe à envoyer (chemin local), ou `null`.
  final _capturePath = ValueNotifier<String?>(null);

  /// Clé de la capture déjà jointe à la commande modifiée, gardée telle
  /// quelle ; `null` une fois retirée ou remplacée.
  final _keptCaptureKey = ValueNotifier<String?>(null);

  late final String _currency;

  late final Listenable _form = Listenable.merge([_number, _amount, _tracking]);

  @override
  void initState() {
    super.initState();
    final bid = widget.bid;
    final editing = widget.editing;
    final value = bid.parcelValue;
    _currency = (editing?.currency.trim().isNotEmpty ?? false)
        ? editing!.currency
        : (bid.parcelValueCurrency?.trim().isNotEmpty ?? false)
        ? bid.parcelValueCurrency!
        : bid.currency;
    if (editing != null) {
      _number.text = editing.orderNumber;
      _tracking.text = editing.trackingUrl ?? '';
      _date.value = editing.expectedDeliveryDate;
      _keptCaptureKey.value = shoppingOrderCaptureKey(
        editing,
        senderId: bid.senderId,
      );
    }
    // Nouvelle commande : date vide. L'estimation de Yadony n'est jamais
    // préremplie, elle passerait pour une date annoncée par la boutique.
    final prefill = editing != null ? editing.amount : (value ?? 0);
    _prefillAmount = prefill > 0 ? prefill : null;
    // Commande existante : ses détails sont ouverts, on vient les compléter.
    _expanded.value = editing != null;
    _amountOpen.value = editing != null || _prefillAmount == null;
    _form.addListener(_revalidate);
    widget.onSubmitReady(_submit);
    widget.onDeleteReady(_delete);
  }

  /// Montant à préremplir, écrit à la première image dans la langue de
  /// l'écran (« 79,90 » en français, « 79.90 » en anglais).
  double? _prefillAmount;

  bool _prefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    _prefilled = true;
    final prefill = _prefillAmount;
    if (prefill != null) {
      _amount.text = _formatAmount(prefill, context.l10n.localeName);
    }
    // Première image : le pied collant n'est pas encore monté (il suit le
    // contenu dans la feuille), il lira cet état à sa création.
    _revalidate();
  }

  @override
  void dispose() {
    _form.removeListener(_revalidate);
    _number.dispose();
    _amount.dispose();
    _tracking.dispose();
    _expanded.dispose();
    _amountOpen.dispose();
    _date.dispose();
    _capturePath.dispose();
    _keptCaptureKey.dispose();
    widget.canSubmit.dispose();
    super.dispose();
  }

  /// « 79,90 » en français, « 79.90 » en anglais ; « 120 » sans centimes.
  static String _formatAmount(double value, String locale) {
    final cents = (value * 100).round();
    final text = cents % 100 == 0
        ? (cents ~/ 100).toString()
        : (cents / 100).toStringAsFixed(2);
    return locale.startsWith('fr') ? text.replaceAll('.', ',') : text;
  }

  /// Montant saisi, arrondi au centime, ou `null` s'il est vide, illisible
  /// ou nul. Même lecture que le prix d'un article
  /// ([readShoppingPriceInput]) : « 1.299,00 », « 1,299.00 » et
  /// « 1 299,00 » valent 1299.
  /// Dernier envoi sans numéro : un refus de ce champ se dit alors sous lui.
  bool _sentWithoutNumber = false;

  double? get _parsedAmount => readShoppingPriceInput(_amount.text).amount;

  bool get _trackingInvalid {
    final url = _tracking.text.trim();
    return url.isNotEmpty && !isValidShoppingCartUrl(url);
  }

  bool get _valid => _parsedAmount != null && !_trackingInvalid;

  void _revalidate() => widget.canSubmit.value = _valid;

  /// Code de boutique à mesurer : une boutique connue seulement, jamais le
  /// nom libre d'un « Autre ».
  String? get _merchantCode => shoppingMerchantAnalyticsCode(
    code: widget.bid.shopping?.merchantCode,
    name: widget.bid.shopping?.merchantName,
  );

  void _submit() {
    final amount = _parsedAmount;
    if (!_valid || amount == null) return;
    final tracking = _tracking.text.trim();
    final input = ShoppingOrderInput(
      orderNumber: _number.text.trim(),
      amount: amount,
      currency: _currency,
      expectedDeliveryDate: _date.value,
      trackingUrl: tracking.isEmpty ? null : tracking,
      captureKey: _capturePath.value == null ? _keptCaptureKey.value : null,
    );
    _sentWithoutNumber = input.orderNumber.isEmpty;
    FocusScope.of(context).unfocus();
    final cubit = context.read<ShoppingOrderCubit>();
    final editing = widget.editing;
    final merchant = _merchantCode;
    if (editing == null) {
      unawaited(
        cubit.addOrder(
          widget.bid.id,
          input,
          capturePath: _capturePath.value,
          merchant: merchant,
        ),
      );
    } else {
      unawaited(
        cubit.updateOrder(
          widget.bid.id,
          editing.id,
          input,
          capturePath: _capturePath.value,
          merchant: merchant,
        ),
      );
    }
  }

  Future<void> _delete() async {
    final editing = widget.editing;
    if (editing == null) return;
    final l = context.l10n;
    final cubit = context.read<ShoppingOrderCubit>();
    final confirmed = await DonyDialog.show(
      context,
      title: l.shoppingOrderDeleteTitle,
      message: l.shoppingOrderDeleteBody(shoppingTravelerStart(l, widget.bid)),
      confirmLabel: l.commonDelete,
      variant: DonyDialogVariant.destructive,
      iconAsset: 'trash-2',
    );
    if (confirmed != true || !mounted) return;
    unawaited(
      cubit.deleteOrder(widget.bid.id, editing.id, merchant: _merchantCode),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 1, now.month, now.day);
    final last = DateTime(now.year + 1, now.month, now.day);
    var initial = _date.value ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: context.l10n.shoppingOrderDateLabel,
    );
    if (picked == null || !mounted) return;
    _date.value = DateTime(picked.year, picked.month, picked.day);
  }

  Future<void> _attachCapture() async {
    final l = context.l10n;
    try {
      final path = await (widget.pickCapture ?? _pickFromGallery)();
      if (path == null || !mounted) return;
      _capturePath.value = path;
      _keptCaptureKey.value = null;
    } catch (_) {
      if (!mounted) return;
      DonySnackbar.show(
        context,
        message: l.shoppingCaptureFailed,
        type: DonySnackbarType.error,
      );
    }
  }

  static Future<String?> _pickFromGallery() async {
    final file = await getIt<DonyMediaService>().pick(
      source: ImageSource.gallery,
    );
    return file?.path;
  }

  void _removeCapture() {
    _capturePath.value = null;
    _keptCaptureKey.value = null;
  }

  void _onState(BuildContext context, ShoppingOrderState state) {
    if (state is! ShoppingOrderDone) return;
    final l = context.l10n;
    DonySnackbar.show(
      context,
      message: state.deleted ? l.shoppingOrderDeleted : l.shoppingOrderSaved,
      type: DonySnackbarType.success,
    );
    Navigator.of(context).pop(state.bid);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ShoppingOrderCubit, ShoppingOrderState>(
      listener: _onState,
      builder: (context, state) {
        final busy =
            state is ShoppingOrderUploading || state is ShoppingOrderSubmitting;
        return PopScope(
          // Pas de fermeture pendant l'envoi : la commande partirait sans que
          // l'expéditeur sache si elle est enregistrée.
          canPop: !busy,
          child: ListenableBuilder(
            listenable: Listenable.merge([
              _expanded,
              _amountOpen,
              _date,
              _capturePath,
              _keptCaptureKey,
              _tracking,
              _amount,
            ]),
            builder: (context, _) =>
                _content(context, state is ShoppingOrderFailure ? state : null),
          ),
        );
      },
    );
  }

  Widget _content(BuildContext context, ShoppingOrderFailure? failure) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final expanded = _expanded.value;
    final isNew = widget.editing == null;
    // Back d'avant ce lot : le numéro y est encore obligatoire.
    final error = failure?.error;
    final numberMissing =
        _sentWithoutNumber &&
        error is ValidationException &&
        (error.errors?.containsKey('orderNumber') ?? false);
    final capture = _CaptureRow(
      path: _capturePath.value,
      kept: _keptCaptureKey.value != null,
      compact: !isNew,
      onAttach: _attachCapture,
      onRemove: _removeCapture,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Modification : le numéro ouvre la feuille ; sans cette place, son
        // libellé flottant est rogné par l'en-tête.
        if (isNew) ...[
          capture,
          const SizedBox(height: DonySpacing.base),
        ] else
          const SizedBox(height: DonySpacing.sm),
        DonyTextField(
          key: const Key('shopping-order-number'),
          controller: _number,
          label: isNew ? l.shoppingOrderNumberOr : l.shoppingOrderNumberLabel,
          hint: l.shoppingOrderNumberHint,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            LengthLimitingTextInputFormatter(kShoppingOrderNumberMaxLength),
          ],
          errorText: numberMissing ? l.shoppingOrderNumberRequired : null,
        ),
        if (isNew && !numberMissing) ...[
          const SizedBox(height: DonySpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: Text(
              l.shoppingOrderAddLater,
              key: const Key('shopping-order-later'),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.base),
        // Envoyé avec la commande et montré ensuite comme « Montant payé » :
        // toujours sous les yeux, jamais replié avec les détails.
        if (!_amountOpen.value)
          _AmountRow(
            amount: _parsedAmount ?? 0,
            currency: _currency,
            onEdit: () => _amountOpen.value = true,
          )
        else
          DonyTextField(
            key: const Key('shopping-order-amount'),
            controller: _amount,
            label: l.shoppingOrderAmountLabel,
            requiredLabel: true,
            suffixIcon: SizedBox(
              width: 56,
              child: Center(
                child: Text(
                  _currency.toUpperCase(),
                  style: tt.titleSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]')),
              LengthLimitingTextInputFormatter(14),
            ],
            textInputAction: TextInputAction.done,
            errorText: _amount.text.trim().isNotEmpty && _parsedAmount == null
                ? l.shoppingOrderAmountInvalid
                : null,
          ),
        if (isNew && _prefillAmount != null) ...[
          const SizedBox(height: DonySpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: Text(
              l.shoppingOrderAmountPrefilled,
              key: const Key('shopping-order-amount-help'),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.base),
        _MoreDetailsHeader(
          expanded: expanded,
          onTap: () => _expanded.value = !expanded,
        ),
        if (!expanded) ...[
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.shoppingOrderMoreHelp,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ] else ...[
          const SizedBox(height: DonySpacing.base),
          _DateRow(
            date: _date.value,
            onTap: _pickDate,
            onClear: () => _date.value = null,
          ),
          const SizedBox(height: DonySpacing.base),
          DonyTextField(
            key: const Key('shopping-order-tracking'),
            controller: _tracking,
            label: l.shoppingOrderTrackingLabel,
            hint: l.shoppingOrderTrackingHint,
            keyboardType: TextInputType.url,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              LengthLimitingTextInputFormatter(kShoppingCartUrlMaxLength),
            ],
            errorText: _trackingInvalid ? l.shoppingOrderTrackingInvalid : null,
          ),
          if (!isNew) ...[const SizedBox(height: DonySpacing.base), capture],
        ],
        if (failure != null && !numberMissing) ...[
          const SizedBox(height: DonySpacing.md),
          Builder(
            builder: (context) {
              final p = ErrorPresenter.resolve(failure.error, l10n: l);
              return DonyStatusBanner(
                key: const Key('shopping-order-error'),
                type: DonyStatusBannerType.error,
                iconAsset: 'circle-alert',
                title: p.title,
                message: p.message,
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Montant repris de la demande, sur une ligne : « Montant payé », la valeur
/// et « Modifier ». Il part avec la commande et se verra ensuite sur la fiche :
/// jamais caché.
class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.amount,
    required this.currency,
    required this.onEdit,
  });

  final double amount;
  final String currency;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      key: const Key('shopping-order-amount-row'),
      padding: const EdgeInsetsDirectional.only(start: DonySpacing.base),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.shoppingOrderAmountLabel,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  formatPriceIn(amount, currency),
                  style: tt.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            key: const Key('shopping-order-amount-edit'),
            onPressed: onEdit,
            child: Text(l.commonEdit, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
  }
}

/// « Plus de détails (facultatif) », ligne repliable.
class _MoreDetailsHeader extends StatelessWidget {
  const _MoreDetailsHeader({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: expanded,
      child: Material(
        color: donyInsetCardColor(context),
        borderRadius: BorderRadius.circular(DonyRadius.field),
        child: InkWell(
          key: const Key('shopping-order-more'),
          borderRadius: BorderRadius.circular(DonyRadius.field),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.md,
              ),
              child: Row(
                children: [
                  DonyIcon('plus', size: 18, color: cs.primary),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: l.shoppingOrderMoreDetails),
                          const TextSpan(text: ' '),
                          TextSpan(
                            text: l.shoppingOrderOptional,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: DonyIcon(
                      'chevron-down',
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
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

/// Date annoncée par la boutique (facultative), choisie dans le calendrier ;
/// une croix l'efface, à la place du chevron. Sans elle, une date choisie par
/// erreur passerait pour une annonce de la boutique, montrée au voyageur.
class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.date,
    required this.onTap,
    required this.onClear,
  });

  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final value = date;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DonyRadius.field),
        side: BorderSide(color: cs.outline),
      ),
      child: InkWell(
        key: const Key('shopping-order-date'),
        borderRadius: BorderRadius.circular(DonyRadius.field),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: DonySpacing.base,
              end: DonySpacing.xs,
            ),
            child: Row(
              children: [
                DonyIcon('calendar', size: 20, color: cs.primary),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: DonySpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.shoppingOrderDateLabel,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          value == null
                              ? l.shoppingOrderDateUnknown
                              : shoppingDayLabel(l, value),
                          style: tt.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: value == null
                                ? cs.onSurfaceVariant
                                : cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Même place pour la croix et le chevron : la ligne ne bouge
                // pas quand la date est posée ou effacée.
                if (value == null)
                  SizedBox.square(
                    dimension: kMinInteractiveDimension,
                    child: Center(
                      child: DonyIcon(
                        'chevron-right',
                        size: 18,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  IconButton(
                    key: const Key('shopping-order-date-clear'),
                    tooltip: l.shoppingOrderDateClear,
                    onPressed: onClear,
                    icon: DonyIcon('x', size: 18, color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Capture de la confirmation : jointe (nom du fichier, ou « Capture jointe »
/// pour celle déjà enregistrée) avec une croix, ou bouton pour en joindre une.
/// En tête de « C'est commandé ? », le bouton dit quelle page capturer ; en
/// modification ([compact]), une ligne sous son libellé.
class _CaptureRow extends StatelessWidget {
  const _CaptureRow({
    required this.path,
    required this.kept,
    required this.compact,
    required this.onAttach,
    required this.onRemove,
  });

  final String? path;
  final bool kept;
  final bool compact;
  final VoidCallback onAttach;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final local = path;
    final attached = local != null || kept;
    final name = local == null
        ? l.shoppingOrderCaptureAttached
        : local.split(RegExp(r'[\\/]')).last;
    final help = !compact && !attached;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact) ...[
          Text(
            l.shoppingOrderCaptureLabel,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.xs),
        ],
        Material(
          color: donyInsetCardColor(context),
          borderRadius: BorderRadius.circular(DonyRadius.field),
          child: InkWell(
            key: const Key('shopping-order-capture'),
            borderRadius: BorderRadius.circular(DonyRadius.field),
            onTap: onAttach,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 52 : 72),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: DonySpacing.base,
                  end: DonySpacing.xs,
                  top: compact ? 0 : DonySpacing.md,
                  bottom: compact ? 0 : DonySpacing.md,
                ),
                child: Row(
                  children: [
                    DonyIcon(
                      attached ? 'image' : 'image-plus',
                      size: compact ? 20 : 24,
                      color: cs.primary,
                    ),
                    const SizedBox(width: DonySpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            attached
                                ? name
                                : compact
                                ? l.shoppingOrderCaptureAdd
                                : l.shoppingOrderCaptureAddShort,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleSmall?.copyWith(
                              color: attached ? cs.onSurface : cs.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (help)
                            Text(
                              l.shoppingOrderCaptureHelp,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (attached)
                      IconButton(
                        key: const Key('shopping-order-capture-remove'),
                        tooltip: l.shoppingOrderCaptureRemove,
                        onPressed: onRemove,
                        icon: DonyIcon(
                          'x',
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                      )
                    else
                      const SizedBox(width: DonySpacing.md, height: 44),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
