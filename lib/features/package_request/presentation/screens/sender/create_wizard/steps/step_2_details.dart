import 'dart:async';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/core/widgets/money_keyword_warning.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_field_mark.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/content_categories/presentation/content_category_selector.dart';
import 'package:dony/features/package_request/bloc/package_request_form_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_form_event.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/package_request_limits.dart';
import 'package:dony/features/package_request/presentation/package_request_labels.dart';
import 'package:dony/features/package_request/presentation/screens/sender/create_wizard/widgets/package_request_photo_section.dart';
import 'package:dony/features/package_request/presentation/screens/sender/create_wizard/wizard_currency.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Étape 2 / 3 — Détails du colis.
///
/// Layout : photos (CTA proéminent) · poids (big input) · valeur estimée du
/// colis (carte douane au-delà de 500 €) · catégories MULTIPLES (combobox
/// catalogue + « Autre » avec précision libre en option) · description. La
/// taille (S/M/L) n'est plus saisie manuellement : la photo suffit à la
/// montrer, elle est dérivée du poids pour les filtres de recherche existants
/// ([ParcelSize]).
class Step2Details extends StatefulWidget {
  const Step2Details({
    super.key,
    this.canContinueNotifier,
    this.fallbackCurrency,
  });

  /// Piloté par l'étape, lu par le bouton « Continuer » de la coque.
  final ValueNotifier<bool>? canContinueNotifier;

  /// Devise de repli de la valeur du colis quand la demande n'en a pas
  /// encore (devise active figée par l'écran), cf. [resolveWizardCurrency].
  final SupportedCurrency? fallbackCurrency;

  @override
  State<Step2Details> createState() => Step2DetailsState();
}

class Step2DetailsState extends State<Step2Details> {
  final _formKey = GlobalKey<FormState>();
  final _weightCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  /// Libellé catalogue de la catégorie « autre », affiché dans le combo et
  /// intercepté à la sélection pour proposer une précision libre.
  static const _kAutreLabel = 'Autre';

  /// Catégories prédéfinies cochées (libellés).
  final Set<String> _selectedCats = {};

  /// Catégories libres ajoutées par l'utilisateur (ordonnées).
  final List<String> _customCats = [];

  /// Motif d'erreur si aucune catégorie n'est choisie (ou si la limite de
  /// sélection est atteinte). Un indicateur, pas un texte déjà traduit : le
  /// message ne serait plus à jour si la langue change pendant que l'état
  /// reste affiché.
  _CategoryError? _catError;

  /// Les messages rouges n'apparaissent qu'après une première interaction.
  bool _touched = false;

  /// Mêmes bornes que le validateur du champ. Le gate se contentait de
  /// `v > 0` : « Continuer » s'activait sur 0,2 kg puis refusait la saisie.
  bool get _isWeightValid => PackageRequestLimits.isWeightValid(
    double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')),
  );

  bool get _isComplete =>
      _isWeightValid && _allCategories.isNotEmpty && _isValueComplete;

  // ── Valeur du colis et carte douane (yadony-back #810) ──────────────────────
  /// Valeur estimée saisie. Possédé par ce State et disposé dans [dispose].
  final _parcelValueCtrl = TextEditingController();

  /// Valeur lue dans le champ, `null` tant qu'elle est vide ou illisible.
  final _parcelValueNotifier = ValueNotifier<double?>(null);

  /// Champ quitté (ou « Continuer » grisé touché) : « Indiquez la valeur »
  /// peut s'afficher. Jamais pendant la première frappe.
  final _parcelValueTouchedNotifier = ValueNotifier<bool>(false);

  /// Case de la carte douane, affichée seulement au-delà de 500 €.
  final _customsAcceptedNotifier = ValueNotifier<bool>(false);

  /// Case en rouge, après un appui sur « Continuer » grisé.
  final _customsErrorNotifier = ValueNotifier<bool>(false);

  /// Dernier « grande valeur » vu, pour décocher la case quand il bascule.
  bool _wasHighValue = false;

