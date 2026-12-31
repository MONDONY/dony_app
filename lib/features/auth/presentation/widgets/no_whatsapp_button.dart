import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Sortie toujours visible quand le code est parti par WhatsApp : aucun SMS de
/// secours ne partira, il faut un autre moyen.
class NoWhatsAppButton extends StatelessWidget {
  const NoWhatsAppButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const Key('otp-no-whatsapp'),
      onPressed: onPressed,
      child: Text(context.l10n.authOtpNoWhatsApp, maxLines: 1, softWrap: false),
    );
  }
}
