import 'dart:async';
import 'dart:io';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_price_input.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// État du bouton « Valider » : saisie recevable, enregistrement en cours.
typedef _SubmitState = ({bool valid, bool busy});

/// Feuille de précisions d'un article de la sélection Yadony (C4, lot 2c ;
/// ancienne feuille d'ajout à la main), ouverte après CHAQUE ajout depuis
/// le site d'un marchand :
/// - titre « Ajouté à votre sélection » juste après un ajout ([justAdded],
///   c'est la confirmation de l'ajout), sinon « Précisions de l'article » ;
/// - aperçu : nom de l'article et son lien, déjà nettoyé
///   (`ShoppingSelectionItem.productUrl` : suivi et session retirés ; jamais
///   l'adresse brute de la page), masqué du replay ;
/// - quantité, de 1 à 99 (« Une de moins », « Une de plus ») ;
/// - « Taille, couleur, précisions », texte libre de 120 unités UTF-16 au
///   plus (la mesure du back) ;
/// - nom (prérempli) seulement pour un article au titre de la page ; prix et
///   devise seulement s'il n'a pas de prix (devise d'un autre article de la
///   boutique, sinon euro) ; « Joindre une photo » seulement s'il n'a pas
///   d'image.
///
/// Pied collant : « Passer » et « Valider » côte à côte. La soumission
/// passe au pied par `onSubmitReady` ; les contrôleurs de texte vivent dans
/// le `State` du contenu. Toute fermeture sans « Valider » (« Passer »,
/// glissement, retour) appelle `ShoppingSelectionCubit.detailsSkipped`, une
/// seule fois. Une fusion avec une ligne identique est annoncée par un
/// message sur l'écran appelant. Masquée du replay.
abstract final class ShoppingItemDetailsSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/item-details';

  static Future<void> show(
    BuildContext context, {
    required String localId,
    bool justAdded = false,
    Future<String?> Function()? pickPhoto,
  }) async {
    final item = ShoppingSelectionStore.byLocalId(localId);
    if (item == null) return;
    final l = context.l10n;
    // Le message de fusion s'affiche par le navigateur racine, lu avant
    // l'attente : l'appelant (barre du site) peut disparaître entre-temps,
    // par exemple clavier ouvert.
    final host = Navigator.of(context, rootNavigator: true).context;
    // Cubit à la feuille : il reçoit aussi « Passer » une fois la feuille
    // fermée, puis il est fermé.
    final cubit = getIt<ShoppingSelectionCubit>();
    VoidCallback? submit;
    // Disposé par le State du contenu, jamais en `whenComplete` : la feuille
    // reste affichée pendant son animation de sortie.
    final form = ValueNotifier<_SubmitState>((valid: true, busy: false));
    var saved = false;
    var merged = false;
    await DonyBottomSheet.show<void>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: justAdded
          ? l.shoppingSelectionAdded
          : l.shoppingItemDetailsEditTitle,
      // Boutique de l'article : nom de la vitrine, ou hôte d'un autre site.
      subtitle: item.merchantName,
      wrapper: (child) => BlocProvider<ShoppingSelectionCubit>.value(
        value: cubit,
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<_SubmitState>(
        valueListenable: form,
        builder: (context, state, _) => Row(
          children: [
            Expanded(
              child: DonyButton(
                key: const Key('shopping-details-skip'),
                label: context.l10n.shoppingItemDetailsSkip,
                variant: DonyButtonVariant.secondary,
                onPressed: state.busy
                    ? null
                    : () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(width: DonySpacing.md),
            Expanded(
              child: DonyButton(
                key: const Key('shopping-details-save'),
                label: context.l10n.shoppingItemDetailsSave,
                isLoading: state.busy,
                onPressed: state.valid && !state.busy
                    ? () => submit?.call()
                    : null,
              ),
            ),
          ],
        ),
      ),
      child: _DetailsForm(
        item: item,
        pickPhoto: pickPhoto,
        form: form,
        onSubmitReady: (fn) => submit = fn,
        onSaving: () => saved = true,
        onSaved: (value) => merged = value,
      ),
    );
    if (!saved) merged = await cubit.detailsSkipped(localId);
    unawaited(cubit.close());
    if (merged && host.mounted) {
      DonySnackbar.show(host, message: l.shoppingSelectionMerged);
    }
  }
}

/// Borne la saisie à [maxUnits] unités UTF-16 (la mesure du back), sans
/// jamais couper un caractère en deux (émoji, accent combiné) :
/// - composition en cours (IME, Gboard) : la valeur passe telle quelle,
///   composition comprise ; elle est bornée quand la composition se termine ;
/// - sinon seul le segment inséré (frappe, collage, remplacement d'une
///   sélection, composition qui se termine) est coupé : ce qui précède et ce
///   qui suit restent, le curseur se place juste après l'insertion ; plus
///   aucune place, la valeur précédente est gardée.
@visibleForTesting
class ShoppingUtf16LengthFormatter extends TextInputFormatter {
  const ShoppingUtf16LengthFormatter(this.maxUnits);

  final int maxUnits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= maxUnits) return newValue;
    // Ne jamais casser une composition : bornée à sa fin.
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final old = oldValue.text;
    final text = newValue.text;
    // Zone remplacée dans l'ancienne valeur : la composition qui se termine,
    // sinon la sélection (vide : simple curseur).
    final TextRange region =
        oldValue.composing.isValid && !oldValue.composing.isCollapsed
        ? oldValue.composing
        : oldValue.selection.isValid
        ? TextRange(
            start: oldValue.selection.start,
            end: oldValue.selection.end,
          )
        : TextRange.collapsed(old.length);
    final prefix = old.substring(0, region.start.clamp(0, old.length));
    final suffix = old.substring(region.end.clamp(prefix.length, old.length));
    if (text.length >= prefix.length + suffix.length &&
        text.startsWith(prefix) &&
        text.endsWith(suffix)) {
      final inserted = text.substring(
        prefix.length,
        text.length - suffix.length,
      );
      final cut = _fit(inserted, maxUnits - prefix.length - suffix.length);
      if (cut.isEmpty && old.length <= maxUnits) return oldValue;
      final result = '$prefix$cut$suffix';
      if (result.length <= maxUnits) {
        return TextEditingValue(
          text: result,
          selection: TextSelection.collapsed(
            offset: prefix.length + cut.length,
          ),
        );
      }
    }
    // Forme inattendue (texte remplacé en entier) : la fin est coupée.
    final cut = _fit(text, maxUnits);
    return TextEditingValue(
      text: cut,
      selection: TextSelection.collapsed(
        offset: newValue.selection.baseOffset.clamp(0, cut.length),
      ),
    );
  }

  /// Début de [text] en graphèmes entiers, [room] unités UTF-16 au plus.
  static String _fit(String text, int room) {
    if (room <= 0) return '';
    final buffer = StringBuffer();
    for (final char in text.characters) {
      if (buffer.length + char.length > room) break;
      buffer.write(char);
    }
    return buffer.toString();
  }
}

