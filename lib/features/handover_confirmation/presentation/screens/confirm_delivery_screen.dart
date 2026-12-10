import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 7 : « … dit avoir livré votre colis » (expéditeur). « Pas reçu » /
/// « Reçu » côte à côte ; sans réponse, la livraison est validée d'office à
/// `autoConfirmAt`.
class ConfirmDeliveryScreen extends StatelessWidget {
  const ConfirmDeliveryScreen({
    super.key,
    required this.item,
    required this.now,
    required this.submitting,
    this.busyAnswer,
    this.error,
    this.listChanged = false,
  });

  final PendingConfirmation item;
  final DateTime now;
  final bool submitting;
  final PendingAnswer? busyAnswer;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: cs.onSurfaceVariant,
    );
    final bloc = context.read<PendingConfirmationBloc>();
    final exits = context.read<PendingExits>();
    final name = firstNameOf(item.counterpartName);
    final recipient = item.recipientName;
    final place = item.deliveryPlace;
    final photo = item.declarationPhotoUrl;
    final declaredAt = item.declaredAt;
    final autoAt = item.autoConfirmAt;
    void answer(PendingAnswer a) =>
        bloc.add(PendingAnswerSubmitted(a, declarationId: item.declarationId));
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.sheet,
      badge: l.todoTileBadgeReplyNeeded,
      error: error,
      listChanged: listChanged,
      actions: Row(
        children: [
          Expanded(
            child: DonyButton(
              label: l.pendingNotReceived,
              variant: DonyButtonVariant.secondary,
              isLoading: busyAnswer == PendingAnswer.notReceived,
              onPressed: submitting
                  ? null
                  : () => answer(PendingAnswer.notReceived),
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: DonyButton(
              label: l.pendingReceived,
              isLoading: busyAnswer == PendingAnswer.received,
              onPressed: submitting
                  ? null
                  : () => answer(PendingAnswer.received),
            ),
          ),
        ],
      ),
      exits: ConfirmationExits(
        firstName: item.counterpartName,
        onWrite: () => exits.writeTo(item.bidId!),
        onSupport: exits.openSupport,
      ),
      children: [
        Text(
          l.pendingConfirmDeliveryTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          recipient != null
              ? l.pendingConfirmDeliveryAsk(recipient)
              : l.pendingConfirmDeliveryAskFallback,
          style: muted,
        ),
        if (declaredAt != null) ...[
          const SizedBox(height: DonySpacing.xs),
          Text(
            l.pendingConfirmDeliveryWhen(
              formatDeclarationMoment(l.localeName, declaredAt),
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (photo != null || place != null) ...[
          const SizedBox(height: DonySpacing.md),
          if (photo != null)
            _DeliveryPhoto(
              url: photo,
              caption: place == null
                  ? null
                  : l.pendingConfirmDeliveryPhotoBy(place, name),
              fallback: place == null ? null : _PlaceLine(place: place),
            )
          else
            _PlaceLine(place: place!),
        ],
        const SizedBox(height: DonySpacing.md),
        ParcelLine(
          tripLabel: item.tripLabel,
          summary: item.parcelSummary,
          trackingNumber: item.trackingNumber,
        ),
        if (autoAt != null) ...[
          const SizedBox(height: DonySpacing.md),
          Text(
            _autoConfirmText(
              l,
              item.payment,
              autoConfirmHoursLeft(autoAt, now),
              name,
            ),
            style: muted,
          ),
        ],
      ],
    );
  }
}

/// Compteur de la validation automatique selon le mode de paiement : carte et
/// mobile money annoncent le versement au voyageur, les espèces (payées en
/// main propre) n'annoncent aucun paiement, un mode inconnu garde le texte
/// neutre.
String _autoConfirmText(
  AppLocalizations l,
  PendingPayment payment,
  int hours,
  String name,
) => switch (payment) {
  PendingPayment.heldByYadony => l.pendingConfirmDeliveryAutoPaid(hours, name),
  PendingPayment.cash => l.pendingConfirmDeliveryAutoCash(hours, name),
  PendingPayment.unknown => l.pendingConfirmDeliveryAuto(hours, name),
};

class _PlaceLine extends StatelessWidget {
  const _PlaceLine({required this.place});

  final String place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(Icons.place_outlined, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: DonySpacing.xs),
        Expanded(child: Text(place, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}

/// Photo de la livraison (URL présignée de courte durée) : remplacée par
/// [fallback] (le lieu seul) si elle ne se charge plus.
class _DeliveryPhoto extends StatelessWidget {
  const _DeliveryPhoto({required this.url, this.caption, this.fallback});

  final String url;
  final String? caption;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Image.network(
      url,
      key: const ValueKey('delivery-photo'),
      frameBuilder: (context, child, frame, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DonyRadius.card),
            child: AspectRatio(aspectRatio: 4 / 3, child: child),
          ),
          if (caption != null) ...[
            const SizedBox(height: DonySpacing.xs),
            Text(
              caption!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
    );
  }
}
