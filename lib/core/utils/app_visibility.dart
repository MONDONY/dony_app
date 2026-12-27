import 'package:flutter/widgets.dart';

/// L'app est à l'écran, même recouverte un instant (centre de contrôle,
/// Face ID). Un état encore inconnu, au tout premier lancement, compte pour
/// visible.
bool isAppVisible(AppLifecycleState? state) =>
    state == null ||
    state == AppLifecycleState.resumed ||
    state == AppLifecycleState.inactive;