class _DetailsForm extends StatefulWidget {
  const _DetailsForm({
    required this.item,
    required this.pickPhoto,
    required this.form,
    required this.onSubmitReady,
    required this.onSaving,
    required this.onSaved,
  });

  /// Ligne telle qu'à l'ouverture de la feuille.
  final ShoppingSelectionItem item;
  final Future<String?> Function()? pickPhoto;
  final ValueNotifier<_SubmitState> form;
  final void Function(VoidCallback) onSubmitReady;

  /// « Valider » touché : la fermeture qui suit n'est pas un « Passer ».
  final VoidCallback onSaving;

  /// Précisions enregistrées ; vrai s'il y a eu fusion.
  final ValueChanged<bool> onSaved;

  @override
  State<_DetailsForm> createState() => _DetailsFormState();
}

class _DetailsFormState extends State<_DetailsForm> {
  final _options = TextEditingController();
  final _name = TextEditingController();
  final _price = TextEditingController();
  late final ValueNotifier<int> _quantity;
  late final ValueNotifier<String> _currency;
  final _photo = ValueNotifier<String?>(null);

  late final Listenable _fields = Listenable.merge([_name, _price]);

  /// Lu une fois : la photo choisie s'efface par lui si rien n'est
  /// enregistré, même pendant le démontage.
  late final ShoppingSelectionCubit _cubit;

