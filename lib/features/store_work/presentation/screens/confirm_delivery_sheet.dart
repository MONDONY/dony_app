import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Confirmer la livraison » (maquette 26) : dernière question avant
/// « Colis livré », qui ne se défait pas. Numéro du colis et prénom +
/// initiale du destinataire, une phrase courte d'irréversibilité, puis deux
/// boutons empilés : « Oui, livrer le colis » en haut, « Non, revenir ».
///
/// Rend `true` seulement sur « Oui » ; fermer la feuille d'un geste vaut non.
Future<bool> showConfirmDeliverySheet(
  BuildContext context, {
  required String number,
  String? recipientShortName,
}) async {
  final l = context.l10n;
  final answer = await DonyBottomSheet.show<bool>(
    context,
    title: l.storeConfirmDeliveryTitle,
    analyticsName: 'store/confirm-delivery',
    maskReplay: true,
    stickyBottom: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            key: const Key('store-confirm-delivery-yes'),
            label: l.storeConfirmDeliveryYes,
            iconAsset: 'badge-check',
            variant: DonyButtonVariant.success,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('store-confirm-delivery-no'),
            label: l.storeConfirmDeliveryNo,
            variant: DonyButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ),
    child: ConfirmDeliveryContent(
      number: number,
      recipientShortName: recipientShortName,
    ),
  );
  return answer ?? false;
}

class ConfirmDeliveryContent extends StatelessWidget {
  const ConfirmDeliveryContent({
    super.key,
    required this.number,
    this.recipientShortName,
  });

  final String number;
  final String? recipientShortName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = recipientShortName?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          number.isEmpty
              ? l.storeConfirmDeliveryQuestionGeneric
              : name.isEmpty
              ? l.storeConfirmDeliveryQuestionNoName(number)
              : l.storeConfirmDeliveryQuestion(number, name),
          style: tt.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.md + 2,
            vertical: DonySpacing.md,
          ),
          decoration: BoxDecoration(
            color: cs.warningLight,
            borderRadius: BorderRadius.circular(DonyRadius.lg),
          ),
          child: Row(
            children: [
              DonyIcon('triangle-alert', size: 18, color: cs.warning),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  l.storeConfirmDeliveryWarning,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
