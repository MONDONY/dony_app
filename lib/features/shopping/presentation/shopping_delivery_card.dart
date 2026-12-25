import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_event.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_help.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Code du refus de `GET /bids/{id}/contact` quand le voyageur a choisi de
/// ne pas partager son numéro.
const kPhoneHiddenByUserCode = 'phone-hidden-by-user';

/// Champ copié de l'adresse du voyageur ; [wire] est la valeur `field` de
/// `shopping_address_copied` et le suffixe des clés de test.
enum ShoppingCopyField {
  name('name'),
  street('street'),
  extra('extra'),

  /// Code postal seul (barre de copie seulement).
  postalCode('postal_code'),

  /// Carte : code postal et ville (`cityLine`) ; barre de copie : ville
  /// seule.
  city('city'),
  phone('phone'),
  all('all');

  const ShoppingCopyField(this.wire);

  final String wire;
}

/// Surface d'où l'adresse est copiée, valeur `surface` de
/// `shopping_address_copied`.
enum ShoppingCopySurface {
  /// Carte « Livrer chez » (fiche du colis, carte du bas du site marchand) et
  /// bulle de l'adresse dans la discussion.
  card('card'),

  /// Feuille « Adresse de [prénom] » de la fiche du colis.
  sheet('sheet'),

  /// Barre de copie au-dessus du clavier, sur le site marchand
  /// (`ShoppingCopyBar`).
  keyboardBar('keyboard_bar');

  const ShoppingCopySurface(this.wire);

  final String wire;
}

/// Une ligne de l'adresse à copier : son champ et sa valeur.
class ShoppingCopyLine {
  const ShoppingCopyLine(this.field, this.value);

  final ShoppingCopyField field;
  final String value;

  /// Jamais la valeur dans un journal : le champ seul.
  @override
  String toString() => 'ShoppingCopyLine(${field.wire})';
}

/// Lignes à copier de [address], dans l'ordre : nom sur le colis, rue,
/// complément, code postal et ville, numéro à appeler si le voyageur en donne
/// un. Une ligne vide est sautée. Partagées par la carte « Livrer chez » et la
/// barre de copie.
List<ShoppingCopyLine> shoppingCopyLines(ShoppingReceptionAddress address) {
  final extra = address.extra?.trim() ?? '';
  final phone = address.phone?.trim() ?? '';
  return [
    if (address.recipientName.trim().isNotEmpty)
      ShoppingCopyLine(ShoppingCopyField.name, address.recipientName.trim()),
    if (address.street.trim().isNotEmpty)
      ShoppingCopyLine(ShoppingCopyField.street, address.street.trim()),
    if (extra.isNotEmpty) ShoppingCopyLine(ShoppingCopyField.extra, extra),
    if (address.cityLine.isNotEmpty)
      ShoppingCopyLine(ShoppingCopyField.city, address.cityLine),
    if (phone.isNotEmpty) ShoppingCopyLine(ShoppingCopyField.phone, phone),
  ];
}

/// Pays de [address] écrit en clair (« France » pour `FR`), le code tel
/// quel si l'app ne le connaît pas, `null` sans pays.
String? shoppingCountryLabel(
  AppLocalizations l,
  ShoppingReceptionAddress address,
) {
  final code = address.country.trim();
  return code.isEmpty ? null : countryName(l, code.toUpperCase());
}

/// Mesure `shopping_address_copied` : le champ copié, la surface et la
/// boutique, jamais la valeur copiée (ni l'adresse, ni le nom, ni le
/// numéro). Émis depuis le widget : geste d'intention sans état métier.
///
/// `merchant` suit la règle des mesures de sélection et de colis : code de
/// la boutique de la vitrine ([shoppingVitrineAnalyticsCode], embarquée ou
/// servie par le back), à défaut le code d'une boutique embarquée reconnue
/// par son nom, comme `shopping_item_link_opened` ; jamais le nom libre d'un
/// « Autre ».
void logShoppingAddressCopied(
  BidModel bid,
  ShoppingCopyField field,
  ShoppingCopySurface surface,
) {
  unawaited(
    getItSafe<AnalyticsService>()?.logEvent(
      AnalyticsEvents.shoppingAddressCopied,
      properties: shoppingEventProperties(
        merchant:
            shoppingVitrineAnalyticsCode(bid.shopping?.merchantCode) ??
            shoppingMerchantAnalyticsCode(name: bid.shopping?.merchantName),
        field: field.wire,
        surface: surface.wire,
      ),
    ),
  );
}

