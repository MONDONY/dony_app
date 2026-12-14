import 'dart:async';
import 'dart:io';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show isValidShoppingCartUrl, kShoppingCartUrlMaxLength;
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// État du bouton « Ajouter l'article » : saisie recevable, ajout en cours.
typedef _SubmitState = ({bool valid, bool busy});

/// Feuille « Ajouter l'article à la main », proposée quand la fiche produit
/// ne se lit pas (pas d'informations, cadre de paiement, réponse
/// illisible) : nom (prérempli avec le titre de la page, 200 caractères au
/// plus), prix facultatif et sa devise (euro par défaut), lien de l'article
/// (prérempli avec la page, `https` seulement, fragment retiré), photo
/// facultative (galerie, `DonyMediaService`).
///
/// « Ajouter l'article » est dans le pied collant, grisé tant que la saisie
/// n'est pas recevable ; les contrôleurs de texte vivent dans le `State` du
/// contenu, qui confie la soumission au pied par `onSubmitReady`. Rend
/// l'issue de l'ajout (et l'annonce par un message), ou `null` si la
/// feuille est fermée sans rien ajouter (la photo choisie est alors
/// effacée). Masquée du replay.
abstract final class ShoppingManualItemSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/manual-item';

  static Future<ShoppingSelectionAdd?> show(
    BuildContext context, {
    required Uri productUrl,
    required String title,
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
    String? siteHost,
    Future<String?> Function()? pickPhoto,
  }) {
    VoidCallback? submit;
    // Disposé par le State du contenu, jamais en `whenComplete` : la feuille
    // reste affichée pendant son animation de sortie.
    final form = ValueNotifier<_SubmitState>((valid: false, busy: false));
    return DonyBottomSheet.show<ShoppingSelectionAdd>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: context.l10n.shoppingSelectionManualTitle,
      // Boutique de l'article : nom de la vitrine, ou hôte d'un autre site.
      subtitle: merchantName,
      wrapper: (child) => BlocProvider<ShoppingSelectionCubit>(
        create: (_) => getIt<ShoppingSelectionCubit>(),
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<_SubmitState>(
        valueListenable: form,
        builder: (context, state, _) => DonyButton(
          key: const Key('shopping-manual-submit'),
          label: context.l10n.shoppingSelectionManualSubmit,
          iconAsset: 'plus',
          isLoading: state.busy,
          onPressed: state.valid && !state.busy ? () => submit?.call() : null,
        ),
      ),
      child: _ManualItemForm(
        productUrl: productUrl,
        title: title,
        merchantKey: merchantKey,
        merchantCode: merchantCode,
        merchantName: merchantName,
        siteHost: siteHost,
        pickPhoto: pickPhoto,
        form: form,
        onSubmitReady: (fn) => submit = fn,
      ),
    );
  }
}

class _ManualItemForm extends StatefulWidget {
  const _ManualItemForm({
    required this.productUrl,
    required this.title,
    required this.merchantKey,
    required this.merchantCode,
    required this.merchantName,
    required this.siteHost,
    required this.pickPhoto,
    required this.form,
    required this.onSubmitReady,
  });

  final Uri productUrl;
  final String title;
  final String merchantKey;
  final String? merchantCode;
  final String merchantName;

  /// Hôte du site ouvert : un lien d'un autre site range l'article sous son
  /// propre hôte (`ShoppingSelectionCubit.addManual`).
  final String? siteHost;
  final Future<String?> Function()? pickPhoto;
  final ValueNotifier<_SubmitState> form;
  final void Function(VoidCallback) onSubmitReady;

  @override
  State<_ManualItemForm> createState() => _ManualItemFormState();
}

