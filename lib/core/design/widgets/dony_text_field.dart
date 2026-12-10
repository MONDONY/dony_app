import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Marge conservée entre un champ focalisé et le haut du clavier.
///
/// Chaque écran recopiait sa propre valeur : le dépôt en comptait trois
/// différentes, et un champ posé au-dessus d'une barre d'action collée au bas
/// de l'écran affleurait le clavier. Une valeur unique, partagée par les champs
/// du design system et par les `TextFormField` bruts qui ne peuvent pas
/// l'utiliser (styles ou formateurs spécifiques).
const EdgeInsets kDonyKeyboardScrollPadding = EdgeInsets.only(bottom: 140);

/// Variante du champ : texte (saisie clavier) ou tappable (picker).
enum _DonyTextFieldVariant { text, tappable }

/// Champ de formulaire Yadony.
///
/// Deux variantes :
/// - **Constructeur par défaut** — champ texte classique (TextFormField).
/// - **[DonyTextField.tappable]** — même habillage visuel, mais déclenche
///   [onTap] au lieu d'ouvrir le clavier (utilise `InputDecorator` pour un
///   rendu identique sans clavier ni `TextEditingController`).
class DonyTextField extends StatelessWidget {
  // ── Constructeur texte ──────────────────────────────────────────────────────

