import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/reveal_in_scrollable.dart';
import 'package:dony/core/utils/text_search.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/bloc/city_search_event.dart';
import 'package:dony/features/city/bloc/city_search_state.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Style visuel du champ.
///
/// - [outlined] : rendu historique, bordure Material + label flottant.
/// - [connected] : sans bordure propre, pensé pour être posé dans une carte
///   partagée (voir [CityFieldVariant.connected] dans `CityCorridorFields`) —
///   label toujours visible au-dessus, jamais superposé à un trait de
///   bordure (c'est ce chevauchement qui rendait le label illisible au repos
///   dans le rendu [outlined]).
enum CityFieldVariant { outlined, connected }

/// Hauteur fixe de la ligne de valeur en variant [CityFieldVariant.connected].
/// Assez haute pour contenir le bouton « x » (IconButton, ~34 dp) sans le
/// rogner, et identique qu'il y ait ou non une valeur saisie.
const double _connectedValueHeight = 36;

/// Champ de saisie avec autocomplétion de ville.
///
/// Les suggestions sont rendues **dans le flux scrollable** (Column enfant),
/// jamais via Overlay/OverlayEntry. Elles poussent le contenu vers le bas
/// et ne sont donc jamais masquées par un bouton sticky.
///
/// [fieldKey] est transmis au [TextField] interne — indispensable pour les
/// tests (finders stables) et pour distinguer départ vs arrivée.
class CityAutocompleteField extends StatefulWidget {
  const CityAutocompleteField({
    super.key,
    required this.label,
    required this.onSelected,
    this.initialValue,
    this.prefixIcon,
    this.fieldKey,
    this.requiredLabel = false,
    this.onCleared,
    this.errorText,
    this.recentRole,
    this.variant = CityFieldVariant.outlined,
    this.valueSuffix,
    this.onSuggestionsVisibilityChanged,
    this.requireSelection = false,
    this.onSelectionErrorChanged,
    this.allowFreeText = false,
    this.revealSuggestions = false,
  });

  /// Garde le champ et ses propositions visibles au-dessus du clavier : à
  /// l'ouverture de la liste, à chaque nouvelle réponse et quand le clavier
  /// change de hauteur, l'écran défile pour montrer le champ et la liste
  /// entière ([revealInScrollable]), et la liste des résultats se raccourcit
  /// à la place disponible (elle défile alors en interne). Faux par défaut :
  /// les autres écrans gardent leur comportement.
  final bool revealSuggestions;

  /// Filtres de recherche : une ville tapée sans choisir de suggestion est
  /// quand même transmise au parent (à la perte de focus ou à la validation
  /// clavier), sous forme d'un [CityModel] libre (pays vide, coordonnées
  /// nulles). Si une suggestion correspond exactement (casse et accents
  /// ignorés), c'est elle qui est transmise, même si elle n'arrive qu'après.
  /// Sans effet avec [requireSelection] : un formulaire de publication garde
  /// l'obligation de choisir dans la liste.
  final bool allowFreeText;

  /// Le champ n'accepte qu'une ville de la liste (formulaire à soumettre).
  ///
  /// Dans tous les cas, un texte tapé qui correspond exactement à une
  /// suggestion (casse et accents ignorés) la sélectionne : à la perte de
  /// focus, à la validation clavier, ou dès que les résultats arrivent.
  /// Avec [requireSelection], un texte qui ne correspond à aucune suggestion
  /// est en plus effacé à la perte de focus, avec le message
  /// `cityChooseFromList` : le champ ne montre plus une ville que le parent
  /// n'a pas (Sentry FLUTTER-F0, « Abidjan » affiché mais ville nulle).
  final bool requireSelection;

  /// Notifie le message « Choisissez une ville dans la liste » (ou `null`
  /// quand il disparaît). Sert à la variante [CityFieldVariant.connected],
  /// dont le parent affiche les erreurs sous la carte ; en variante
  /// [CityFieldVariant.outlined] le message s'affiche aussi sous le champ.
  final ValueChanged<String?>? onSelectionErrorChanged;

