import 'dart:async';

import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/kg_price_stepper.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/grid_preview_item.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/grid_preview_card.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Ouvre la vitrine « Mes prix par article » du profil. Les prix de la route
/// ([suggestions]) y sont montrés comme prix habituels (prix de départ des
/// cartes correspondantes, ou cartes « pas prises » de plus) : rien n'est
/// ajouté sans un toucher du voyageur. Rend la main à la fermeture de la
/// vitrine.
typedef OpenPriceGrid =
    Future<void> Function(
      BuildContext context,
      List<PriceGridSuggestion> suggestions,
    );

/// Raccourcis de kilos : trois tailles de valise et deux paliers autour.
const List<int> kCapacityKgShortcuts = [5, 10, 23, 32, 46];

/// Plafond du compteur de kilos. Le serveur ne borne pas la capacité d'un
/// trajet ; ce plafond évite seulement un « + » sans fin.
const double kCapacityMaxKg = 500;

/// Pas du prix au kilo de ce parcours : 0,50 dans les devises à centimes, le
/// pas du sélecteur habituel en franc CFA (où 0,50 n'a aucun sens).
({double min, double max, double step}) capacityPriceBoundsFor(
  SupportedCurrency currency,
) {
  final b = kgPriceStepperBoundsFor(currency);
  return (min: b.min, max: b.max, step: currency.minorUnit == 0 ? b.step : 0.5);
}

/// Titre d'un des trois écrans de la capacité, au style des autres écrans
/// du parcours.
class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: DonyTypography.fontDisplay,
      fontSize: 32,
      fontWeight: FontWeight.w700,
      height: 1.15,
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );
}

