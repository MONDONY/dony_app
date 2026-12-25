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
import 'package:dony/features/shopping/data/models/shopping_view.dart';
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

/// Lignes de la barre de copie : celles de la carte « Livrer chez »
/// ([shoppingCopyLines]), mais le code postal et la ville en deux puces,
/// comme les demandent presque tous les formulaires des marchands. Le numéro à
/// appeler, s'il est donné, reste en dernier. Une ligne vide est sautée.
List<ShoppingCopyLine> shoppingCopyBarLines(ShoppingReceptionAddress address) {
  final postalCode = address.postalCode.trim();
  final city = address.city.trim();
  final lines = shoppingCopyLines(address);
  return [
    for (final line in lines)
      if (line.field != ShoppingCopyField.city &&
          line.field != ShoppingCopyField.phone)
        line,
    if (postalCode.isNotEmpty)
      ShoppingCopyLine(ShoppingCopyField.postalCode, postalCode),
    if (city.isNotEmpty) ShoppingCopyLine(ShoppingCopyField.city, city),
    for (final line in lines)
      if (line.field == ShoppingCopyField.phone) line,
  ];
}

/// Barre de copie du site marchand, au-dessus du clavier : quand l'expéditeur
/// touche un champ du formulaire du marchand, le clavier s'ouvre et l'écran
/// remplace le bas de la page par cette barre, pour coller l'adresse du
/// voyageur au moment même où le marchand la demande.
///
/// Une ligne à la fois : son nom, sa valeur en clair et « Copier ». Une fois
/// copiée, elle est cochée et la suivante arrive seule (Nom, Rue, Complément,
/// Code postal, Ville, puis Téléphone, chacune seulement si sa valeur existe :
/// [shoppingCopyBarLines]). Toutes les lignes restent en pastilles au-dessus :
/// en toucher une la rappelle, copiée ou non. Après la dernière, « Adresse
/// complète ».
///
/// L'écran garde la barre montée, clavier fermé (`Visibility`) : passer d'un
/// champ à l'autre, ou fermer le clavier pour regarder la page, ne fait pas
/// repartir de la première ligne. Il la clé par l'identifiant du colis : un
/// autre colis repart d'une barre neuve (numéro du bon colis).
///
/// Téléphone : le numéro que le voyageur donne pour la livraison est une ligne
/// comme les autres. Sans lui, celui de son compte, demandé au serveur au tap
/// sur « Copier » seulement
/// (`ContactRevealBloc`, `GET /bids/{id}/contact`, journalisé par le back),
/// jamais au rendu, puis copié, sauf si une autre ligne a été copiée entre le
/// tap et la réponse (la copie la plus récente reste). Un voyageur qui masque
/// son numéro : pastille inerte « Numéro masqué », et la ligne est sautée. Une
/// autre erreur : un message, jamais un dialogue.
///
/// Rien ne prend jamais le focus (`ExcludeFocus`) et aucun geste n'ouvre de
/// feuille ni de dialogue : le champ du marchand, dans la WebView, garde le
/// focus et le clavier reste ouvert.
///
/// Rien si le back ne sert pas l'adresse. Masquée du replay. Chaque copie
/// mesure son champ (`shopping_address_copied`, `surface: keyboard_bar`),
/// jamais sa valeur.
class ShoppingCopyBar extends StatefulWidget {
  const ShoppingCopyBar({super.key, required this.bid});

  /// Fiche du colis relue (`GET /bids/{id}`), seule source de l'adresse.
  final BidModel bid;

  @override
  State<ShoppingCopyBar> createState() => _ShoppingCopyBarState();
}

/// Où en est la copie : la ligne à copier (nulle, tout est copié) et celles
/// qui l'ont déjà été.
typedef _Progress = ({ShoppingCopyField? current, Set<ShoppingCopyField> done});

class _ShoppingCopyBarState extends State<ShoppingCopyBar> {
  /// État d'affichage seul : un notifier plutôt qu'un `setState`. Le champ
  /// courant est nul avant la première image, il se déduit des lignes.
  late final ValueNotifier<_Progress> _progress = ValueNotifier((
    current: _fields(phoneHidden: false).firstOrNull,
    done: const {},
  ));

  /// Copies faites depuis l'ouverture de la barre.
  int _copies = 0;

  /// Valeur de [_copies] au tap qui a demandé le numéro, nulle hors
  /// demande : un numéro reçu après une autre copie ne l'écrase pas.
  int? _phoneTicket;

  /// Pastille de chaque ligne, pour garder la ligne courante à l'écran.
  final _chipKeys = {
    for (final field in ShoppingCopyField.values) field: GlobalKey(),
  };

  List<ShoppingCopyLine> get _lines {
    final address = widget.bid.shopping?.receptionAddress;
    return address == null ? const [] : shoppingCopyBarLines(address);
  }

  /// Le voyageur a donné un numéro pour la livraison : celui de son compte
  /// n'est plus demandé.
  bool get _phoneGiven =>
      _lines.any((line) => line.field == ShoppingCopyField.phone);

