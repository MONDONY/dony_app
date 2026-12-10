import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/bloc/connectivity_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Bandeau de statut réseau global façon Facebook/Messenger : invisible tant
/// que tout va bien, apparaît en haut de l'écran (monté une seule fois dans
/// `app.dart`, par-dessus toute route — shell ou pushée) dès que la connexion
/// est absente ou peu fiable, et confirme brièvement le retour à la normale
/// au lieu de disparaître en silence. C'est cette confirmation qui évite la
/// frustration : sans elle l'utilisateur ne sait jamais si c'est reparti.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityCubit, ConnectivityState>(
      builder: (context, state) {
        final config = _configFor(context, state);
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) => SizeTransition(
            sizeFactor: animation,
            alignment: Alignment.topCenter,
            child: child,
          ),
          child: config == null
              ? const SizedBox.shrink(
                  key: ValueKey('connectivity-banner-hidden'),
                )
              : _ConnectivityBar(
                  key: ValueKey('connectivity-banner-${config.testId}'),
                  config: config,
                ),
        );
      },
    );
  }

  _BannerConfig? _configFor(BuildContext context, ConnectivityState state) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    if (state.justReconnected) {
      return _BannerConfig(
        color: cs.success,
        iconName: 'wifi',
        label: l.connectivityRestored,
        testId: 'reconnected',
      );
    }
    switch (state.status) {
      case ConnectivityStatus.offline:
        return _BannerConfig(
          color: cs.error,
          iconName: 'wifi-off',
          label: l.connectivityOffline,
          testId: 'offline',
        );
      case ConnectivityStatus.weak:
        return _BannerConfig(
          color: cs.warning,
          iconName: 'triangle-alert',
          label: l.connectivityWeak,
          testId: 'weak',
        );
      case ConnectivityStatus.online:
        return null;
    }
  }
}

class _BannerConfig {
  const _BannerConfig({
    required this.color,
    required this.iconName,
    required this.label,
    required this.testId,
  });

  final Color color;
  final String iconName;
  final String label;
  final String testId;
}

class _ConnectivityBar extends StatelessWidget {
  const _ConnectivityBar({super.key, required this.config});

  final _BannerConfig config;

  @override
  Widget build(BuildContext context) {
    // Les trois aplats (cs.success, cs.error, cs.warning) sont foncés en
    // clair et clairs en sombre : le libellé suit, blanc en clair, noir en
    // sombre (le blanc sur l'ambre sombre tombait sous 2:1). `onError` porte
    // exactement cette bascule.
    final fg = Theme.of(context).colorScheme.onError;
    return Material(
      color: config.color,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DonyIcon(config.iconName, size: 14, color: fg),
              const SizedBox(width: DonySpacing.xs),
              Flexible(
                child: Text(
                  config.label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
