import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Faites livrer chez Moussa » (`/shopping/adresse/:bidId`) : l'adresse du
/// voyageur, avant tout accès au site du marchand. Ouvert une fois le
/// transport payé, ou quand le voyageur a confirmé un colis payé en espèces
/// (notification d'acceptation).
///
/// L'adresse, ligne par ligne avec « Copier », et le numéro demandé au toucher
/// seulement : la même carte que la fiche du colis ([ShoppingDeliveryCard]),
/// qui dit aussi quoi faire quand le numéro est masqué. En bas, le dernier
/// jour pour commander (si le back le sert) et « Commander chez Zara ».
///
/// Commande déjà enregistrée, adresse pas donnée, colis remis ou annulé : la
/// fiche du colis prend sa place, jamais un écran vide. Piloté par un achat
/// déjà créé : ne lit pas le drapeau du Shopping.
class ShoppingAddressScreen extends StatelessWidget {
  const ShoppingAddressScreen({super.key, required this.bidId, this.launcher});

  final String bidId;

  /// Ouverture du site du marchand (tests).
  final ExternalUrlLauncher? launcher;

  @override
  Widget build(BuildContext context) => BlocProvider<ShoppingAddressCubit>(
    create: (_) {
      final cubit = getIt<ShoppingAddressCubit>();
      unawaited(cubit.load(bidId));
      return cubit;
    },
    child: _AddressView(bidId: bidId, launcher: launcher),
  );
}

class _AddressView extends StatefulWidget {
  const _AddressView({required this.bidId, required this.launcher});

  final String bidId;
  final ExternalUrlLauncher? launcher;

  @override
  State<_AddressView> createState() => _AddressViewState();
}

class _AddressViewState extends State<_AddressView> {
  /// Retour du site du marchand : le colis est relu.
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: _onReturn,
  );

  void _onReturn() {
    if (context.read<ShoppingAddressCubit>().state is ShoppingAddressMoved) {
      _openParcel();
    } else {
      _reload();
    }
  }

  void _reload() =>
      unawaited(context.read<ShoppingAddressCubit>().load(widget.bidId));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _returns.attach(context);
  }

  @override
  void dispose() {
    _returns.dispose();
    super.dispose();
  }

  void _openParcel() => context.pushReplacement('/bids/${widget.bidId}');

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ShoppingAddressCubit, ShoppingAddressState>(
        listener: (context, state) {
          // Sous un autre écran, c'est lui qui serait remplacé : la fiche
          // s'ouvre au retour.
          if (state is ShoppingAddressMoved && _returns.onTop) _openParcel();
        },
        builder: (context, state) => switch (state) {
          ShoppingAddressReady(:final bid) => _page(context, bid),
          ShoppingAddressFailed(:final error) => Scaffold(
            appBar: const DonyAppBar(title: ''),
            body: DonyEmptyState(
              key: const Key('shopping-address-error'),
              title: context.l10n.shoppingAddressErrorTitle,
              description: ErrorPresenter.resolve(
                error,
                l10n: context.l10n,
              ).message,
              type: DonyEmptyStateType.error,
              actionLabel: context.l10n.commonRetry,
              onAction: _reload,
            ),
          ),
          ShoppingAddressLoading() || ShoppingAddressMoved() => const Scaffold(
            appBar: DonyAppBar(title: ''),
            body: Center(
              child: CircularProgressIndicator(
                key: Key('shopping-address-loading'),
              ),
            ),
          ),
        },
      );

  Widget _page(BuildContext context, BidModel bid) {
    final l = context.l10n;
    final h = DonyLayout.hPadding(context);
    final first = firstNameOf(bid.travelerName);
    final name = bid.shopping?.merchantName.trim() ?? '';
    final merchant = name.isEmpty ? l.shoppingReserveShop : name;
    ShoppingReachedLog.log(
      context,
      bidId: bid.id,
      step: shoppingReachedStepOf(bid),
      merchantCode: bid.shopping?.merchantCode,
      merchantName: name,
    );
    return Scaffold(
      appBar: DonyAppBar(
        title: bid.paymentMethod == BidPaymentMethod.cash
            ? l.shoppingAddressConfirmed
            : l.shoppingAddressPaid,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ShoppingStepsBar(step: ShoppingJourneyStep.order),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                h,
                DonySpacing.lg,
                h,
                DonySpacing.lg,
              ),
              children: [
                _Header(
                  title: l.shoppingAddressTitle(
                    first.isEmpty ? l.shoppingTravelerFallbackMid : first,
                  ),
                  body: l.shoppingAddressBody(merchant),
                ),
                const SizedBox(height: DonySpacing.base),
                ShoppingDeliveryCard(
                  bid: bid,
                  travelerFirstName: first,
                  showTitle: false,
                  showHelp: false,
                ),
                const SizedBox(height: DonySpacing.md),
                DonyStatusBanner(
                  type: DonyStatusBannerType.info,
                  iconAsset: 'info',
                  message: l.shoppingAddressFollows,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Bottom(
        bid: bid,
        launcher: widget.launcher,
        onParcel: _openParcel,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: cs.successLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: DonyIcon('map-pin', size: 30, color: cs.success),
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.md),
        DonyReplayMask(
          child: Semantics(
            header: true,
            child: Text(
              title,
              key: const Key('shopping-address-title'),
              textAlign: TextAlign.center,
              style: tt.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          body,
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({
    required this.bid,
    required this.launcher,
    required this.onParcel,
  });

  final BidModel bid;
  final ExternalUrlLauncher? launcher;
  final VoidCallback onParcel;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = DonyLayout.hPadding(context);
    final orderBefore = bid.shopping?.orderBefore;
    final passed = orderBefore != null && shoppingOrderDayPassed(orderBefore);
    return Material(
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(h, DonySpacing.md, h, DonySpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (orderBefore != null) ...[
                Text(
                  passed
                      ? l.shoppingAddressOrderLate(
                          shoppingEstimatedDayLabel(l, orderBefore),
                        )
                      : l.shoppingAddressOrderBefore(
                          shoppingEstimatedDayLabel(l, orderBefore),
                        ),
                  key: const Key('shopping-address-order-before'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: passed ? cs.warning : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: DonySpacing.sm),
              ],
              ShoppingSenderFooter(bid: bid, launcher: launcher),
              const SizedBox(height: DonySpacing.xs),
              DonyButton(
                key: const Key('shopping-address-parcel'),
                label: l.shoppingAddressSeeParcel,
                variant: DonyButtonVariant.ghost,
                onPressed: onParcel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
