import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Champ « Valeur estimée du colis », partagé par le formulaire de demande de
/// kilos et l'étape 2 de la demande d'envoi.
///
/// Montant dans la devise de l'écran, son unité en suffixe. Sous le champ :
/// l'aide habituelle, l'aide ambre « Colis de grande valeur, voir ci-dessous »
/// au-dessus de 500 €, ou l'erreur « Indiquez la valeur » une fois le champ
/// quitté sans montant lisible. Sans état : le contrôleur et les drapeaux
/// vivent dans le `State` de l'écran.
class ParcelValueField extends StatelessWidget {
  const ParcelValueField({
    super.key,
    required this.controller,
    required this.currency,
    required this.highValue,
    required this.showRequiredError,
    required this.onFocusLost,
    this.fieldKey,
    this.compact = false,
    this.focusNode,
  });

  final TextEditingController controller;

  /// Devise de la valeur : elle s'exprime dans cette devise, sans conversion.
  final SupportedCurrency currency;

  /// Colis de plus de 500 € : aide ambre à la place de l'aide habituelle.
  final bool highValue;

  /// Montant vide ou illisible alors que le champ a été quitté.
  final bool showRequiredError;

  /// Le champ perd le focus : l'écran peut alors afficher l'erreur.
  final VoidCallback onFocusLost;

  /// Clé du champ de saisie lui-même (tests), propre à chaque écran.
  final Key? fieldKey;

  /// Une seule ligne de 56 px : libellé et « Prix d'achat ou de
  /// remplacement » à gauche, montant aligné à droite dans une case grise
  /// avec la devise en suffixe (écran 3 du parcours « Faire une demande »).
  /// Ni aide ni avertissement sous la ligne : l'encart douane, juste dessous,
  /// porte la grande valeur. Faux par défaut : l'ancien champ, inchangé.
  final bool compact;

  /// Focus du champ de saisie (l'écran le donne au premier champ manquant).
  final FocusNode? focusNode;

  /// Chiffres de la partie entière : le plafond du back (100 000 000) en
  /// compte neuf.
  static const _maxDigits = 9;