  /// Devise de la valeur, fixée à l'ouverture de l'étape : la sienne si elle
  /// a déjà été saisie, sinon celle de la demande. Elle ne suit pas un
  /// changement de devise du budget à l'étape 3.
  late final SupportedCurrency _valueCurrency;

  /// Contextes du champ et de la carte, pour y faire défiler.
  BuildContext? _parcelValueContext;
  BuildContext? _customsCardContext;

  /// Plus de 500 € une fois converti : carte longue et case obligatoire.
  bool get _isHighValue {
    final value = _parcelValueNotifier.value;
    return value != null && isHighValueParcel(value, _valueCurrency);
  }

  /// Accusé déjà enregistré à l'ouverture (demande publiée de grande valeur
  /// rouverte en édition) et valeur alors lue. Tant que la valeur n'a pas
  /// bougé, l'accusé reste vrai même si les taux actuels de l'app la jugent
  /// sous 500 € : le back l'a déjà jugée grande, un `false` ferait un 422.
  bool _loadedAcknowledged = false;
  double? _loadedValue;

  /// Valeur et accusé inchangés depuis le chargement de la demande signée.
  bool get _keepsLoadedAcknowledgement =>
      _loadedAcknowledged &&
      _loadedValue != null &&
      _parcelValueNotifier.value == _loadedValue;

  /// Case douane cochée sur un colis de grande valeur : ce qui part au back.
  bool get _customsAcknowledged =>
      (_isHighValue && _customsAcceptedNotifier.value) ||
      _keepsLoadedAcknowledgement;

  /// Valeur lisible et, au-delà de 500 €, case cochée.
  bool get _isValueComplete =>
      _parcelValueNotifier.value != null &&
      (!_isHighValue || _customsAcceptedNotifier.value);

  void _sync({bool markTouched = false}) {
    if (markTouched) _touched = true;
    widget.canContinueNotifier?.value = _isComplete;
    if (mounted) setState(() {});
  }

  /// Reçoit la sélection complète du combo et la répartit entre catalogue et
  /// libellés libres, comme le fait la création de trajet.
  void _onCategoriesChanged(List<String> labels) {
    final catalogLabels = _predefined.map((c) => c.label).toSet();
    if (labels.length > _kMaxCategories) {
      setState(() => _catError = _CategoryError.maxExceeded);
      return;
    }
    final autreJustAdded =
        labels.contains(_kAutreLabel) && !_allCategories.contains(_kAutreLabel);
    _selectedCats
      ..clear()
      ..addAll(labels.where(catalogLabels.contains));
    _customCats
      ..clear()
      ..addAll(labels.where((l) => !catalogLabels.contains(l)));
    _catError = _allCategories.isEmpty ? _CategoryError.required : null;
    _sync(markTouched: true);
    // « Autre » seul ne dit rien au voyageur : on propose tout de suite une
    // précision libre, sans l'imposer (bottom sheet annulable).
    if (autreJustAdded) {
      unawaited(_promptAutreDetail());
    }
  }

  /// Ouvre une saisie libre pour préciser « Autre » juste après sa sélection.
  /// Si l'expéditeur renseigne un texte, il remplace « Autre » dans la
  /// sélection (catégorie libre) ; sinon « Autre » reste tel quel.
  Future<void> _promptAutreDetail() async {
    final l10n = context.l10n;
    VoidCallback? submitFn;
    final result = await DonyBottomSheet.show<String>(
      context,
      title: l10n.requestCreateAutrePrecisionTitle,
      subtitle: l10n.requestCreateAutrePrecisionSubtitle,
      child: _AutrePrecisionField(onSubmitReady: (fn) => submitFn = fn),
      stickyBottom: DonyButton(
        label: l10n.requestCreateAutrePrecisionValidate,
        onPressed: () => submitFn?.call(),
      ),
    );
    if (!mounted || result == null || result.isEmpty) return;
    setState(() {
      _selectedCats.remove(_kAutreLabel);
      _customCats.add(result);
      _catError = null;
    });
    _sync(markTouched: true);
  }

