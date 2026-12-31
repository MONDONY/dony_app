import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Un code de six chiffres isolé dans un texte copié. `null` s'il n'y en a pas,
/// ou s'il y en a plusieurs : on ne devine pas lequel est le bon.
@visibleForTesting
String? codeInText(String? text) {
  final codes = RegExp(
    r'(?<!\d)\d{6}(?!\d)',
  ).allMatches(text ?? '').map((m) => m[0]).toSet();
  return codes.length == 1 ? codes.single : null;
}

/// « Coller le code » : le message WhatsApp porte un bouton « Copier le code »,
/// celui-ci finit le trajet. Le presse-papiers n'est lu qu'au toucher (iOS
/// demande alors l'autorisation), jamais à l'ouverture de l'écran.
class PasteCodeButton extends StatelessWidget {
  const PasteCodeButton({super.key, required this.controller});

  /// Champ du code : le remplir déclenche la vérification, comme la saisie.
  final TextEditingController controller;

  Future<void> _paste(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!context.mounted) return;
    final code = codeInText(data?.text);
    if (code == null) {
      DonySnackbar.show(context, message: context.l10n.authOtpPasteEmpty);
      return;
    }
    controller.text = code;
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      key: const Key('otp-paste-code'),
      onPressed: () => _paste(context),
      icon: DonyIcon(
        'copy',
        size: 18,
        color: Theme.of(context).colorScheme.primary,
      ),
      label: Text(context.l10n.authOtpPaste, maxLines: 1, softWrap: false),
    );
  }
}
