import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_option_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/presentation/shopping_option_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ce que le voyageur doit savoir avant de répondre à une commande en ligne :
/// quand le colis arrive chez lui, l'adresse et le numéro qu'il a réglés sur
/// son trajet (« Changer » ouvre [ShoppingOptionSheet]) et sa vérification du
/// contenu.
///
/// Sans adresse réglée ([ShoppingTripOptionCubit] nul ou option incomplète),
/// la ligne de l'adresse manque : elle se demande au moment d'accepter.
class ShoppingDecisionFacts extends StatelessWidget {
  const ShoppingDecisionFacts({super.key, required this.negotiation});

  final BidNegotiation negotiation;

  /// Au voyageur de répondre à une commande en ligne.
  static bool shows(BidNegotiation n) =>
      n.isShopping && n.isTravelerView && n.status == 'NEGOTIATING' && n.myTurn;

  /// Réglage du trajet qui permet d'accepter sans autre feuille, ou `null`.
  static TripShoppingOption? readyOption(BuildContext context) {
    final option = maybeRead<ShoppingTripOptionCubit>(context)?.state;
    return option != null && option.ready ? option : null;
  }

  Future<void> _change(BuildContext context, TripShoppingOption option) async {
    final cubit = context.read<ShoppingTripOptionCubit>();
    final saved = await ShoppingOptionSheet.show(
      context,
      current: option,
      tripId: negotiation.announcementId,
    );
    if (saved != null && !cubit.isClosed) cubit.saved(saved);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = maybeRead<ShoppingTripOptionCubit>(context);
    if (cubit == null) return _facts(context, null);
    return BlocBuilder<ShoppingTripOptionCubit, TripShoppingOption?>(
      bloc: cubit,
      builder: _facts,
    );
  }

  Widget _facts(BuildContext context, TripShoppingOption? option) {
    final l = context.l10n;
    final delivery = negotiation.shoppingExpectedDeliveryDate;
    final departure = negotiation.departureDate;
    final spare = delivery == null || departure == null
        ? 0
        : DateTime.utc(departure.year, departure.month, departure.day)
              .difference(
                DateTime.utc(delivery.year, delivery.month, delivery.day),
              )
              .inDays;
    final sender = firstNameOf(negotiation.counterpartyName);
    final address = option != null && option.ready ? option.address : null;
    final phone = option?.phone;
    final who = sender.isEmpty ? l.shoppingSenderFallback : sender;
    return Column(
      key: const Key('shopping-decision-facts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DonySpacing.md,
      children: [
        if (delivery != null)
          _Fact(
            icon: 'package',
            title: l.shoppingDecisionArrives(
              // « 15 déc. » reste entier en fin de ligne.
              shoppingEstimatedDayLabel(l, delivery).replaceAll(' ', '\u00A0'),
            ),
            detail: spare > 0 ? l.shoppingDecisionMargin(spare) : null,
          ),
        if (option != null && address != null)
          DonyReplayMask(
            child: _Fact(
              key: const Key('shopping-decision-address'),
              icon: 'map-pin',
              title: [
                address.street.trim(),
                address.extra?.trim() ?? '',
                address.cityLine,
              ].where((p) => p.isNotEmpty).join(', '),
              note: phone == null ? null : l.shoppingDecisionPhone(phone),
              detail: phone == null
                  ? l.shoppingDecisionAddressHint(who)
                  : l.shoppingDecisionContactHint(who),
              action: TextButton(
                key: const Key('shopping-decision-change'),
                onPressed: () => unawaited(_change(context, option)),
                child: Text(
                  l.shoppingDestinationChange,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ),
        _Fact(
          icon: 'camera',
          title: l.shoppingDecisionCheck,
          detail: l.shoppingDecisionCheckHint,
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.note,
    this.action,
  });

  final String icon;
  final String title;

  /// Ligne lisible comme le titre, avant [detail].
  final String? note;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final note = this.note;
    final detail = this.detail;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: DonyIcon(icon, size: 20, color: cs.primary)),
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (note != null)
                Text(
                  note,
                  style: tt.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (detail != null)
                Text(
                  detail,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

/// « En acceptant, vous recevez ce colis chez vous et vous vérifiez son
/// contenu. », au-dessus de « Accepter », seulement quand aucune feuille ne le
/// demandera (adresse et nom réglés sur le trajet).
class ShoppingDecisionCommitment extends StatelessWidget {
  const ShoppingDecisionCommitment({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = maybeRead<ShoppingTripOptionCubit>(context);
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<ShoppingTripOptionCubit, TripShoppingOption?>(
      bloc: cubit,
      builder: (context, option) => option == null || !option.ready
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: DonySpacing.md),
              child: Text(
                context.l10n.shoppingDecisionCommitment,
                key: const Key('shopping-decision-commitment'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
    );
  }
}
