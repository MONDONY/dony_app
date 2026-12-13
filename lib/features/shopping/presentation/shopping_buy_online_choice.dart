import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Choix en tête de l'écran 2 de « Faire une demande » : « J'ai déjà le
/// colis » (parcours habituel) ou « Je l'achète en ligne ».
///
/// Rien n'est rendu quand l'achat en ligne est éteint
/// ([ShoppingIneligibleReason.flagOff]). Un trajet non éligible garde le
/// parcours habituel : l'option en ligne est grisée, sans geste, et une phrase
/// dit pourquoi. Une fois l'achat en ligne choisi, trois lignes rappellent
/// comment il se passe.
class ShoppingBuyOnlineChoice extends StatelessWidget {
  const ShoppingBuyOnlineChoice({
    super.key,
    required this.eligibility,
    required this.online,
    required this.departureCity,
    required this.minDays,
  });

  final ShoppingEligibility eligibility;

  /// Choix courant, écrit par les deux cartes. Nul pour un trajet non
  /// éligible : seul « J'ai déjà le colis » reste possible.
  final ValueNotifier<bool>? online;

  /// Ville de départ du trajet, où le voyageur reçoit la commande.
  final String departureCity;

  /// Délai minimal entre la livraison et le départ, déjà borné
  /// ([shoppingMinDaysBeforeDeparture]).
  final int minDays;

  @override
  Widget build(BuildContext context) {
    if (eligibility.reason == ShoppingIneligibleReason.flagOff) {
      return const SizedBox.shrink();
    }
    final notifier = online;
    if (notifier == null || !eligibility.eligible) {
      return _build(context, isOnline: false, notifier: null);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, isOnline, _) =>
          _build(context, isOnline: isOnline, notifier: notifier),
    );
  }

  Widget _build(
    BuildContext context, {
    required bool isOnline,
    required ValueNotifier<bool>? notifier,
  }) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final reason = _reasonText(l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.shoppingChoiceQuestion,
          style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: DonySpacing.md),
        _ChoiceCard(
          key: const Key('shopping-choice-have'),
          iconAsset: 'package',
          title: l.shoppingChoiceHaveTitle,
          body: l.shoppingChoiceHaveBody,
          selected: !isOnline,
          onTap: notifier == null ? null : () => notifier.value = false,
        ),
        const SizedBox(height: DonySpacing.sm),
        _ChoiceCard(
          key: const Key('shopping-choice-online'),
          iconAsset: 'store',
          title: l.shoppingChoiceOnlineTitle,
          body: l.shoppingChoiceOnlineBody(departureCity),
          selected: isOnline,
          enabled: notifier != null,
          onTap: notifier == null ? null : () => notifier.value = true,
        ),
        if (reason != null) ...[
          const SizedBox(height: DonySpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: DonyIcon('info', size: 16, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  reason,
                  key: const Key('shopping-choice-reason'),
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (isOnline) ...[
          const SizedBox(height: DonySpacing.md),
          const _HowItWorks(),
        ],
      ],
    );
  }

  /// Phrase sous l'option grisée, nulle pour un trajet éligible.
  String? _reasonText(AppLocalizations l) => switch (eligibility.reason) {
    null || ShoppingIneligibleReason.flagOff => null,
    ShoppingIneligibleReason.notPlane => l.shoppingIneligibleNotPlane,
    ShoppingIneligibleReason.cardUnavailable =>
      l.shoppingIneligibleNoOnlinePayment,
    ShoppingIneligibleReason.tooLate => l.shoppingIneligibleTooLate(minDays),
  };
}

/// Grande carte de choix : icône, titre, phrase, rond de sélection. Bleu clair
/// et bord bleu une fois choisie. Grisée et sans geste quand [enabled] est
/// faux.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    super.key,
    required this.iconAsset,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String iconAsset;
  final String title;
  final String body;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(DonyRadius.card);
    final muted = !enabled;
    final titleColor = muted ? cs.onSurfaceVariant : cs.onSurface;
    final card = Container(
      decoration: BoxDecoration(
        color: selected ? cs.primaryContainer : cs.surface,
        borderRadius: radius,
        border: selected
            ? Border.all(color: cs.primary, width: 2)
            : donyCardBorder(context),
        boxShadow: selected || muted ? null : DonyShadow.sm,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(DonySpacing.base),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected ? cs.surface : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
                  ),
                  child: DonyIcon(
                    iconAsset,
                    size: 22,
                    color: muted ? cs.onSurfaceVariant : cs.primary,
                  ),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: tt.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: tt.bodySmall?.copyWith(
                          fontSize: 13,
                          height: 1.4,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                _Radio(selected: selected, muted: muted),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      enabled: enabled,
      child: muted ? Opacity(opacity: 0.6, child: card) : card,
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected, required this.muted});

  final bool selected;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = selected ? cs.primary : cs.outline;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: muted ? cs.outline : color, width: 2),
      ),
      alignment: Alignment.center,
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.primary,
              ),
            )
          : null,
    );
  }
}

/// Trois lignes posées sous les cartes quand l'achat en ligne est choisi.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    Widget line(String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DonyIcon('check', size: 16, color: cs.primary),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(text, style: tt.bodyMedium?.copyWith(height: 1.4)),
        ),
      ],
    );
    return Container(
      key: const Key('shopping-choice-how'),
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
          line(l.shoppingChoiceBulletCart),
          const SizedBox(height: DonySpacing.sm),
          line(l.shoppingChoiceBulletAddress),
          const SizedBox(height: DonySpacing.sm),
          line(l.shoppingChoiceBulletMerchant),
        ],
      ),
    );
  }
}