  /// Lignes de la barre dans l'ordre, téléphone compris s'il peut être donné.
  List<ShoppingCopyField> _fields({required bool phoneHidden}) => [
    for (final line in _lines) line.field,
    if (!_phoneGiven && !phoneHidden && widget.bid.travelerPhoneAvailable)
      ShoppingCopyField.phone,
  ];

  void _copy(
    ShoppingCopyField field,
    String text, {
    required List<ShoppingCopyField> fields,
  }) {
    if (!mounted) return;
    _copies++;
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    unawaited(HapticFeedback.selectionClick());
    logShoppingAddressCopied(
      widget.bid,
      field,
      ShoppingCopySurface.keyboardBar,
    );
    final done = {..._progress.value.done, field};
    _show((current: _nextAfter(field, done, fields), done: done));
  }

  /// Ligne suivante à copier : la première pas encore copiée après [field],
  /// sinon la première laissée de côté, sinon rien (adresse complète).
  static ShoppingCopyField? _nextAfter(
    ShoppingCopyField field,
    Set<ShoppingCopyField> done,
    List<ShoppingCopyField> fields,
  ) {
    final at = fields.indexOf(field);
    final ordered = [...fields.skip(at + 1), ...fields.take(at + 1)];
    return ordered.where((f) => !done.contains(f)).firstOrNull;
  }

  void _recall(ShoppingCopyField field) =>
      _show((current: field, done: _progress.value.done));