  /// Message d'erreur affiché sous le champ (bordure rouge incluse).
  ///
  /// Optionnel, `null` par défaut : les appelants qui ne le fournissent pas
  /// gardent exactement le rendu historique.
  ///
  /// **Ignoré en variant [CityFieldVariant.connected]** : le message y est
  /// rendu par le parent sous la carte, voir `CityCorridorFields`.
  final String? errorText;

  final String label;
  final void Function(CityModel city) onSelected;

  /// Appelé quand l'utilisateur **vide** le champ, que ce soit par le bouton
  /// « x » interne ou en effaçant le texte à la main.
  ///
  /// Optionnel et nul par défaut : sans lui, le widget garde son comportement
  /// historique (seule une suggestion tapée remonte au parent). Les appelants
  /// qui ne le fournissent pas ne changent donc pas de comportement.
  final VoidCallback? onCleared;

  final String? initialValue;
  final Widget? prefixIcon;

  /// Key stable transmise au [TextField] interne.
  final Key? fieldKey;

  /// Rôle (départ/arrivée) utilisé pour mémoriser les 3 dernières villes
  /// sélectionnées via [RecentCityStore] : elles s'affichent dès le focus,
  /// tant que le champ est vide, et permettent de resélectionner un trajet
  /// fréquent sans requête réseau. Chaque sélection y est aussi enregistrée
  /// automatiquement.
  ///
  /// `null` par défaut : les appelants qui ne le fournissent pas gardent le
  /// comportement historique (aucune suggestion avant frappe, rien de mémorisé).
  final CityFieldRole? recentRole;

  /// Widget affiché juste après la valeur, sur la même ligne (ex : drapeau du
  /// pays) — rendu via `InputDecoration.suffix`, donc inline avec le texte
  /// (contrairement à [suffixIconConstraints] du bouton « x », plaqué en bout
  /// de champ). Ignoré en variant [CityFieldVariant.outlined].
  final Widget? valueSuffix;

  /// Si true, affiche un astérisque rouge (`cs.error`) après le label
  /// via `InputDecoration.label` (RichText) — même rendu que [DonyTextField.requiredLabel].
  final bool requiredLabel;

  /// Voir [CityFieldVariant].
  final CityFieldVariant variant;

  /// Notifie l'appelant à chaque ouverture/fermeture de la liste de
  /// suggestions (récents ou résultats serveur). Utile pour un parent qui
  /// superpose un élément à la carte : la liste pousse le contenu vers le bas,
  /// donc tout overlay positionné doit s'effacer le temps de la sélection —
  /// sinon il recouvre les suggestions et bloque le tap.
  ///
  /// Appelé **après** le frame (jamais pendant le build du parent).
  final ValueChanged<bool>? onSuggestionsVisibilityChanged;

  @override
  State<CityAutocompleteField> createState() => _CityAutocompleteFieldState();
}