class _ManualItemFormState extends State<_ManualItemForm> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _link = TextEditingController();
  final _currency = ValueNotifier<String>(SupportedCurrency.eur.code);
  final _photo = ValueNotifier<String?>(null);

  late final Listenable _fields = Listenable.merge([_name, _price, _link]);

  /// Lu une fois : la photo choisie s'efface par lui si rien n'est ajouté,
  /// même pendant le démontage.
  late final ShoppingSelectionCubit _cubit;

  /// La photo a été confiée à la sélection : elle n'est plus à effacer ici.
  bool _handedOver = false;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<ShoppingSelectionCubit>();
    _name.text = widget.title;
    _link.text = widget.productUrl.toString();
    _fields.addListener(_revalidate);
    widget.onSubmitReady(() => unawaited(_submit()));
    // Première image : le pied collant n'est pas encore monté (il suit le
    // contenu dans la feuille), il lira cet état à sa création.
    _revalidate();
  }

  @override
  void dispose() {
    _fields.removeListener(_revalidate);
    final photo = _photo.value;
    if (!_handedOver && photo != null) unawaited(_cubit.discardPhoto(photo));
    _name.dispose();
    _price.dispose();
    _link.dispose();
    _currency.dispose();
    _photo.dispose();
    widget.form.dispose();
    super.dispose();
  }

  bool get _nameValid => shoppingProductCleanText(_name.text) != null;

  bool get _linkValid => isValidShoppingCartUrl(_link.text.trim());

  /// Prix saisi, arrondi au centime ; nul s'il est vide ou hors de
  /// ]0 ; 100 000].
  double? get _parsedPrice {
    final value = parsePriceInput(_price.text.replaceAll(RegExp(r'\s'), ''));
    if (value == null || !value.isFinite || value > kShoppingItemMaxPrice) {
      return null;
    }
    return (value * 100).roundToDouble() / 100;
  }

  bool get _priceValid => _price.text.trim().isEmpty || (_parsedPrice ?? 0) > 0;

  bool get _valid => _nameValid && _linkValid && _priceValid;

  void _revalidate() {
    final busy = widget.form.value.busy;
    widget.form.value = (valid: _valid, busy: busy);
  }

  Future<void> _submit() async {
    if (!_valid || widget.form.value.busy) return;
    FocusScope.of(context).unfocus();
    widget.form.value = (valid: true, busy: true);
    final price = _price.text.trim().isEmpty ? null : _parsedPrice;
    _handedOver = true;
    final result = await _cubit.addManual(
      name: _name.text,
      productUrl: Uri.parse(_link.text.trim()),
      priceAmount: price,
      priceCurrency: price == null ? null : _currency.value,
      photoPath: _photo.value,
      merchantKey: widget.merchantKey,
      merchantCode: widget.merchantCode,
      merchantName: widget.merchantName,
      siteHost: widget.siteHost,
    );
    if (!mounted) return;
    Navigator.of(context).pop(result);
    // La feuille s'en va : le message s'affiche sur l'écran du site.
    if (result != null) _announce(result);
  }

  void _announce(ShoppingSelectionAdd result) {
    final l = context.l10n;
    final (message, type) = switch (result) {
      ShoppingSelectionAdd.added => (
        l.shoppingSelectionAdded,
        DonySnackbarType.success,
      ),
      ShoppingSelectionAdd.replaced => (
        l.shoppingSelectionReplaced,
        DonySnackbarType.info,
      ),
      ShoppingSelectionAdd.full => (
        l.shoppingSelectionFull,
        DonySnackbarType.warning,
      ),
    };
    DonySnackbar.show(context, message: message, type: type);
  }

  Future<void> _attachPhoto() async {
    final l = context.l10n;
    try {
      final path = await (widget.pickPhoto ?? _pickFromGallery)();
      if (path == null || !mounted) return;
      final previous = _photo.value;
      _photo.value = path;
      if (previous != null && previous != path) {
        unawaited(_cubit.discardPhoto(previous));
      }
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

  void _removePhoto() {
    final previous = _photo.value;
    _photo.value = null;
    if (previous != null) unawaited(_cubit.discardPhoto(previous));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_SubmitState>(
      valueListenable: widget.form,
      // Pas de fermeture pendant l'ajout : la photo est en train d'être
      // rangée.
      builder: (context, state, child) =>
          PopScope(canPop: !state.busy, child: child!),
      child: ListenableBuilder(
        listenable: Listenable.merge([_fields, _currency, _photo]),
        builder: (context, _) => _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l = context.l10n;
    final link = _link.text.trim();
    final priceText = _price.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyTextField(
          key: const Key('shopping-manual-name'),
          controller: _name,
          label: l.shoppingSelectionManualName,
          requiredLabel: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            LengthLimitingTextInputFormatter(kShoppingProductNameMaxChars),
          ],
        ),
        const SizedBox(height: DonySpacing.base),
        DonyTextField(
          key: const Key('shopping-manual-price'),
          controller: _price,
          label: l.shoppingSelectionManualPrice,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]')),
            LengthLimitingTextInputFormatter(12),
          ],
          errorText: priceText.isNotEmpty && _parsedPrice == null
              ? l.shoppingOrderAmountInvalid
              : null,
          suffixIcon: _CurrencyMenu(
            value: _currency.value,
            onSelected: (code) => _currency.value = code,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        DonyTextField(
          key: const Key('shopping-manual-link'),
          controller: _link,
          label: l.shoppingSelectionManualLink,
          requiredLabel: true,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            LengthLimitingTextInputFormatter(kShoppingCartUrlMaxLength),
          ],
          errorText: link.isNotEmpty && !_linkValid
              ? l.shoppingSelectionManualBadLink
              : null,
          errorMaxLines: 2,
        ),
        const SizedBox(height: DonySpacing.base),
        _PhotoRow(
          path: _photo.value,
          onAttach: () => unawaited(_attachPhoto()),
          onRemove: _removePhoto,
        ),
      ],
    );
  }
}

