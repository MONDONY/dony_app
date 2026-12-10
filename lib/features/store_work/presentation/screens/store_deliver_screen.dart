import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_recipient_notify.dart';
import 'package:dony/features/store_work/presentation/screens/confirm_delivery_sheet.dart';
import 'package:dony/features/store_work/presentation/widgets/stepper_four.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Route de l'écran « Livrer le colis » (`extra` : [StoreDeliveryArgs]).
String storeDeliverRoute(String storeId, String bidId) =>
    '/tracking/store/$storeId/deliver/$bidId';

/// « Livrer le colis » au magasin d'arrivée (passage 4, maquettes 19 et 27) :
/// la frise à l'étape « Livré », le numéro et le prénom du destinataire, une
/// consigne (« Demandez à … son code »), six cases et un pavé à gros chiffres.
/// Un seul grand bouton collé en bas, « Colis livré », allumé à 6 chiffres :
/// il ouvre la feuille « Vous livrez … ? » (maquette 26), et seul « Oui »
/// envoie le code. Code faux : essais restants ; 3 essais puis code bloqué.
///
/// Jamais en file hors ligne : sans réseau, l'écran le dit et garde le code.
class StoreDeliverScreen extends StatelessWidget {
  const StoreDeliverScreen({super.key});

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<StoreDeliveryCubit>();
    if (!cubit.state.canSubmit) return;
    final yes = await showConfirmDeliverySheet(
      context,
      number: cubit.args.number,
      recipientShortName: cubit.args.recipientShortName,
    );
    if (yes) await cubit.submit();
  }

  void _onNotify(BuildContext context, StoreNotifyOutcome? outcome) =>
      showStoreNotifyOutcome(context, outcome);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocConsumer<StoreDeliveryCubit, StoreDeliveryState>(
      listenWhen: (a, b) => a.notifyId != b.notifyId,
      listener: (context, state) => _onNotify(context, state.notifyOutcome),
      builder: (context, state) {
        final args = context.read<StoreDeliveryCubit>().args;
        final delivered = state.status == StoreDeliveryStatus.delivered;
        return DonyPageScaffold(
          title: delivered ? l.storeDeliveredTitle : l.storeDeliverTitle,
          showBackButton: !delivered,
          stickyBottom: delivered
              ? DonyButton(
                  key: const Key('store-delivered-done'),
                  label: l.commonDone,
                  variant: DonyButtonVariant.success,
                  onPressed: () => Navigator.of(context).pop(true),
                )
              : _SubmitBar(state: state, onSubmit: () => _confirm(context)),
          body: delivered
              ? _Delivered(number: args.number)
              : DonyReplayMask(
                  child: _CodeEntry(state: state, args: args),
                ),
        );
      },
    );
  }
}

/// Message de « Prévenir par WhatsApp » quand WhatsApp ne s'est pas ouvert :
/// ce qu'il faut faire, jamais l'URL ni le numéro.
void showStoreNotifyOutcome(BuildContext context, StoreNotifyOutcome? outcome) {
  final l = context.l10n;
  final message = switch (outcome) {
    StoreNotifyOutcome.notOpened => l.storeNotifyNotOpened,
    StoreNotifyOutcome.unavailable => l.storeNotifyUnavailable,
    StoreNotifyOutcome.offline => l.storeNotifyOffline,
    StoreNotifyOutcome.failed => l.storeNotifyFailed,
    StoreNotifyOutcome.opened || null => null,
  };
  if (message == null) return;
  DonySnackbar.show(context, message: message, type: DonySnackbarType.warning);
}

/// « Colis livré » et, dessous, ce qui l'allume ou la règle des 3 essais.
class _SubmitBar extends StatelessWidget {
  const _SubmitBar({required this.state, required this.onSubmit});