class _CityAutocompleteFieldState extends State<CityAutocompleteField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _ensureVisibleTimer;
  bool _suggestionsVisible = false;

  // ── [CityAutocompleteField.revealSuggestions] ──────────────────────────
  /// Attend que le clavier et la liste se posent avant de faire défiler.
  Timer? _revealTimer;

  /// Hauteur maximale de la liste des résultats, à la place laissée au-dessus
  /// du clavier ; `null` : hauteur par défaut. État d'affichage seul.
  final _listCap = ValueNotifier<double?>(null);

  /// Repère la partie « champ » (sans la liste) pour mesurer sa hauteur.
  final _fieldBoxKey = GlobalKey();

  /// Liste déjà montrée à l'écran (réponse du serveur ou récents) : une
  /// nouvelle liste relance le défilement, pas une simple reconstruction.
  Object? _revealedFor;

  /// Hauteur du clavier au dernier rendu.
  double? _lastInset;

  /// Hauteur minimale de la liste raccourcie : deux propositions.
  static const double _minListHeight = 112;

  void _scheduleReveal() {
    if (!widget.revealSuggestions) return;
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 100), _reveal);
  }

  /// Raccourcit la liste à la place disponible, puis fait défiler pour
  /// montrer le champ et toute sa liste.
  void _reveal() {
    if (!mounted) return;
    final position = Scrollable.maybeOf(context)?.position;
    final field = _fieldBoxKey.currentContext?.findRenderObject();
    if (position != null &&
        position.hasViewportDimension &&
        field is RenderBox &&
        field.hasSize) {
      final room =
          position.viewportDimension - field.size.height - DonySpacing.base;
      final cap = room.clamp(_minListHeight, _ResultList.defaultMaxHeight);
      if (cap != _listCap.value) {
        _listCap.value = cap;
        // La liste se raccourcit à l'image suivante : on défile après.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(revealInScrollable(context));
        });
        return;
      }
    }
    unawaited(revealInScrollable(context));
  }

  /// Verrou posé à la sélection d'une ville : tant qu'il tient, aucune liste
  /// n'est rendue.
  ///
  /// Indispensable parce que `CitySearchQueryChanged` est debouncé (300 ms) :
  /// une requête déjà partie au moment du tap répond **après**
  /// [CitySearchCleared] et rouvrait la liste juste refermée. Le verrou saute
  /// dès que l'utilisateur retape ou revient dans le champ — il peut donc
  /// toujours choisir une autre ville.
  bool _suppressSuggestions = false;

  /// Texte correspondant à la ville que le parent détient (sélection,
  /// correspondance exacte, ou [CityAutocompleteField.initialValue]).
  /// `null` tant que le texte affiché ne correspond à aucune ville connue
  /// du parent.
  String? _confirmedText;

  /// Une requête est partie (ou attend son debounce) et ses résultats ne sont
  /// pas encore arrivés : la décision de perte de focus attend ces résultats.
  bool _awaitingResults = false;

  /// Perte de focus survenue pendant [_awaitingResults] : la résolution se
  /// fait à l'arrivée des résultats (voir [_onSearchState]).
  bool _resolvePending = false;

  /// Le parent détient le texte tel que tapé (ville libre), pas une
  /// suggestion : une correspondance exacte arrivée ensuite la remplace.
  bool _freeCommitted = false;

  /// Message « Choisissez une ville dans la liste », hors setState.
  final _selectionError = ValueNotifier<String?>(null);

  void _setSelectionError(String? message) {
    if (_selectionError.value == message) return;
    _selectionError.value = message;
    widget.onSelectionErrorChanged?.call(message);
  }

  static bool _sameCity(String a, String b) =>
      normalizeSearch(a.trim()) == normalizeSearch(b.trim());

  /// Suggestion dont le nom correspond exactement au texte saisi, ou `null`.
  CityModel? _exactMatch(String text, CitySearchState state) {
    if (state is! CitySearchLoaded || text.trim().isEmpty) return null;
    for (final city in state.cities) {
      if (_sameCity(city.name, text)) return city;
    }
    return null;
  }

  bool get _textConfirmed {
    final confirmed = _confirmedText;
    return confirmed != null && _sameCity(confirmed, _controller.text);
  }

  /// Remonte le changement d'état de la liste au parent, en différé : le calcul
  /// se fait pendant le build (voir [_buildSuggestions]), et prévenir un parent
  /// qui se reconstruit en réaction déclencherait un setState pendant le build.
  ///
  /// Le drapeau bascule avant la planification : au plus un rappel par
  /// transition réelle, jamais d'accumulation.
  void _notifySuggestions(bool visible) {
    if (_suggestionsVisible == visible) {
      return;
    }
    _suggestionsVisible = visible;
    if (visible) {
      _scheduleReveal();
    } else {
      _revealedFor = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onSuggestionsVisibilityChanged?.call(visible);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) _controller.text = widget.initialValue!;
    _confirmedText = widget.initialValue;
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(CityAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Resynchronise le champ quand initialValue change depuis l'extérieur
    // (ex. application d'un modèle de trajet). On ne touche pas au contrôleur
    // si la valeur n'a pas changé, pour ne pas écraser la saisie en cours.
    final value = widget.initialValue;
    if (value != oldWidget.initialValue) {
      // Comparaison casse/accents ignorés : la correspondance exacte remonte
      // « Abidjan » pendant que l'utilisateur a tapé « abidjan » — réécrire
      // le texte en pleine frappe ferait sauter le curseur.
      if (value == null || !_sameCity(value, _controller.text)) {
        _controller.text = value ?? '';
      }
      _confirmedText = value;
    }
  }

  void _onFocusChanged() {
    setState(() {});
    if (!_focusNode.hasFocus) {
      _resolveTypedText();
      return;
    }
    _resolvePending = false;
    if (_suppressSuggestions) {
      _suppressSuggestions = false;
      // Le résultat arrivé pendant le verrou dort peut-être encore dans le
      // BLoC : sans ce nettoyage, revenir dans le champ rouvrirait la liste
      // d'une recherche que l'utilisateur a déjà tranchée.
      context.read<CitySearchBloc>().add(const CitySearchCleared());
    }
    // Après le frame suivant, le clavier est en cours d'ouverture et le champ
    // peut être partiellement masqué — on le ramène dans la zone visible.
    // Un Timer annulable est utilisé pour attendre que les viewInsets du
    // clavier Android soient complètement stabilisés (≈ 300 ms) avant de
    // scroller — évite un scroll à la mauvaise position.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureVisibleTimer?.cancel();
      _ensureVisibleTimer = Timer(const Duration(milliseconds: 300), () {
        if (!mounted) {
          return;
        }
        // Liste déjà ouverte (récents) : le champ et toute la liste.
        if (widget.revealSuggestions && _suggestionsVisible) {
          _reveal();
          return;
        }
        Scrollable.maybeOf(context)?.position.ensureVisible(
          context.findRenderObject()!,
          alignment: 0.1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      });
    });
  }

  /// Perte de focus ou validation clavier : le texte tapé doit correspondre à
  /// une ville, sinon le champ ment (FLUTTER-F0).
  void _resolveTypedText() {
    final text = _controller.text;
    if (text.trim().isEmpty || _textConfirmed) {
      _resolvePending = false;
      return;
    }
    final match = _exactMatch(text, context.read<CitySearchBloc>().state);
    if (match != null) {
      _resolvePending = false;
      _onCitySelected(match);
      return;
    }
    if (widget.allowFreeText && !widget.requireSelection) {
      _commitFreeText(text);
      return;
    }
    if (_awaitingResults) {
      _resolvePending = true;
      return;
    }
    _rejectTypedText();
  }

  /// Ville libre : le texte tapé part au parent tel quel (nettoyé), sans
  /// attendre les suggestions.
  void _commitFreeText(String text) {
    final name = text.trim();
    _resolvePending = false;
    _confirmedText = name;
    _freeCommitted = true;
    widget.onSelected(
      CityModel(name: name, countryCode: '', countryName: '', lat: 0, lng: 0),
    );
  }

  /// Aucun résultat ne correspond : en mode [requireSelection], on vide le
  /// champ et on explique pourquoi. Sinon le texte reste, comme avant.
  void _rejectTypedText() {
    _resolvePending = false;
    if (!widget.requireSelection) return;
    // Une erreur réseau n'est pas la faute de la saisie : on garde le texte,
    // le parent signale déjà la ville manquante.
    if (context.read<CitySearchBloc>().state is CitySearchError) return;
    _controller.clear();
    setState(() {});
    context.read<CitySearchBloc>().add(const CitySearchCleared());
    _setSelectionError(context.l10n.cityChooseFromList);
    widget.onCleared?.call();
  }

  void _onSearchState(BuildContext context, CitySearchState state) {
    if (state is CitySearchLoading) return;
    _awaitingResults = false;
    final match = _exactMatch(_controller.text, state);
    if (_resolvePending) {
      if (match != null) {
        _resolvePending = false;
        _onCitySelected(match);
      } else {
        _rejectTypedText();
      }
      return;
    }
    // Champ encore en saisie : une correspondance exacte remonte au parent
    // sans fermer la liste (l'utilisateur peut toujours choisir une autre
    // suggestion homonyme) — « Continuer » se débloque sans tap obligatoire.
    if (match != null && (!_textConfirmed || _freeCommitted)) {
      _confirmedText = match.name;
      _freeCommitted = false;
      widget.onSelected(match);
    }
  }

  @override
  void dispose() {
    _ensureVisibleTimer?.cancel();
    _revealTimer?.cancel();
    _listCap.dispose();
    _selectionError.dispose();
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onCitySelected(CityModel city) {
    _controller.text = city.name;
    _confirmedText = city.name;
    _freeCommitted = false;
    _resolvePending = false;
    _awaitingResults = false;
    _setSelectionError(null);
    // setState explicite : le rebuild ne peut pas dépendre du seul `unfocus()`
    // ci-dessous, qui ne notifie rien si le champ n'avait pas le focus (tap
    // direct sur un récent, sélection programmée).
    setState(() => _suppressSuggestions = true);
    _focusNode.unfocus();
    context.read<CitySearchBloc>().add(const CitySearchCleared());
    final role = widget.recentRole;
    if (role != null) {
      unawaited(getIt<RecentCityStore>().add(role, city));
    }
    widget.onSelected(city);
  }

  /// Construit le widget label (avec astérisque rouge si [requiredLabel]).
  ///
  /// Délègue à [buildRequiredLabel] (design system partagé).
  Widget? _buildLabel(BuildContext context) => buildRequiredLabel(
    context,
    widget.label,
    isRequired: widget.requiredLabel,
  );

  Widget? _buildClearButton(BuildContext context, ColorScheme cs) =>
      _controller.text.isNotEmpty
      ? IconButton(
          tooltip: context.l10n.cityClearCity,
          icon: DonyIcon('x', size: 18, color: cs.onSurfaceVariant),
          onPressed: () {
            _controller.clear();
            _confirmedText = null;
            _freeCommitted = false;
            _setSelectionError(null);
            _suppressSuggestions = false;
            setState(() {});
            context.read<CitySearchBloc>().add(const CitySearchCleared());
            // Le champ visuellement vide DOIT vider le filtre côté parent,
            // sinon l'écran ment sur ce qui est appliqué.
            widget.onCleared?.call();
          },
        )
      : null;

  void _onChanged(String value) {
    // Toute frappe rouvre le jeu : l'utilisateur cherche une autre ville.
    _suppressSuggestions = false;
    _setSelectionError(null);
    _freeCommitted = false;
    _awaitingResults = value.trim().length >= 2;
    setState(() {});
    context.read<CitySearchBloc>().add(CitySearchQueryChanged(value));
    if (value.isEmpty) {
      _confirmedText = null;
      widget.onCleared?.call();
      return;
    }
    // Le texte s'écarte de la ville détenue par le parent : elle n'est plus
    // la bonne, le parent doit l'oublier (sinon « Abidjan-S » affiché,
    // Abidjan envoyé).
    final confirmed = _confirmedText;
    if (confirmed != null && !_sameCity(confirmed, value)) {
      _confirmedText = null;
      widget.onCleared?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (widget.revealSuggestions) {
      // Le clavier s'ouvre ou change de hauteur pendant que la liste est
      // ouverte : la place a changé, on redéfile.
      final inset = MediaQuery.viewInsetsOf(context).bottom;
      if (inset != _lastInset) {
        _lastInset = inset;
        if (_suggestionsVisible) _scheduleReveal();
      }
    }
    return BlocListener<CitySearchBloc, CitySearchState>(
      listener: _onSearchState,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyedSubtree(
            key: _fieldBoxKey,
            child: widget.variant == CityFieldVariant.connected
                ? _buildConnectedField(context, cs)
                : ValueListenableBuilder<String?>(
                    valueListenable: _selectionError,
                    builder: (context, selectionError, _) =>
                        _buildOutlinedField(context, cs, selectionError),
                  ),
          ),
          // ── Suggestions — dans le flux scrollable (jamais en Overlay) ─────
          // Les suggestions poussent le contenu vers le bas : pas de masquage
          // par le bouton sticky "Continuer".
          _buildSuggestions(context),
        ],
      ),
    );
  }

  /// Rendu historique : bordure Material + label flottant sur la bordure.
  Widget _buildOutlinedField(
    BuildContext context,
    ColorScheme cs,
    String? selectionError,
  ) {
    final labelWidget = _buildLabel(context);
    // Pas de ClipRRect/Container ici : le thème (InputDecorationTheme)
    // fournit déjà `filled` + OutlineInputBorder arrondi. Un ClipRRect
    // coupait la moitié haute du label flottant (centré sur la bordure
    // supérieure) → label illisible au focus. On laisse le décor au thème.
    return TextField(
      key: widget.fieldKey,
      controller: _controller,
      focusNode: _focusNode,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(fontSize: 15, color: cs.onSurface),
      decoration: InputDecoration(
        // Si requiredLabel, label widget (RichText) ; sinon labelText.
        label: labelWidget,
        labelText: labelWidget == null ? widget.label : null,
        errorText: widget.errorText ?? selectionError,
        prefixIcon: widget.prefixIcon,
        suffixIcon: _buildClearButton(context, cs),
      ),
      onChanged: _onChanged,
      onSubmitted: (_) => _resolveTypedText(),
    );
  }

  /// Rendu « connecté » : sans bordure propre, label statique toujours
  /// visible au-dessus d'une valeur en gros/gras — pensé pour être posé dans
  /// la carte « billet » partagée `CityCorridorFields` (style compagnie
  /// aérienne : rangée départ/arrivée, drapeau en [valueSuffix]).
  ///
  /// N'affiche pas [errorText] : dans cette variante le message est rendu par
  /// le parent, **sous** la carte. L'afficher ici allongerait la rangée en
  /// erreur, et les deux rangées doivent rester de hauteur égale (voir
  /// [_connectedValueHeight]).
  Widget _buildConnectedField(BuildContext context, ColorScheme cs) {
    final tt = Theme.of(context).textTheme;
    final labelStyle = tt.labelSmall?.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
    );
    final label = widget.label;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildRequiredLabel(
              context,
              label,
              isRequired: widget.requiredLabel,
              style: labelStyle,
            ) ??
            Text(label, style: labelStyle),
        // Hauteur figée : un champ rempli embarque le drapeau et le bouton
        // « x », un champ vide seulement du texte — sans ça la rangée remplie
        // est ~18 dp plus haute et la couture entre départ et arrivée n'est
        // plus au centre vertical de la carte, où `CityCorridorFields` pose
        // son bouton d'interversion. Mise à l'échelle avec la taille de texte
        // choisie par l'utilisateur (réglages d'accessibilité), sinon la
        // valeur est rognée dès les grands crans.
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(_connectedValueHeight),
          child: TextField(
            key: widget.fieldKey,
            controller: _controller,
            focusNode: _focusNode,
            style: tt.headlineMedium?.copyWith(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: cs.onSurface,
            ),
            decoration: InputDecoration(
              isDense: true,
              isCollapsed: true,
              // Le thème global pose `filled: true` : sans ce false, le champ
              // peint son propre rectangle de fond par-dessus la rangée du
              // billet — visible comme une « boîte dans la boîte ».
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.only(top: 3),
              hintText: context.l10n.cityChooseCity,
              hintStyle: tt.headlineMedium?.copyWith(
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
              suffix: widget.valueSuffix,
              suffixIcon: _buildClearButton(context, cs),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
              ),
            ),
            onChanged: _onChanged,
            onSubmitted: (_) => _resolveTypedText(),
          ),
        ),
      ],
    );
  }

  /// Nouvelle liste à l'écran : défilement une fois (pas à chaque
  /// reconstruction).
  void _revealOnce(Object shown) {
    if (identical(shown, _revealedFor)) return;
    _revealedFor = shown;
    _scheduleReveal();
  }

  /// Avant toute frappe, le focus seul affiche l'historique récent (si
  /// fourni) : c'est ce qui évite l'aller-retour réseau pour un trajet
  /// fréquent. Dès qu'une lettre est tapée, `_controller.text` n'est plus vide
  /// et on repasse sur les résultats serveur du [CitySearchBloc].
  Widget _buildSuggestions(BuildContext context) {
    if (_suppressSuggestions) {
      _notifySuggestions(false);
      return const SizedBox.shrink();
    }
    final role = widget.recentRole;
    // Le rôle et le focus se testent avant de lire le magasin : hors focus ou
    // dès la première lettre tapée, la liste des récents n'est jamais affichée
    // et la décoder à chaque build serait du travail jeté.
    final recents =
        role != null && _focusNode.hasFocus && _controller.text.isEmpty
        ? getIt<RecentCityStore>().read(role)
        : const <CityModel>[];
    if (recents.isNotEmpty) {
      _notifySuggestions(true);
      _revealOnce('recents');
      return ValueListenableBuilder<double?>(
        valueListenable: _listCap,
        builder: (context, cap, _) => _RecentCityList(
          cities: recents,
          onTap: _onCitySelected,
          maxHeight: cap,
        ),
      );
    }
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<CitySearchBloc, CitySearchState>(
      builder: (ctx, state) {
        final Widget? suggestions = switch (state) {
          CitySearchLoading() => Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
            child: LinearProgressIndicator(color: cs.primary),
          ),
          CitySearchLoaded(:final cities) when cities.isNotEmpty =>
            ValueListenableBuilder<double?>(
              valueListenable: _listCap,
              builder: (context, cap, _) => _ResultList(
                cities: cities,
                onTap: _onCitySelected,
                maxHeight: cap ?? _ResultList.defaultMaxHeight,
              ),
            ),
          _ => null,
        };
        // Visibilité dérivée du rendu, pas ré-affirmée à chaque branche : une
        // branche ajoutée plus tard ne peut pas oublier de la mettre à jour.
        _notifySuggestions(suggestions != null);
        if (state is CitySearchLoaded && suggestions != null) {
          _revealOnce(state);
        }
        return suggestions ?? const SizedBox.shrink();
      },
    );
  }
}

