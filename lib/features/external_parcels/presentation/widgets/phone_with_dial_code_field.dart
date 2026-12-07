import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/presentation/widgets/dial_code_picker.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Champ de téléphone : sélecteur d'indicatif ([DialCodePicker]) et saisie du
/// numéro, dans un même cadre. Contrôlé : le pays vient de [country], la
/// saisie de [controller] (à posséder et disposer par le `State` de l'écran).
///
/// La saisie accepte aussi un numéro collé en entier (« +221 77 123 45 67 ») :
/// [toE164] le reconnaît et ne rajoute pas l'indicatif.
class PhoneWithDialCodeField extends StatelessWidget {
  const PhoneWithDialCodeField({
    super.key,
    required this.controller,
    required this.country,
    required this.label,
    required this.onCountrySelected,
    required this.onChanged,
    this.errorText,
    this.textInputAction,
    this.keyPrefix = 'phone',
  });

  final TextEditingController controller;
  final PhoneCountry country;

  /// Libellé posé au-dessus du cadre, suivi de l'astérisque : tous les
  /// téléphones du formulaire sont obligatoires.
  final String label;
  final ValueChanged<PhoneCountry> onCountrySelected;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final TextInputAction? textInputAction;

  /// Préfixe des clés `<prefix>-dial-code` et `<prefix>-input`, pour les tests
  /// (deux champs sur le même écran).
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final hasError = errorText != null;
    final labelStyle = tt.labelLarge?.copyWith(color: cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildRequiredLabel(
              context,
              label,
              isRequired: true,
              style: labelStyle,
            ) ??
            const SizedBox.shrink(),
        const SizedBox(height: DonySpacing.sm),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: hasError ? cs.error : cs.outline,
              width: hasError ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(DonyRadius.md),
            color: cs.surface,
          ),
          child: Row(
            children: [
              // `opaque` : toute la case du sélecteur réagit, pas seulement le
              // drapeau, l'indicatif et le chevron.
              Semantics(
                button: true,
                label: context.l10n.contactDialCodeTitle,
                child: GestureDetector(
                  key: Key('$keyPrefix-dial-code'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showCodePicker(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.md,
                      vertical: DonySpacing.md,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          country.flag,
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: DonySpacing.xs),
                        Text(
                          country.dialCode,
                          maxLines: 1,
                          softWrap: false,
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: DonySpacing.xs),
                        DonyIcon(
                          'chevron-down',
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(width: 1, height: 40, color: cs.outline),
              Expanded(
                child: DonyReplayMask(
                  child: TextField(
                    key: Key('$keyPrefix-input'),
                    controller: controller,
                    keyboardType: TextInputType.phone,
                    textInputAction: textInputAction,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: onChanged,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    scrollPadding: kDonyKeyboardScrollPadding,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[0-9+\s().\-]'),
                      ),
                      LengthLimitingTextInputFormatter(24),
                    ],
                    style: tt.bodyLarge?.copyWith(color: cs.onSurface),
                    decoration: InputDecoration(
                      hintText: country.hint,
                      hintStyle: tt.bodyLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: DonySpacing.md,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        DonyFieldError(message: errorText, textKey: Key('$keyPrefix-error')),
      ],
    );
  }

  void _showCodePicker(BuildContext context) {
    DonyBottomSheet.show<void>(
      context,
      title: context.l10n.contactDialCodeTitle,
      child: Builder(
        builder: (innerContext) => DialCodePicker(
          selectedCode: country.code,
          onSelected: (c) {
            onCountrySelected(c);
            Navigator.of(innerContext).pop();
          },
        ),
      ),
    );
  }
}