  /// La photo a été confiée à la sélection : elle n'est plus à effacer ici.
  bool _handedOver = false;

  ShoppingSelectionItem get _item => widget.item;

  /// Nom modifiable : seulement pour un article au titre de la page.
  bool get _withName => _item.source == ShoppingItemSource.title;

  /// Prix à compléter : seulement pour un article sans prix lu.
  bool get _withPrice => _item.priceAmount == null;

  /// Photo à joindre : seulement pour un article sans image.
  bool get _withPhoto => _item.localImagePath == null;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<ShoppingSelectionCubit>();
    _quantity = ValueNotifier(
      _item.quantity.clamp(1, kShoppingItemQuantityMax),
    );
    _currency = ValueNotifier(_defaultCurrency(_item));
    _options.text = _item.options ?? '';
    _name.text = _item.name;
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
    _options.dispose();
    _name.dispose();
    _price.dispose();
    _quantity.dispose();
    _currency.dispose();
    _photo.dispose();
    widget.form.dispose();
    super.dispose();
  }

  /// Devise proposée pour un prix à saisir : celle d'un autre article de la
  /// même boutique qui a un prix dans une devise de l'app, sinon l'euro.
  static String _defaultCurrency(ShoppingSelectionItem item) {
    for (final other in ShoppingSelectionStore.forMerchant(item.merchantKey)) {
      final code = other.priceCurrency;
      if (other.localId != item.localId &&
          other.priceAmount != null &&
          code != null &&
          SupportedCurrency.fromCode(code) != null) {
        return code;
      }
    }
    return SupportedCurrency.eur.code;
  }

  bool get _nameValid =>
      !_withName || shoppingProductCleanText(_name.text) != null;

  /// Prix saisi ([readShoppingPriceInput]) : « 1.299,00 », « 1,299.00 » et
  /// « 1 299,00 » valent 1299 ; arrondi au centime, dans ]0 ; 100 000], ou
  /// la raison du refus (montant nul ou illisible, plafond dépassé).
  ShoppingPriceInput get _priceInput =>
      readShoppingPriceInput(_price.text, max: kShoppingItemMaxPrice);

  bool get _priceValid => !_withPrice || _priceInput.issue == null;

  bool get _valid => _nameValid && _priceValid;

  void _revalidate() {
    final busy = widget.form.value.busy;
    widget.form.value = (valid: _valid, busy: busy);
  }

  Future<void> _submit() async {
    if (!_valid || widget.form.value.busy) return;
    FocusScope.of(context).unfocus();
    widget.onSaving();
    widget.form.value = (valid: true, busy: true);
    final price = _withPrice ? _priceInput.amount : null;
    _handedOver = true;
    final merged = await _cubit.updateDetails(
      _item.localId,
      quantity: _quantity.value,
      options: _options.text,
      name: _withName ? _name.text : null,
      priceAmount: price,
      priceCurrency: price == null ? null : _currency.value,
      photoPath: _photo.value,
    );
    widget.onSaved(merged);
    if (!mounted) return;
    Navigator.of(context).pop();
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
      // Pas de fermeture pendant l'enregistrement : la photo est en train
      // d'être rangée.
      builder: (context, state, child) =>
          PopScope(canPop: !state.busy, child: child!),
      child: ListenableBuilder(
        listenable: Listenable.merge([_fields, _currency, _photo, _quantity]),
        builder: (context, _) => DonyReplayMask(child: _content(context)),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Preview(item: _item),
        const SizedBox(height: DonySpacing.base),
        _QuantityRow(
          value: _quantity.value,
          onChanged: (value) => _quantity.value = value,
        ),
        const SizedBox(height: DonySpacing.base),
        DonyTextField(
          key: const Key('shopping-details-options'),
          controller: _options,
          label: l.shoppingItemDetailsOptions,
          hint: l.shoppingItemDetailsOptionsHint,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          inputFormatters: const [
            ShoppingUtf16LengthFormatter(kShoppingItemOptionsMaxChars),
          ],
        ),
        if (_withName) ...[
          const SizedBox(height: DonySpacing.base),
          DonyTextField(
            key: const Key('shopping-details-name'),
            controller: _name,
            label: l.shoppingSelectionManualName,
            requiredLabel: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              LengthLimitingTextInputFormatter(kShoppingProductNameMaxChars),
            ],
          ),
        ],
        if (_withPrice) ...[
          const SizedBox(height: DonySpacing.base),
          DonyTextField(
            key: const Key('shopping-details-price'),
            controller: _price,
            label: l.shoppingSelectionManualPrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]')),
              LengthLimitingTextInputFormatter(12),
            ],
            errorText: switch (_priceInput.issue) {
              ShoppingPriceInputIssue.notPositive =>
                l.shoppingOrderAmountInvalid,
              ShoppingPriceInputIssue.tooHigh => l.shoppingItemPriceTooHigh,
              null => null,
            },
            suffixIcon: _CurrencyMenu(
              value: _currency.value,
              onSelected: (code) => _currency.value = code,
            ),
          ),
        ],
        if (_withPhoto) ...[
          const SizedBox(height: DonySpacing.base),
          _PhotoRow(
            path: _photo.value,
            onAttach: () => unawaited(_attachPhoto()),
            onRemove: _removePhoto,
          ),
        ],
      ],
    );
  }
}

