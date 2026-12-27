import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/app_visibility.dart';
import 'package:dony/features/messaging/bloc/conversation_presence/conversation_presence_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lit la présence des interlocuteurs tant que [child] est réellement à
/// l'écran : ni sur un autre onglet, ni sous un écran qui le recouvre (son
/// `TickerMode` est alors éteint), ni app en arrière-plan.
///
/// Sous lui, `context.select((ConversationPresenceCubit? c) => …)` ; le cubit
/// est nul hors de ce widget, et rien ne s'affiche.
class PresenceScope extends StatefulWidget {
  const PresenceScope({super.key, required this.child, this.conversationId});

  /// Un seul fil, ou tous les fils actifs si nul.
  final String? conversationId;
  final Widget child;

  @override
  State<PresenceScope> createState() => _PresenceScopeState();
}

class _PresenceScopeState extends State<PresenceScope> {
  late final ConversationPresenceCubit? _cubit =
      getIt.isRegistered<ConversationPresenceCubit>()
      ? getIt<ConversationPresenceCubit>(param1: widget.conversationId)
      : null;
  late final AppLifecycleListener _lifecycle;
  bool _appVisible = isAppVisible(WidgetsBinding.instance.lifecycleState);
  bool _onScreen = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _onAppVisibility(true),
      onHide: () => _onAppVisibility(false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onScreen = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  void _onAppVisibility(bool visible) {
    _appVisible = visible;
    _sync();
  }

  void _sync() => _appVisible && _onScreen ? _cubit?.start() : _cubit?.stop();

  @override
  void dispose() {
    _lifecycle.dispose();
    _cubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    return cubit == null
        ? widget.child
        : BlocProvider<ConversationPresenceCubit>.value(
            value: cubit,
            child: widget.child,
          );
  }
}
