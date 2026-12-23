import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copie un code gagné et le confirme.
void copyRewardCode(BuildContext context, String code) {
  unawaited(Clipboard.setData(ClipboardData(text: code)));
  DonySnackbar.show(
    context,
    message: context.l10n.wheelCodeCopied,
    type: DonySnackbarType.success,
  );
}
