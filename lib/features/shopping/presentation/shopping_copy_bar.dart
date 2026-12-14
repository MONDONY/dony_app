import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_event.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Colis dont l'adresse va dans la barre de copie, clavier ouvert sur le
/// site marchand : celui que la carte du bas affiche avec son adresse (état
/// 2, ou état 3 une fois un colis choisi et sa fiche relue). `null` sinon :
/// état 1, lecture en cours, choix à faire, adresse pas servie. Aucune
/// lecture de plus : la fiche déjà relue par `ShoppingSiteCardCubit` sert.
BidModel? shoppingCopyBarBid(ShoppingSiteCardState state) {
  final bid = state.selected;
  if (bid == null || state.readingSelection) return null;
  if (state.view != ShoppingSiteCardView.single &&
      state.view != ShoppingSiteCardView.many) {
    return null;
  }
  return ShoppingDeliveryCard.shows(bid) ? bid : null;
}

/// Barre de copie du site marchand, au-dessus du clavier : quand l'expéditeur
/// touche un champ du formulaire du marchand, le clavier s'ouvre et l'écran
/// remplace la carte du bas (trop haute) par cette barre de 52 dp, pour
/// coller l'adresse du voyageur au moment même où le marchand la demande.
///
/// Une puce par ligne de l'adresse (Nom, Rue, Complément s'il existe, Ville :
/// [shoppingCopyLines], les mêmes que la carte « Livrer chez »), puis
/// Téléphone et « Tout copier ». Une puce copie sa seule valeur, vibre
/// légèrement et affiche « Copié » pendant [feedbackDuration] ; la valeur
/// n'est jamais écrite dans la barre.
///
/// Téléphone : demandé au serveur au tap seulement (`ContactRevealBloc`,
/// `GET /bids/{id}/contact`, journalisé par le back), jamais au rendu, puis
/// copié. Un voyageur qui masque son numéro : puce inerte « Numéro masqué ».
/// Une autre erreur : un message, jamais un dialogue.
///
/// Les puces ne prennent jamais le focus (`ExcludeFocus`) et aucun geste
/// n'ouvre de feuille ni de dialogue : le champ du marchand, dans la
/// WebView, garde le focus et le clavier reste ouvert.
///
/// Rien si le back ne sert pas l'adresse. Masquée du replay. Chaque copie
/// mesure son champ (`shopping_address_copied`, `surface: keyboard_bar`),
/// jamais sa valeur.
class ShoppingCopyBar extends StatefulWidget {
  const ShoppingCopyBar({
    super.key,
    required this.bid,
    this.feedbackDuration = const Duration(seconds: 2),
  });

  /// Fiche du colis relue (`GET /bids/{id}`), seule source de l'adresse.
  final BidModel bid;

  /// Durée du « Copié » d'une puce.
  final Duration feedbackDuration;

  /// Hauteur de la barre : une puce de 44 dp et sa marge.
  static const double height = 52;

  @override
  State<ShoppingCopyBar> createState() => _ShoppingCopyBarState();
}

class _ShoppingCopyBarState extends State<ShoppingCopyBar> {
  /// Puce qui affiche « Copié » : état d'affichage seul, un notifier plutôt
  /// qu'un `setState`.
  final _copied = ValueNotifier<ShoppingCopyField?>(null);
  Timer? _reset;

  void _copy(ShoppingCopyField field, String text) {
    if (!mounted) return;
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    unawaited(HapticFeedback.selectionClick());
    logShoppingAddressCopied(
      widget.bid,
      field,
      ShoppingCopySurface.keyboardBar,
    );
    _copied.value = field;
    _reset?.cancel();
    _reset = Timer(widget.feedbackDuration, () {
      if (mounted) _copied.value = null;
    });
  }

  @override
  void dispose() {
    _reset?.cancel();
    _copied.dispose();
    super.dispose();
  }

  static String _label(AppLocalizations l, ShoppingCopyField field) =>
      switch (field) {
        ShoppingCopyField.name => l.shoppingCopyChipName,
        ShoppingCopyField.street => l.shoppingCopyChipStreet,
        ShoppingCopyField.extra => l.shoppingCopyChipExtra,
        ShoppingCopyField.city => l.shoppingCopyChipCity,
        ShoppingCopyField.phone => l.shoppingCopyChipPhone,
        ShoppingCopyField.all => l.shoppingCopyAll,
      };

