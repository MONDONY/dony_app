import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/shopping/domain/shopping_stray_deadline.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Carton arrivé chez le voyageur malgré l'annulation, vu par l'expéditeur
/// (`shopping.strayArrivalAt` daté par le back) : il lui reste les
/// [ShoppingConfig.strayPickupDays] jours du back, comptés depuis l'arrivée,
/// pour le faire récupérer. Une fois le délai écoulé, le support prend le
/// relais (jamais un nombre de jours négatif). L'adresse du voyageur reste masquée : la
/// carte renvoie à la conversation (« Écrire au voyageur ») et au signalement
/// du colis (« Signaler un problème »).
///
/// Le délai est le réglage du back (`GET /config/shopping-enabled`), jamais un
/// nombre en dur. [clock] fixe « aujourd'hui » pour les tests. Requiert un [ConversationOpenBloc] dans le contexte (le
/// bouton est masqué sans lui).
class ShoppingStrayNotice extends StatelessWidget {
  const ShoppingStrayNotice({super.key, required this.bid, this.clock});

  final BidModel bid;

  /// Horloge injectable ; `DateTime.now` en usage réel.
  final DateTime Function()? clock;

  /// Le back a daté l'arrivée du carton : l'expéditeur doit agir.
  static bool shows(BidModel bid) =>
      bid.isShopping && bid.shopping?.strayArrivalAt != null;

  void _report(BuildContext context) => context.push(
    '/settings/report-incident',
    extra: {'targetType': IncidentTargetType.bid, 'targetId': bid.id},
  );

  @override
  Widget build(BuildContext context) {
    if (!shows(bid)) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final openBloc = context.read<ConversationOpenBloc?>();
    return ValueListenableBuilder<ShoppingConfig>(
      valueListenable: shoppingConfigListenable,
      builder: (context, config, _) {
        final left = shoppingStrayDeadline(
          arrivalAt: bid.shopping!.strayArrivalAt!,
          pickupDays: config.strayPickupDays,
          now: (clock ?? DateTime.now)(),
        );
        return Container(
          key: const Key('shopping-stray-notice'),
          padding: const EdgeInsets.all(DonySpacing.base),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(DonyRadius.card),
            border: donyCardBorder(context),
            boxShadow: DonyShadow.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: DonyIcon(
                      'inbox',
                      size: 22,
                      color: cs.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Text(
                      l.shoppingStrayNoticeTitle(shoppingTravelerMid(l, bid)),
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!left.expired) ...[
                    const SizedBox(width: DonySpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DonySpacing.sm,
                        vertical: DonySpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: cs.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(DonyRadius.full),
                      ),
                      child: Text(
                        l.shoppingStrayNoticeDays(left.daysLeft),
                        maxLines: 1,
                        style: tt.labelMedium?.copyWith(
                          color: cs.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: DonySpacing.md),
              Text(
                left.expired
                    ? l.shoppingStrayNoticeExpired
                    : l.shoppingStrayNoticeBody(
                        left.daysLeft,
                        shoppingDayLabel(l, left.deadline),
                      ),
                style: tt.bodyMedium,
              ),
              const SizedBox(height: DonySpacing.md),
              Container(
                padding: const EdgeInsets.all(DonySpacing.md),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(DonyRadius.md),
                ),
                child: Text(
                  l.shoppingStrayNoticeHidden,
                  style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: DonySpacing.base),
              if (openBloc != null)
                BlocBuilder<ConversationOpenBloc, ConversationOpenState>(
                  bloc: openBloc,
                  builder: (context, state) {
                    final busy = state is ConversationOpenLoading;
                    return DonyButton(
                      key: const Key('shopping-stray-write'),
                      label: l.shoppingStrayWriteTraveler,
                      isLoading: busy,
                      onPressed: busy
                          ? null
                          : () =>
                                openBloc.add(ConversationOpenRequested(bid.id)),
                    );
                  },
                ),
              const SizedBox(height: DonySpacing.sm),
              DonyButton(
                key: const Key('shopping-stray-report'),
                label: l.shoppingReportProblem,
                variant: DonyButtonVariant.secondary,
                onPressed: () => _report(context),
              ),
            ],
          ),
        );
      },
    );
  }
}
