import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/grid_item_tiles.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/matching/presentation/widgets/custom_items_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pas de saisie du poids : un téléphone (environ 300 g) se déclare 0,5 kg
/// au lieu d'un kilo entier (Sentry FLUTTER-7Q). Le back accepte les
/// décimales (`DECIMAL(5,2)`, strictement positif).
const double kWeightStep = 0.5;

/// Raccourcis de poids, en kilos. Ceux qui dépassent la place restante du
/// voyageur sont masqués.
const List<int> kWeightShortcuts = [1, 3, 5, 23, 32];

/// Arrondit au pas de [kWeightStep] : les additions successives produisent
/// sinon des restes binaires (1,5000000002).
double snapWeight(double kg) => (kg / kWeightStep).round() * kWeightStep;

/// Lit un poids saisi au clavier, virgule ou point comme séparateur.
double? parseWeight(String raw) =>
    double.tryParse(raw.trim().replaceAll(',', '.'));

/// Saisie décimale du poids : chiffres, un seul séparateur (virgule ou
/// point) et deux décimales au plus, comme la colonne `DECIMAL(5,2)` du back.
class WeightInputFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d{0,3}([.,]\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _pattern.hasMatch(newValue.text) ? newValue : oldValue;
}

/// Écran 1 du parcours « Faire une demande » : le poids.
///
/// Selon le trajet : un gros chiffre entre « − » et « + » avec des raccourcis
/// (trajet au kilo) ; avec des prix par article, une bande compacte pour les
/// kilos puis les tuiles d'articles (mixte), ou les tuiles seules (ancien
/// trajet sans prix au kilo). En proposition de prix
/// ([negotiation]), le champ « Votre prix » et les articles hors grille
/// complètent l'écran.
///
/// L'écran ne possède aucun état métier : les notifiers et le contrôleur du
/// prix viennent de `CreateBidScreen`, qui calcule aussi [priceLabel] (total
/// frais de service inclus, `null` tant qu'il n'y a pas de poids) et la liste
/// [highlighted] des champs à signaler en orange. Dans l'écran, seul le
/// premier champ signalé (dans l'ordre d'affichage) défile, prend le focus et
/// fait vibrer.
class WeightStep extends StatefulWidget {
  const WeightStep({
    super.key,
    required this.announcement,
    required this.weight,
    required this.gridQuantities,
    required this.customItems,
    required this.proposalCtrl,
    required this.negotiation,
    required this.priceLabel,
    required this.perKgLabel,
    required this.highlighted,
    required this.attempt,
  });

  final AnnouncementModel announcement;
  final ValueNotifier<double> weight;
  final ValueNotifier<Map<String, int>> gridQuantities;
  final ValueNotifier<List<BidCustomItemDraft>> customItems;
  final TextEditingController proposalCtrl;
  final bool negotiation;

  /// Total frais de service inclus, déjà formaté.
  final String? priceLabel;

  /// Prix au kilo frais de service inclus, déjà formaté par l'écran avec la
  /// même source que [priceLabel]. `null` : la ligne « / kg » n'est pas
  /// affichée.
  final String? perKgLabel;

  /// Champs manquants à entourer d'orange (vide avant le premier « Suivant »).
  final Set<CreateBidField> highlighted;

  /// Compteur d'essais de « Suivant », transmis aux cadres orange.
  final int attempt;

  @override
  State<WeightStep> createState() => _WeightStepState();
}

class _WeightStepState extends State<WeightStep> {
  // Contrôleur et focus du gros chiffre : bookkeeping local d'un champ de
  // saisie, aucun état métier (le poids vit dans `widget.weight`).
  final _weightCtrl = TextEditingController();
  final _weightFocus = FocusNode();
  final _proposalFocus = FocusNode();

  String _localeName = 'fr';
  bool _textInitialized = false;

  AnnouncementModel get _a => widget.announcement;

  bool get _hasKgPricing => (_a.pricePerKg ?? 0) > 0;
  bool get _hasGrid => _a.priceGridItems.isNotEmpty;
  bool get _gridOnly => _hasGrid && !_hasKgPricing;

