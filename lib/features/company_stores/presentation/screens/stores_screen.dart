import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Mes magasins » (maquette 2) : les magasins actifs de la société, une
/// seule action principale collée en bas, « Ajouter un magasin ».
///
/// Back sans la fonction : l'écran se referme sans rien afficher.
class StoresScreen extends StatelessWidget {
  const StoresScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    String location, {
    Object? extra,
  }) async {
    final bloc = context.read<StoresBloc>();
    final changed = await context.push<bool>(location, extra: extra);
    if ((changed ?? false) && !bloc.isClosed) {
      bloc.add(const StoresListRequested(signalRefreshFailure: true));
    }
  }

  Future<void> _confirmArchive(BuildContext context, StoreModel store) async {
    final l = context.l10n;
    final bloc = context.read<StoresBloc>();
    final confirmed = await DonyDialog.show(
      context,
      title: l.storeArchiveTitle(store.name),
      message: l.storeArchiveMessage,
      iconAsset: 'archive',
      confirmLabel: l.storeArchiveConfirm,
      variant: DonyDialogVariant.destructive,
    );
    if ((confirmed ?? false) && !bloc.isClosed) {
      bloc.add(StoreArchiveRequested(store.id));
    }
  }

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocConsumer<StoresBloc, StoresState>(
      listenWhen: (prev, curr) =>
          (curr.status == StoresStatus.unavailable &&
              prev.status != StoresStatus.unavailable) ||
          (prev.archivingId != null && curr.archivingId == null) ||
          (curr.refreshError != null && prev.refreshError == null),
      listener: (context, state) {
        if (state.status == StoresStatus.unavailable) {
          _leave(context);
          return;
        }
        if (state.refreshError != null) {
          // La liste affichée reste : un message court propose de réessayer.
          final bloc = context.read<StoresBloc>();
          DonySnackbar.show(
            context,
            message: l.companyListRefreshFailed,
            type: DonySnackbarType.warning,
            actionLabel: l.commonRetry,
            onAction: () =>
                bloc.add(const StoresListRequested(signalRefreshFailure: true)),
          );
          return;
        }
        final error = state.actionError;
        if (error != null) {
          unawaited(ErrorPresenter.show(context, error));
        } else {
          DonySnackbar.show(
            context,
            message: l.storeArchived,
            type: DonySnackbarType.success,
          );
        }
      },
      builder: (context, state) {
        final loaded = state.status == StoresStatus.loaded;
        return DonyPageScaffold(
          title: l.companyStoresTitle,
          scrollable: false,
          padding: EdgeInsets.zero,
          stickyBottom: DonyButton(
            label: l.companyStoresAdd,
            iconAsset: 'plus',
            flat: true,
            onPressed: loaded
                ? () => _openForm(context, '/profile/stores/new')
                : null,
          ),
          body: switch (state.status) {
            StoresStatus.loading || StoresStatus.unavailable =>
              const DonyEmptyState(type: DonyEmptyStateType.loading, title: ''),
            StoresStatus.failure => DonyEmptyState(
              mascotte: DonyMascotteType.erreurLegere,
              type: DonyEmptyStateType.error,
              iconAsset: 'circle-alert',
              title: l.commonLoadError,
              description: ErrorPresenter.resolve(state.error, l10n: l).message,
              actionLabel: l.commonRetry,
              onAction: () => context.read<StoresBloc>().add(
                const StoresListRequested(trackView: true),
              ),
            ),
            StoresStatus.loaded when state.stores.isEmpty => DonyEmptyState(
              mascotte: DonyMascotteType.assis,
              title: l.companyStoresEmptyTitle,
              description: l.companyStoresEmptyDescription,
            ),
            StoresStatus.loaded => ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.base,
                DonySpacing.lg,
                DonySpacing.xl,
              ),
              itemCount: state.stores.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: DonySpacing.md),
              itemBuilder: (context, i) {
                final store = state.stores[i];
                return StoreCard(
                      key: ValueKey(store.id),
                      store: store,
                      archiving: state.archivingId == store.id,
                      busy: state.archivingId != null,
                      onEdit: () => _openForm(
                        context,
                        '/profile/stores/${store.id}/edit',
                        extra: store,
                      ),
                      onArchive: () => _confirmArchive(context, store),
                    )
                    .animate()
                    .fadeIn(delay: (i * 50).ms, duration: 240.ms)
                    .slideY(begin: 0.03, curve: Curves.easeOutCubic);
              },
            ),
          },
        );
      },
    );
  }
}
