import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/core/widgets/money_keyword_warning.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/bloc/trip_content_rules.dart';
import 'package:dony/features/matching/data/bid_content_category.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/photo_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Contenus proposés à l'expéditeur, sans jamais un type refusé par le
/// voyageur.
///
/// [accepted] est la liste des contenus acceptés par le voyageur ; absente ou
/// vide, le repli est le catalogue ([catalogLabels]). Dans les deux cas, les
/// types de [refused] sont retirés (comparaison insensible à la casse) et
/// l'ordre est conservé. Sans ce filtre, tout le catalogue était proposé,
/// refus compris, et le choix refusé s'effaçait aussitôt (Sentry FLUTTER-8C).
///
/// « Autre » est retiré : l'écran ajoute toujours le sien, qui ouvre le champ
/// à préciser. Sans cela, deux puces « Autre » se suivaient.
List<String> acceptedContentLabels({
  required List<String>? accepted,
  required List<String> catalogLabels,
  required List<String> refused,
}) {
  final refusedLower = refused.map((e) => e.toLowerCase()).toSet();
  final base = (accepted != null && accepted.isNotEmpty)
      ? accepted
      : catalogLabels;
  return base
      .where(
        (l) => !refusedLower.contains(l.toLowerCase()) && !isOtherContent(l),
      )
      .toList();
}

/// [label] est la catégorie « Autre » du catalogue (ou son ancien pluriel, que
/// le back range sous « Autre »), sans précision.
bool isOtherContent(String label) {
  final key = label.trim().toLowerCase();
  final other = kOtherContentLabel.toLowerCase();
  return key == other || key == '${other}s';
}

/// Écran 2 du parcours « Faire une demande » : la photo et le contenu.
///
/// La photo vient de [PhotoSection] (lit le `BidPhotosCubit` du contexte). Le
/// contenu se choisit dans [ParcelContentSection] : les contenus acceptés par
/// le voyageur, puis « Autre », dont le texte libre vit dans [otherCtrl]. Les
/// contenus refusés par le voyageur s'affichent à part, sans pouvoir être
/// touchés.
///
/// L'écran ne possède aucun état métier : [contents], [otherSelected] et
/// [otherCtrl] viennent de `CreateBidScreen`, qui en tire la description et la
/// catégorie envoyées au back, et passe la liste [highlighted] des champs à
/// signaler en orange. Seul le premier champ signalé (dans l'ordre
/// d'affichage) défile, prend le focus et fait vibrer.
class ParcelStep extends StatelessWidget {
  const ParcelStep({
    super.key,
    required this.acceptedContents,
    required this.refusedContents,
    required this.contents,
    required this.otherSelected,
    required this.otherCtrl,
    required this.gridSuggestions,
    required this.currency,
    required this.onAddSuggestion,
    required this.onDismissSuggestion,
    required this.highlighted,
    required this.attempt,
    this.otherMessage,
  });

  /// Message du cadre orange de « Autre » choisi par l'écran (texte qui nomme
  /// un contenu refusé par le voyageur). `null` : « Écrivez ce que contient
  /// le colis ».
  final String? otherMessage;

  /// Contenus acceptés par le voyageur (libellés envoyés au back), dans
  /// l'ordre d'affichage.
  final List<String> acceptedContents;

  /// Contenus refusés par le voyageur : affichés à part, non touchables.
  final List<String> refusedContents;

  /// Libellés cochés parmi [acceptedContents].
  final ValueNotifier<Set<String>> contents;

  /// « Autre » est coché : le champ [otherCtrl] est affiché.
  final ValueNotifier<bool> otherSelected;

  /// Texte libre de « Autre ».
  final TextEditingController otherCtrl;

  /// Articles de la grille du voyageur qui semblent décrire le colis. Seul le
  /// premier est proposé.
  final List<AnnouncementGridItemModel> gridSuggestions;

  /// Devise du trajet, pour le prix de l'article suggéré.
  final String currency;

  final void Function(AnnouncementGridItemModel) onAddSuggestion;
  final void Function(AnnouncementGridItemModel) onDismissSuggestion;

