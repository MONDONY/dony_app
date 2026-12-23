import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

Future<void> _openNotificationSettings() =>
    AppSettings.openAppSettings(type: AppSettingsType.notification);

/// Rappel demandé alors que le téléphone coupe les notifications : seul son
/// réglage les rend (même feuille que le micro refusé d'une conversation).
Future<void> showWheelNotificationsSheet(
  BuildContext context, {
  Future<void> Function() openSettings = _openNotificationSettings,
}) {
  final l = context.l10n;
  return DonyBottomSheet.show<void>(
    context,
    title: l.wheelNotificationsTitle,
    stickyBottom: Builder(
      builder: (sheet) => DonyButton(
        key: const Key('wheel-open-notification-settings'),
        label: l.chatVoiceOpenSettings,
        onPressed: () {
          Navigator.of(sheet).pop();
          unawaited(openSettings());
        },
      ),
    ),
    child: Text(
      l.wheelNotificationsBody,
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}
