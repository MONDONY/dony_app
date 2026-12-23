import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/presentation/shopping_option_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_option_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Je reçois des achats en ligne », proposé juste avant de publier un trajet
/// en avion. Allumé d'un geste si le voyageur l'a déjà réglé une fois (même
/// adresse, même nom), sinon la feuille [ShoppingOptionSheet] s'ouvre.
///
/// Rien pour un autre mode, un voyage à plusieurs étapes, un départ en magasin,
/// un compte qui ne voit pas le Shopping, ou sans réponse du back
/// ([ShoppingOptionDraftCubit] nul). L'option part après la création du trajet
/// ([applyShoppingOptionDraft]).
class ShoppingOptionPublishCard extends StatelessWidget {
  const ShoppingOptionPublishCard({
    super.key,
    required this.transportMode,
    required this.hasDepartureStore,
    required this.netPricePerKg,
    required this.currency,
    required this.refusedTypes,
  });

  final TransportMode? transportMode;
  final bool hasDepartureStore;
  final double? netPricePerKg;
  final SupportedCurrency currency;
  final List<String> refusedTypes;

  Future<void> _openSheet(
    BuildContext context,
    TripShoppingOption current,
  ) async {
    final cubit = context.read<ShoppingOptionDraftCubit>();
    final option = await ShoppingOptionSheet.show(
      context,
      current: current,
      tripId: null,
      example: shoppingOptionExampleText(context.l10n, netPricePerKg, currency),
      refusedTypes: refusedTypes,
    );
    if (option != null && !cubit.isClosed) cubit.changed(option);
  }

  void _toggle(BuildContext context, TripShoppingOption option, bool on) {
    if (on && !option.complete) {
      unawaited(_openSheet(context, option));
      return;
    }
    context.read<ShoppingOptionDraftCubit>().changed(
      option.withEnabled(enabled: on),
    );
  }

  /// L'option a un sens pour ce trajet et ce compte, et le back l'a rendue.
  static bool _offered(
    BuildContext context, {
    required TransportMode? transportMode,
    required bool hasDepartureStore,
  }) =>
      transportMode == TransportMode.plane &&
      !hasDepartureStore &&
      shoppingVisible() &&
      maybeRead<ShoppingOptionDraftCubit>(context) != null;

  @override
  Widget build(BuildContext context) {
    if (!_offered(
      context,
      transportMode: transportMode,
      hasDepartureStore: hasDepartureStore,
    )) {
      return const SizedBox.shrink();
    }
    final legs = maybeRead<TripLegsCubit>(context);
    if (legs == null) return _card(context);
    return BlocBuilder<TripLegsCubit, TripLegsState>(
      bloc: legs,
      builder: (context, state) =>
          state.legs.isEmpty ? _card(context) : const SizedBox.shrink(),
    );
  }

  Widget _card(BuildContext context) =>
      BlocBuilder<ShoppingOptionDraftCubit, TripShoppingOption?>(
        builder: (context, option) {
          if (option == null) return const SizedBox.shrink();
          final l = context.l10n;
          final cs = Theme.of(context).colorScheme;
          final tt = Theme.of(context).textTheme;
          final example = shoppingOptionExampleText(l, netPricePerKg, currency);
          return Padding(
            padding: const EdgeInsets.only(top: DonySpacing.md),
            child: DonyCard(
              key: const Key('shopping-option-publish-card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MergeSemantics(
                    child: Row(
                      children: [
                        DonyIcon('shopping-bag', size: 22, color: cs.primary),
                        const SizedBox(width: DonySpacing.md),
                        Expanded(
                          child: Text(
                            l.shoppingOptionTitle,
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Switch(
                          key: const Key('shopping-option-switch'),
                          value: option.enabled,
                          activeThumbColor: cs.primary,
                          onChanged: (on) => _toggle(context, option, on),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  if (option.enabled)
                    Row(
                      children: [
                        Expanded(
                          child: DonyReplayMask(
                            child: Text(
                              shoppingOptionSummaryText(l, option),
                              key: const Key('shopping-option-summary'),
                              style: tt.bodyMedium,
                            ),
                          ),
                        ),
                        TextButton(
                          key: const Key('shopping-option-edit'),
                          onPressed: () =>
                              unawaited(_openSheet(context, option)),
                          child: Text(
                            l.commonEdit,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    Text(
                      l.shoppingOptionPitch,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    if (example != null) ...[
                      const SizedBox(height: DonySpacing.xs),
                      Text(
                        example,
                        style: tt.bodySmall?.copyWith(
                          color: cs.success,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      );
}

/// « Chez moi, 5 kg maximum » si l'option part avec ce trajet, pour le rappeler
/// juste avant de publier ; nul si elle est éteinte ou pas proposée. Porte le
/// nom donné à l'adresse : à montrer sous `DonyReplayMask`.
String? pendingShoppingOptionSummary(
  BuildContext context, {
  required TransportMode? transportMode,
  required bool hasDepartureStore,
}) {
  if (!ShoppingOptionPublishCard._offered(
        context,
        transportMode: transportMode,
        hasDepartureStore: hasDepartureStore,
      ) ||
      (maybeRead<TripLegsCubit>(context)?.state.legs.isNotEmpty ?? false)) {
    return null;
  }
  final option = context.read<ShoppingOptionDraftCubit>().state;
  return option != null && option.ready
      ? shoppingOptionSummaryText(context.l10n, option)
      : null;
}

/// Trajet créé (publié ou en brouillon) : l'option choisie au récapitulatif
/// part avec lui, avant l'écran de succès, pour que les dates d'une série la
/// reprennent. Un échec se dit, le trajet reste publié. Rien pour un voyage à
/// plusieurs étapes ni sans [ShoppingOptionDraftCubit].
Future<void> applyShoppingOptionDraft(
  BuildContext context,
  AnnouncementCreated state,
) async {
  final draft = maybeRead<ShoppingOptionDraftCubit>(context);
  if (draft == null ||
      state is AnnouncementTripCreated ||
      state.announcement.transportMode != TransportMode.plane ||
      state.announcement.departureStore != null) {
    return;
  }
  final applied = await draft.applyTo(state.announcement.id);
  if (applied || !context.mounted) return;
  DonySnackbar.show(
    context,
    message: context.l10n.shoppingOptionNotSaved,
    type: DonySnackbarType.warning,
    duration: const Duration(seconds: 6),
  );
}