  /// Champs manquants à entourer d'orange (vide avant le premier « Suivant »).
  final Set<CreateBidField> highlighted;

  /// Compteur d'essais de « Suivant », transmis aux cadres orange.
  final int attempt;

  /// Premier champ signalé dans l'ordre d'affichage : lui seul défile, prend
  /// le focus et fait vibrer. Photo manquante et photo en cours d'envoi
  /// partagent le même cadre.
  CreateBidField? _firstMissing() {
    final h = highlighted;
    if (h.contains(CreateBidField.photo) ||
        h.contains(CreateBidField.photoUploading)) {
      return CreateBidField.photo;
    }
    if (h.contains(CreateBidField.content)) return CreateBidField.content;
    if (h.contains(CreateBidField.otherContent) && otherSelected.value) {
      return CreateBidField.otherContent;
    }
    if (h.contains(CreateBidField.gridSuggestion) &&
        gridSuggestions.isNotEmpty) {
      return CreateBidField.gridSuggestion;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = highlighted;
    final uploading = h.contains(CreateBidField.photoUploading);

    return ListenableBuilder(
      // Le premier champ signalé dépend de « Autre » (affiché ou non).
      listenable: otherSelected,
      builder: (context, _) {
        final first = _firstMissing();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.bidWizardParcelTitle,
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1.15,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              l.bidWizardParcelSubtitle,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.xl),
            _RequiredTitle(l.bidWizardPhotoTitle),
            const SizedBox(height: DonySpacing.sm),
            MissingFieldFrame(
              active: h.contains(CreateBidField.photo) || uploading,
              message: uploading
                  ? l.bidWizardPhotoUploading
                  : l.bidWizardMissingPhoto,
              attempt: attempt,
              scrollTarget: first == CreateBidField.photo,
              radius: BorderRadius.circular(DonyRadius.card),
              child: const PhotoSection(),
            ),
            const SizedBox(height: DonySpacing.xl),
            ParcelContentSection(
              acceptedContents: acceptedContents,
              refusedContents: refusedContents,
              contents: contents,
              otherSelected: otherSelected,
              otherCtrl: otherCtrl,
              highlighted: highlighted,
              attempt: attempt,
              scrollToContent: first == CreateBidField.content,
              scrollToOther: first == CreateBidField.otherContent,
              otherMessage: otherMessage,
            ),
            if (gridSuggestions.isNotEmpty) ...[
              const SizedBox(height: DonySpacing.xl),
              GridSuggestionFrame(
                suggestion: gridSuggestions.first,
                currency: currency,
                onAdd: onAddSuggestion,
                onDismiss: onDismissSuggestion,
                active: h.contains(CreateBidField.gridSuggestion),
                attempt: attempt,
                scrollTarget: first == CreateBidField.gridSuggestion,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Contenu du colis, partagé par l'écran 2 ordinaire ([ParcelStep]) et celui
/// d'un achat en ligne : la question, les puces des contenus acceptés et
/// « Autre », le champ libre de « Autre » et les contenus refusés.
///
/// Aucun état métier : les valeurs viennent de `CreateBidScreen`. Le parent
/// calcule le premier champ signalé de son écran et dit ici si c'est le
/// contenu ([scrollToContent]) ou le texte de « Autre » ([scrollToOther]).
class ParcelContentSection extends StatefulWidget {
  const ParcelContentSection({
    super.key,
    required this.acceptedContents,
    required this.refusedContents,
    required this.contents,
    required this.otherSelected,
    required this.otherCtrl,
    required this.highlighted,
    required this.attempt,
    required this.scrollToContent,
    required this.scrollToOther,
    this.otherMessage,
  });

  final List<String> acceptedContents;
  final List<String> refusedContents;
  final ValueNotifier<Set<String>> contents;
  final ValueNotifier<bool> otherSelected;
  final TextEditingController otherCtrl;
  final Set<CreateBidField> highlighted;
  final int attempt;

  /// Le contenu est le premier champ signalé de l'écran.
  final bool scrollToContent;

  /// Le texte de « Autre » est le premier champ signalé de l'écran.
  final bool scrollToOther;

  /// Voir [ParcelStep.otherMessage].
  final String? otherMessage;

  @override
  State<ParcelContentSection> createState() => _ParcelContentSectionState();
}

class _ParcelContentSectionState extends State<ParcelContentSection> {
  // Focus du champ « Autre » : bookkeeping local d'un champ de saisie, aucun
  // état métier (le texte vit dans `widget.otherCtrl`).
  final _otherFocus = FocusNode();

  @override
  void dispose() {
    _otherFocus.dispose();
    super.dispose();
  }

  void _toggleContent(String label) {
    final next = {...widget.contents.value};
    if (!next.remove(label)) next.add(label);
    widget.contents.value = next;
  }

  void _toggleOther() {
    final next = !widget.otherSelected.value;
    widget.otherSelected.value = next;
    if (!next) return;
    // Le champ naît à l'image suivante : le clavier s'ouvre dessus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _otherFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final h = widget.highlighted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RequiredTitle(l.bidWizardContentQuestion),
        const SizedBox(height: DonySpacing.md),
        MissingFieldFrame(
          active: h.contains(CreateBidField.content),
          message: l.bidWizardMissingContent,
          attempt: widget.attempt,
          scrollTarget: widget.scrollToContent,
          radius: BorderRadius.circular(DonyRadius.card),
          child: _buildChips(context),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: widget.otherSelected,
          builder: (context, other, _) => other
              ? Padding(
                  padding: const EdgeInsets.only(top: DonySpacing.base),
                  child: _buildOtherField(context),
                )
              : const SizedBox.shrink(),
        ),
        if (widget.refusedContents.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.xl),
          _buildRefused(context),
        ],
      ],
    );
  }

  Widget _buildChips(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.contents, widget.otherSelected]),
      builder: (context, _) {
        final selected = widget.contents.value;
        return Wrap(
          spacing: DonySpacing.sm,
          runSpacing: DonySpacing.sm,
          children: [
            for (final label in widget.acceptedContents)
              ParcelChoiceChip(
                key: Key('parcel-content-chip-$label'),
                label: contentCategoryDisplayName(l, label),
                selected: selected.contains(label),
                onTap: () => _toggleContent(label),
              ),
            // Refusé par le voyageur, « Autre » n'est que barré plus bas.
            if (!widget.refusedContents.any(isOtherContent))
              ParcelChoiceChip(
                key: const Key('parcel-content-chip-other'),
                label: l.bidWizardOtherChip,
                selected: widget.otherSelected.value,
                onTap: _toggleOther,
              ),
          ],
        );
      },
    );
  }

