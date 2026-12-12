import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_amount_input.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_sheet.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Longueur maximale du nom d'un article acceptée par le back.
const kPriceLabelMaxLength = 100;

/// Feuille « Autre chose » de la vitrine « Mes prix par article » : le
/// voyageur y écrit un article qui n'est pas dessiné, puis son prix.
///
/// Si le nom correspond à une carte déjà présente (un objet de la vitrine, un
/// article de la liste, dans l'une des langues de l'app), la feuille de cette
/// carte s'ouvre à la place avec le montant déjà tapé : jamais de doublon.
///
/// Règle CLAUDE.md : le [DonyButton] vit dans `stickyBottom`, jamais dans le
/// `child` scrollable.
abstract final class PriceOtherSheet {
  /// [context] est celui de l'écran appelant, qui porte le [PriceGridBloc] :
  /// il sert aussi à rouvrir la feuille d'une carte existante après la
  /// fermeture de celle-ci (le contexte de la feuille, lui, est mort alors).
  static Future<void> show(
    BuildContext context, {
    required List<VitrineTile> tiles,
  }) {
    final bloc = context.read<PriceGridBloc>();
    final l = context.l10n;
    final locales = vitrineMatchLocales();

    // Écrit par le seul pavé numérique : un geste de l'utilisateur, jamais un
    // rappel différé. Libéré à la fermeture, après le dernier build.
    final raw = ValueNotifier<String>('');
    // Recopie du champ « Quoi ? », que le contrôleur peut encore modifier
    // après la fermeture (perte du focus, mot en cours validé quand le clavier
    // se replie pendant l'animation de sortie) : c'est le `State` du contenu
    // qui le libère, avec le contrôleur (règle CLAUDE.md, Sentry FLUTTER-1C).
    final name = ValueNotifier<String>('');

    return DonyBottomSheet.show<void>(
      context,
      title: l.priceGridOtherTitle,
      analyticsName: 'price-grid/other',
      wrapper: (child) => BlocProvider.value(value: bloc, child: child),
      stickyBottom: _OtherActions(
        callerContext: context,
        tiles: tiles,
        locales: locales,
        name: name,
        raw: raw,
        bloc: bloc,
      ),
      child: _OtherContent(
        tiles: tiles,
        locales: locales,
        name: name,
        raw: raw,
      ),
    ).whenComplete(() {
      // Report d'une frame : `stickyBottom` écoute encore ce notifier au
      // moment où la feuille se referme, et le libérer dans le même frame
      // ferait échouer son dernier build.
      WidgetsBinding.instance.addPostFrameCallback((_) => raw.dispose());
    });
  }
}

// ── Bouton ───────────────────────────────────────────────────────────────────

class _OtherActions extends StatelessWidget {
  const _OtherActions({
    required this.callerContext,
    required this.tiles,
    required this.locales,
    required this.name,
    required this.raw,
    required this.bloc,
  });

  final BuildContext callerContext;
  final List<VitrineTile> tiles;
  final List<AppLocalizations> locales;
  final ValueNotifier<String> name;
  final ValueNotifier<String> raw;
  final PriceGridBloc bloc;

