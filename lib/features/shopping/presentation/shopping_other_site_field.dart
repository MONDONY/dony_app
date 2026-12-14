import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/domain/shopping_site_url.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Feuille « Autre site » de la vitrine Shopping : l'utilisateur colle le
/// lien d'un site qui n'est pas dans la liste.
///
/// Rend l'adresse validée par [parseShoppingSiteUrl], ou `null` si la feuille
/// est fermée sans lien. Un lien refusé laisse la feuille ouverte avec un
/// message qui explique quoi coller : rien ne s'ouvre.
abstract final class ShoppingOtherSiteSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/other-site';

  static Future<Uri?> show(BuildContext context) {
    final l = context.l10n;
    VoidCallback? submit;
    // Disposé par le State du contenu, jamais en `whenComplete` : la feuille
    // reste affichée pendant son animation de sortie.
    final canSubmit = ValueNotifier<bool>(false);
    return DonyBottomSheet.show<Uri>(
      context,
      title: l.shoppingOtherSiteTitle,
      subtitle: l.shoppingOtherSiteSheetSubtitle,
      analyticsName: analyticsName,
      stickyBottom: ValueListenableBuilder<bool>(
        valueListenable: canSubmit,
        builder: (_, enabled, _) => DonyButton(
          key: const Key('shopping-other-site-open'),
          label: l.shoppingOpenSite,
          onPressed: enabled ? () => submit?.call() : null,
        ),
      ),
      child: ShoppingOtherSiteField(
        canSubmit: canSubmit,
        onSubmitReady: (fn) => submit = fn,
      ),
    );
  }
}

/// Champ du lien de la feuille « Autre site ». Le contrôleur de texte et le
/// message d'erreur vivent dans ce `State` ; le bouton du pied collant
/// soumet par [onSubmitReady].
class ShoppingOtherSiteField extends StatefulWidget {
  const ShoppingOtherSiteField({
    super.key,
    required this.canSubmit,
    required this.onSubmitReady,
  });

  /// Vrai dès qu'un texte est saisi ; possédé et disposé par ce champ.
  final ValueNotifier<bool> canSubmit;
  final void Function(VoidCallback submit) onSubmitReady;

  @override
  State<ShoppingOtherSiteField> createState() => _ShoppingOtherSiteFieldState();
}

class _ShoppingOtherSiteFieldState extends State<ShoppingOtherSiteField> {
  final _controller = TextEditingController();

  /// Le dernier lien soumis a été refusé ; effacé dès que le texte change.
  final _refused = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    widget.onSubmitReady(_submit);
  }

  /// Texte au dernier passage : un simple déplacement du curseur notifie
  /// aussi le contrôleur, il ne doit pas effacer le message.
  String _lastText = '';

  void _onChanged() {
    final text = _controller.text;
    if (text == _lastText) return;
    _lastText = text;
    widget.canSubmit.value = text.trim().isNotEmpty;
    _refused.value = false;
  }

  void _submit() {
    if (_controller.text.trim().isEmpty) return;
    final url = parseShoppingSiteUrl(_controller.text);
    if (url == null) {
      _refused.value = true;
      return;
    }
    Navigator.of(context).pop(url);
  }

  @override
  void dispose() {
    _controller.dispose();
    _refused.dispose();
    widget.canSubmit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.base),
      child: ValueListenableBuilder<bool>(
        valueListenable: _refused,
        builder: (context, refused, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyTextField(
              key: const Key('shopping-other-site-field'),
              controller: _controller,
              label: l.shoppingOtherSiteFieldLabel,
              hint: l.shoppingOtherSiteFieldHint,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              autocorrect: false,
              enableSuggestions: false,
              autofocus: true,
              onSubmitted: (_) => _submit(),
            ),
            if (refused) ...[
              const SizedBox(height: DonySpacing.sm),
              DonyFieldError(
                message: l.shoppingLinkInvalid,
                textKey: const Key('shopping-other-site-error'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
