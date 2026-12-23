import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_option_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/presentation/shopping_option_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_option_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Je reçois des achats en ligne » sur l'écran du trajet de son voyageur :
/// éteinte, ce qu'il pourrait gagner ; allumée, son réglage. Ouvre
/// [ShoppingOptionSheet]. Rien tant que l'option n'est pas lue, si le back ne
/// la connaît pas, ou si le trajet ne peut plus la recevoir.
class ShoppingOptionRow extends StatelessWidget {
  const ShoppingOptionRow({super.key, required this.trip});

  final AnnouncementModel trip;

  static const _open = {'DRAFT', 'ACTIVE', 'FULL'};

  /// Trajet en avion encore ouvert, sans magasin de départ, pour un compte qui
  /// voit le Shopping.
  static bool shows(AnnouncementModel trip) =>
      shoppingVisible() &&
      trip.transportMode == TransportMode.plane &&
      trip.departureStore == null &&
      _open.contains(trip.status);

  @override
  Widget build(BuildContext context) => BlocProvider<ShoppingTripOptionCubit>(
    create: (_) {
      final cubit = getIt<ShoppingTripOptionCubit>();
      unawaited(cubit.load(trip.id));
      return cubit;
    },
    child: BlocBuilder<ShoppingTripOptionCubit, TripShoppingOption?>(
      builder: (context, option) => option == null || !option.available
          ? const SizedBox.shrink()
          : _row(context, option),
    ),
  );

  Future<void> _edit(BuildContext context, TripShoppingOption option) async {
    final cubit = context.read<ShoppingTripOptionCubit>();
    final l = context.l10n;
    final saved = await ShoppingOptionSheet.show(
      context,
      current: option,
      tripId: trip.id,
      example: _example(l),
      refusedTypes: trip.refusedTypes ?? const [],
    );
    if (saved == null || cubit.isClosed) return;
    cubit.saved(saved);
    if (!context.mounted) return;
    DonySnackbar.show(
      context,
      message: saved.enabled ? l.shoppingOptionSaved : l.shoppingOptionDisabled,
      type: DonySnackbarType.success,
    );
  }

  String? _example(AppLocalizations l) => shoppingOptionExampleText(
    l,
    trip.hasKgPrice ? trip.pricePerKg : null,
    SupportedCurrency.fromCodeOrDefault(trip.currency),
  );

  Widget _row(BuildContext context, TripShoppingOption option) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final missing = option.enabled && !option.complete;
    final detail = missing
        ? l.shoppingOptionAddressMissing
        : option.enabled
        ? shoppingOptionSummaryText(l, option)
        : _example(l) ?? l.shoppingOptionPitch;
    return DonyCard(
      key: const Key('shopping-option-row'),
      onTap: () => unawaited(_edit(context, option)),
      child: Row(
        children: [
          DonyIcon('shopping-bag', size: 22, color: cs.primary),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.shoppingOptionTitle,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: DonySpacing.xxs),
                DonyReplayMask(
                  child: Text(
                    detail,
                    key: const Key('shopping-option-row-detail'),
                    style: tt.bodySmall?.copyWith(
                      color: missing
                          ? cs.error
                          : option.enabled
                          ? cs.onSurfaceVariant
                          : cs.success,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          if (option.ready) ...[
            DonyIcon('circle-check', size: 20, color: cs.success),
            const SizedBox(width: DonySpacing.xs),
          ],
          DonyIcon('chevron-right', size: 18, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}
