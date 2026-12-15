import 'dart:io';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingOtherMerchantCode;
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

/// Écran 2 de « Faire une demande » quand l'expéditeur achète en ligne :
/// « Qu'est-ce que vous achetez ? ».
///
/// Dans l'ordre : le choix colis déjà prêt / achat en ligne ([header]), la
/// boutique (liste fixe ou « Autre » avec un nom libre), le contenu (mêmes
/// puces que l'écran ordinaire, [ParcelContentSection]), la valeur de la
/// commande ([ParcelValueField]), la date de livraison prévue chez le
/// voyageur (calendrier borné à [firstDate] et [lastDate]), les articles de
/// la sélection Yadony venus de « Trouver un voyageur » (vignette, nom,
/// prix, « Retirer » ; masqués du replay) et la capture du panier, jointe
/// par l'expéditeur : obligatoire sans article (« Prenez une capture de
/// votre panier, puis joignez-la ici. »), facultative avec. Plus de lien
/// du panier (lot 2b, D2) : il menait le voyageur à l'accueil du site. Pas
/// de photo du colis.
///
/// Aucun état métier : la saisie vit dans [controller] et dans les
/// contrôleurs de `CreateBidScreen`. Seul le premier champ signalé (dans
/// l'ordre d'affichage) défile, prend le focus et fait vibrer.
class ShoppingPurchaseStep extends StatefulWidget {
  const ShoppingPurchaseStep({
    super.key,
    required this.controller,
    required this.header,
    required this.acceptedContents,
    required this.refusedContents,
    required this.contents,
    required this.otherSelected,
    required this.otherCtrl,
    required this.valueCtrl,
    required this.currency,
    required this.highValue,
    required this.firstDate,
    required this.lastDate,
    required this.minDays,
    required this.gridSuggestions,
    required this.onAddSuggestion,
    required this.onDismissSuggestion,
    required this.highlighted,
    required this.attempt,
    this.otherMessage,
    this.onValueFocusLost,
    @visibleForTesting this.pickCapture,
  });

  final ShoppingPurchaseController controller;

  /// Choix « J'ai déjà le colis / Je l'achète en ligne », posé en tête.
  final Widget header;

  final List<String> acceptedContents;
  final List<String> refusedContents;
  final ValueNotifier<Set<String>> contents;
  final ValueNotifier<bool> otherSelected;
  final TextEditingController otherCtrl;

  /// Voir `ParcelStep.otherMessage`.
  final String? otherMessage;

  /// Valeur de la commande, dans la devise du trajet ([currency]).
  final TextEditingController valueCtrl;

  /// Devise du trajet (code ISO).
  final String currency;

  /// Valeur au-delà de 500 € : l'encart douane de l'écran 3 passe en
  /// version longue.
  final bool highValue;

  /// Première et dernière dates proposées par le calendrier : aujourd'hui et
  /// le départ moins le délai minimal ([shoppingDeliveryWindow]).
  final DateTime firstDate;
  final DateTime lastDate;

  /// Délai minimal entre la livraison et le départ, déjà borné.
  final int minDays;

  final List<AnnouncementGridItemModel> gridSuggestions;
  final void Function(AnnouncementGridItemModel) onAddSuggestion;
  final void Function(AnnouncementGridItemModel) onDismissSuggestion;

  /// Champs manquants à entourer d'orange (vide avant le premier « Suivant »).
  final Set<CreateBidField> highlighted;

  /// Compteur d'essais de « Suivant », transmis aux cadres orange.
  final int attempt;

  final VoidCallback? onValueFocusLost;

  /// Choix de la capture (tests). Par défaut : la galerie du téléphone, où se
  /// trouvent les captures d'écran.
  @visibleForTesting
  final Future<String?> Function()? pickCapture;

  @override
  State<ShoppingPurchaseStep> createState() => _ShoppingPurchaseStepState();
}

class _ShoppingPurchaseStepState extends State<ShoppingPurchaseStep> {
  // Focus des champs : bookkeeping local de saisie, aucun état métier.
  final _merchantNameFocus = FocusNode();
  final _valueFocus = FocusNode();

  ShoppingPurchaseController get _c => widget.controller;

  @override
  void dispose() {
    _merchantNameFocus.dispose();
    _valueFocus.dispose();
    super.dispose();
  }