  /// Prix au kilo et prix par article : le poids laisse la place aux tuiles.
  bool get _mixed => _hasGrid && _hasKgPricing;
  bool get _kgFree => _a.isKgFree;

  /// Trajet au kilo sans kilos restants (hors kilo libre). La demande reste
  /// possible : la place se prend à l'acceptation, le voyageur peut alors
  /// augmenter sa capacité. L'écran le dit à la place de « Il reste X kg ».
  bool get _noCapacity => !_kgFree && _a.availableKg <= 0;

  /// Poids maximum du « + » et de la saisie. Un kilo libre n'a pas de capacité
  /// fixe : aucun plafond. Sinon, la capacité totale du trajet (une demande
  /// peut dépasser les kilos restants, jamais ce que le trajet pourrait
  /// porter vide) : le dernier demi-kilo entier sous elle (10,3 kg donne
  /// 10 kg), ou la capacité elle-même quand elle est inférieure au pas.
  double get _maxKg {
    if (_kgFree) return double.infinity;
    final avail = _a.totalKg > _a.availableKg ? _a.totalKg : _a.availableKg;
    final stepped = (avail / kWeightStep).floor() * kWeightStep;
    return stepped > 0 ? stepped : avail;
  }

  @override
  void initState() {
    super.initState();
    widget.weight.addListener(_onWeightChanged);
    _weightFocus.addListener(_onWeightFocusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _localeName = context.l10n.localeName;
    if (!_textInitialized) {
      _textInitialized = true;
      _weightCtrl.text = formatWeightValue(_localeName, widget.weight.value);
    }
  }

  @override
  void didUpdateWidget(covariant WeightStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weight != widget.weight) {
      oldWidget.weight.removeListener(_onWeightChanged);
      widget.weight.addListener(_onWeightChanged);
      _writeText(widget.weight.value);
    }
  }