/// Écran 5 « Combien de kilos emportez-vous ? » : kilos disponibles (« − »,
/// « + » et raccourcis 5, 10, 23, 32, 46 kg), seul champ obligatoire de la
/// capacité. La saisie vit dans le [TripWizardCubit] du contexte.
class KilosStep extends StatelessWidget {
  const KilosStep({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<TripWizardCubit, TripWizardState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepTitle(l.tripWizardStepKilosTitle),
          const SizedBox(height: DonySpacing.xl),
          _KgCard(
            kg: state.data.availableKg,
            missing: state.highlighted.contains(TripWizardField.availableKg),
            attempt: state.attempt,
            onChanged: (kg) => context.read<TripWizardCubit>().update(
              (d) => d.copyWith(availableKg: kg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prix au kilo conseillé par la route, partagé par l'écran du prix et celui
/// des prix par article : la devise du trajet est posée, le prix prérempli
/// (médiane embarquée de la devise, puis prix de la route dès que le serveur
/// répond, tant que le voyageur n'y a pas touché).
///
/// [TripPriceSuggestionCubit] est fourni par l'écran du parcours ; sans lui
/// (tests), le prix conseillé retombe sur la médiane embarquée de la devise.
mixin _RoutePrice<T extends StatefulWidget> on State<T> {
  TripWizardCubit get _wizard => context.read<TripWizardCubit>();

  SupportedCurrency _currencyOf(TripWizardData d) =>
      SupportedCurrency.fromCode(d.currency) ??
      tripCurrencyForCountry(d.departureCountryCode);

  /// À appeler après la première image : poser la devise et le prix émet
  /// vers des parents qui se reconstruisent.
  void _preparePrice() {
    _wizard.ensureCurrency();
    _seedPrice();
    _requestSuggestion();
  }

  /// Prix affiché dès la première image : la médiane embarquée de la devise,
  /// remplacée par celle de la route dès que le serveur répond.
  void _seedPrice() {
    final data = _wizard.state.data;
    if (data.pricePerKg != null) return;
    final suggestion = maybeRead<TripPriceSuggestionCubit>(context)?.state;
    final currency = _currencyOf(data);
    final usable = suggestion != null && suggestion.currency == currency
        ? suggestion
        : TripPriceSuggestionState(currency: currency);
    _wizard.applySuggestedPrice(usable.suggestedPricePerKg);
  }

  /// Prix de la route : lus une fois par route et par devise (le cubit ne
  /// relit pas une route déjà demandée).
  void _requestSuggestion() {
    final cubit = maybeRead<TripPriceSuggestionCubit>(context);
    final data = _wizard.state.data;
    final from = data.departureCity;
    final to = data.arrivalCity;
    if (cubit == null || from == null || to == null) return;
    unawaited(
      cubit.load(
        departureCity: from,
        arrivalCity: to,
        currency: _currencyOf(data),
      ),
    );
  }

  /// [child] à l'écoute de la route et du prix conseillé.
  Widget _listenRoutePrice({required Widget child}) {
    // Route ou devise changée : prix conseillés à relire.
    Widget listened = BlocListener<TripWizardCubit, TripWizardState>(
      listenWhen: (a, b) =>
          a.data.departureCity != b.data.departureCity ||
          a.data.arrivalCity != b.data.arrivalCity ||
          a.data.currency != b.data.currency,
      listener: (context, _) {
        _seedPrice();
        _requestSuggestion();
      },
      child: child,
    );
    // Prix de la route reçu : il remplace le prix tant que le voyageur n'y a
    // pas touché.
    final suggestion = maybeRead<TripPriceSuggestionCubit>(context);
    if (suggestion != null) {
      listened =
          BlocListener<TripPriceSuggestionCubit, TripPriceSuggestionState>(
            bloc: suggestion,
            listenWhen: (a, b) =>
                b.status == TripPriceSuggestionStatus.loaded && a != b,
            listener: (context, state) {
              if (state.currency != _currencyOf(_wizard.state.data)) return;
              _wizard.applySuggestedPrice(state.suggestedPricePerKg);
            },
            child: listened,
          );
    }
    return listened;
  }
}

/// Écran 6 « À quel prix le kilo ? » : prix au kilo prérempli avec le prix
/// conseillé de la route (« − », « + », pastille « Prix conseillé », « Si
/// tous vos kilos partent, vous recevez … ») et « J'accepte les propositions
/// de prix ». Toujours complet : le prix est prérempli.
class PriceStep extends StatefulWidget {
  const PriceStep({super.key});

  @override
  State<PriceStep> createState() => _PriceStepState();
}

class _PriceStepState extends State<PriceStep> with _RoutePrice<PriceStep> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _preparePrice();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _listenRoutePrice(
      child: BlocBuilder<TripWizardCubit, TripWizardState>(
        builder: (context, state) {
          final data = state.data;
          final currency = _currencyOf(data);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StepTitle(l.tripWizardStepPriceTitle),
              const SizedBox(height: DonySpacing.xl),
              _SuggestionBuilder(
                currency: currency,
                builder: (context, suggestion, cubit) => _PriceCard(
                  currency: currency,
                  kg: data.availableKg,
                  price: data.pricePerKg,
                  suggestion: suggestion,
                  onAdjust: (price, {required up, required fromSuggested}) {
                    _wizard.setPrice(price);
                    cubit?.priceAdjusted(up: up, fromSuggested: fromSuggested);
                  },
                  onReset: () {
                    _wizard.resetPriceToSuggested(
                      suggestion.suggestedPricePerKg,
                    );
                    cubit?.priceResetToSuggested();
                  },
                ),
              ),
              const SizedBox(height: DonySpacing.base),
              _NegotiableCard(
                value: data.negotiable,
                onChanged: (v) =>
                    _wizard.update((d) => d.copyWith(negotiable: v)),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Écran 7 « Des prix par article ? » (facultatif) : interrupteur « Vos prix
/// par article » (inclus d'office pour un GP Pro ou une société qui a déjà
/// une grille, [itemPricesDefaultOn]), liste des prix et « Modifier mes
/// prix » (vitrine `/profile/price-grid`), puis « Non, c'est bon comme ça »,
/// qui les écarte et passe aux contenus.
///
/// [TripWizardGridCubit] est fourni par l'écran du parcours ; sans lui
/// (tests), la grille est considérée vide. Aucun état local : le seul geste
/// asynchrone (ouvrir la vitrine des prix) écrit dans les cubits à son
/// retour.
class ItemPricesStep extends StatefulWidget {
  const ItemPricesStep({super.key, @visibleForTesting this.openPriceGrid});

  final OpenPriceGrid? openPriceGrid;

  @override
  State<ItemPricesStep> createState() => _ItemPricesStepState();
}

class _ItemPricesStepState extends State<ItemPricesStep>
    with _RoutePrice<ItemPricesStep> {
  @override
  void initState() {
    super.initState();
    // Après l'image : la devise, le prix (« Le reste est compté au kilo ») et
    // la valeur d'office émettent vers des parents qui se reconstruisent. Les
    // prix de la route préremplissent la vitrine.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _preparePrice();
      final grid = maybeRead<TripWizardGridCubit>(context);
      if (grid != null && grid.state.loaded) _syncItemPrices(grid.state);
    });
  }

  /// Grille connue : valeur d'office, puis plus de prix par article inclus
  /// quand il n'y a plus de grille.
  void _syncItemPrices(TripWizardGridState grid) {
    _wizard.applyItemPricesDefault(hasGrid: grid.hasGrid);
    if (!grid.hasGrid) _wizard.dropItemPricesWithoutGrid();
  }

  Future<void> _openPriceGrid(
    BuildContext context,
    List<PriceGridSuggestion> suggestions,
  ) async {
    await context.push<Object?>(
      '/profile/price-grid',
      extra: suggestions.isEmpty ? null : suggestions,
    );
  }

  Future<void> _runEditor(TripItemPricesSource source) async {
    final suggestion = maybeRead<TripPriceSuggestionCubit>(context);
    suggestion?.itemPricesOpened(source);
    final suggestions = suggestion == null
        ? const <PriceGridSuggestion>[]
        : gridSuggestionsFrom(suggestion.state);
    await (widget.openPriceGrid ?? _openPriceGrid)(context, suggestions);
    if (!mounted) return;
    await maybeRead<TripWizardGridCubit>(context)?.refresh();
  }

  /// Interrupteur « Vos prix par article ». Allumé sans grille : la vitrine
  /// s'ouvre, les prix de la route y sont les prix habituels des cartes ;
  /// l'interrupteur ne reste allumé que si la grille a été enregistrée.
  Future<void> _onItemPricesToggled(bool on) async {
    if (!on) {
      _wizard.setItemPrices(false);
      return;
    }
    final grid = maybeRead<TripWizardGridCubit>(context);
    // Grille encore en lecture : on attend sa fin avant de décider d'ouvrir
    // la vitrine, sinon un voyageur qui a déjà une grille la verrait s'ouvrir
    // au lieu de voir l'interrupteur s'allumer.
    if (grid != null && !grid.state.loaded) {
      await grid.load();
      if (!mounted) return;
    }
    if (grid != null && grid.state.hasGrid) {
      _wizard.setItemPrices(true);
      return;
    }
    await _runEditor(TripItemPricesSource.step);
    if (!mounted) return;
    if (maybeRead<TripWizardGridCubit>(context)?.state.hasGrid ?? false) {
      _wizard.setItemPrices(true);
    }
  }

  /// « Modifier mes prix » : à la fermeture, une grille vidée éteint
  /// l'interrupteur.
  Future<void> _onEditPrices() async {
    await _runEditor(TripItemPricesSource.cardEdit);
    if (!mounted) return;
    final grid = maybeRead<TripWizardGridCubit>(context);
    if (grid != null && grid.state.loaded && !grid.state.hasGrid) {
      _wizard.setItemPrices(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final grid = maybeRead<TripWizardGridCubit>(context);
    final Widget body = BlocBuilder<TripWizardCubit, TripWizardState>(
      builder: (context, state) {
        final data = state.data;
        final currency = _currencyOf(data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepTitle(l.tripWizardStepItemPricesTitle),
            const SizedBox(height: DonySpacing.sm),
            Text(
              l.tripWizardItemPricesSubtitle,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.xl),
            _GridBuilder(
              builder: (context, grid) => _SuggestionBuilder(
                currency: currency,
                builder: (context, suggestion, _) => _ItemPricesCard(
                  currency: currency,
                  on: data.itemPricesOn,
                  items: grid.items,
                  price: data.pricePerKg ?? suggestion.suggestedPricePerKg,
                  onToggled: (on) => unawaited(_onItemPricesToggled(on)),
                  onEdit: () => unawaited(_onEditPrices()),
                ),
              ),
            ),
            const SizedBox(height: DonySpacing.base),
            DonyButton(
              key: const Key('item-prices-decline'),
              label: l.tripWizardItemPricesDecline,
              variant: DonyButtonVariant.secondary,
              onPressed: _wizard.declineItemPrices,
            ),
            // Le bouton n'éteint quelque chose que si les prix sont inclus :
            // c'est seulement alors qu'il faut le dire.
            if (data.itemPricesOn) ...[
              const SizedBox(height: DonySpacing.sm),
              Text(
                l.tripWizardItemPricesDeclineHint,
                key: const Key('item-prices-decline-hint'),
                style: tt.bodySmall?.copyWith(
                  fontSize: 13,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ],
        );
      },
    );
    // Grille du profil connue : prix par article inclus d'office pour un GP
    // Pro ou une société qui en a une.
    return _listenRoutePrice(
      child: grid == null
          ? body
          : BlocListener<TripWizardGridCubit, TripWizardGridState>(
              bloc: grid,
              listenWhen: (a, b) => !a.loaded && b.loaded,
              listener: (context, state) => _syncItemPrices(state),
              child: body,
            ),
    );
  }
}

/// Lit les prix conseillés du [TripPriceSuggestionCubit] du contexte, ou la
/// médiane embarquée de [currency] quand l'écran n'en fournit pas.
class _SuggestionBuilder extends StatelessWidget {
  const _SuggestionBuilder({required this.currency, required this.builder});

  final SupportedCurrency currency;
  final Widget Function(
    BuildContext context,
    TripPriceSuggestionState suggestion,
    TripPriceSuggestionCubit? cubit,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    final cubit = maybeRead<TripPriceSuggestionCubit>(context);
    if (cubit == null) {
      return builder(
        context,
        TripPriceSuggestionState(currency: currency),
        null,
      );
    }
    return BlocBuilder<TripPriceSuggestionCubit, TripPriceSuggestionState>(
      bloc: cubit,
      builder: (context, state) => builder(
        context,
        // Réponse pour une autre devise : la médiane embarquée fait foi.
        state.currency == currency
            ? state
            : TripPriceSuggestionState(currency: currency),
        cubit,
      ),
    );
  }
}

/// Lit la grille du [TripWizardGridCubit] du contexte, vide sans lui.
class _GridBuilder extends StatelessWidget {
  const _GridBuilder({required this.builder});

  final Widget Function(BuildContext context, TripWizardGridState grid) builder;

  @override
  Widget build(BuildContext context) {
    final cubit = maybeRead<TripWizardGridCubit>(context);
    if (cubit == null) return builder(context, const TripWizardGridState());
    return BlocBuilder<TripWizardGridCubit, TripWizardGridState>(
      bloc: cubit,
      builder: builder,
    );
  }
}

String _plainNumber(BuildContext context, double value) =>
    NumberFormat('#,##0.##', context.l10n.localeName).format(value);

TextStyle _bigNumber(BuildContext context, double size) => TextStyle(
  fontFamily: DonyTypography.fontDisplay,
  fontSize: size,
  fontWeight: FontWeight.w800,
  height: 1.05,
  letterSpacing: -1,
  color: Theme.of(context).colorScheme.onSurface,
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// Bouton rond « − » (gris) ou « + » (bleu) d'un compteur.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    required this.size,
    required this.filled,
  });

  final String icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double size;

  /// Plein (bleu, « + ») ou gris (« − »).
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final background = filled ? cs.primary : cs.surfaceContainerHighest;
    final foreground = filled ? cs.onPrimary : cs.onSurface;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: Semantics(
          button: true,
          enabled: enabled,
          label: semanticLabel,
          excludeSemantics: true,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: Center(child: DonyIcon(icon, size: 22, color: foreground)),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}

// ── Kilos ───────────────────────────────────────────────────────────────────

class _KgCard extends StatelessWidget {
  const _KgCard({
    required this.kg,
    required this.missing,
    required this.attempt,
    required this.onChanged,
  });

  final double kg;
  final bool missing;
  final int attempt;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final shown = kg.round();
    return MissingFieldFrame(
      active: missing,
      message: l.tripWizardMissingKg,
      attempt: attempt,
      scrollTarget: true,
      child: DonyCard(
        key: const Key('capacity-kg-card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(l.tripWizardCapacityKgTitle),
            const SizedBox(height: DonySpacing.base),
            Row(
              children: [
                _RoundButton(
                  key: const Key('capacity-kg-decrease'),
                  icon: 'minus',
                  semanticLabel: l.tripWizardCapacityKgDecrease,
                  size: 52,
                  filled: false,
                  onTap: shown > 0 ? () => onChanged(shown - 1.0) : null,
                ),
                Expanded(
                  child: Semantics(
                    label: l.tripWizardCapacityKgSemantics('$shown'),
                    excludeSemantics: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$shown',
                            key: const Key('capacity-kg-value'),
                            style: _bigNumber(context, 56),
                          ),
                          const SizedBox(width: DonySpacing.xs + 2),
                          Text(
                            'kg', // i18n-ignore : unité
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontSize: 20,
                                  color: cs.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _RoundButton(
                  key: const Key('capacity-kg-increase'),
                  icon: 'plus',
                  semanticLabel: l.tripWizardCapacityKgIncrease,
                  size: 52,
                  filled: true,
                  onTap: shown < kCapacityMaxKg
                      ? () => onChanged(shown + 1.0)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: DonySpacing.base),
            Row(
              children: [
                for (var i = 0; i < kCapacityKgShortcuts.length; i++) ...[
                  if (i > 0) const SizedBox(width: DonySpacing.xs + 2),
                  Expanded(
                    child: _KgShortcut(
                      kg: kCapacityKgShortcuts[i],
                      selected: shown == kCapacityKgShortcuts[i],
                      onTap: () => onChanged(kCapacityKgShortcuts[i] * 1.0),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pastille de raccourci (40 de haut). Choisie : `inverseSurface`.
class _KgShortcut extends StatelessWidget {
  const _KgShortcut({
    required this.kg,
    required this.selected,
    required this.onTap,
  });

  final int kg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = context.l10n.tripWizardCapacityKgValue('$kg');
    final radius = BorderRadius.circular(DonyRadius.full);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        key: Key('capacity-kg-shortcut-$kg'),
        color: selected ? cs.inverseSurface : cs.surfaceContainerHighest,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? cs.onInverseSurface : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Prix au kilo ────────────────────────────────────────────────────────────

class _PriceCard extends StatelessWidget {
  const _PriceCard({
    required this.currency,
    required this.kg,
    required this.price,
    required this.suggestion,
    required this.onAdjust,
    required this.onReset,
  });

  final SupportedCurrency currency;
  final double kg;

  /// Prix réglé ; `null` tant que rien n'est posé (le prix conseillé fait foi).
  final double? price;
  final TripPriceSuggestionState suggestion;
  final void Function(
    double price, {
    required bool up,
    required bool fromSuggested,
  })
  onAdjust;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final bounds = capacityPriceBoundsFor(currency);
    final suggested = suggestion.suggestedPricePerKg;
    final shown = price ?? suggested;
    final isSuggested = (shown - suggested).abs() < 1e-9;
    final canDecrease = shown > bounds.min + 1e-9;
    final canIncrease = shown < bounds.max - 1e-9;
    String money(double v) =>
        CurrencyFormatter.formatOrPlain(v, currency, compact: true);

    void adjust({required bool up}) => onAdjust(
      stepKgPrice(shown, bounds, up: up),
      up: up,
      fromSuggested: isSuggested,
    );

    return DonyCard(
      key: const Key('capacity-price-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _CardTitle(l.tripWizardCapacityPriceTitle)),
              if (isSuggested)
                Container(
                  key: const Key('capacity-price-suggested'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.sm + 2,
                    vertical: DonySpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(DonyRadius.full),
                  ),
                  child: Text(
                    l.tripWizardCapacityPriceSuggested,
                    maxLines: 1,
                    softWrap: false,
                    style: tt.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: DonySpacing.base),
          Row(
            children: [
              _RoundButton(
                key: const Key('capacity-price-decrease'),
                icon: 'minus',
                semanticLabel: l.tripPublishKgPriceDecrease(money(bounds.step)),
                size: 44,
                filled: false,
                onTap: canDecrease ? () => adjust(up: false) : null,
              ),
              Expanded(
                child: Semantics(
                  label: l.tripPublishKgPriceSemantics(money(shown)),
                  excludeSemantics: true,
                  child: FittedBox(
                    // Le montant ne passe jamais à la ligne : en franc CFA,
                    // « 16 500 » est plus large que « 8 ».
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          _plainNumber(context, shown),
                          key: const Key('capacity-price-value'),
                          style: _bigNumber(context, 44),
                        ),
                        const SizedBox(width: DonySpacing.xs + 2),
                        Text(
                          '${currency.symbol} / kg', // i18n-ignore : unité
                          key: const Key('capacity-price-unit'),
                          style: tt.titleMedium?.copyWith(
                            fontSize: 17,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _RoundButton(
                key: const Key('capacity-price-increase'),
                icon: 'plus',
                semanticLabel: l.tripPublishKgPriceIncrease(money(bounds.step)),
                size: 44,
                filled: true,
                onTap: canIncrease ? () => adjust(up: true) : null,
              ),
            ],
          ),
          if (!isSuggested)
            Center(
              child: TextButton(
                key: const Key('capacity-price-reset'),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: onReset,
                child: Text(
                  l.tripPublishKgPriceReset(money(suggested)),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.tripWizardCapacityGain(money(kg * shown)),
            key: const Key('capacity-gain'),
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ── Prix par article ────────────────────────────────────────────────────────

class _ItemPricesCard extends StatelessWidget {
  const _ItemPricesCard({
    required this.currency,
    required this.on,
    required this.items,
    required this.price,
    required this.onToggled,
    required this.onEdit,
  });

  final SupportedCurrency currency;
  final bool on;
  final List<GridPreviewItem> items;

  /// Prix au kilo, pour « Le reste est compté au kilo ».
  final double price;
  final ValueChanged<bool> onToggled;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final display = GridPriceDisplay.resolve(
      gridCurrency: ActiveCurrency.current,
      tripCurrency: currency,
    );
    return DonyCard(
      key: const Key('capacity-items-card'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('item-prices-switch'),
            contentPadding: EdgeInsets.zero,
            value: on,
            onChanged: onToggled,
            activeThumbColor: cs.primary,
            title: _CardTitle(l.tripPublishGridPreviewLabel),
            subtitle: Text(
              on
                  ? l.tripWizardCapacityItemsOnHint
                  : l.tripWizardCapacityItemsOffHint,
              key: const Key('item-prices-hint'),
              style: tt.bodySmall?.copyWith(
                fontSize: 13,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          if (on) ...[
            for (var i = 0; i < items.length; i++)
              Container(
                key: Key('item-prices-row-$i'),
                padding: const EdgeInsets.symmetric(
                  vertical: DonySpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: cs.outline.withValues(alpha: 0.4)),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[i].label,
                        style: tt.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    Text(
                      display.formatItem(items[i]),
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            if (items.isNotEmpty) ...[
              GridConvertedNote(display: display),
              const SizedBox(height: DonySpacing.xs),
              Text(
                l.tripPublishItemPricesRestPerKg(
                  CurrencyFormatter.formatOrPlain(
                    price,
                    currency,
                    compact: true,
                  ),
                ),
                key: const Key('item-prices-rest-per-kg'),
                style: tt.bodySmall?.copyWith(
                  fontSize: 13,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: DonySpacing.md),
            _LightButton(
              key: const Key('item-prices-edit'),
              label: l.tripWizardCapacityItemsEdit,
              onTap: onEdit,
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
        ],
      ),
    );
  }
}

/// Bouton bleu clair pleine largeur de 44 de haut, libellé sur une ligne.
class _LightButton extends StatelessWidget {
  const _LightButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(DonyRadius.full);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: cs.primaryContainer,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: cs.primary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Propositions de prix ────────────────────────────────────────────────────

class _NegotiableCard extends StatelessWidget {
  const _NegotiableCard({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DonyCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.sm,
      ),
      child: SwitchListTile(
        key: const Key('negotiable-toggle'),
        contentPadding: EdgeInsets.zero,
        value: value,
        onChanged: onChanged,
        activeThumbColor: cs.primary,
        title: _CardTitle(l.tripPublishNegotiableToggleTitle),
        subtitle: Text(
          l.tripWizardCapacityNegotiableHint,
          style: tt.bodySmall?.copyWith(
            fontSize: 13,
            color: cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