  void _chooseMerchant(String code) {
    if (_c.merchant.value == code) return;
    _c.merchant.value = code;
    if (code != kShoppingOtherMerchantCode) return;
    // Le champ du nom naît à l'image suivante : le clavier s'ouvre dessus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _merchantNameFocus.requestFocus();
    });
  }

  Future<void> _pickDate() async {
    final first = widget.firstDate;
    final last = widget.lastDate;
    if (last.isBefore(first)) return;
    var initial = _c.deliveryDate.value ?? first;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: context.l10n.shoppingDeliveryPickerHelp,
    );
    if (picked == null || !mounted) return;
    _c.deliveryDate.value = DateTime(picked.year, picked.month, picked.day);
  }

  Future<void> _attachCapture() async {
    final l = context.l10n;
    try {
      final path = await (widget.pickCapture ?? _pickFromGallery)();
      if (path == null) return;
      await _c.attachCapture(path);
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

  /// Premier champ signalé dans l'ordre d'affichage.
  CreateBidField? _firstMissing() {
    final h = widget.highlighted;
    for (final field in [
      CreateBidField.merchant,
      CreateBidField.content,
      if (widget.otherSelected.value) CreateBidField.otherContent,
      CreateBidField.parcelValue,
      CreateBidField.deliveryDate,
      // Les articles sont affichés au-dessus de la capture.
      CreateBidField.itemImagesUploading,
      CreateBidField.cartProof,
    ]) {
      if (h.contains(field)) return field;
    }
    if (h.contains(CreateBidField.gridSuggestion) &&
        widget.gridSuggestions.isNotEmpty) {
      return CreateBidField.gridSuggestion;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = widget.highlighted;
    return ListenableBuilder(
      // Le premier champ signalé et les messages dépendent de la saisie.
      listenable: Listenable.merge([
        widget.otherSelected,
        _c.merchant,
        _c.deliveryDate,
        _c.captureState,
        _c.items,
        _c.pendingImages,
        _c.captureRequired,
      ]),
      builder: (context, _) {
        final first = _firstMissing();
        final withItems = _c.items.value.isNotEmpty;
        // Sans article, ou après le refus d'un back qui ignore les
        // articles, la capture est la preuve du panier.
        final captureMandatory = !withItems || _c.captureRequired.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.header,
            const SizedBox(height: DonySpacing.xl),
            Text(
              l.shoppingPurchaseTitle,
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1.15,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.xl),
            _SectionLabel(l.shoppingMerchantLabel),
            const SizedBox(height: DonySpacing.md),
            _buildMerchant(context, first),
            const SizedBox(height: DonySpacing.xl),
            ParcelContentSection(
              acceptedContents: widget.acceptedContents,
              refusedContents: widget.refusedContents,
              contents: widget.contents,
              otherSelected: widget.otherSelected,
              otherCtrl: widget.otherCtrl,
              highlighted: h,
              attempt: widget.attempt,
              scrollToContent: first == CreateBidField.content,
              scrollToOther: first == CreateBidField.otherContent,
              otherMessage: widget.otherMessage,
            ),
            const SizedBox(height: DonySpacing.xl),
            MissingFieldFrame(
              active: h.contains(CreateBidField.parcelValue),
              message: l.shoppingMissingValue,
              attempt: widget.attempt,
              scrollTarget: first == CreateBidField.parcelValue,
              focusNode: _valueFocus,
              radius: BorderRadius.circular(DonyRadius.card),
              child: _WhiteCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                ),
                child: ParcelValueField(
                  compact: true,
                  fieldKey: const Key('shopping-value-field'),
                  focusNode: _valueFocus,
                  controller: widget.valueCtrl,
                  currency: SupportedCurrency.fromCodeOrDefault(
                    widget.currency,
                  ),
                  highValue: widget.highValue,
                  showRequiredError: false,
                  onFocusLost: widget.onValueFocusLost ?? () {},
                ),
              ),
            ),
            const SizedBox(height: DonySpacing.xl),
            _SectionLabel(l.shoppingDeliveryLabel),
            const SizedBox(height: DonySpacing.md),
            _buildDeliveryDate(context, first),
            if (withItems) ...[
              const SizedBox(height: DonySpacing.xl),
              _SectionLabel(l.shoppingRequestItemsTitle),
              const SizedBox(height: DonySpacing.md),
              _buildItems(context, first),
            ],
            const SizedBox(height: DonySpacing.xl),
            if (captureMandatory)
              _SectionLabel(
                l.shoppingCartLabel,
                trailing: l.shoppingCartRequired,
              )
            else
              _SectionLabel(l.shoppingCartLabelOptional),
            const SizedBox(height: DonySpacing.md),
            _buildCart(
              context,
              first,
              withItems: withItems,
              mandatory: captureMandatory,
            ),
            if (widget.gridSuggestions.isNotEmpty) ...[
              const SizedBox(height: DonySpacing.xl),
              GridSuggestionFrame(
                suggestion: widget.gridSuggestions.first,
                currency: widget.currency,
                onAdd: widget.onAddSuggestion,
                onDismiss: widget.onDismissSuggestion,
                active: h.contains(CreateBidField.gridSuggestion),
                attempt: widget.attempt,
                scrollTarget: first == CreateBidField.gridSuggestion,
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildMerchant(BuildContext context, CreateBidField? first) {
    final l = context.l10n;
    final code = _c.merchant.value;
    final missing = widget.highlighted.contains(CreateBidField.merchant);
    final other = code == kShoppingOtherMerchantCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MissingFieldFrame(
          active: missing && !other,
          message: l.shoppingMissingMerchant,
          attempt: widget.attempt,
          scrollTarget: first == CreateBidField.merchant && !other,
          radius: BorderRadius.circular(DonyRadius.card),
          child: Wrap(
            spacing: DonySpacing.sm,
            runSpacing: DonySpacing.sm,
            children: [
              for (final m in kShoppingMerchants)
                ParcelChoiceChip(
                  key: Key('shopping-merchant-${m.code}'),
                  label: m.name,
                  selected: code == m.code,
                  onTap: () => _chooseMerchant(m.code),
                ),
              ParcelChoiceChip(
                key: const Key('shopping-merchant-other'),
                label: l.bidWizardOtherChip,
                selected: other,
                onTap: () => _chooseMerchant(kShoppingOtherMerchantCode),
              ),
            ],
          ),
        ),
        if (other) ...[
          const SizedBox(height: DonySpacing.base),
          MissingFieldFrame(
            active: missing,
            message: l.shoppingMissingMerchantName,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.merchant,
            focusNode: _merchantNameFocus,
            radius: BorderRadius.circular(DonyRadius.md),
            child: DonyTextField(
              key: const Key('shopping-merchant-name-field'),
              controller: _c.otherMerchantCtrl,
              focusNode: _merchantNameFocus,
              label: l.shoppingMerchantOtherLabel,
              hint: l.shoppingMerchantOtherHint,
              maxLength: kShoppingMerchantNameMaxLength,
              textCapitalization: TextCapitalization.words,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDeliveryDate(BuildContext context, CreateBidField? first) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = _c.deliveryDate.value;
    final format = DateFormat('EEE d MMM', l.localeName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MissingFieldFrame(
          active: widget.highlighted.contains(CreateBidField.deliveryDate),
          message: l.shoppingMissingDeliveryDate,
          attempt: widget.attempt,
          scrollTarget: first == CreateBidField.deliveryDate,
          radius: BorderRadius.circular(DonyRadius.card),
          child: _WhiteCard(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const Key('shopping-delivery-date'),
                borderRadius: BorderRadius.circular(DonyRadius.card),
                onTap: _pickDate,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.base,
                      vertical: DonySpacing.md,
                    ),
                    child: Row(
                      children: [
                        DonyIcon('calendar', size: 20, color: cs.primary),
                        const SizedBox(width: DonySpacing.md),
                        Expanded(
                          child: Text(
                            date == null
                                ? l.shoppingDeliveryPlaceholder
                                : format.format(date),
                            style: tt.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: date == null
                                  ? cs.onSurfaceVariant
                                  : cs.onSurface,
                            ),
                          ),
                        ),
                        DonyIcon(
                          'chevron-right',
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.xs),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
          child: Text(
            l.shoppingDeliveryHelp(
              format.format(widget.lastDate),
              widget.minDays,
            ),
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  /// Articles de la sélection qui partent avec la demande, masqués du
  /// replay, et l'envoi de leurs photos tant qu'il dure.
  Widget _buildItems(BuildContext context, CreateBidField? first) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final items = _c.items.value;
    return MissingFieldFrame(
      active: widget.highlighted.contains(CreateBidField.itemImagesUploading),
      message: l.shoppingItemsUploading,
      attempt: widget.attempt,
      scrollTarget: first == CreateBidField.itemImagesUploading,
      radius: BorderRadius.circular(DonyRadius.card),
      child: _WhiteCard(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.base,
          vertical: DonySpacing.sm,
        ),
        child: DonyReplayMask(
          child: Column(
            key: const Key('shopping-request-items'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in items) ...[
                ShoppingItemRow(
                  item: item,
                  keyPrefix: 'shopping-request',
                  onRemove: () => _c.removeItem(item.localId),
                ),
                if (item != items.last) const Divider(height: DonySpacing.base),
              ],
              if (_c.itemImagesUploading) ...[
                const SizedBox(height: DonySpacing.sm),
                Row(
                  key: const Key('shopping-request-items-uploading'),
                  children: [
                    // Icône fixe : l'envoi dure peu, et la ligne disparaît
                    // dès qu'il est fini.
                    DonyIcon('upload', size: 14, color: cs.onSurfaceVariant),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(
                      child: Text(
                        l.shoppingItemsUploading,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DonySpacing.xs),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCart(
    BuildContext context,
    CreateBidField? first, {
    required bool withItems,
    required bool mandatory,
  }) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final upload = _c.captureUpload;
    final message = switch (upload?.status) {
      BidPhotoUploadStatus.uploading => l.shoppingCartUploading,
      BidPhotoUploadStatus.failed => l.shoppingCartUploadFailed,
      // Sans article, la capture est la seule preuve possible ici (aucun
      // article ne s'ajoute depuis cet écran).
      _ when !withItems => l.shoppingMissingCapture,
      _ when _c.captureRequired.value => l.shoppingCartCaptureAlsoRequired,
      _ => l.shoppingCartProofMissing,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // L'app ne capture rien : l'expéditeur fait sa capture d'écran du
        // panier (sur le site du marchand), puis la joint ici. Sans article,
        // ou quand le back l'exige, c'est la preuve du panier.
        if (upload == null && mandatory) ...[
          Text(
            l.shoppingCartCaptureHint,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        MissingFieldFrame(
          active: widget.highlighted.contains(CreateBidField.cartProof),
          message: message,
          attempt: widget.attempt,
          scrollTarget: first == CreateBidField.cartProof,
          radius: BorderRadius.circular(DonyRadius.card),
          child: upload == null
              ? _AttachCaptureButton(onTap: _attachCapture)
              : _CaptureTile(upload: upload, onRemove: _c.removeCapture),
        ),
        const SizedBox(height: DonySpacing.xs),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: DonyIcon('eye', size: 14, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: DonySpacing.xs),
              Expanded(
                child: Text(
                  l.shoppingCartHelp,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Libellé d'une partie de l'écran, avec une petite mention à droite.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final style = tt.titleMedium?.copyWith(fontWeight: FontWeight.w800);
    final mention = trailing;
    if (mention == null) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          TextSpan(
            text: '  $mention',
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      style: style,
    );
  }
}

/// Carte blanche posée sur la page, comme à l'écran 3.
class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: child,
    );
  }
}

/// « Joindre une capture » en pleine largeur, tant qu'aucune n'est jointe.
class _AttachCaptureButton extends StatelessWidget {
  const _AttachCaptureButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(DonyRadius.md);
    return Semantics(
      button: true,
      child: Material(
        color: cs.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: cs.primary, width: 2),
        ),
        child: InkWell(
          key: const Key('shopping-cart-attach'),
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DonyIcon('image-plus', size: 20, color: cs.primary),
                  const SizedBox(width: DonySpacing.sm),
                  Flexible(
                    child: Text(
                      context.l10n.shoppingCartAttach,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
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

/// Capture jointe : vignette, état de l'envoi et croix pour la retirer.
class _CaptureTile extends StatelessWidget {
  const _CaptureTile({required this.upload, required this.onRemove});

  final BidPhotoUpload upload;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (String label, Color color) = switch (upload.status) {
      BidPhotoUploadStatus.ready => (l.shoppingCartAttached, cs.success),
      BidPhotoUploadStatus.uploading => (
        l.shoppingCartUploading,
        cs.onSurfaceVariant,
      ),
      BidPhotoUploadStatus.failed => (l.shoppingCartUploadFailed, cs.error),
    };
    return Container(
      key: const Key('shopping-cart-capture'),
      padding: const EdgeInsets.all(DonySpacing.sm),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        border: donyCardBorder(context),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DonyRadius.sm),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(upload.localPath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: cs.surfaceContainerHighest,
                      child: DonyIcon(
                        'image',
                        size: 22,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (upload.status == BidPhotoUploadStatus.uploading)
                    const ColoredBox(
                      color: Colors.black26,
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Text(
              label,
              style: tt.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: l.shoppingCartRemove,
            excludeSemantics: true,
            child: InkWell(
              key: const Key('shopping-cart-remove'),
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: SizedBox(
                width: kDonyMinTapTarget,
                height: kDonyMinTapTarget,
                child: Center(
                  child: DonyIcon('x', size: 18, color: cs.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