  /// Nombre max de catégories sélectionnables. Plafond de lisibilité, pas
  /// de capacité : le DTO backend (`PackageRequestCreateRequest.contentCategory`)
  /// accepte `@Size(max=500)`, largement de quoi tenir tout le catalogue joint
  /// par `categories.join(',')`.
  static const _kMaxCategories = 5;

  /// Catégories prédéfinies (dont « Autre ») proposées dans le combo —
  /// seedées synchrone avec le catalogue embarqué, puis remplacées par le
  /// catalogue live du repository dès qu'il répond (repli hors ligne intégré).
  List<ContentCategory> _predefined = fallbackCatalog;

  @override
  void initState() {
    super.initState();
    // Pré-remplissage (édition / retour à l'étape) depuis l'état du bloc.
    final s = context.read<PackageRequestFormBloc>().state;
    if (s.weightKg != null) {
      final w = s.weightKg!;
      _weightCtrl.text = w == w.roundToDouble()
          ? w.toInt().toString()
          : w.toString();
    }
    final predefinedLabels = _predefined.map((c) => c.label).toSet();
    for (final cat in s.categories) {
      if (predefinedLabels.contains(cat)) {
        _selectedCats.add(cat);
      } else {
        _customCats.add(cat);
      }
    }
    if (s.description != null && s.description!.isNotEmpty) {
      _descriptionCtrl.text = s.description!;
    }
    _valueCurrency =
        s.parcelValueCurrency ??
        resolveWizardCurrency(s, fallback: widget.fallbackCurrency);
    if (s.parcelValue case final value?) {
      _parcelValueCtrl.text = ParcelValueField.initialText(
        value,
        _valueCurrency,
      );
      _parcelValueNotifier.value = readParcelValue(
        _parcelValueCtrl.text,
        _valueCurrency,
      );
    }
    _wasHighValue = _isHighValue;
    _loadedAcknowledged = s.customsRiskAcknowledged;
    _loadedValue = _parcelValueNotifier.value;
    // Édition d'une demande publiée signée, ou retour à l'étape : la case
    // reprend l'état du bloc, seulement si la carte est affichée.
    _customsAcceptedNotifier.value = _wasHighValue && s.customsRiskAcknowledged;
    unawaited(_loadCatalog());
    _weightCtrl.addListener(_onWeightChanged);
    _parcelValueCtrl.addListener(_onParcelValueTextChanged);
    _parcelValueNotifier.addListener(_onParcelValueChanged);
    _customsAcceptedNotifier.addListener(_onCustomsAcceptedChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.canContinueNotifier?.value = _isComplete;
    });
  }

  void _onWeightChanged() => _sync();

  /// Met à jour « Continuer » sans reconstruire l'étape : la section de la
  /// valeur a son propre builder.
  void _syncGate() => widget.canContinueNotifier?.value = _isComplete;

  void _onParcelValueTextChanged() {
    _parcelValueNotifier.value = readParcelValue(
      _parcelValueCtrl.text,
      _valueCurrency,
    );
  }

  /// Franchir 500 € dans un sens ou l'autre décoche la case : une signature
  /// donnée pour un texte ne vaut pas pour l'autre.
  void _onParcelValueChanged() {
    final high = _isHighValue;
    if (high != _wasHighValue) {
      _wasHighValue = high;
      _customsErrorNotifier.value = false;
      _customsAcceptedNotifier.value = false;
    }
    _syncGate();
  }

  void _onCustomsAcceptedChanged() {
    _customsErrorNotifier.value = false;
    _syncGate();
  }

  /// Valeur absente : message sous le champ. Case non cochée au-delà de
  /// 500 € : case en rouge. [scroll] amène l'utilisateur à ce qui manque.
  void _revealValueOrAck({required bool scroll}) {
    if (_parcelValueNotifier.value == null) {
      _parcelValueTouchedNotifier.value = true;
      if (scroll) _scrollTo(_parcelValueContext, alignment: 0.5);
      return;
    }
    if (_isHighValue && !_customsAcceptedNotifier.value) {
      _customsErrorNotifier.value = true;
      // Bas de la carte en bas de l'écran : la case reste visible même quand
      // la version longue dépasse la hauteur disponible.
      if (scroll) _scrollTo(_customsCardContext, alignment: 1);
    }
  }

  /// Appui sur « Continuer » grisé (coque de l'assistant). Poids et contenu
  /// remplis : on amène à la valeur ou à la case qui manque, en rouge. Sinon
  /// rien, comme avant : le bouton grisé ne parle que de la valeur.
  void revealMissingRequirement() {
    if (!_isWeightValid || _allCategories.isEmpty) return;
    _revealValueOrAck(scroll: true);
  }

  void _scrollTo(BuildContext? target, {required double alignment}) {
    if (target == null || !target.mounted) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: alignment,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  Future<void> _loadCatalog() async {
    final categories = await getIt<IContentCategoryRepository>()
        .getCategories();
    if (!mounted) return;
    setState(() => _predefined = categories);
  }

  @override
  void dispose() {
    _weightCtrl.removeListener(_onWeightChanged);
    _parcelValueCtrl.removeListener(_onParcelValueTextChanged);
    _parcelValueNotifier.removeListener(_onParcelValueChanged);
    _customsAcceptedNotifier.removeListener(_onCustomsAcceptedChanged);
    _weightCtrl.dispose();
    _descriptionCtrl.dispose();
    _parcelValueCtrl.dispose();
    _parcelValueNotifier.dispose();
    _parcelValueTouchedNotifier.dispose();
    _customsAcceptedNotifier.dispose();
    _customsErrorNotifier.dispose();
    super.dispose();
  }

  List<String> get _allCategories => [..._selectedCats, ..._customCats];

  /// Traduit [_catError] au moment de l'affichage (jamais mis en cache dans
  /// l'état) : le message reste correct si la langue change pendant que
  /// l'erreur est visible.
  String? _catErrorText(AppLocalizations l10n) => switch (_catError) {
    null => null,
    _CategoryError.required => l10n.requestCreateCategoryRequired,
    _CategoryError.maxExceeded => l10n.requestCreateMaxCategories(
      _kMaxCategories,
    ),
  };

  /// Saisie de l'étape au format du brouillon local
  /// (`PackageRequestFormDraft`), validée ou non. Un poids illisible est
  /// laissé vide plutôt que gardé faux.
  Map<String, dynamic> get draftInput {
    final w = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    final desc = _descriptionCtrl.text.trim();
    final value = _parcelValueNotifier.value;
    return {
      'weightKg': w,
      'parcelSize': w == null ? null : _sizeFromWeight(w).wireName,
      'categories': _allCategories,
      'description': desc.isEmpty ? null : desc,
      'parcelValue': value,
      'parcelValueCurrency': value == null ? null : _valueCurrency.code,
      'customsRiskAcknowledged': _customsAcknowledged,
    };
  }

  /// Vrai si l'étape porte une saisie que le bloc n'a pas encore reçue.
  bool get hasUnsubmittedInput {
    final s = context.read<PackageRequestFormBloc>().state;
    final w = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    final desc = _descriptionCtrl.text.trim();
    final value = _parcelValueNotifier.value;
    return w != s.weightKg ||
        !listEquals(_allCategories, s.categories) ||
        (desc.isEmpty ? null : desc) != s.description ||
        value != s.parcelValue ||
        (value != null && _valueCurrency != s.parcelValueCurrency) ||
        _customsAcknowledged != s.customsRiskAcknowledged;
  }

  void submit() {
    // Backstop : « Continuer » est déjà grisé tant que l'étape est incomplète.
    final formOk = _formKey.currentState!.validate();
    final cats = _allCategories;
    if (cats.isEmpty) {
      _catError = _CategoryError.required;
    }
    final value = _parcelValueNotifier.value;
    if (!_isValueComplete) _revealValueOrAck(scroll: false);
    if (!formOk || cats.isEmpty || value == null || !_isValueComplete) {
      _sync(markTouched: true);
      return;
    }
    final w = double.parse(_weightCtrl.text.replaceAll(',', '.'));
    final desc = _descriptionCtrl.text.trim();
    context.read<PackageRequestFormBloc>().add(
      FormStep2Submitted(
        weightKg: w,
        parcelSize: _sizeFromWeight(w),
        categories: cats,
        description: desc.isEmpty ? null : desc,
        parcelValue: value,
        parcelValueCurrency: _valueCurrency,
        customsRiskAcknowledged: _customsAcknowledged,
      ),
    );
  }

  /// La taille n'est plus saisie manuellement (la photo suffit à la montrer)
  /// mais reste nécessaire au filtre « Taille » de la recherche — dérivée du
  /// poids, seul signal encore disponible à cette étape.
  ParcelSize _sizeFromWeight(double weightKg) {
    if (weightKg <= 3) return ParcelSize.small;
    if (weightKg <= 10) return ParcelSize.medium;
    return ParcelSize.large;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.md,
        DonySpacing.lg,
        DonySpacing.huge,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.requestCreateStep2Title,
              style: tt.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: DonySpacing.xs),
            Text(
              l10n.requestCreateStep2Subtitle,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: DonySpacing.lg),

            // ── Photos du colis (max 4) ────────────────────────────────────
            const PackageRequestPhotoSection(),
            const SizedBox(height: DonySpacing.base),

            // ── Poids ──────────────────────────────────────────────────────
            AiFieldMark(
              fields: const ['weightKg'],
              child: _FieldLabel(l10n.requestCreateWeightLabel),
            ),
            const SizedBox(height: DonySpacing.xs),
            _WeightInput(controller: _weightCtrl),
            Padding(
              padding: const EdgeInsets.only(top: DonySpacing.xs),
              child: Text(
                '${weightRangeLabel(context.l10n)}.',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: DonySpacing.base),

            // ── Valeur estimée et carte douane ─────────────────────────────
            // Juste après le poids. Au-delà de 500 €, la carte s'affiche sous
            // le champ pendant la frappe. Builder à part : une frappe ne
            // reconstruit pas toute l'étape.
            ListenableBuilder(
              listenable: Listenable.merge([
                _parcelValueNotifier,
                _parcelValueTouchedNotifier,
                _customsAcceptedNotifier,
                _customsErrorNotifier,
              ]),
              builder: (context, _) {
                final highValue = _isHighValue;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Builder(
                      builder: (fieldContext) {
                        _parcelValueContext = fieldContext;
                        return ParcelValueField(
                          key: const Key('request-parcel-value-section'),
                          fieldKey: const Key('request-parcel-value-field'),
                          controller: _parcelValueCtrl,
                          currency: _valueCurrency,
                          highValue: highValue,
                          showRequiredError:
                              _parcelValueTouchedNotifier.value &&
                              _parcelValueNotifier.value == null,
                          onFocusLost: () {
                            if (mounted) {
                              _parcelValueTouchedNotifier.value = true;
                            }
                          },
                        );
                      },
                    ),
                    if (highValue) ...[
                      const SizedBox(height: DonySpacing.md),
                      Builder(
                        builder: (cardContext) {
                          _customsCardContext = cardContext;
                          return CustomsNoticeCard(
                            highValue: true,
                            currency: _valueCurrency,
                            accepted: _customsAcceptedNotifier.value,
                            onChanged: (v) =>
                                _customsAcceptedNotifier.value = v,
                            showError: _customsErrorNotifier.value,
                          );
                        },
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: DonySpacing.base),

            // ── Contenu ────────────────────────────────────────────────────
            // Autocomplétion plutôt que liste dépliée : les onze catégories
            // occupaient ~900 px et repoussaient la description hors écran.
            // Même composant que la création de trajet. « Autre » fait partie
            // du catalogue : sa sélection déclenche une précision libre.
            AiFieldMark(
              fields: const ['categories'],
              child: _FieldLabel(l10n.requestCreateContentLabel),
            ),
            const SizedBox(height: DonySpacing.xs),
            Text(
              l10n.requestCreateContentHint,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.sm),
            ContentCategoryComboBox(
              keyPrefix: 'package-content',
              catalog: _predefined,
              selected: _allCategories,
              onChanged: _onCategoriesChanged,
            ),
            DonyFieldError(
              message: _touched ? _catErrorText(l10n) : null,
              textKey: const Key('categories-error'),
            ),
            const SizedBox(height: DonySpacing.base),

            // ── Description (optionnel) ────────────────────────────────────
            _FieldLabel(l10n.requestCreateDescriptionLabel),
            const SizedBox(height: DonySpacing.xs),
            _DescriptionInput(controller: _descriptionCtrl),
            // Non bloquant : rappel des CGU si la description évoque de
            // l'argent (le back signale la demande à la modération).
            MoneyKeywordWarning(controller: _descriptionCtrl),
          ],
        ),
      ),
    );
  }
}