/// Carte « Livrer chez [prénom] » de la fiche d'un achat en ligne (vue
/// expéditeur) : l'adresse de réception du voyageur à recopier chez le
/// marchand, une ligne par champ avec « Copier » (nom sur le colis, rue,
/// complément, code postal et ville, numéro à appeler), puis « Tout copier ».
/// Tant qu'une commande peut être passée, l'aide à la copie
/// ([ShoppingCopyHelp]) vient sous le titre.
///
/// Rendue seulement quand le back sert l'adresse (`receptionAddress`), soit
/// à partir de l'acceptation du voyageur et sur la fiche d'un colis isolé,
/// jamais dans une liste : avant, rien n'est affiché et rien n'échoue. Le
/// pays, servi en code à deux lettres, s'affiche par son nom quand l'app le
/// connaît (« France »), sinon tel quel.
///
/// Sans numéro donné pour la livraison, celui du compte du voyageur se demande
/// sous « Tout copier », jamais à l'affichage : « Afficher le numéro » le
/// demande au serveur au tap (`ContactRevealBloc`, `GET /bids/{id}/contact`,
/// journalisé). Un voyageur qui masque son numéro : un texte à la place.
/// Ni l'adresse ni le numéro ne sont journalisés ou mesurés : chaque copie
/// mesure son seul champ (`shopping_address_copied`, `surface: card`).
///
/// Clavier ouvert sur le site marchand, l'écran remplace la carte du bas
/// par la barre de copie (`ShoppingCopyBar`), qui copie les mêmes lignes
/// ([shoppingCopyLines]).
class ShoppingDeliveryCard extends StatelessWidget {
  const ShoppingDeliveryCard({
    super.key,
    required this.bid,
    required this.travelerFirstName,
    this.showTitle = true,
    this.showHelp = true,
  });

  final BidModel bid;

  /// Prénom du voyageur (titre « Livrer chez Moussa ») ; vide : « le
  /// voyageur ».
  final String travelerFirstName;

  /// Titre « Livrer chez [prénom] » en tête de la carte. Faux quand le
  /// conteneur l'affiche déjà (carte du bas du site marchand, état 2).
  final bool showTitle;

  /// Aide à la copie ([ShoppingCopyHelp]) tant qu'une commande peut être
  /// passée. Fausse là où l'adresse elle-même doit se voir d'abord.
  final bool showHelp;

  /// La carte a une adresse à montrer.
  static bool shows(BidModel bid) =>
      bid.isShopping && bid.shopping?.receptionAddress != null;

  @override
  Widget build(BuildContext context) {
    final address = bid.isShopping ? bid.shopping?.receptionAddress : null;
    if (address == null) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final first = travelerFirstName.trim();
    final countryLabel = shoppingCountryLabel(l, address);
    final lines = shoppingCopyLines(address);
    final phoneGiven = lines.any((l) => l.field == ShoppingCopyField.phone);
    final rows = <Widget>[
      for (final line in lines)
        _CopyRow(
          field: line.field.wire,
          onCopied: () => _logCopied(line.field),
          label: switch (line.field) {
            ShoppingCopyField.name => l.shoppingConsentNameLabel,
            ShoppingCopyField.street => l.shoppingDeliveryStreetLabel,
            ShoppingCopyField.extra => l.shoppingDeliveryExtraLabel,
            ShoppingCopyField.postalCode => l.shoppingCopyChipPostalCode,
            ShoppingCopyField.city => l.shoppingDeliveryCityLabel,
            ShoppingCopyField.phone => l.shoppingPhoneLabel,
            ShoppingCopyField.all => l.shoppingCopyAll,
          },
          value: line.value,
          note: line.field == ShoppingCopyField.city ? countryLabel : null,
        ),
    ];
    return DonyReplayMask(
      child: DonyCard(
        key: const Key('shopping-delivery-card'),
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.base,
          DonySpacing.md,
          DonySpacing.base,
          DonySpacing.base,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showTitle)
              Row(
                children: [
                  DonyIcon('house', size: 22, color: cs.primary),
                  const SizedBox(width: DonySpacing.sm),
                  Expanded(
                    child: Text(
                      l.shoppingDeliverTo(
                        first.isEmpty ? l.shoppingTravelerFallbackMid : first,
                      ),
                      style: tt.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            // Aide à la copie, tant qu'une commande peut encore être passée.
            if (showHelp && shoppingOrdersEditable(bid)) ...[
              if (showTitle) const SizedBox(height: DonySpacing.sm),
              const ShoppingCopyHelp(),
            ],
            const SizedBox(height: DonySpacing.xs),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: cs.outline),
              rows[i],
            ],
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              key: const Key('shopping-copy-all'),
              label: l.shoppingCopyAll,
              iconAsset: 'copy',
              variant: DonyButtonVariant.secondary,
              onPressed: () => copyShoppingAddress(context, bid),
            ),
            if (!phoneGiven) ...[
              const SizedBox(height: DonySpacing.sm),
              ShoppingTravelerPhone(bid: bid),
            ],
          ],
        ),
      ),
    );
  }

  /// Mesure `shopping_address_copied` depuis la carte (`surface: card`).
  void _logCopied(ShoppingCopyField field) =>
      logShoppingAddressCopied(bid, field, ShoppingCopySurface.card);
}

