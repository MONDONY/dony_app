import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille « Prévenir l'expéditeur » (juste après l'enregistrement du colis,
/// [arrival] faux) ou « Prévenir le destinataire » (colis arrivé, [arrival]
/// vrai) : le message prêt, et trois gestes empilés dans le pied collant,
/// WhatsApp, SMS et « Copier le lien ».
///
/// Yadony n'envoie rien : WhatsApp et le SMS s'ouvrent sur le téléphone du
/// voyageur, avec le message déjà rédigé par le serveur. [launcher] est
/// injecté en test ; sinon le lanceur de la plateforme.
///
/// Rend quand la feuille est refermée.
Future<void> openExternalParcelShare(
  BuildContext context,
  ExternalParcel parcel, {
  required bool arrival,
  ContactLinkLauncher? launcher,
}) {
  final l = context.l10n;
  final contactLauncher = launcher ?? ContactLinkLauncher();
  return DonyBottomSheet.show<void>(
    context,
    title: arrival
        ? l.externalParcelShareTitleRecipient
        : l.externalParcelShareTitleSender,
    analyticsName: 'external-parcel/share',
    wrapper: (content) => BlocProvider<ExternalParcelShareCubit>(
      create: (_) => getIt<ExternalParcelShareCubit>(
        param1: ExternalParcelShareArgs(parcel.id, arrival: arrival),
      )..load(),
      child: content,
    ),
    child: _ShareContent(
      contactName: arrival ? parcel.recipientName : parcel.senderName,
      arrival: arrival,
    ),
    footer: _ShareFooter(arrival: arrival, launcher: contactLauncher),
  );
}

/// Message du colis pour le destinataire du geste : l'expéditeur à la
/// création, le destinataire à l'arrivée.
String _messageOf(ExternalParcelShare share, {required bool arrival}) =>
    arrival ? share.recipientArrivalMessage : share.senderMessage;

String _phoneOf(ExternalParcelShare share, {required bool arrival}) =>
    arrival ? share.recipientPhone : share.senderPhone;

class _ShareContent extends StatelessWidget {
  const _ShareContent({required this.contactName, required this.arrival});

  final String contactName;
  final bool arrival;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<ExternalParcelShareCubit, ExternalParcelShareState>(
      builder: (context, state) => switch (state.status) {
        ExternalParcelShareStatus.loading => const Column(
          key: Key('external-parcel-share-loading'),
          children: [DonyListCardSkeleton()],
        ),
        ExternalParcelShareStatus.gone => DonyEmptyState(
          key: const Key('external-parcel-share-gone'),
          iconAsset: 'shield-check',
          title: l.externalParcelShareGoneTitle,
          description: l.externalParcelShareGoneBody,
          padding: const EdgeInsets.symmetric(vertical: DonySpacing.xl),
        ),
        ExternalParcelShareStatus.failure => DonyEmptyState(
          key: const Key('external-parcel-share-failure'),
          type: DonyEmptyStateType.error,
          iconAsset: 'circle-alert',
          title: ErrorCatalog.lookup(state.error, l10n: l).title,
          description: ErrorCatalog.lookup(state.error, l10n: l).message,
          padding: const EdgeInsets.symmetric(vertical: DonySpacing.xl),
        ),
        ExternalParcelShareStatus.loaded => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.externalParcelShareHint(contactName),
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.base),
            Container(
              key: const Key('external-parcel-share-message'),
              padding: const EdgeInsets.all(DonySpacing.base),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(DonyRadius.card),
                border: Border.all(color: cs.outline),
              ),
              child: Text(
                _messageOf(state.share!, arrival: arrival),
                style: tt.bodyMedium?.copyWith(color: cs.onSurface),
              ),
            ),
          ],
        ),
      },
    );
  }
}

/// Pied de la feuille : les trois gestes une fois les messages lus,
/// « Réessayer » après un échec, rien tant que ça charge ou quand les
/// contacts ont été effacés.
class _ShareFooter extends StatelessWidget {
  const _ShareFooter({required this.arrival, required this.launcher});

  final bool arrival;
  final ContactLinkLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<ExternalParcelShareCubit, ExternalParcelShareState>(
      builder: (context, state) {
        final share = state.share;
        final Widget? buttons = switch (state.status) {
          ExternalParcelShareStatus.loaded when share != null => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DonyButton(
                key: const Key('external-parcel-share-whatsapp'),
                label: l.externalParcelShareWhatsApp,
                iconAsset: 'message-circle',
                onPressed: () => _whatsApp(context, share),
              ),
              const SizedBox(height: DonySpacing.sm),
              DonyButton(
                key: const Key('external-parcel-share-sms'),
                label: l.externalParcelShareSms,
                variant: DonyButtonVariant.secondary,
                iconAsset: 'smartphone',
                onPressed: () => _sms(context, share),
              ),
              const SizedBox(height: DonySpacing.sm),
              DonyButton(
                key: const Key('external-parcel-share-copy'),
                label: l.externalParcelShareCopyLink,
                variant: DonyButtonVariant.secondary,
                iconAsset: 'copy',
                onPressed: () => _copy(context, share),
              ),
            ],
          ),
          ExternalParcelShareStatus.failure => DonyButton(
            key: const Key('external-parcel-share-retry'),
            label: l.commonRetry,
            onPressed: () => context.read<ExternalParcelShareCubit>().load(),
          ),
          _ => null,
        };
        return DonyBottomSheetFooter(child: buttons);
      },
    );
  }

  Future<void> _whatsApp(
    BuildContext context,
    ExternalParcelShare share,
  ) async {
    final cubit = context.read<ExternalParcelShareCubit>();
    final text = _messageOf(share, arrival: arrival);
    final chat = whatsAppChatUri(_phoneOf(share, arrival: arrival), text);
    final opened = await launcher.open(chat ?? whatsAppShareUri(text));
    if (!context.mounted) return;
    if (opened) {
      cubit.shared(
        chat != null
            ? ExternalParcelShareChannel.whatsapp
            : ExternalParcelShareChannel.whatsappShare,
      );
    } else {
      _openFailed(context);
    }
  }

  Future<void> _sms(BuildContext context, ExternalParcelShare share) async {
    final cubit = context.read<ExternalParcelShareCubit>();
    final uri = smsUri(
      _phoneOf(share, arrival: arrival),
      _messageOf(share, arrival: arrival),
    );
    final opened = uri != null && await launcher.open(uri);
    if (!context.mounted) return;
    if (opened) {
      cubit.shared(ExternalParcelShareChannel.sms);
    } else {
      _openFailed(context);
    }
  }

  Future<void> _copy(BuildContext context, ExternalParcelShare share) async {
    final cubit = context.read<ExternalParcelShareCubit>();
    final message = context.l10n.externalParcelShareLinkCopied;
    await Clipboard.setData(ClipboardData(text: share.trackingUrl));
    if (!context.mounted) return;
    cubit.shared(ExternalParcelShareChannel.copy);
    DonySnackbar.show(
      context,
      message: message,
      type: DonySnackbarType.success,
    );
  }

  void _openFailed(BuildContext context) => DonySnackbar.show(
    context,
    message: context.l10n.externalParcelShareOpenFailed,
    type: DonySnackbarType.error,
  );
}