  @override
  void dispose() {
    widget.weight.removeListener(_onWeightChanged);
    _weightFocus.removeListener(_onWeightFocusChanged);
    _weightFocus.dispose();
    _proposalFocus.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _writeText(double kg) {
    final text = formatWeightValue(_localeName, kg);
    if (_weightCtrl.text == text) return;
    _weightCtrl.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Le poids a changé (bouton, raccourci, saisie ou écran parent) : le gros
  /// chiffre suit, sauf quand il montre déjà cette valeur (frappe en cours,
  /// « 2, » vaut 2).
  void _onWeightChanged() {
    final typed = parseWeight(_weightCtrl.text);
    if (typed != null && typed == widget.weight.value) return;
    _writeText(widget.weight.value);
  }

  void _onWeightFocusChanged() {
    if (_weightFocus.hasFocus) return;
    // Focus perdu : un champ vide ou illisible vaut 0, et le texte reprend sa
    // forme canonique (« 1.5 » devient « 1,5 »).
    final parsed = parseWeight(_weightCtrl.text) ?? 0;
    final value = _clamp(parsed);
    if (value != widget.weight.value) widget.weight.value = value;
    _writeText(value);
  }

  double _clamp(double kg) {
    final lower = kg < 0 ? 0.0 : kg;
    return lower > _maxKg ? _maxKg : lower;
  }

  /// Arrondit au demi-kilo, puis borne : le résultat ne dépasse jamais
  /// [_maxKg] (une capacité de 0,3 kg donne 0,3, pas 0,5).
  void _set(double kg) => widget.weight.value = _clamp(snapWeight(kg));

  void _onTyped(String raw) {
    if (raw.trim().isEmpty) return;
    final parsed = parseWeight(raw);
    if (parsed == null) return;
    // Pas d'arrondi au demi-kilo : 2,7 est un poids valide (DECIMAL(5,2)).
    final value = _clamp(parsed);
    widget.weight.value = value;
    // Au-delà du plafond, le chiffre revient tout de suite à la valeur bornée.
    // Le notifier ne prévient pas quand elle ne change pas (déjà au plafond) :
    // le texte est donc recadré ici, sans attendre la perte de focus.
    if (value != parsed) _writeText(value);
  }

  /// Premier champ signalé dans l'ordre d'affichage : lui seul défile, prend
  /// le focus et fait vibrer.
  CreateBidField? get _firstMissing {
    final shown = <CreateBidField>[
      if (_hasKgPricing) CreateBidField.weight,
      if (_hasGrid) CreateBidField.gridItems,
      if (widget.negotiation) CreateBidField.proposalPrice,
    ];
    for (final field in shown) {
      if (widget.highlighted.contains(field)) return field;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final first = _firstMissing;
    final label = widget.priceLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _gridOnly
              ? l.bidWizardItemsTitle
              : _mixed
              ? l.bidWizardComposeTitle
              : l.bidWizardWeightTitle,
          style: TextStyle(
            fontFamily: DonyTypography.fontDisplay,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.15,
            color: cs.onSurface,
          ),
        ),
        if (_hasKgPricing) ...[
          if (!_mixed) ...[
            const SizedBox(height: DonySpacing.sm),
            Text(
              _kgFree
                  ? l.bidCreateFreeKgHint
                  : _noCapacity
                  ? l.bidWizardNoKgLeft
                  : l.bidWizardKgLeft(
                      formatWeightValue(l.localeName, _a.availableKg),
                    ),
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          SizedBox(height: _mixed ? DonySpacing.base : DonySpacing.xl),
          MissingFieldFrame(
            active: widget.highlighted.contains(CreateBidField.weight),
            // Trajet mixte : un article suffit aussi, le message le dit.
            message: _hasGrid
                ? l.bidWizardMissingWeightOrItem
                : l.bidWizardMissingWeight,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.weight,
            focusNode: _weightFocus,
            radius: BorderRadius.circular(DonyRadius.card),
            child: _mixed
                ? _buildWeightBand(context)
                : _buildWeightCard(context),
          ),
          // En mixte, le total est dans la barre du bas, articles compris.
          if (label != null && !_mixed)
            ValueListenableBuilder<double>(
              valueListenable: widget.weight,
              builder: (context, kg, _) => kg > 0
                  ? Padding(
                      padding: const EdgeInsets.only(top: DonySpacing.base),
                      child: _PriceCard(total: label, perKg: widget.perKgLabel),
                    )
                  : const SizedBox.shrink(),
            ),
        ] else
          const SizedBox(height: DonySpacing.xl),
        if (_hasGrid) ...[
          if (_mixed) ...[
            const SizedBox(height: DonySpacing.base),
            Text(
              l.bidWizardFixedPriceItems,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: DonySpacing.sm + 2),
          ],
          MissingFieldFrame(
            active: widget.highlighted.contains(CreateBidField.gridItems),
            message: l.bidWizardMissingItems,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.gridItems,
            radius: BorderRadius.circular(DonyRadius.xl),
            child: GridItemTiles(
              items: _a.priceGridItems,
              quantities: widget.gridQuantities,
              currency: _a.currency,
            ),
          ),
        ],
        // Ni tarif au kilo ni grille : seul un article hors grille (en
        // proposition de prix) décrit le colis, c'est lui qui est réclamé.
        if (!_hasKgPricing && !_hasGrid && !widget.negotiation)
          MissingFieldFrame(
            active: widget.highlighted.contains(CreateBidField.gridItems),
            message: l.bidWizardMissingItems,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.gridItems,
            child: const SizedBox(width: double.infinity),
          ),
        if (widget.negotiation) ...[
          const SizedBox(height: DonySpacing.base),
          MissingFieldFrame(
            active:
                !_hasKgPricing &&
                !_hasGrid &&
                widget.highlighted.contains(CreateBidField.gridItems),
            message: l.bidWizardMissingItems,
            attempt: widget.attempt,
            scrollTarget:
                !_hasKgPricing &&
                !_hasGrid &&
                first == CreateBidField.gridItems,
            child: CustomItemsSection(
              notifier: widget.customItems,
              currencyCode: _a.currency,
            ),
          ),
          const SizedBox(height: DonySpacing.xl),
          MissingFieldFrame(
            active: widget.highlighted.contains(CreateBidField.proposalPrice),
            message: l.bidWizardMissingProposal,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.proposalPrice,
            focusNode: _proposalFocus,
            radius: BorderRadius.circular(DonyRadius.md),
            child: DonyTextField(
              key: const Key('negotiation-proposal-field'),
              controller: widget.proposalCtrl,
              focusNode: _proposalFocus,
              label: l.bidWizardYourPrice(
                SupportedCurrency.symbolOf(_a.currency),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.base),
      ],
    );
  }

  /// Trajet mixte : prix au kilo et reste à gauche, − / + à droite, raccourcis
  /// dessous. Deux fois moins haut que la carte du trajet au kilo, pour
  /// laisser voir les articles.
  Widget _buildWeightBand(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final price = formatPriceIn(_a.senderPricePerKg ?? 0, _a.currency);
    final note = _kgFree
        ? l.bidCreateFreeKgHint
        : _noCapacity
        ? l.bidWizardNoKgLeft
        : null;
    // Texte très agrandi : les raccourcis passent à la ligne au lieu de
    // rétrécir.
    final wrapChips = MediaQuery.textScalerOf(context).scale(14) > 17;
    return Container(
      key: const Key('weight-band'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md + 2,
        vertical: DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.card),
      ),
      child: ValueListenableBuilder<double>(
        valueListenable: widget.weight,
        builder: (context, kg, _) {
          final chips = [
            for (final shortcut in kWeightShortcuts)
              if (shortcut <= _maxKg)
                _WeightChip(
                  key: Key('weight-chip-$shortcut'),
                  label: formatWeightKg(l, shortcut.toDouble()),
                  selected: kg == shortcut,
                  compact: true,
                  onTap: () => _set(shortcut.toDouble()),
                ),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.bidWizardByKilo,
                          style: tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          note == null
                              ? l.bidWizardKgPriceAndLeft(
                                  price,
                                  formatWeightValue(
                                    l.localeName,
                                    _a.availableKg,
                                  ),
                                )
                              : l.bidWizardKgPrice(price),
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  RoundStepButton(
                    key: const Key('weight-decrement'),
                    iconAsset: 'minus',
                    semanticLabel: l.bidWizardWeightLess,
                    filled: false,
                    onPressed: kg > 0 ? () => _set(kg - kWeightStep) : null,
                    size: kDonyMinTapTarget,
                  ),
                  SizedBox(
                    width: 74,
                    child: Center(
                      child: _buildNumber(context, fontSize: 24, unitSize: 16),
                    ),
                  ),
                  RoundStepButton(
                    key: const Key('weight-increment'),
                    iconAsset: 'plus',
                    semanticLabel: l.bidWizardWeightMore,
                    filled: true,
                    onPressed: kg < _maxKg
                        ? () => _set(kg + kWeightStep)
                        : null,
                    size: kDonyMinTapTarget,
                  ),
                ],
              ),
              if (chips.isNotEmpty) ...[
                const SizedBox(height: DonySpacing.sm + 2),
                if (wrapChips)
                  Wrap(
                    spacing: DonySpacing.xs + 2,
                    runSpacing: DonySpacing.xs + 2,
                    children: chips,
                  )
                else
                  Row(
                    children: [
                      for (final (i, chip) in chips.indexed) ...[
                        if (i > 0) const SizedBox(width: DonySpacing.xs + 2),
                        Expanded(child: chip),
                      ],
                    ],
                  ),
              ],
              if (note != null) ...[
                const SizedBox(height: DonySpacing.sm),
                Text(
                  note,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildWeightCard(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.xl,
        DonySpacing.base,
        DonySpacing.base,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: ValueListenableBuilder<double>(
        valueListenable: widget.weight,
        builder: (context, kg, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Même sur un trajet sans kilos restants : la demande ne prend
              // aucune place avant son acceptation, le voyageur peut alors
              // augmenter sa capacité.
              ...[
                Row(
                  children: [
                    RoundStepButton(
                      key: const Key('weight-decrement'),
                      iconAsset: 'minus',
                      semanticLabel: l.bidWizardWeightLess,
                      filled: false,
                      onPressed: kg > 0 ? () => _set(kg - kWeightStep) : null,
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(child: _buildNumber(context)),
                    const SizedBox(width: DonySpacing.sm),
                    RoundStepButton(
                      key: const Key('weight-increment'),
                      iconAsset: 'plus',
                      semanticLabel: l.bidWizardWeightMore,
                      filled: true,
                      onPressed: kg < _maxKg
                          ? () => _set(kg + kWeightStep)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: DonySpacing.xl),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.sm,
                  children: [
                    for (final shortcut in kWeightShortcuts)
                      if (shortcut <= _maxKg)
                        _WeightChip(
                          key: Key('weight-chip-$shortcut'),
                          label: formatWeightKg(l, shortcut.toDouble()),
                          selected: kg == shortcut,
                          onTap: () => _set(shortcut.toDouble()),
                        ),
                  ],
                ),
                const SizedBox(height: DonySpacing.base),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: DonyIcon(
                        'info',
                        size: 16,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(
                      child: Text(
                        l.bidWizardWeightTip,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// Gros chiffre : c'est un champ de saisie, toucher le nombre ouvre le
  /// clavier décimal. Réduit seulement dans les cas extrêmes (« 999,99 »).
  Widget _buildNumber(
    BuildContext context, {
    double fontSize = 68,
    double unitSize = 24,
  }) {
    final cs = Theme.of(context).colorScheme;
    final numberStyle = TextStyle(
      fontFamily: DonyTypography.fontDisplay,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1,
      color: cs.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: fontSize * 0.6),
            child: IntrinsicWidth(
              child: Semantics(
                label: context.l10n.bidCreateWeightLabel,
                child: DonyReplayMask(
                  child: TextField(
                    key: const Key('weight-field'),
                    controller: _weightCtrl,
                    focusNode: _weightFocus,
                    onChanged: _onTyped,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [WeightInputFormatter()],
                    textAlign: TextAlign.center,
                    style: numberStyle,
                    cursorColor: cs.primary,
                    decoration: const InputDecoration(
                      // Pas de fond du thème : il se voyait sur la bande bleue.
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.xs),
          Padding(
            padding: EdgeInsets.only(bottom: fontSize * 0.11),
            child: Text(
              'kg',
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: unitSize,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Raccourci de poids : forme du filtre commun (nouveau style lot 3b), choisi
/// en bleu nuit, sinon gris clair, sans contour.
class _WeightChip extends StatelessWidget {
  const _WeightChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;

  /// Dans la bande bleue du trajet mixte : fond blanc et marges réduites, pour
  /// tenir à cinq sur une ligne.
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.full),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? cs.inverseSurface
                : compact
                ? cs.surface
                : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(DonyRadius.full),
            border: context.a11y.highContrast && !selected
                ? Border.all(color: cs.outline, width: 1.5)
                : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kDonyMinTapTarget,
              minWidth: kDonyMinTapTarget,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? DonySpacing.xs : DonySpacing.base,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? cs.onInverseSurface : cs.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Carte bleu clair : prix pour ce poids, frais de service compris. Un seul
/// prix, jamais le mot « minimum ».
class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.total, required this.perKg});

  final String total;
  final String? perKg;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      key: const Key('weight-price-card'),
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.bidWizardPriceForWeight,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (perKg != null) ...[
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    l.bidWizardPricePerKgIncl(perKg!),
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          Text(
            total,
            key: const Key('weight-price-total'),
            style: TextStyle(
              fontFamily: DonyTypography.fontDisplay,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Total de l'écran 1 au-dessus de « Suivant » : ce qui est choisi et le prix,
/// frais de service inclus.
class SelectionTotalRow extends StatelessWidget {
  const SelectionTotalRow({
    super.key,
    required this.selection,
    required this.total,
  });

  final String selection;
  final String total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.bidWizardSelectionFeesIncluded(selection),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          Text(
            total,
            key: const Key('selection-total'),
            style: TextStyle(
              fontFamily: DonyTypography.fontDisplay,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