  Widget _buildOtherField(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MissingFieldFrame(
          active: widget.highlighted.contains(CreateBidField.otherContent),
          message: widget.otherMessage ?? l.bidWizardMissingOther,
          attempt: widget.attempt,
          scrollTarget: widget.scrollToOther,
          focusNode: _otherFocus,
          radius: BorderRadius.circular(DonyRadius.md),
          child: DonyTextField(
            key: const Key('parcel-other-field'),
            controller: widget.otherCtrl,
            focusNode: _otherFocus,
            label: l.bidWizardOtherLabel,
            hint: l.bidWizardOtherHint,
            // Le contenu déclaré entier est plafonné par le back (500) : le
            // texte libre en garde la plus grande part, compteur visible.
            maxLength: kBidOtherContentMaxLength,
            textCapitalization: TextCapitalization.sentences,
          ),
        ),
        // Non bloquant : rappel des CGU si le texte évoque de l'argent (le
        // back signale la demande à la modération).
        MoneyKeywordWarning(controller: widget.otherCtrl),
      ],
    );
  }

  Widget _buildRefused(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.bidCreateRefusedByTravelerSectionLabel,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        Wrap(
          spacing: DonySpacing.sm,
          runSpacing: DonySpacing.sm,
          children: [
            for (final cat in widget.refusedContents)
              RefusedContentChip(label: contentCategoryDisplayName(l, cat)),
          ],
        ),
      ],
    );
  }
}