// ─── Atoms ──────────────────────────────────────────────────────────────────

/// Champ de précision libre du bottom sheet « Autre ». Le controller est
/// possédé par ce widget (pas par l'appelant) : le dispose intervient au
/// démontage réel, après l'animation de fermeture du sheet — un dispose
/// manuel juste après le pop plante l'EditableText encore en transition.
class _AutrePrecisionField extends StatefulWidget {
  const _AutrePrecisionField({required this.onSubmitReady});
  final void Function(VoidCallback) onSubmitReady;

  @override
  State<_AutrePrecisionField> createState() => _AutrePrecisionFieldState();
}

class _AutrePrecisionFieldState extends State<_AutrePrecisionField> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.onSubmitReady(_submit);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context, rootNavigator: true).pop(_ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return DonyTextField(
      key: const Key('autre-detail-input'),
      controller: _ctrl,
      hint: context.l10n.requestCreateAutrePrecisionHint,
      autofocus: true,
    );
  }
}

class _DescriptionInput extends StatelessWidget {
  const _DescriptionInput({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyReplayMask(
      child: TextFormField(
        key: const Key('description-input'),
        controller: controller,
        scrollPadding: kDonyKeyboardScrollPadding,
        maxLines: 4,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: context.l10n.requestCreateDescriptionHint,
          filled: true,
          fillColor: cs.surface,
          alignLabelWithHint: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.md,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(DonyRadius.field),
            borderSide: BorderSide(color: cs.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(DonyRadius.field),
            borderSide: BorderSide(color: cs.primary, width: 2),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: cs.onSurface,
        fontSize: 14,
      ),
    );
  }
}

class _WeightInput extends StatelessWidget {
  const _WeightInput({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return DonyReplayMask(
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
        scrollPadding: kDonyKeyboardScrollPadding,
        style: tt.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: 26,
          color: cs.onSurface,
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: cs.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.md + 4,
          ),
          suffixText: 'kg',
          suffixStyle: tt.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: cs.onSurfaceVariant,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(DonyRadius.field),
            borderSide: BorderSide(color: cs.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(DonyRadius.field),
            borderSide: BorderSide(color: cs.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(DonyRadius.field),
            borderSide: const BorderSide(color: DonyColors.error, width: 1.5),
          ),
        ),
        validator: (v) {
          final d = double.tryParse(v?.replaceAll(',', '.') ?? '');
          if (d == null) return context.l10n.requestCreateWeightInvalid;
          if (!PackageRequestLimits.isWeightValid(d)) {
            return weightRangeLabel(context.l10n);
          }
          return null;
        },
      ),
    );
  }
}

/// Motif de l'erreur de sélection des catégories — traduit uniquement dans
/// `build()`, jamais stocké déjà traduit dans l'état.
enum _CategoryError {
  /// Aucune catégorie sélectionnée.
  required,

  /// Plus de [Step2DetailsState._kMaxCategories] catégories sélectionnées.
  maxExceeded,
}
