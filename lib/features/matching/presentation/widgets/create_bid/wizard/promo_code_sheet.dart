import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/rewards/presentation/widgets/reward_code_suggestions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Feuille « Code promo » du récapitulatif (écran 4) : un champ et le bouton
/// « Appliquer » dans `stickyBottom`.
///
/// Rien n'est possédé ici : [ctrl] vit dans le `State` de l'écran (jamais
/// disposé à la fermeture de la feuille, qui reste affichée pendant son
/// animation de sortie), et l'écran pilote [error] (code refusé),
/// [loading] (devis en cours) et [appliedLabel] (code accepté). [onApply]
/// demande le devis avec le code saisi ; la feuille reste ouverte pour
/// montrer la réponse.
abstract final class PromoCodeSheet {
  /// Sans [loading] fourni : jamais en chargement (partagé, jamais disposé).
  static final ValueListenable<bool> _idle = ValueNotifier<bool>(false);

  static Future<void> show(
    BuildContext context, {
    required TextEditingController ctrl,
    required ValueListenable<String?> error,
    required VoidCallback onApply,
    ValueListenable<bool>? loading,
    ValueListenable<String?>? appliedLabel,
  }) {
    final busy = loading ?? _idle;
    return DonyBottomSheet.show<void>(
      context,
      title: context.l10n.bidCreatePromoSectionLabel,
      analyticsName: 'bid-create/promo-code',
      stickyBottom: ValueListenableBuilder<bool>(
        valueListenable: busy,
        builder: (context, isLoading, _) => DonyButton(
          key: const Key('promo-code-apply'),
          label: context.l10n.bidWizardApplyPromo,
          isLoading: isLoading,
          onPressed: isLoading ? null : onApply,
        ),
      ),
      child: _PromoCodeBody(
        ctrl: ctrl,
        error: error,
        appliedLabel: appliedLabel,
        onApply: onApply,
      ),
    );
  }
}

class _PromoCodeBody extends StatelessWidget {
  const _PromoCodeBody({
    required this.ctrl,
    required this.error,
    required this.appliedLabel,
    required this.onApply,
  });

  final TextEditingController ctrl;
  final ValueListenable<String?> error;
  final ValueListenable<String?>? appliedLabel;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final applied = appliedLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DonyReplayMask(
          child: TextFormField(
            key: const Key('promo-code-field'),
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: context.l10n.bidCreatePromoCodeHint,
            ),
            onFieldSubmitted: (_) => onApply(),
          ),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          context.l10n.promoCodeNotReferralHint,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        ListenableBuilder(
          listenable: Listenable.merge([error, ?applied]),
          builder: (context, _) {
            final message = error.value;
            final ok = applied?.value;
            if (message != null) {
              return _Line(
                iconAsset: 'circle-alert',
                text: message,
                color: cs.error,
              );
            }
            if (ok != null) {
              return _Line(
                iconAsset: 'circle-check',
                text: ok,
                color: cs.success,
              );
            }
            return const SizedBox.shrink();
          },
        ),
        RewardCodeSuggestions(
          onSelected: (code) {
            ctrl.text = code;
            onApply();
          },
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.iconAsset,
    required this.text,
    required this.color,
  });

  final String iconAsset;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DonySpacing.sm),
      child: Row(
        children: [
          DonyIcon(iconAsset, size: 16, color: color),
          const SizedBox(width: DonySpacing.xs + 2),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