  void _show(_Progress next) {
    _progress.value = next;
    final current = next.current;
    if (current == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _chipKeys[current]?.currentContext;
      if (!mounted || chip == null) return;
      unawaited(
        Scrollable.ensureVisible(
          chip,
          alignment: 0.5,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  static String _chipLabel(AppLocalizations l, ShoppingCopyField field) =>
      switch (field) {
        ShoppingCopyField.name => l.shoppingCopyChipName,
        ShoppingCopyField.street => l.shoppingCopyChipStreet,
        ShoppingCopyField.extra => l.shoppingCopyChipExtra,
        ShoppingCopyField.postalCode => l.shoppingCopyChipPostalCode,
        ShoppingCopyField.city => l.shoppingCopyChipCity,
        ShoppingCopyField.phone => l.shoppingCopyChipPhone,
        ShoppingCopyField.all => l.shoppingCopyAll,
      };

  static String? _phone(ContactRevealState state) {
    if (state is! ContactRevealSuccess) return null;
    final phone = state.phoneNumber?.trim() ?? '';
    return phone.isEmpty ? null : phone;
  }

  static bool _isHidden(ContactRevealState state) =>
      (state is ContactRevealError &&
          state.error.code == kPhoneHiddenByUserCode) ||
      (state is ContactRevealSuccess && _phone(state) == null);

  void _onPhone(BuildContext context, ContactRevealState state) {
    final fields = _fields(phoneHidden: _isHidden(state));
    final phone = _phone(state);
    if (phone != null) {
      final ticket = _phoneTicket;
      _phoneTicket = null;
      // Copié seulement si rien d'autre ne l'a été depuis le tap. Sinon il
      // reste copiable d'un nouveau tap.
      if (ticket != null && ticket == _copies) {
        _copy(ShoppingCopyField.phone, phone, fields: fields);
      }
      return;
    }
    if (_isHidden(state)) {
      // Ligne sautée : il ne reste rien à copier, ou une ligne laissée avant.
      if (_progress.value.current == ShoppingCopyField.phone) {
        final done = _progress.value.done;
        _show((
          current: fields.where((f) => !done.contains(f)).firstOrNull,
          done: done,
        ));
      }
      return;
    }
    if (state is ContactRevealError) {
      // Toujours un message, jamais le dialogue d'une erreur grave : il
      // prendrait le focus et fermerait le clavier.
      final p = ErrorPresenter.resolve(state.error, l10n: context.l10n);
      DonySnackbar.show(
        context,
        title: p.title,
        message: p.message,
        icon: p.icon,
        type: DonySnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bid = widget.bid;
    if (!bid.isShopping || _lines.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return BlocProvider<ContactRevealBloc>(
      create: (_) => getIt<ContactRevealBloc>(),
      child: DonyReplayMask(
        // Absorbe tout tap hors d'un bouton actif (marges, pastille inerte,
        // valeur) : sans lui, le tap descend jusqu'au `DonyKeyboardScope` de
        // l'app, qui retire le focus ; sur Android la WebView le perd et le
        // clavier se ferme. Les boutons, plus profonds, gagnent toujours leur
        // tap.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () {},
          child: DecoratedBox(
            key: const Key('shopping-copy-bar'),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            // Rien ne prend le focus : le champ du marchand le garde, le
            // clavier reste ouvert.
            child: ExcludeFocus(
              child: BlocConsumer<ContactRevealBloc, ContactRevealState>(
                listener: _onPhone,
                builder: (context, contact) => ValueListenableBuilder(
                  valueListenable: _progress,
                  builder: (context, progress, _) =>
                      _content(context, contact, progress),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    ContactRevealState contact,
    _Progress progress,
  ) {
    final l = context.l10n;
    final h = DonyLayout.hPadding(context);
    final lines = _lines;
    final phoneHidden =
        !_phoneGiven &&
        (!widget.bid.travelerPhoneAvailable || _isHidden(contact));
    final fields = _fields(phoneHidden: phoneHidden);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Rangée qui défile, haute comme ses pastilles : un texte agrandi
        // fait grandir la barre au lieu de rogner les libellés.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(h, DonySpacing.xs, h, 0),
          child: Row(
            children: [
              for (final field in fields) ...[
                if (field != fields.first)
                  const SizedBox(width: DonySpacing.sm),
                _LineChip(
                  key: _chipKeys[field],
                  field: field,
                  label: _chipLabel(l, field),
                  current: progress.current == field,
                  done: progress.done.contains(field),
                  onTap: () => _recall(field),
                ),
              ],
              if (phoneHidden) ...[
                const SizedBox(width: DonySpacing.sm),
                const _PhoneHiddenChip(),
              ],
            ],
          ),
        ),
        _CurrentLine(
          field: progress.current,
          value: switch (progress.current) {
            null => null,
            final field =>
              lines.where((line) => line.field == field).firstOrNull?.value ??
                  (field == ShoppingCopyField.phone ? _phone(contact) : null),
          },
          loading:
              contact is ContactRevealLoading &&
              progress.current == ShoppingCopyField.phone,
          phoneHidden: phoneHidden,
          onCopy: (field, value) {
            if (value != null) {
              _copy(field, value, fields: fields);
              return;
            }
            // Seul le numéro peut manquer : il se demande au serveur.
            _phoneTicket = _copies;
            context.read<ContactRevealBloc>().add(
              ContactRevealRequested(widget.bid.id),
            );
          },
        ),
      ],
    );
  }
}

/// Ligne en cours : son nom, sa valeur en clair et « Copier » ; « Adresse
/// complète » quand il ne reste rien.
class _CurrentLine extends StatelessWidget {
  const _CurrentLine({
    required this.field,
    required this.value,
    required this.loading,
    required this.phoneHidden,
    required this.onCopy,
  });

  final ShoppingCopyField? field;

  /// Nulle pour un numéro pas encore demandé.
  final String? value;

  /// Numéro en cours de demande.
  final bool loading;

  /// Le voyageur ne montre pas son numéro : la boutique en demande un, le
  /// client donne le sien.
  final bool phoneHidden;
  final void Function(ShoppingCopyField field, String? value) onCopy;

  static String _label(AppLocalizations l, ShoppingCopyField field) =>
      switch (field) {
        ShoppingCopyField.name => l.shoppingConsentNameLabel,
        ShoppingCopyField.street => l.shoppingDeliveryStreetLabel,
        ShoppingCopyField.extra => l.shoppingDeliveryExtraLabel,
        ShoppingCopyField.postalCode => l.shoppingCopyChipPostalCode,
        ShoppingCopyField.city => l.shoppingCopyChipCity,
        ShoppingCopyField.phone => l.shoppingPhoneLabel,
        ShoppingCopyField.all => l.shoppingCopyAll,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final h = DonyLayout.hPadding(context);
    final field = this.field;
    final asksPhone = field == ShoppingCopyField.phone && value == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(h, DonySpacing.xs, h, DonySpacing.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            if (field == null) ...[
              ExcludeSemantics(
                child: DonyIcon('circle-check', size: 22, color: cs.success),
              ),
              const SizedBox(width: DonySpacing.sm),
            ],
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  key: const Key('shopping-copy-bar-current'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      field == null ? l.shoppingCopyComplete : _label(l, field),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    Text(
                      field == null
                          ? phoneHidden
                                ? l.shoppingCopyGivePhone
                                : l.shoppingCopyCompleteBody
                          : value ??
                                (asksPhone ? l.shoppingCopyPhoneOnTap : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: asksPhone
                          ? tt.bodyMedium?.copyWith(color: cs.onSurface)
                          : tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (field != null) ...[
              const SizedBox(width: DonySpacing.md),
              DonyButton(
                key: const Key('shopping-copy-bar-copy'),
                label: l.commonCopy,
                iconAsset: 'copy',
                fullWidth: false,
                flat: true,
                isLoading: loading,
                onPressed: loading ? null : () => onCopy(field, value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pastille d'une ligne : cochée une fois copiée, foncée quand c'est elle qu'on
/// copie. La toucher la rappelle.
class _LineChip extends StatelessWidget {
  const _LineChip({
    super.key,
    required this.field,
    required this.label,
    required this.current,
    required this.done,
    required this.onTap,
  });

  final ShoppingCopyField field;
  final String label;
  final bool current;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Semantics(
      key: Key('shopping-copy-bar-${field.wire}'),
      container: true,
      button: true,
      selected: current,
      label: done ? l.shoppingCopyChipCopied(label) : label,
      onTap: onTap,
      excludeSemantics: true,
      child: DonyChip(
        label: label,
        selected: current,
        singleLine: true,
        onTap: onTap,
        leading: done ? (fg) => DonyIcon('check', size: 14, color: fg) : null,
      ),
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
      key: Key('shopping-copy-bar-${ShoppingCopyField.phone.wire}'),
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
