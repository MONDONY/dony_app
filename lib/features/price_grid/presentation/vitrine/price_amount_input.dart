import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/pricing/pricing_labels.dart';
import 'package:dony/core/widgets/dony_keypad.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Montant que la saisie représente, hors toute règle métier, ou `null` si ce
/// n'est pas encore un nombre.
///
/// Un séparateur décimal en fin de saisie est ignoré plutôt que rejeté :
/// « 15, » ou « 15. » est un état de frappe normal, et griser le bouton à cet
/// instant donnerait l'impression que le montant est refusé. Les deux
/// séparateurs (`,` et `.`) sont acceptés quelle que soit la langue affichée :
/// un clavier physique ou un copier-coller peut en apporter un différent de
/// celui du clavier numérique de l'app.
double? _amount(String raw) {
  final trimmed = (raw.endsWith(',') || raw.endsWith('.'))
      ? raw.substring(0, raw.length - 1)
      : raw;
  if (trimmed.isEmpty) return null;
  return double.tryParse(trimmed.replaceAll(',', '.'));
}

/// Montant saisi s'il est un prix acceptable, sinon `null`.
///
/// Seule règle : un prix strictement positif. Le prix d'un article n'a ni
/// plancher ni plafond (un voyageur en francs CFA doit pouvoir saisir 10 F CFA),
/// le serveur n'en applique plus non plus (yadony-back #794).
double? parsePriceAmount(String raw) {
  final parsed = _amount(raw);
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}

/// Ajoute un chiffre en refusant ce qui ne peut pas être un montant :
/// plus de deux décimales, ou un zéro de tête sans séparateur derrière.
/// [sep] est le séparateur décimal de la langue (`,` en fr, `.` en en) :
/// la saisie au clavier numérique de l'app n'en produit jamais qu'un seul.
String appendPriceDigit(String current, String digit, String sep) {
  final comma = current.indexOf(sep);
  if (comma >= 0 && current.length - comma > 2) return current;
  if (current == '0') return digit;
  if (current.replaceAll(sep, '').length >= 6) return current;
  return current + digit;
}

/// Ajoute le séparateur décimal, une seule fois, et un « 0 » devant si la
/// saisie est encore vide.
String appendPriceDecimal(String current, String sep) {
  if (current.contains(sep)) return current;
  if (current.isEmpty) return '0$sep';
  return '$current$sep';
}

/// Saisie initiale d'un prix existant, séparateur décimal de la langue compris.
String formatPriceInitial(double value, String sep) {
  final fixed = value.toStringAsFixed(2);
  // 12.00 se ressaisit plus vite depuis « 12 » que depuis « 12,00 »/« 12.00 ».
  final trimmed = fixed.endsWith('.00')
      ? fixed.substring(0, fixed.length - 3)
      : fixed;
  return trimmed.replaceAll('.', sep);
}

/// Prix affiché dans la vitrine (cartes, pastille, boutons des feuilles) :
/// montant entier sans centimes (« 35 € », « 25 000 F CFA »), décimal sinon,
/// dans la devise active de la grille.
String formatVitrinePrice(double amount) => CurrencyFormatter.format(
  amount,
  SupportedCurrency.fromCodeOrDefault(ActiveCurrency.current?.code),
  compact: true,
);

/// Montant en grand, écho de ce que paiera l'expéditeur, et pavé numérique.
///
/// Piloté par le [raw] reçu : la saisie brute, séparateur décimal de la langue
/// compris, pour laisser taper « 15, » (fr) ou « 15. » (en). Sans état propre,
/// le propriétaire du notifier le crée et le libère.
class PriceAmountField extends StatelessWidget {
  const PriceAmountField({
    super.key,
    required this.raw,
    this.compactDisplay = false,
  });

  final ValueNotifier<String> raw;

  /// Montant plus petit, pour les feuilles où la hauteur est comptée
  /// (« Autre chose »).
  final bool compactDisplay;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final sep = NumberFormat.decimalPattern(l.localeName).symbols.DECIMAL_SEP;
    // Une devise sans centimes (F CFA) n'a pas de touche décimale.
    final currency = SupportedCurrency.fromCodeOrDefault(
      ActiveCurrency.current?.code,
    );
    final hasDecimals = currency.minorUnit != 0;
    final amountStyle = compactDisplay ? tt.displayMedium : tt.displayLarge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Seuls le montant et son écho suivent la frappe. Englober le pavé
        // ferait reconstruire ses douze touches à chaque chiffre saisi.
        ValueListenableBuilder<String>(
          valueListenable: raw,
          builder: (context, value, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value.isEmpty ? '0' : value,
                key: const Key('price-amount'),
                style: amountStyle?.copyWith(
                  color: value.isEmpty ? cs.onSurfaceVariant : cs.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: DonySpacing.sm),
              PriceSenderEcho(raw: value),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.md),

        DonyKeypad(
          // À taille pleine, la dernière rangée tombe sous la ligne de
          // flottaison de la feuille et n'est atteignable qu'en défilant.
          compact: true,
          decimalSeparator: sep,
          onDigit: (d) => raw.value = appendPriceDigit(raw.value, d, sep),
          onDecimal: hasDecimals
              ? () => raw.value = appendPriceDecimal(raw.value, sep)
              : null,
          onDelete: () => raw.value = raw.value.isEmpty
              ? ''
              : raw.value.substring(0, raw.value.length - 1),
        ),
      ],
    );
  }
}

/// Nature du message d'écho, qui sert de clé d'animation.
enum _EchoKind { invite, valid }

/// Écho du montant réellement payé par l'expéditeur, recalculé à chaque touche.
class PriceSenderEcho extends StatelessWidget {
  const PriceSenderEcho({super.key, required this.raw});

  final String raw;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    final price = parsePriceAmount(raw);
    final kind = price == null ? _EchoKind.invite : _EchoKind.valid;

    final Color background;
    final Color ink;
    final String message;

    switch (kind) {
      case _EchoKind.invite:
        background = cs.surfaceContainerHighest;
        ink = cs.onSurfaceVariant;
        message = l.priceGridEnterAmountMessage;
      case _EchoKind.valid:
        background = cs.primaryContainer;
        ink = cs.primary;
        final code = ActiveCurrency.current?.code;
        final p = senderPriceForNet(price!, code);
        message = commissionMinimumFor(code) == null
            ? l.priceGridSenderWillPayMessage(
                formatPriceActive(p.gross),
                formatPriceActive(p.commission),
              )
            : l.priceGridSenderWillPayMessageGrid(
                CurrencyFormatter.format(
                  p.gross,
                  SupportedCurrency.fromCodeOrDefault(code),
                ),
                serviceFeeAmountLabel(p.commission, code),
              );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Container(
        // Clé sur la nature du message et non sur son texte : le texte porte
        // le montant, donc une transition croisée se relancerait à chaque
        // chiffre tapé.
        key: ValueKey(kind),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.md,
          vertical: DonySpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(DonyRadius.md),
        ),
        child: Text(
          message,
          style: tt.bodySmall?.copyWith(color: ink),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