/// Aperçu de la ligne : nom et lien de l'article, déjà nettoyé (jamais
/// l'adresse brute de la page). Masqué du replay ; le lien n'entre dans
/// aucune mesure ni aucun journal.
class _Preview extends StatelessWidget {
  const _Preview({required this.item});

  final ShoppingSelectionItem item;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DonyReplayMask(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.name,
            key: const Key('shopping-details-item-name'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.xs),
          Row(
            children: [
              ExcludeSemantics(
                child: DonyIcon('link', size: 14, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: DonySpacing.xs),
              Expanded(
                child: Text(
                  item.productUrl.toString(),
                  key: const Key('shopping-details-link'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Quantité voulue, de 1 à 99 : « Une de moins » grisé à 1, « Une de
/// plus » grisé à 99.
class _QuantityRow extends StatelessWidget {
  const _QuantityRow({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            l.shoppingItemDetailsQuantity,
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          key: const Key('shopping-details-quantity-less'),
          tooltip: l.shoppingItemDetailsQuantityLess,
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: DonyIcon(
            'minus',
            size: 20,
            color: value > 1 ? cs.onSurface : cs.onSurfaceVariant,
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$value',
            key: const Key('shopping-details-quantity'),
            textAlign: TextAlign.center,
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton(
          key: const Key('shopping-details-quantity-more'),
          tooltip: l.shoppingItemDetailsQuantityMore,
          onPressed: value < kShoppingItemQuantityMax
              ? () => onChanged(value + 1)
              : null,
          icon: DonyIcon(
            'plus',
            size: 20,
            color: value < kShoppingItemQuantityMax
                ? cs.onSurface
                : cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Devise du prix, à droite du champ : celle proposée par défaut, les
/// devises de l'app au choix.
class _CurrencyMenu extends StatelessWidget {
  const _CurrencyMenu({required this.value, required this.onSelected});

  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return PopupMenuButton<String>(
      key: const Key('shopping-details-currency'),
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
        key: const Key('shopping-details-photo'),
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
                    key: const Key('shopping-details-photo-remove'),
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
