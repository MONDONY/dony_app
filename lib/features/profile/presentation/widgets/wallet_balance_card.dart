import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/payments/wallet/data/models/wallet_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Carte « Solde » de la section ARGENT — remplace l'ancienne tuile
/// « Mon portefeuille » (sous-titre statique « Solde & recharges ») par le
/// solde réel, avec un accès direct à la recharge.
///
/// La devise n'est jamais codée en dur : elle vient de [WalletModel.currency],
/// dérivée par le serveur du pays de l'utilisateur (Réglages › Préférences).
/// Elle n'est pas modifiable directement depuis cette carte : changer de
/// devise passe par le pays.
///
/// Plusieurs devises détenues (nouveau contrat, `estimatedTotal` présent) :
/// la carte montre le même « Total estimé » que l'écran portefeuille, avec le
/// détail par devise dessous, pour ne jamais contredire cet écran. Une seule
/// devise, ou ancien back : solde de la devise active, comme avant.
class WalletBalanceCard extends StatelessWidget {
  const WalletBalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        return switch (state) {
          WalletLoaded(:final wallet) => _LoadedCard(wallet: wallet),
          WalletError() => _ErrorCard(
            onRetry: () =>
                context.read<WalletBloc>().add(WalletLoadRequested()),
          ),
          _ => const _LoadingCard(),
        };
      },
    );
  }
}

// ─── Carte chargée ──────────────────────────────────────────────────────────

class _LoadedCard extends StatelessWidget {
  const _LoadedCard({required this.wallet});

  final WalletModel wallet;

  bool get _multiCurrency =>
      wallet.hasEstimate && wallet.heldBalances.length > 1;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final currency = wallet.currency;
    final shown = _multiCurrency ? wallet.estimatedTotal! : wallet.balance;

    return _CardShell(
      onTap: () async {
        // L'écran portefeuille permet de recharger : au retour, le solde a
        // pu changer sans que ce BLoC (propre au shell profil) en soit
        // informé — on rafraîchit systématiquement.
        await context.push('/payments/wallet');
        if (context.mounted) {
          context.read<WalletBloc>().add(WalletLoadRequested());
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DonyIcon(
                'wallet',
                color: Colors.white.withValues(alpha: 0.75),
                size: 15,
              ),
              const SizedBox(width: DonySpacing.xs),
              Text(
                _multiCurrency
                    ? l.walletEstimatedTotalLabel
                    : l.profileWalletBalanceLabel,
                style: tt.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: DonySpacing.xxs),
              _CurrencyBadge(currency: currency, style: tt.bodySmall),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    CurrencyFormatter.formatAmountOnly(
                      shown,
                      SupportedCurrency.fromCodeOrDefault(currency),
                    ),
                    style: tt.displayLarge?.copyWith(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: DonySpacing.xs),
                  _CurrencyBadge(currency: currency, style: tt.titleMedium),
                ],
              )
              .animate()
              .fadeIn(duration: 250.ms)
              .slideY(begin: 0.08, curve: Curves.easeOutCubic),
          if (_multiCurrency) ...[
            const SizedBox(height: DonySpacing.xs),
            // Détail par devise : l'argent reste dans chaque devise, le
            // total n'est qu'une estimation au taux du jour.
            Text(
              wallet.heldBalances
                  .map(
                    (b) => CurrencyFormatter.format(
                      b.balance,
                      SupportedCurrency.fromCodeOrDefault(b.currency),
                    ),
                  )
                  .join(' + '),
              key: const Key('profile-wallet-breakdown'),
              style: tt.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: DonySpacing.md),
          _RechargeButton(previousBalance: wallet.balance),
        ],
      ),
    );
  }
}

class _CurrencyBadge extends StatelessWidget {
  const _CurrencyBadge({required this.currency, this.style});

  final String currency;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      currency,
      style: style?.copyWith(
        color: Colors.white.withValues(alpha: 0.70),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _RechargeButton extends StatelessWidget {
  const _RechargeButton({required this.previousBalance});

  final double previousBalance;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.profileWalletTopUpSemantics,
      child: InkWell(
        borderRadius: BorderRadius.circular(DonyRadius.button),
        onTap: () async {
          final ok = await context.push<bool>('/payments/wallet/topup/method');
          if (ok != true || !context.mounted) {
            return;
          }
          // Le crédit Stripe arrive de façon asynchrone via webhook : on poll
          // le solde jusqu'à ce qu'il dépasse l'ancien (même pattern que
          // l'écran portefeuille).
          context.read<WalletBloc>().add(
            WalletRefreshAfterTopupRequested(previousBalance),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm + 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(DonyRadius.button),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const DonyIcon('plus', color: Colors.white, size: 16),
              const SizedBox(width: DonySpacing.xs),
              Text(
                context.l10n.walletActionTopUp,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── États loading / erreur ─────────────────────────────────────────────────

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    // Blocs blancs translucides plutôt que le gris habituel : le fond est un
    // aplat bleu foncé (_CardShell), où un gris serait invisible.
    const boxColor = Color.fromRGBO(255, 255, 255, 0.18);
    return _CardShell(
      onTap: () => context.push('/payments/wallet'),
      child: const DonyShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DonySkeletonCircle(diameter: 15, color: boxColor),
                SizedBox(width: DonySpacing.xs),
                DonySkeletonBox(width: 60, color: boxColor),
              ],
            ),
            SizedBox(height: DonySpacing.md),
            DonySkeletonBox(width: 120, height: 32, color: boxColor),
            SizedBox(height: DonySpacing.md),
            DonySkeletonBox(
              width: double.infinity,
              height: 40,
              radius: DonyRadius.md,
              color: boxColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return _CardShell(
      onTap: () => context.push('/payments/wallet'),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.profileWalletUnavailable,
              style: tt.bodyMedium?.copyWith(color: Colors.white),
            ),
          ),
          IconButton(
            onPressed: onRetry,
            icon: const DonyIcon('refresh-cw', color: Colors.white, size: 18),
            tooltip: l.commonRetry,
          ),
        ],
      ),
    );
  }
}

// ─── Coquille commune (aplat, radius, shadow, tap) ──────────────────────────

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(DonyRadius.card);
    // L'ombre est hors du Material : un Ink peint dans un rectangle, son ombre
    // y serait coupée à angle droit derrière les coins arrondis.
    return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: DonyColors.blue700.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                // Bleu foncé plutôt que `cs.primary` : les libellés blancs à
                // 70 % y restent au-dessus de 4.5:1, dans les deux thèmes.
                color: DonyColors.blue700,
                borderRadius: radius,
              ),
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                splashColor: Colors.white.withValues(alpha: 0.12),
                highlightColor: Colors.white.withValues(alpha: 0.06),
                child: Padding(
                  padding: const EdgeInsets.all(DonySpacing.base),
                  child: child,
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.04, curve: Curves.easeOutCubic);
  }
}