  final StoreDeliveryState state;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final incomplete = state.code.length < StoreDeliveryCubit.codeLength;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyButton(
          key: const Key('store-deliver-submit'),
          label: l.storeDeliverButton,
          iconAsset: 'badge-check',
          isLoading: state.status == StoreDeliveryStatus.submitting,
          onPressed: state.canSubmit ? onSubmit : null,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          incomplete && state.status != StoreDeliveryStatus.blocked
              ? l.storeDeliverButtonHint
              : l.storeDeliverTriesRule,
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _CodeEntry extends StatelessWidget {
  const _CodeEntry({required this.state, required this.args});

  final StoreDeliveryState state;
  final StoreDeliveryArgs args;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = args.recipientShortName?.trim() ?? '';
    final cubit = context.read<StoreDeliveryCubit>();
    final wrong = state.status == StoreDeliveryStatus.wrongCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StoreStepperFour(current: 3),
        const SizedBox(height: DonySpacing.base),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                args.number,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (name.isNotEmpty)
              Text(
                l.storeDeliverFor(name),
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
        const SizedBox(height: DonySpacing.md),
        ?_message(context),
        const SizedBox(height: DonySpacing.base),
        _CodeBoxes(code: state.code, error: wrong),
        const SizedBox(height: DonySpacing.base),
        _Keypad(
          enabled: state.canType,
          onDigit: cubit.addDigit,
          onDelete: cubit.removeDigit,
        ),
        if (args.canNotifyRecipient) ...[
          const SizedBox(height: DonySpacing.md),
          Center(
            child: TextButton.icon(
              key: const Key('store-notify-recipient'),
              onPressed: state.notifying ? null : cubit.notifyRecipient,
              icon: state.notifying
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.primary,
                      ),
                    )
                  : DonyIcon('message-circle', size: 18, color: cs.primary),
              label: Text(
                l.storeNotifyButton,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
              style: TextButton.styleFrom(
                foregroundColor: cs.primary,
                textStyle: tt.labelLarge,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Consigne, ou encadré d'erreur qui dit quoi faire.
  Widget? _message(BuildContext context) {
    final l = context.l10n;
    final name = args.recipientShortName?.trim() ?? '';
    return switch (state.status) {
      StoreDeliveryStatus.wrongCode => _Alert(
        key: const Key('store-deliver-wrong'),
        title: l.storeDeliverWrongTitle,
        body: name.isEmpty
            ? l.storeDeliverWrongBody(state.remainingTries ?? 1)
            // « Mariam K. » finit déjà la phrase : pas de « K.. ».
            : l.storeDeliverWrongBodyNamed(
                state.remainingTries ?? 1,
                name.endsWith('.') ? name.substring(0, name.length - 1) : name,
              ),
      ),
      StoreDeliveryStatus.blocked => _Alert(
        key: const Key('store-deliver-blocked'),
        title: l.storeDeliverBlockedTitle,
        body: l.storeDeliverBlockedBody,
      ),
      StoreDeliveryStatus.offline => _Alert(
        key: const Key('store-deliver-offline'),
        title: l.storeOfflineTitle,
        body: l.storeDeliverOfflineBody,
        warning: true,
      ),
      StoreDeliveryStatus.failure => _Alert(
        key: const Key('store-deliver-failure'),
        title: l.storeFailureTitle,
        body: ErrorPresenter.resolve(state.error, l10n: l).message,
      ),
      _ => StoreLeadBox(
        name.isEmpty
            ? l.storeDeliverAskCodeNoName
            : l.storeDeliverAskCode(name),
      ),
    };
  }
}

class _Alert extends StatelessWidget {
  const _Alert({
    super.key,
    required this.title,
    required this.body,
    this.warning = false,
  });

  final String title;
  final String body;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final accent = warning ? cs.warning : cs.error;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: warning ? cs.warningLight : cs.errorContainer,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon(
            warning ? 'wifi-off' : 'circle-alert',
            size: 20,
            color: accent,
          ),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.titleSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: DonySpacing.xxs),
                Text(
                  body,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurface,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Six cases ; rouges après un code faux (maquette 27).
class _CodeBoxes extends StatelessWidget {
  const _CodeBoxes({required this.code, required this.error});

  final String code;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      label: context.l10n.storeDeliverCodeSemantics(code.length),
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < StoreDeliveryCubit.codeLength; i++) ...[
            if (i > 0) const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: error ? cs.errorContainer : cs.surface,
                  borderRadius: BorderRadius.circular(DonyRadius.md),
                  border: Border.all(
                    color: error
                        ? cs.error
                        : i == code.length
                        ? cs.primary
                        : cs.outline,
                    width: error || i == code.length ? 2 : 1,
                  ),
                ),
                child: Text(
                  i < code.length ? code[i] : '',
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: error ? cs.error : cs.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pavé à gros chiffres : pas de clavier du système qui recouvre le bouton.
class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.enabled,
    required this.onDigit,
    required this.onDelete,
  });

  final bool enabled;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];
    return Column(
      children: [
        for (final (r, row) in rows.indexed) ...[
          if (r > 0) const SizedBox(height: DonySpacing.sm),
          Row(
            children: [
              for (final (k, key) in row.indexed) ...[
                if (k > 0) const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: key.isEmpty
                      ? const SizedBox(height: 54)
                      : _Key(
                          value: key,
                          onTap: !enabled
                              ? null
                              : key == 'del'
                              ? onDelete
                              : () => onDigit(key),
                        ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.value, required this.onTap});

  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final delete = value == 'del';
    return Semantics(
      button: true,
      label: delete ? context.l10n.storeDeliverKeypadDelete : value,
      excludeSemantics: true,
      child: Material(
        color: delete ? cs.surfaceContainerHighest : cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: InkWell(
          key: Key(delete ? 'store-keypad-delete' : 'store-keypad-$value'),
          borderRadius: BorderRadius.circular(DonyRadius.md),
          onTap: onTap,
          child: Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DonyRadius.md),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: delete
                ? DonyIcon('delete', size: 22, color: cs.onSurface)
                : Text(
                    value,
                    style: tt.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: onTap == null ? cs.onSurfaceVariant : cs.onSurface,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Réussite : colis livré, plus rien à faire.
class _Delivered extends StatelessWidget {
  const _Delivered({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      key: const Key('store-delivered'),
      padding: const EdgeInsets.only(top: DonySpacing.xxl),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.successLight,
              shape: BoxShape.circle,
            ),
            child: DonyIcon('check', size: 36, color: cs.success),
          ),
          const SizedBox(height: DonySpacing.base),
          Text(
            l.storeDeliveredTitle,
            style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            number.trim().isEmpty
                ? l.storeDeliveredBodyGeneric
                : l.storeDeliveredBody(number),
            textAlign: TextAlign.center,
            style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