/// Coque commune aux deux listes de suggestions (récents et résultats
/// serveur) : elles doivent rester visuellement indiscernables, une seule
/// décoration garantit qu'un ajustement les touche toutes les deux.
class _SuggestionPanel extends StatelessWidget {
  const _SuggestionPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: DonySpacing.xs),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        border: Border.all(color: cs.outline),
        boxShadow: [
          BoxShadow(
            color: cs.shadow,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Ligne « ville + pays » d'une liste de suggestions. Seule l'icône de tête
/// distingue un récent (horloge) d'un résultat serveur (repère).
class _CitySuggestionTile extends StatelessWidget {
  const _CitySuggestionTile({
    required this.city,
    required this.leading,
    required this.onTap,
  });

  final CityModel city;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        dense: true,
        leading: leading,
        title: Text(
          city.name,
          style: tt.bodyMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
        subtitle: Text(
          city.countryName,
          style: tt.bodyMedium?.copyWith(
            fontSize: 12,
            color: cs.onSurfaceVariant,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _RecentCityList extends StatelessWidget {
  const _RecentCityList({
    required this.cities,
    required this.onTap,
    this.maxHeight,
  });

  final List<CityModel> cities;
  final void Function(CityModel) onTap;

  /// Hauteur max quand le clavier laisse peu de place (`revealSuggestions`) :
  /// la liste défile alors en interne. `null` : toute la liste.
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final Widget list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.md,
            DonySpacing.sm,
            DonySpacing.md,
            DonySpacing.xs,
          ),
          child: Text(
            context.l10n.cityRecentSection,
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        for (final city in cities)
          _CitySuggestionTile(
            city: city,
            leading: DonyIcon('history', size: 18, color: cs.onSurfaceVariant),
            onTap: () => onTap(city),
          ),
      ],
    );
    final cap = maxHeight;
    return _SuggestionPanel(
      child: cap == null
          ? list
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: cap),
              child: SingleChildScrollView(child: list),
            ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.05);
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList({
    required this.cities,
    required this.onTap,
    this.maxHeight = defaultMaxHeight,
  });

  final List<CityModel> cities;
  final void Function(CityModel) onTap;

  /// Hauteur max visible : ~4 suggestions. Au-delà la liste scrolle en interne.
  static const double defaultMaxHeight = 224.0;

  /// Hauteur max de cette liste : [defaultMaxHeight], ou moins quand le
  /// clavier laisse moins de place (`revealSuggestions`).
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _SuggestionPanel(
      // ConstrainedBox borne la hauteur à ~4 items — au-delà la liste scrolle.
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: cities.length,
          separatorBuilder: (_, _) => Divider(height: 1, color: cs.outline),
          itemBuilder: (ctx, i) {
            final city = cities[i];
            return _CitySuggestionTile(
              city: city,
              leading: Icon(DonyIcons.mapPin, color: cs.primary, size: 20),
              onTap: () => onTap(city),
            ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.05);
          },
        ),
      ),
    );
  }
}