  void _submit(BuildContext context, String label, double price) {
    final existing = findTileForLabel(tiles, label, locales);
    // Lu avant la fermeture : le notifier est libéré juste après.
    final typed = raw.value;

    if (existing == null) {
      bloc.add(
        PriceGridItemAddRequested(
          label: label,
          unitPriceNet: price,
          source: 'custom',
        ),
      );
    }
    Navigator.of(context, rootNavigator: true).pop();

    // Une carte existe déjà pour ce nom : on rouvre sa feuille avec le montant
    // tapé, depuis l'écran appelant (le contexte de cette feuille est mort).
    if (existing != null && callerContext.mounted) {
      PriceItemSheet.show(callerContext, tile: existing, initialRaw: typed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;

    return ListenableBuilder(
      listenable: Listenable.merge([name, raw]),
      builder: (context, _) {
        final label = name.value.trim();
        // Un montant ne compte qu'avec un nom : sans lui, rien à envoyer.
        final price = label.isEmpty ? null : parsePriceAmount(raw.value);
        return DonyButton(
          key: const Key('price-other-submit'),
          label: price != null
              ? l.priceGridAddAt(formatVitrinePrice(price))
              : l.priceGridVitrineAdd,
          onPressed: price != null
              ? () => _submit(context, label, price)
              : null,
        );
      },
    );
  }
}

// ── Contenu ──────────────────────────────────────────────────────────────────

class _OtherContent extends StatefulWidget {
  const _OtherContent({
    required this.tiles,
    required this.locales,
    required this.name,
    required this.raw,
  });

  final List<VitrineTile> tiles;
  final List<AppLocalizations> locales;
  final ValueNotifier<String> name;
  final ValueNotifier<String> raw;

  @override
  State<_OtherContent> createState() => _OtherContentState();
}

/// Porte le contrôleur de texte et le notifier du nom qu'il alimente : tous
/// deux vivent et meurent avec la feuille affichée. Les libérer à la
/// fermeture (`whenComplete`) ferait planter la frame quand le clavier se
/// replie pendant l'animation de sortie (Sentry FLUTTER-18, FLUTTER-1C).
class _OtherContentState extends State<_OtherContent> {
  final _controller = TextEditingController();
  final _nameFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_copyText);
    // Le pavé numérique est sous le clavier du système : dès la première
    // touche, le clavier se replie pour le laisser voir. Un toucher hors du
    // champ le replie déjà (`onTapOutside` de [DonyTextField]) ; ceci couvre
    // aussi une touche activée sans toucher, par un lecteur d'écran.
    widget.raw.addListener(_hideKeyboard);
  }

  void _copyText() => widget.name.value = _controller.text;

  void _hideKeyboard() {
    if (_nameFocus.hasFocus) _nameFocus.unfocus();
  }

  @override
  void dispose() {
    // `raw` est peut-être déjà libéré (une frame après la fermeture) :
    // retirer un écouteur reste permis sur un notifier libéré.
    widget.raw.removeListener(_hideKeyboard);
    _controller.removeListener(_copyText);
    _controller.dispose();
    _nameFocus.dispose();
    widget.name.dispose();
    super.dispose();
  }

  void _pickIdea(String idea) {
    _hideKeyboard();
    _controller.value = TextEditingValue(
      text: idea,
      selection: TextSelection.collapsed(offset: idea.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    // Une idée déjà dans la grille n'a rien à proposer : sa carte existe.
    final ideas = [
      for (final idea in priceIdeas(l))
        if (findTileForLabel(widget.tiles, idea, widget.locales)?.taken != true)
          idea,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.priceGridOtherSubtitle,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.base),
        DonyTextField(
          key: const Key('price-other-name'),
          controller: _controller,
          focusNode: _nameFocus,
          label: l.priceGridOtherNameLabel,
          hint: l.priceGridOtherNameHint,
          textCapitalization: TextCapitalization.sentences,
          // Le back refuse un libellé de plus de 100 caractères
          // (`PriceGridItemRequest`) ; un formateur plutôt que `maxLength`,
          // qui afficherait un compteur.
          inputFormatters: [
            LengthLimitingTextInputFormatter(kPriceLabelMaxLength),
          ],
          textInputAction: TextInputAction.done,
        ),
        if (ideas.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.md),
          Text(
            l.priceGridOtherIdeas,
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.sm),
          SingleChildScrollView(
            key: const Key('price-other-ideas'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final idea in ideas)
                  Padding(
                    padding: const EdgeInsets.only(right: DonySpacing.sm),
                    child: DonyChip(
                      label: idea,
                      selected: false,
                      singleLine: true,
                      onTap: () => _pickIdea(idea),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.base),
        Text(
          l.priceGridOtherPriceLabel,
          style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.xs),
        PriceAmountField(raw: widget.raw, compactDisplay: true),
        const SizedBox(height: DonySpacing.base),
      ],
    );
  }
}