/// « Tout copier » : l'adresse entière de [bid], pays et numéro compris, mesurée
/// sans sa valeur. [notify] faux : aucun message, le bouton le dit sur place
/// (sous une feuille, un message ne se verrait pas).
void copyShoppingAddress(
  BuildContext context,
  BidModel bid, {
  ShoppingCopySurface surface = ShoppingCopySurface.card,
  bool notify = true,
}) {
  final address = bid.shopping?.receptionAddress;
  if (address == null) return;
  final l = context.l10n;
  unawaited(HapticFeedback.selectionClick());
  unawaited(
    Clipboard.setData(
      ClipboardData(
        text: address.copyAllTextWith(
          country: shoppingCountryLabel(l, address),
        ),
      ),
    ),
  );
  logShoppingAddressCopied(bid, ShoppingCopyField.all, surface);
  if (!notify) return;
  DonySnackbar.show(
    context,
    message: l.shoppingCopyAllDone,
    type: DonySnackbarType.success,
  );
}

/// Une ligne de l'adresse : libellé, valeur, et « Copier » qui ne copie
/// qu'elle. [note] s'affiche sous la valeur sans être copiée (le pays).
class _CopyRow extends StatelessWidget {
  const _CopyRow({
    required this.field,
    required this.label,
    required this.value,
    required this.onCopied,
    this.note,
  });

  final String field;
  final String label;
  final String value;
  final String? note;

  /// Appelée quand la ligne est copiée (mesure de la carte).
  final VoidCallback onCopied;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      key: Key('shopping-delivery-row-$field'),
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: tt.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                if (note case final note?)
                  Text(
                    note,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          ShoppingCopyPill(
            key: Key('shopping-copy-$field'),
            text: value,
            fieldLabel: label,
            onCopied: onCopied,
          ),
        ],
      ),
    );
  }
}

/// Un bouton qui copie et le dit sur place : [builder] reçoit `copied`, vrai
/// pendant deux secondes, et le geste qui lance [onCopy]. Aucun message : il
/// partirait sous une feuille.
class ShoppingCopyFeedback extends StatefulWidget {
  const ShoppingCopyFeedback({
    super.key,
    required this.onCopy,
    required this.builder,
  });

  /// Met la valeur au presse-papiers (et la mesure).
  final VoidCallback onCopy;
  final Widget Function(
    BuildContext context, {
    required bool copied,
    required VoidCallback copy,
  })
  builder;

  @override
  State<ShoppingCopyFeedback> createState() => _ShoppingCopyFeedbackState();
}

class _ShoppingCopyFeedbackState extends State<ShoppingCopyFeedback> {
  static const _duration = Duration(seconds: 2);

  /// État d'affichage seul : un notifier plutôt qu'un `setState`.
  final _copied = ValueNotifier<bool>(false);
  Timer? _reset;

  void _copy() {
    widget.onCopy();
    _copied.value = true;
    _reset?.cancel();
    _reset = Timer(_duration, () {
      if (mounted) _copied.value = false;
    });
  }

  @override
  void dispose() {
    _reset?.cancel();
    _copied.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _copied,
    builder: (context, copied, _) =>
        widget.builder(context, copied: copied, copy: _copy),
  );
}

/// Petit bouton « Copier » : copie [text] et le dit sur place (« Copié »
/// avec une coche). [round] : l'icône seule, dans un rond.
class ShoppingCopyPill extends StatelessWidget {
  const ShoppingCopyPill({
    super.key,
    required this.text,
    required this.fieldLabel,
    this.onCopied,
    this.round = false,
  });

  final String text;

  /// Appelée une fois le texte copié (mesure de l'appelant).
  final VoidCallback? onCopied;

  /// Champ copié, lu par le lecteur d'écran (« Copier : Rue »).
  final String fieldLabel;
  final bool round;