  @override
  Widget build(BuildContext context) {
    final bid = widget.bid;
    final address = bid.isShopping ? bid.shopping?.receptionAddress : null;
    if (address == null) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final lines = shoppingCopyLines(address);
    final allText = address.copyAllTextWith(
      country: shoppingCountryLabel(l, address),
    );
    return BlocProvider<ContactRevealBloc>(
      create: (_) => getIt<ContactRevealBloc>(),
      child: DonyReplayMask(
        child: DecoratedBox(
          key: const Key('shopping-copy-bar'),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          child: SizedBox(
            height: ShoppingCopyBar.height,
            // Les puces ne prennent jamais le focus : le champ du marchand
            // le garde, le clavier reste ouvert.
            child: ExcludeFocus(
              child: ValueListenableBuilder<ShoppingCopyField?>(
                valueListenable: _copied,
                builder: (context, copied, _) {
                  final chips = <Widget>[
                    for (final line in lines)
                      _CopyChip(
                        field: line.field,
                        label: _label(l, line.field),
                        copied: copied == line.field,
                        onTap: () => _copy(line.field, line.value),
                      ),
                    _PhoneChip(
                      bid: bid,
                      label: _label(l, ShoppingCopyField.phone),
                      copied: copied == ShoppingCopyField.phone,
                      onCopy: (phone) => _copy(ShoppingCopyField.phone, phone),
                    ),
                    _CopyChip(
                      field: ShoppingCopyField.all,
                      label: _label(l, ShoppingCopyField.all),
                      semanticsLabel: l.shoppingCopyAll,
                      copied: copied == ShoppingCopyField.all,
                      onTap: () => _copy(ShoppingCopyField.all, allText),
                    ),
                  ];
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(
                      horizontal: DonyLayout.hPadding(context),
                      vertical:
                          (ShoppingCopyBar.height - kDonyMinTapTarget) / 2,
                    ),
                    itemCount: chips.length,
                    itemBuilder: (_, i) => chips[i],
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: DonySpacing.sm),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une puce de la barre : son libellé (« Rue »), ou « Copié » juste après la
/// copie. [onTap] nul : puce inerte (numéro en cours de demande).
class _CopyChip extends StatelessWidget {
  const _CopyChip({
    required this.field,
    required this.label,
    required this.copied,
    required this.onTap,
    this.icon = 'copy',
    this.loading = false,
    this.semanticsLabel,
  });

  final ShoppingCopyField field;
  final String label;
  final bool copied;
  final VoidCallback? onTap;

  /// Icône `DonyIcon` avant le libellé.
  final String icon;

  /// Numéro en cours de demande : un indicateur à la place de l'icône.
  final bool loading;

  /// Lecteur d'écran ; « Copier : [label] » par défaut.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Semantics(
      key: Key('shopping-copy-bar-${field.name}'),
      container: true,
      button: true,
      enabled: onTap != null,
      liveRegion: true,
      label: copied
          ? l.shoppingCopyChipDone
          : (semanticsLabel ?? l.shoppingCopyField(label)),
      onTap: onTap,
      excludeSemantics: true,
      child: DonyChip(
        label: copied ? l.shoppingCopyChipDone : label,
        selected: copied,
        singleLine: true,
        onTap: onTap,
        leading: (fg) => loading
            ? SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            : DonyIcon(copied ? 'check' : icon, size: 14, color: fg),
      ),
    );
  }
}

/// Puce du téléphone : demande le numéro au serveur au premier tap, puis le
/// copie ; les taps suivants le recopient sans nouvelle demande.
class _PhoneChip extends StatelessWidget {
  const _PhoneChip({
    required this.bid,
    required this.label,
    required this.copied,
    required this.onCopy,
  });

  final BidModel bid;
  final String label;
  final bool copied;

  /// Copie le numéro reçu (jamais affiché ni mesuré).
  final void Function(String phone) onCopy;

  static String? _phone(ContactRevealState state) {
    if (state is! ContactRevealSuccess) return null;
    final phone = state.phoneNumber?.trim() ?? '';
    return phone.isEmpty ? null : phone;
  }

  static bool _hidden(ContactRevealState state) =>
      (state is ContactRevealError &&
          state.error.code == kPhoneHiddenByUserCode) ||
      (state is ContactRevealSuccess && _phone(state) == null);

  @override
  Widget build(BuildContext context) {
    if (!bid.travelerPhoneAvailable) return const _PhoneHiddenChip();
    return BlocConsumer<ContactRevealBloc, ContactRevealState>(
      listener: (context, state) {
        final phone = _phone(state);
        if (phone != null) {
          onCopy(phone);
          return;
        }
        if (state is ContactRevealError &&
            state.error.code != kPhoneHiddenByUserCode) {
          // Toujours un message, jamais le dialogue d'une erreur grave :
          // il prendrait le focus et fermerait le clavier.
          final p = ErrorPresenter.resolve(state.error, l10n: context.l10n);
          DonySnackbar.show(
            context,
            title: p.title,
            message: p.message,
            icon: p.icon,
            type: DonySnackbarType.error,
          );
        }
      },
      builder: (context, state) {
        if (_hidden(state)) return const _PhoneHiddenChip();
        final loading = state is ContactRevealLoading;
        final phone = _phone(state);
        return _CopyChip(
          field: ShoppingCopyField.phone,
          label: label,
          icon: 'phone',
          loading: loading,
          copied: copied,
          onTap: loading
              ? null
              : () {
                  if (phone != null) {
                    onCopy(phone);
                    return;
                  }
                  context.read<ContactRevealBloc>().add(
                    ContactRevealRequested(bid.id),
                  );
                },
        );
      },
    );
  }
}

/// Puce inerte : le voyageur ne partage pas son numéro.
class _PhoneHiddenChip extends StatelessWidget {
  const _PhoneHiddenChip();

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.shoppingCopyPhoneHidden;
    return Semantics(
      key: Key('shopping-copy-bar-${ShoppingCopyField.phone.name}'),
      container: true,
      label: label,
      excludeSemantics: true,
      child: DonyChip(
        label: label,
        selected: false,
        singleLine: true,
        enabled: false,
        onTap: null,
        leading: (fg) => DonyIcon('eye-off', size: 14, color: fg),
      ),
    );
  }
}