/// Titre d'une partie de l'écran 2, avec sa mention « Obligatoire ».
class _RequiredTitle extends StatelessWidget {
  const _RequiredTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.sm + 2,
            vertical: DonySpacing.xs,
          ),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(DonyRadius.full),
          ),
          child: Text(
            context.l10n.bidWizardRequired,
            maxLines: 1,
            softWrap: false,
            style: tt.labelMedium?.copyWith(
              color: cs.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Suggestion d'article de la grille dans son cadre orange, partagée par
/// l'écran 2 ordinaire et celui d'un achat en ligne.
class GridSuggestionFrame extends StatelessWidget {
  const GridSuggestionFrame({
    super.key,
    required this.suggestion,
    required this.currency,
    required this.onAdd,
    required this.onDismiss,
    required this.active,
    required this.attempt,
    required this.scrollTarget,
  });

  final AnnouncementGridItemModel suggestion;
  final String currency;
  final void Function(AnnouncementGridItemModel) onAdd;
  final void Function(AnnouncementGridItemModel) onDismiss;
  final bool active;
  final int attempt;
  final bool scrollTarget;

  @override
  Widget build(BuildContext context) => MissingFieldFrame(
    active: active,
    message: context.l10n.bidCreateGridSuggestionPendingHint(suggestion.label),
    attempt: attempt,
    scrollTarget: scrollTarget,
    radius: BorderRadius.circular(DonyRadius.card),
    child: GridSuggestionCard(
      key: ValueKey('grid-suggestion-${suggestion.id}'),
      item: suggestion,
      currency: currency,
      onAdd: () => onAdd(suggestion),
      onDismiss: () => onDismiss(suggestion),
    ),
  );
}

/// Puce à cocher (contenu du colis, boutique d'un achat en ligne) : 44 px de
/// haut (cible tactile minimale). Forme du filtre commun : gris clair au
/// repos ; bleu nuit et coche avant le libellé une fois cochée, sans contour
/// sauf en contraste élevé. La puce ne bouge pas en changeant d'état.
class ParcelChoiceChip extends StatelessWidget {
  const ParcelChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(DonyRadius.full);
    final fg = selected ? cs.onInverseSurface : cs.onSurface;
    // Forme du filtre commun (nouveau style lot 3b) : choisi en bleu nuit,
    // sinon gris clair, sans contour sauf en contraste élevé.
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: DonyDuration.micro,
        constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
        decoration: BoxDecoration(
          color: selected ? cs.inverseSurface : cs.surfaceContainerHighest,
          borderRadius: radius,
          border: context.a11y.highContrast && !selected
              ? Border.all(color: cs.outline, width: 1.5)
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    DonyIcon(
                      'check',
                      key: const Key('parcel-chip-check'),
                      size: 16,
                      color: fg,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contenu refusé par le voyageur : barré, grisé, sans geste.
class RefusedContentChip extends StatelessWidget {
  const RefusedContentChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.full),
        border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: cs.onSurfaceVariant,
          decoration: TextDecoration.lineThrough,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Article de la grille du voyageur qui semble décrire le colis déclaré au
/// kilo : l'expéditeur l'ajoute, ou répond qu'il n'en contient pas.
class GridSuggestionCard extends StatelessWidget {
  const GridSuggestionCard({
    super.key,
    required this.item,
    required this.currency,
    required this.onAdd,
    required this.onDismiss,
  });

  final AnnouncementGridItemModel item;
  final String currency;
  final VoidCallback onAdd;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyStatusBanner(
      type: DonyStatusBannerType.warning,
      title: l.bidCreateGridSuggestionTitle(
        item.label,
        formatPriceIn(item.unitPriceDisplay, currency),
      ),
      message: l.bidCreateGridSuggestionBody,
      // Libellés longs (« Mon colis n'en contient pas ») : empilés en pleine
      // largeur, le bouton principal en haut, jamais côte à côte.
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonyButton(
            label: l.bidCreateGridSuggestionAdd(item.label),
            iconAsset: 'plus',
            onPressed: onAdd,
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            label: l.bidCreateGridSuggestionDismiss,
            variant: DonyButtonVariant.ghost,
            onPressed: onDismiss,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }
}