  void _copy() {
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    unawaited(HapticFeedback.selectionClick());
    onCopied?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ShoppingCopyFeedback(
      onCopy: _copy,
      builder: (context, {required copied, required copy}) {
        final color = copied ? cs.success : cs.primary;
        final background = copied ? cs.success.withValues(alpha: 0.12) : null;
        return Semantics(
          button: true,
          liveRegion: true,
          label: copied ? l.shoppingCopied : l.shoppingCopyField(fieldLabel),
          excludeSemantics: true,
          child: round
              ? _Round(
                  onTap: copy,
                  color: background,
                  child: DonyIcon(
                    copied ? 'check' : 'copy',
                    size: 19,
                    color: color,
                  ),
                )
              : _Pill(
                  onTap: copy,
                  color: background,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DonyIcon(
                        copied ? 'check' : 'copy',
                        size: 14,
                        color: color,
                      ),
                      const SizedBox(width: DonySpacing.xs),
                      Text(
                        copied ? l.shoppingCopied : l.commonCopy,
                        maxLines: 1,
                        softWrap: false,
                        style: tt.labelLarge?.copyWith(color: color),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// Rond bleu clair cliquable : 40 de large, 44 au toucher.
class _Round extends StatelessWidget {
  const _Round({required this.onTap, required this.child, this.color});

  final VoidCallback onTap;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox.square(
      dimension: kDonyMinTapTarget,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Material(
          color: color ?? Theme.of(context).colorScheme.primaryContainer,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(dimension: 40, child: Center(child: child)),
          ),
        ),
      ),
    ),
  );
}

/// Pastille bleu clair cliquable (« Copier », « Afficher le numéro »).
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.onTap,
    required this.child,
    this.color,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: color ?? cs.primaryContainer,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.md,
              vertical: DonySpacing.xs,
            ),
            child: Center(widthFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}

/// Ligne du téléphone du compte du voyageur : masqué jusqu'au tap sur « Afficher le
/// numéro », qui le demande au serveur. Voyageur qui ne partage pas son
/// numéro (`travelerPhoneAvailable` faux, ou refus `phone-hidden-by-user`) :
/// un texte à la place, sans erreur.
class ShoppingTravelerPhone extends StatelessWidget {
  const ShoppingTravelerPhone({
    super.key,
    required this.bid,
    this.surface = ShoppingCopySurface.card,
  });

  final BidModel bid;

  /// D'où le numéro se copie, pour la mesure.
  final ShoppingCopySurface surface;

  /// Masque affiché avant la demande : aucun chiffre du numéro n'est connu.
  static const _masked = '•• •• •• ••'; // i18n-ignore : masque, pas un texte

  @override
  Widget build(BuildContext context) {
    if (!bid.travelerPhoneAvailable) return const _PhoneHidden();
    return BlocProvider<ContactRevealBloc>(
      create: (_) => getIt<ContactRevealBloc>(),
      child: BlocConsumer<ContactRevealBloc, ContactRevealState>(
        listener: (context, state) {
          if (state is ContactRevealError &&
              state.error.code != kPhoneHiddenByUserCode) {
            unawaited(ErrorPresenter.show(context, state.error));
          }
        },
        builder: (context, state) {
          final l = context.l10n;
          final cs = Theme.of(context).colorScheme;
          final tt = Theme.of(context).textTheme;
          if (state is ContactRevealError &&
              state.error.code == kPhoneHiddenByUserCode) {
            return const _PhoneHidden();
          }
          if (state is ContactRevealSuccess) {
            final phone = state.phoneNumber?.trim() ?? '';
            if (phone.isEmpty) return const _PhoneHidden();
            return Row(
              key: const Key('shopping-phone-number'),
              children: [
                Expanded(child: _phoneValue(l, cs, tt, phone)),
                const SizedBox(width: DonySpacing.sm),
                ShoppingCopyPill(
                  key: const Key('shopping-copy-phone'),
                  text: phone,
                  fieldLabel: l.shoppingPhoneLabel,
                  // Le champ seul, jamais le numéro.
                  onCopied: () => logShoppingAddressCopied(
                    bid,
                    ShoppingCopyField.phone,
                    surface,
                  ),
                ),
              ],
            );
          }
          final loading = state is ContactRevealLoading;
          return Row(
            children: [
              Expanded(child: _phoneValue(l, cs, tt, _masked)),
              const SizedBox(width: DonySpacing.sm),
              Semantics(
                button: true,
                label: l.shoppingPhoneReveal,
                excludeSemantics: true,
                child: _Pill(
                  key: const Key('shopping-phone-reveal'),
                  onTap: loading
                      ? null
                      : () => context.read<ContactRevealBloc>().add(
                          ContactRevealRequested(bid.id),
                        ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading)
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.primary,
                          ),
                        )
                      else
                        DonyIcon('eye', size: 14, color: cs.primary),
                      const SizedBox(width: DonySpacing.xs),
                      Text(
                        l.shoppingPhoneReveal,
                        maxLines: 1,
                        softWrap: false,
                        style: tt.labelLarge?.copyWith(color: cs.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _phoneValue(
    AppLocalizations l,
    ColorScheme cs,
    TextTheme tt,
    String value,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        l.shoppingPhoneLabel,
        style: tt.bodySmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tt.bodyLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _PhoneHidden extends StatelessWidget {
  const _PhoneHidden();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      key: const Key('shopping-phone-hidden'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.shoppingPhoneLabel,
          style: tt.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: DonySpacing.xxs),
        Text(
          l.shoppingPhoneHidden,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
