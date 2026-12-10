import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/bloc/connectivity_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Pas de réseau » dans l'onglet Suivi d'un magasinier (maquette 14) : dit
/// ce qui marche encore. Recevoir un colis de sa liste se met en file et part
/// au retour du réseau ; remettre un colis au voyageur demande de lire ses
/// étapes, donc du réseau. Rien en ligne, ni sans [ConnectivityCubit].
class StoreOfflineBanner extends StatelessWidget {
  const StoreOfflineBanner({
    super.key,
    this.margin = const EdgeInsets.only(bottom: DonySpacing.base),
  });

  /// Marge autour du bandeau, seulement quand il s'affiche.
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ConnectivityCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<ConnectivityCubit, ConnectivityState>(
      bloc: cubit,
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, state) {
        if (state.status != ConnectivityStatus.offline) {
          return const SizedBox.shrink();
        }
        final l = context.l10n;
        final cs = Theme.of(context).colorScheme;
        final tt = Theme.of(context).textTheme;
        return Container(
          key: const Key('store-offline-banner'),
          margin: margin,
          padding: const EdgeInsets.all(DonySpacing.md),
          decoration: BoxDecoration(
            color: cs.warningLight,
            borderRadius: BorderRadius.circular(DonyRadius.lg),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DonyIcon('wifi-off', size: 18, color: cs.warning),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.storeOfflineTitle,
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.warning,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xxs),
                    Text(
                      l.storeOfflineBody,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.warning,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
