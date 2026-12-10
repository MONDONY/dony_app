import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/presentation/screens/store_deliver_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_row.dart';
import 'package:dony/features/store_work/presentation/widgets/work_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Colis du magasin » (maquette 31) : le magasinier voit les colis de son
/// magasin, « À recevoir » ou « À livrer », cherche par numéro ou prénom, et
/// a une seule action principale en bas : « Scanner un colis ».
///
/// Lecture seule ; jamais de téléphone ni de nom complet. Back sans la
/// fonction (ou magasin archivé) : l'écran se referme sans erreur.
class StoreParcelsScreen extends StatelessWidget {
  const StoreParcelsScreen({
    super.key,
    required this.storeId,
    this.storeName,
    this.companyName,
  });

  final String storeId;
  final String? storeName;
  final String? companyName;

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/activities');
    }
  }

  void _scan(BuildContext context) {
    context.read<StoreParcelsBloc>().add(const StoreParcelsScanTapped());
    context.push(storeScanRoute(storeId));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final store = storeName?.trim() ?? '';
    final company = companyName?.trim() ?? '';
    final subtitle = store.isNotEmpty && company.isNotEmpty
        ? l.storeParcelsSubtitle(store, company)
        : store.isNotEmpty
        ? store
        : company;

    return BlocConsumer<StoreParcelsBloc, StoreParcelsState>(
      listenWhen: (p, c) =>
          (c.status == StoreParcelsStatus.unavailable &&
              p.status != StoreParcelsStatus.unavailable) ||
          (c.moreError != null && p.moreError == null),
      listener: (context, state) {
        if (state.status == StoreParcelsStatus.unavailable) {
          _leave(context);
          return;
        }
        DonySnackbar.show(
          context,
          message: l.storeParcelsMoreFailed,
          type: DonySnackbarType.warning,
        );
      },
      builder: (context, state) => DonyPageScaffold(
        title: l.storeParcelsTitle,
        scrollable: false,
        padding: EdgeInsets.zero,
        stickyBottom: DonyButton(
          key: const Key('store-parcels-scan'),
          label: l.storeParcelsScan,
          iconAsset: 'scan-line',
          onPressed: () => _scan(context),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.sm,
                DonySpacing.lg,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (subtitle.isNotEmpty) ...[
                    Text(
                      subtitle,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.md),
                  ],
                  DonySegmentedControl<StoreParcelTab>(
                    segments: [
                      DonySegment(
                        value: StoreParcelTab.toReceive,
                        label: l.storeParcelsTabToReceive,
                        count: state.totals[StoreParcelTab.toReceive],
                        countStyle: DonySegmentCountStyle.neutral,
                      ),
                      DonySegment(
                        value: StoreParcelTab.toDeliver,
                        label: l.storeParcelsTabToDeliver,
                        count: state.totals[StoreParcelTab.toDeliver],
                        countStyle: DonySegmentCountStyle.neutral,
                      ),
                    ],
                    selected: state.tab,
                    onSelect: (tab) => context.read<StoreParcelsBloc>().add(
                      StoreParcelsTabChanged(tab),
                    ),
                  ),
                  const SizedBox(height: DonySpacing.md),
                  DonySearchField(
                    hint: l.storeParcelsSearchHint,
                    onChanged: (q) => context.read<StoreParcelsBloc>().add(
                      StoreParcelsQueryChanged(q),
                    ),
                    onClear: () => context.read<StoreParcelsBloc>().add(
                      const StoreParcelsQueryChanged(''),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _Body(state: state)),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state});

  final StoreParcelsState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    switch (state.status) {
      case StoreParcelsStatus.loading:
      case StoreParcelsStatus.unavailable:
        return const DonyEmptyState(
          type: DonyEmptyStateType.loading,
          title: '',
        );
      case StoreParcelsStatus.failure:
        return SingleChildScrollView(
          child: DonyEmptyState(
            mascotte: DonyMascotteType.erreurLegere,
            type: DonyEmptyStateType.error,
            iconAsset: 'circle-alert',
            title: l.commonLoadError,
            description: storeParcelsErrorText(state, l),
            actionLabel: l.commonRetry,
            onAction: () => context.read<StoreParcelsBloc>().add(
              const StoreParcelsRequested(),
            ),
          ),
        );
      case StoreParcelsStatus.loaded when state.items.isEmpty:
        final searching = state.query.isNotEmpty;
        final toReceive = state.tab == StoreParcelTab.toReceive;
        return SingleChildScrollView(
          child: DonyEmptyState(
            mascotte: DonyMascotteType.assis,
            title: searching
                ? l.storeParcelsNoMatchTitle
                : toReceive
                ? l.storeParcelsEmptyToReceiveTitle
                : l.storeParcelsEmptyToDeliverTitle,
            description: searching
                ? l.storeParcelsNoMatchBody
                : toReceive
                ? l.storeParcelsEmptyToReceiveBody
                : l.storeParcelsEmptyToDeliverBody,
          ),
        );
      case StoreParcelsStatus.loaded:
        return StoreParcelList(state: state);
    }
  }
}

/// Message d'erreur de la liste : `wrong-store` a son texte (le catalogue
/// parle d'un colis à porter ailleurs, sans objet ici).
String storeParcelsErrorText(StoreParcelsState state, AppLocalizations l) =>
    state.error?.code == 'wrong-store'
    ? l.storeParcelsWrongStore
    : ErrorPresenter.resolve(state.error, l10n: l).message;

/// Liste des colis et « Voir plus ». Partagée avec la feuille Valider de
/// l'onglet Suivi d'un magasinier.
class StoreParcelList extends StatelessWidget {
  const StoreParcelList({
    super.key,
    required this.state,
    this.controller,
    this.shrinkWrap = false,
  });

  final StoreParcelsState state;
  final ScrollController? controller;
  final bool shrinkWrap;

  /// Ligne « À livrer » : « Livrer le colis » (passage 4), puis la liste
  /// est relue au retour.
  Future<void> _deliver(BuildContext context, StoreParcelModel parcel) async {
    final bloc = context.read<StoreParcelsBloc>();
    await context.push<bool>(
      storeDeliverRoute(bloc.storeId, parcel.bidId),
      extra: StoreDeliveryArgs(
        storeId: bloc.storeId,
        bidId: parcel.bidId,
        number: parcel.trackingNumber,
        recipientShortName: parcel.visibleRecipientName,
        canNotifyRecipient: parcel.canNotifyRecipient,
      ),
    );
    if (!bloc.isClosed) bloc.add(const StoreParcelsRequested());
  }

  @override
  Widget build(BuildContext context) {
    final items = state.items;
    return ListView(
      controller: controller,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.md,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      children: [
        for (final (i, parcel) in items.indexed) ...[
          if (i > 0) const SizedBox(height: DonySpacing.md),
          StoreParcelRow(
            parcel: parcel,
            onTap: StoreScanCubit.passageOf(parcel) == StorePassage.deliver
                ? () => _deliver(context, parcel)
                : null,
          ).animate().fadeIn(delay: ((i % 20) * 30).ms, duration: 240.ms),
        ],
        if (!state.last) ...[
          const SizedBox(height: DonySpacing.base),
          DonyButton(
            label: context.l10n.storeParcelsMore,
            variant: DonyButtonVariant.secondary,
            isLoading: state.loadingMore,
            onPressed: () => context.read<StoreParcelsBloc>().add(
              const StoreParcelsMoreRequested(),
            ),
          ),
        ],
      ],
    );
  }
}