  /// Saisie adaptée à la devise, comme la recharge du portefeuille : entier
  /// groupé par trois sans séparateur décimal pour une devise sans sous-unité
  /// (F CFA), sinon un seul séparateur et au plus `minorUnit` décimales. Un
  /// caractère refusé laisse la saisie inchangée : « 350.000 » ne devient
  /// jamais 350, « 1,200 » s'arrête à « 1,20 ». Rien au-delà du plafond.
  static TextInputFormatter _formatterFor(SupportedCurrency currency) {
    if (currency.minorUnit == 0) {
      final allowed = RegExp('^[0-9 \u00A0\u202F]*\$');
      return TextInputFormatter.withFunction((oldValue, newValue) {
        if (!allowed.hasMatch(newValue.text)) return oldValue;
        final digits = newValue.text.replaceAll(RegExp('[^0-9]'), '');
        if (!_withinMax(digits, digits)) return oldValue;
        final grouped = _groupDigits(digits);
        return TextEditingValue(
          text: grouped,
          selection: TextSelection.collapsed(offset: grouped.length),
        );
      });
    }
    final pattern = RegExp(
      '^([0-9 \u00A0\u202F]*)([.,][0-9]{0,${currency.minorUnit}})?\$',
    );
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final match = pattern.firstMatch(newValue.text);
      if (match == null) return oldValue;
      final digits = match.group(1)!.replaceAll(RegExp('[^0-9]'), '');
      return _withinMax(digits, newValue.text) ? newValue : oldValue;
    });
  }

  /// Au plus [_maxDigits] chiffres entiers et jamais plus que [kParcelValueMax].
  static bool _withinMax(String integerDigits, String text) {
    if (integerDigits.length > _maxDigits) return false;
    final value = parseParcelValue(text);
    return value == null || value <= kParcelValueMax;
  }

  /// Texte du champ pour une valeur déjà connue (retour à l'étape, édition,
  /// brouillon), tel que la saisie l'aurait produit : entier groupé par trois
  /// pour une devise sans sous-unité (« 450 000 »), sinon au plus `minorUnit`
  /// décimales sans zéro inutile (« 820.5 », « 900 »).
  static String initialText(double value, SupportedCurrency currency) {
    if (currency.minorUnit == 0) {
      return _groupDigits(value.round().toString());
    }
    final fixed = value.toStringAsFixed(currency.minorUnit);
    return fixed.contains('.')
        ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
        : fixed;
  }

  /// Chiffres groupés par trois (« 350 000 ») pour une devise sans centimes.
  static String _groupDigits(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (compact) return _CompactValueRow(field: this);
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final helperColor = highValue ? cs.warning : cs.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Focus(
          onFocusChange: (focused) {
            if (!focused) onFocusLost();
          },
          child: DonyTextField(
            key: fieldKey,
            controller: controller,
            focusNode: focusNode,
            label: l.parcelValueLabel,
            keyboardType: TextInputType.numberWithOptions(
              decimal: currency.minorUnit > 0,
            ),
            inputFormatters: [_formatterFor(currency)],
            textInputAction: TextInputAction.done,
            errorText: showRequiredError ? l.parcelValueRequired : null,
            errorMaxLines: 2,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: DonySpacing.base),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  currency.symbol,
                  style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
        // L'erreur du champ remplace l'aide : jamais deux lignes sous le champ.
        if (!showRequiredError) ...[
          const SizedBox(height: DonySpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (highValue) ...[
                  DonyIcon('triangle-alert', size: 14, color: helperColor),
                  const SizedBox(width: DonySpacing.xs),
                ],
                Expanded(
                  child: Text(
                    highValue ? l.parcelValueHighHint : l.parcelValueHint,
                    style: tt.bodySmall?.copyWith(
                      color: helperColor,
                      fontWeight: highValue ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Variante compacte de [ParcelValueField]. Un `State` seulement pour garder
/// un [FocusNode] de secours quand l'écran n'en donne pas : toucher la ligne
/// doit toujours donner le focus au montant.
class _CompactValueRow extends StatefulWidget {
  const _CompactValueRow({required this.field});

  final ParcelValueField field;

  @override
  State<_CompactValueRow> createState() => _CompactValueRowState();
}

class _CompactValueRowState extends State<_CompactValueRow> {
  final _ownFocus = FocusNode();

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    final focus = f.focusNode ?? _ownFocus;
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(DonyRadius.field);
    final amountStyle = tt.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Toute la ligne est touchable : un appui sur le libellé donne le
        // focus au montant.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: focus.requestFocus,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                Expanded(
                  // Le libellé est porté par le champ pour le lecteur d'écran.
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.parcelValueLabel,
                          style: tt.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: DonySpacing.xxs),
                        Text(
                          l.bidWizardValueSub,
                          style: tt.bodySmall?.copyWith(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: DonySpacing.md),
                SizedBox(
                  width: 140,
                  child: Focus(
                    onFocusChange: (focused) {
                      if (!focused) f.onFocusLost();
                    },
                    child: Semantics(
                      label: l.parcelValueLabel,
                      textField: true,
                      child: DonyReplayMask(
                        child: TextField(
                          key: f.fieldKey,
                          controller: f.controller,
                          focusNode: focus,
                          textAlign: TextAlign.right,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: f.currency.minorUnit > 0,
                          ),
                          inputFormatters: [
                            ParcelValueField._formatterFor(f.currency),
                          ],
                          textInputAction: TextInputAction.done,
                          style: amountStyle,
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: cs.surfaceContainerHighest,
                            hintText: '0',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: DonySpacing.md,
                              vertical: DonySpacing.md,
                            ),
                            suffixText: ' ${f.currency.symbol}',
                            suffixStyle: tt.bodyLarge?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: radius,
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: radius,
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: radius,
                              borderSide: BorderSide(
                                color: cs.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (f.showRequiredError)
          Padding(
            padding: const EdgeInsets.only(top: DonySpacing.xs),
            child: Text(
              l.parcelValueRequired,
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
          ),
      ],
    );
  }
}