/// Devise du prix, à droite du champ : euro par défaut, les devises de
/// l'app au choix.
class _CurrencyMenu extends StatelessWidget {
  const _CurrencyMenu({required this.value, required this.onSelected});

  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return PopupMenuButton<String>(
      key: const Key('shopping-manual-currency'),
      tooltip: context.l10n.prefsSectionCurrency,
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final currency in SupportedCurrency.values)
          PopupMenuItem<String>(
            value: currency.code,
            child: Text(currency.code),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: tt.titleSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: DonySpacing.xs),
            DonyIcon('chevron-down', size: 14, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// Photo de l'article : « Joindre une photo », ou la vignette de la photo
/// jointe avec une croix pour la retirer (toucher la ligne la remplace).
class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.path,
    required this.onAttach,
    required this.onRemove,
  });

  final String? path;
  final VoidCallback onAttach;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final local = path;
    return Material(
      color: donyInsetCardColor(context),
      borderRadius: BorderRadius.circular(DonyRadius.field),
      child: InkWell(
        key: const Key('shopping-manual-photo'),
        borderRadius: BorderRadius.circular(DonyRadius.field),
        onTap: onAttach,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: DonySpacing.base,
              end: DonySpacing.xs,
            ),
            child: Row(
              children: [
                if (local == null)
                  DonyIcon('image-plus', size: 20, color: cs.primary)
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(DonyRadius.sm),
                    child: SizedBox.square(
                      dimension: 40,
                      child: Image.file(
                        File(local),
                        fit: BoxFit.cover,
                        cacheWidth:
                            (40 * MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        errorBuilder: (_, _, _) =>
                            DonyIcon('image', size: 20, color: cs.primary),
                      ),
                    ),
                  ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Text(
                    local == null
                        ? l.shoppingSelectionManualPhoto
                        : l.shoppingSelectionManualPhotoAttached,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleSmall?.copyWith(
                      color: local == null ? cs.primary : cs.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (local != null)
                  IconButton(
                    key: const Key('shopping-manual-photo-remove'),
                    tooltip: l.shoppingSelectionRemove,
                    onPressed: onRemove,
                    icon: DonyIcon('x', size: 18, color: cs.onSurfaceVariant),
                  )
                else
                  const SizedBox(height: 44),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
