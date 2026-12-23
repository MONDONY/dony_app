import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copie un code gagné et le confirme. [source] : surface mesurée.
void copyRewardCode(
  BuildContext context,
  String code, {
  required String source,
}) {
  unawaited(
    getItSafe<AnalyticsService>()?.logEvent(
      AnalyticsEvents.rewardCodeCopied,
      properties: {'source': source},
    ),
  );
  unawaited(Clipboard.setData(ClipboardData(text: code)));
  DonySnackbar.show(
    context,
    message: context.l10n.wheelCodeCopied,
    type: DonySnackbarType.success,
  );
}