  const DonyTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefixIcon,
    this.prefixWidget,
    this.prefixIconColor,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.validator,
    this.errorText,
    this.errorMaxLines,
    this.enabled = true,
    this.requiredLabel = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
    this.inputFormatters,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.enableIMEPersonalizedLearning = true,
    this.textCapitalization = TextCapitalization.none,
  }) : _variant = _DonyTextFieldVariant.text,
       _value = null,
       _onTap = null,
       _trailing = null;

  // ── Constructeur tappable ───────────────────────────────────────────────────

  /// Variante "tappable" : même habillage visuel que le champ texte, mais
  /// ouvre un picker (ou toute autre action) via [onTap] sans clavier.
  ///
  /// Approche : `InkWell` + `InputDecorator` avec la même [InputDecoration]
  /// que la variante texte — zéro `TextEditingController`, zéro fuite de
  /// ressource, valeur toujours à jour à chaque rebuild.
  ///
  /// - [label] : label flottant du champ.
  /// - [value] : valeur affichée. Si null/vide, [label] est rendu en hint.
  /// - [prefixIcon] : icône à gauche (même position que la variante texte).
  /// - [prefixIconColor] : couleur de l'icône de préfixe. Si null, utilise
  ///   la couleur d'icône par défaut du thème. Passer `colorScheme.primary`
  ///   pour les champs « départ », `colorScheme.secondary` pour « arrivée ».
  /// - [trailing] : widget optionnel à droite (ex : chevron ou icône picker).
  /// - [onTap] : callback déclenché au tap.
  /// - [requiredLabel] : si true, ajoute un astérisque rouge (cs.error) au label.
  const DonyTextField.tappable({
    super.key,
    this.label,
    String? value,
    this.prefixIcon,
    this.prefixWidget,
    this.prefixIconColor,
    Widget? trailing,
    VoidCallback? onTap,
    this.requiredLabel = false,
    this.errorText,
  }) : _variant = _DonyTextFieldVariant.tappable,
       _value = value,
       _onTap = onTap,
       _trailing = trailing,
       errorMaxLines = null,
       controller = null,
       hint = null,
       suffixIcon = null,
       obscureText = false,
       keyboardType = null,
       onChanged = null,
       validator = null,
       enabled = true,
       autofocus = false,
       maxLines = 1,
       minLines = null,
       maxLength = null,
       // La variante tappable n'ouvre pas de clavier : ni focus, ni touche
       // d'action, ni validation clavier n'ont de sens ici.
       focusNode = null,
       textInputAction = null,
       onSubmitted = null,
       inputFormatters = null,
       autocorrect = true,
       enableSuggestions = true,
       enableIMEPersonalizedLearning = true,
       textCapitalization = TextCapitalization.none;

  // ── Champs partagés ─────────────────────────────────────────────────────────

  final _DonyTextFieldVariant _variant;

  // Texte
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;

  /// Widget de préfixe arbitraire (ex : [DonyEmoji], [DonyIcon]). Prioritaire
  /// sur [prefixIcon] s'il est fourni — permet un emoji 🛫/🛬 ou un SVG Lucide
  /// à la place d'une icône Material.
  final Widget? prefixWidget;

  /// Couleur de l'icône de préfixe.
  ///
  /// `null` (défaut) → couleur d'icône du thème Material (aucune régression).
  /// Passer `colorScheme.primary` pour les champs « départ »,
  /// `colorScheme.secondary` pour les champs « arrivée ».
  final Color? prefixIconColor;

  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final String? errorText;

  /// Lignes permises au message d'erreur (une seule par défaut : un message
  /// long y serait tronqué).
  final int? errorMaxLines;
  final bool enabled;
  final bool autofocus;
  final int maxLines;
  final int? minLines;

  /// Nombre de caractères permis. Le compteur « 12/150 » s'affiche sous le
  /// champ (comportement standard de Material).
  final int? maxLength;

  /// Nœud de focus du champ, pour que le formulaire puisse donner la main au
  /// champ suivant.
  final FocusNode? focusNode;

  /// Touche d'action du clavier : `next` sur les champs intermédiaires, `done`
  /// sur le dernier. Sans elle, le clavier n'offre aucun moyen d'avancer et
  /// remplir un formulaire au clavier demande de viser chaque champ à la main.
  final TextInputAction? textInputAction;

  /// Déclenché à la validation clavier. Sert à passer au champ suivant.
  final ValueChanged<String>? onSubmitted;

  /// Mise en forme de la saisie (ex. numéro groupé par deux chiffres).
  final List<TextInputFormatter>? inputFormatters;

  /// Correction automatique, suggestions et apprentissage du clavier : activés
  /// par défaut. À couper (`false`) pour un identifiant qu'un correcteur ne doit
  /// ni réécrire ni mémoriser (numéro fiscal, code, numéro de compte).
  final bool autocorrect;
  final bool enableSuggestions;
  final bool enableIMEPersonalizedLearning;

  /// Majuscules automatiques du clavier (aucune par défaut).
  final TextCapitalization textCapitalization;

  // Tappable
  final String? _value;
  final VoidCallback? _onTap;
  final Widget? _trailing;

  /// Si true, affiche un astérisque rouge (`cs.error`) après le label via
  /// `InputDecoration.label` (RichText). Disponible dans les deux variantes.
  final bool requiredLabel;

  // ── Décoration partagée ─────────────────────────────────────────────────────

  /// Construit un widget label avec un astérisque rouge si [requiredLabel] est true.
  ///
  /// Délègue à [buildRequiredLabel] (design system partagé).
  Widget? _buildLabel(BuildContext context) =>
      buildRequiredLabel(context, label, isRequired: requiredLabel);

  InputDecoration _decoration(
    BuildContext context, {
    String? labelOverride,
    String? hintOverride,
    Widget? suffixOverride,
  }) {
    final labelWidget = _buildLabel(context);
    return InputDecoration(
      // Si requiredLabel, on passe un widget label (RichText avec asterisque
      // rouge) ; sinon on utilise labelText (String simple).
      label: labelWidget,
      labelText: labelWidget == null ? (labelOverride ?? label) : null,
      hintText: hintOverride ?? hint,
      prefixIcon:
          prefixWidget ??
          (prefixIcon != null
              ? Icon(prefixIcon, color: prefixIconColor)
              : null),
      suffixIcon: suffixOverride ?? suffixIcon,
      errorText: errorText,
      errorMaxLines: errorMaxLines,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    switch (_variant) {
      case _DonyTextFieldVariant.text:
        return DonyReplayMask(
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            onChanged: onChanged,
            validator: validator,
            enabled: enabled,
            autofocus: autofocus,
            maxLines: maxLines,
            minLines: minLines,
            maxLength: maxLength,
            focusNode: focusNode,
            textInputAction: textInputAction,
            onFieldSubmitted: onSubmitted,
            inputFormatters: inputFormatters,
            autocorrect: autocorrect,
            enableSuggestions: enableSuggestions,
            enableIMEPersonalizedLearning: enableIMEPersonalizedLearning,
            textCapitalization: textCapitalization,
            // Toucher hors du champ ferme le clavier (FLUTTER-A3). Flutter ne
            // le fait que sur ordinateur : sur téléphone, le pavé numérique
            // d'iOS n'a pas de touche « OK », et un formulaire court qui ne
            // défile pas laissait le clavier ouvert sans moyen de le fermer.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            scrollPadding: kDonyKeyboardScrollPadding,
            decoration: _decoration(context),
          ),
        );

      case _DonyTextFieldVariant.tappable:
        final hasValue = _value != null && _value.isNotEmpty;
        // Utilise InputDecorator (la couche visuelle interne de TextField)
        // pour éviter tout TextEditingController — aucune fuite de ressource.
        // Le Text enfant reflète toujours la valeur courante à chaque rebuild.
        return DonyReplayMask(
          child: InkWell(
            onTap: _onTap,
            borderRadius: BorderRadius.circular(DonyRadius.field),
            child: InputDecorator(
              // isEmpty: true force le label en position hint/placeholder.
              isEmpty: !hasValue,
              decoration: _decoration(context, suffixOverride: _trailing),
              child: hasValue
                  ? Text(
                      _value,
                      style: Theme.of(context).textTheme.bodyLarge,
                      overflow: TextOverflow.ellipsis,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        );
    }
  }
}
