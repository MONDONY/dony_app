import 'dart:async';

import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/commission_calculator.dart';
import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/pricing/pricing_labels.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/core/widgets/money_keyword_warning.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/cancellation/presentation/widgets/cancellation_fee_scale_notice.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/content_categories/presentation/content_category_selector.dart';
import 'package:dony/features/kyc/data/kyc_recheck.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/confirm_bid_payment.dart';
import 'package:dony/features/matching/data/grid_item_declaration_matcher.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/photo_section.dart';
import 'package:dony/features/matching/presentation/widgets/custom_items_section.dart';
import 'package:dony/features/matching/presentation/widgets/grid_item_selection_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/reimbursement_info_banner.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/bloc/payment_sheet_bloc.dart';
import 'package:dony/features/payments/presentation/payment_auth.dart';
import 'package:dony/features/payments/presentation/widgets/dony_payment_sheet.dart';
import 'package:dony/features/payments/presentation/widgets/payment_method_names.dart';
import 'package:dony/features/publish_gate/bloc/publish_kyc_gate_cubit.dart';
import 'package:dony/features/publish_gate/presentation/publish_kyc_gate_sheet.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// ── Multi-step helpers ─────────────────────────────────────────────────────────

enum _FormStep { form, paymentPicker }

class _BtnConfig {
  const _BtnConfig({
    required this.label,
    required this.iconAsset,
    this.onPressed,
    this.hint,
    this.feeNotice = false,
    this.onDisabledTap,
  });
  final String label;
  final String iconAsset;
  final VoidCallback? onPressed;

  /// Appui sur le bouton grisé, quand il ne manque que la valeur du colis ou
  /// la case de la carte douane : on y amène l'utilisateur au lieu de ne rien
  /// faire.
  final VoidCallback? onDisabledTap;

  /// Explication affichée au-dessus du bouton quand il est désactivé pour
  /// une raison que l'utilisateur ne devinerait pas (poids manquant).
  final String? hint;

  /// Ligne « des frais d'annulation peuvent s'appliquer » au-dessus du
  /// bouton : paiement en ligne (carte, mobile money) d'un colis qui se
  /// crée ici, jamais en espèces ni en négociation.
  final bool feeNotice;
}

/// Pas de saisie du poids : un téléphone (environ 300 g) se déclare 0,5 kg
/// au lieu d'un kilo entier (Sentry FLUTTER-7Q). Le back accepte les
/// décimales (`DECIMAL(5,2)`, strictement positif).
const double _kWeightStep = 0.5;

/// Arrondit au pas de [_kWeightStep] : le slider discrétisé et les additions
/// successives du stepper produisent sinon des restes binaires (1,5000000002).
double _snapWeight(double kg) => (kg / _kWeightStep).round() * _kWeightStep;

/// Lit un poids saisi au clavier, virgule ou point comme séparateur.
double? _parseWeight(String raw) =>
    double.tryParse(raw.trim().replaceAll(',', '.'));

/// Saisie décimale du poids : chiffres, un seul séparateur (virgule ou
/// point) et deux décimales au plus, comme la colonne `DECIMAL(5,2)` du back.
class _WeightInputFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d{0,3}([.,]\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _pattern.hasMatch(newValue.text) ? newValue : oldValue;
}

class _CollectedFormData {
  const _CollectedFormData({
    required this.weightKg,
    required this.description,
    required this.contentCategory,
    required this.recipientName,
    required this.recipientPhone,
    this.recipientUsername,
    this.gridItems,
    this.promoCode,
    this.photoKeys,
    required this.parcelValue,
    required this.customsRiskAcknowledged,
  });
  final double weightKg;
  final String description;
  final String contentCategory;
  final String? recipientName;
  final String? recipientPhone;

  /// Identifiant Yadony du destinataire : part à la place du nom et du numéro.
  final String? recipientUsername;
  final List<Map<String, dynamic>>? gridItems;
  final String? promoCode;
  final List<String>? photoKeys;

  /// Valeur estimée, dans la devise de l'annonce.
  final double parcelValue;

  /// Version longue de la carte douane signée (colis de plus de 500 €).
  final bool customsRiskAcknowledged;
}

// ── Public API ─────────────────────────────────────────────────────────────────

/// Arguments de la route `/bids/new`.
///
/// Le mode négociation double la route plutôt que de la dupliquer : c'est le
/// même formulaire, avec en plus les articles hors grille et le prix proposé.
class CreateBidArgs {
  const CreateBidArgs({required this.announcement, this.negotiation = false});

  final AnnouncementModel announcement;
  final bool negotiation;
}

class CreateBidBottomSheet {
  static Future<void> show(
    BuildContext context, {
    required AnnouncementModel announcement,
    bool negotiation = false,
  }) => context.push<void>(
    '/bids/new',
    extra: CreateBidArgs(announcement: announcement, negotiation: negotiation),
  );
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class CreateBidScreen extends StatefulWidget {
  const CreateBidScreen({
    super.key,
    required this.announcement,
    this.negotiation = false,
  });

  final AnnouncementModel announcement;

  /// L'expéditeur propose son prix au lieu de payer le tarif affiché.
  /// Le trajet doit être `negotiable`, le backend en reste l'arbitre.
  final bool negotiation;

  @override
  State<CreateBidScreen> createState() => _CreateBidScreenState();
}

class _CreateBidScreenState extends State<CreateBidScreen> {
  // ── BLoCs (créés ici, fermés dans dispose) ──────────────────────────────────
  late final ValueNotifier<_BtnConfig?> _btnConfigNotifier;
  late final BidBloc _bidBloc;
  late final PaymentBloc _paymentBloc;
  late final BidPhotosCubit _photosCubit;

  /// Nul hors mode négociation : les écrans à prix ferme n'ont pas à exiger
  /// ce BLoC de leurs appelants (ni de leurs tests).
  late final BidNegotiationBloc? _negotiationBloc;

  // ── Envoi en cours et vérification d'identité ──────────────────────────────
  /// Envoi lancé par le bouton final (relecture de l'identité, création de la
  /// demande, préparation du paiement) : le bouton affiche un chargement et
  /// ne répond plus, pour ne jamais créer deux demandes (appuis répétés vus
  /// dans les replays).
  final _submittingNotifier = ValueNotifier<bool>(false);

  /// Feuille « Dernière étape : vérifiez votre identité », créée au premier
  /// envoi arrêté par la vérification.
  PublishKycGateCubit? _kycGate;

  /// Envoi arrêté par la vérification, repris à son retour.
  VoidCallback? _pendingSend;

  /// Dernier envoi tenté : rejoué après un 403 `contact-kyc-required`.
  VoidCallback? _lastSend;

  /// Le serveur a confirmé l'identité vérifiée pendant cet écran.
  bool _identityConfirmed = false;

  // ── Mode négociation ────────────────────────────────────────────────────────
  /// Articles que le voyageur n'a pas tarifés, chiffrés par l'expéditeur.
  final _customItemsNotifier = ValueNotifier<List<BidCustomItemDraft>>([]);

  /// Prix global proposé. Pré-rempli avec la suggestion, puis libre.
  final _proposalCtrl = TextEditingController();

  /// Dernière suggestion écrite dans le champ. Sert à distinguer un champ
  /// resté au montant suggéré (à resynchroniser) d'une saisie de l'expéditeur
  /// (à ne jamais écraser).
  String _lastWrittenSuggestion = '';

  // ── Payment method availability ─────────────────────────────────────────────
  // Le mobile money direct est de retour comme moyen de paiement d'un bid,
  // porté par le nouveau rail pawaPay (BidPaymentMethod.mobileMoney, valeur
  // API MOBILE_MONEY) — distinct des anciens WAVE/ORANGE_MONEY, qui restent
  // retirés (backend : 422 mobile-money-bid-payment-retired).
  late final bool _isCashAvailable;
  // Trajets cash-only (publiés sans Stripe Connect) : la chip Stripe doit
  // disparaître et le mode par défaut doit basculer sur cash.
  late final bool _isStripeAvailable;
  // Mobile money (Orange Money, Wave, MTN…) via pawaPay — proposé dès que
  // l'annonce l'accepte (le backend restreint déjà pawaPay aux annonces
  // XOF/XAF à la création, rien à revérifier côté app).
  late final bool _isMobileMoneyAvailable;

  // ── Form step fields ────────────────────────────────────────────────────────
  final _descCtrl = TextEditingController();
  final _recipientNameCtrl = TextEditingController();
  final _recipientPhoneCtrl = TextEditingController();

  /// Erreur de format du numéro du destinataire, affichée après la perte de
  /// focus (jamais pendant la frappe).
  final _recipientPhoneErrorNotifier = ValueNotifier<bool>(false);
  final _recipientSection = RecipientSectionController();
  late final ValueNotifier<double> _weightNotifier;
  final _categoriesNotifier = ValueNotifier<Set<String>>({});
  // Seedé synchrone avec le catalogue embarqué (fallbackCatalog) — jamais
  // vide au premier frame — puis remplacé par le catalogue live du
  // repository dès qu'il répond (avec repli automatique hors ligne, voir
  // ContentCategoryRepository.getCategories()). Catégories complètes (emoji
  // inclus) pour alimenter le combobox de contenu.
  final _catalogNotifier = ValueNotifier<List<ContentCategory>>(
    fallbackCatalog,
  );
  final _disclaimerNotifier = ValueNotifier<bool>(false);
  final _gridQuantitiesNotifier = ValueNotifier<Map<String, int>>({});

  /// Articles de grille proposés puis écartés par « Mon colis n'en contient
  /// pas » : ils ne sont plus proposés (cf. [_gridSuggestions]).
  final _dismissedSuggestionsNotifier = ValueNotifier<Set<String>>({});

  // ── Valeur du colis et carte douane (yadony-back #810) ──────────────────────
  /// Valeur estimée saisie, dans la devise du trajet. Possédé par ce State et
  /// disposé dans [dispose], jamais ailleurs.
  final _parcelValueCtrl = TextEditingController();

  /// Valeur lue dans le champ, `null` tant qu'elle est vide ou illisible.
  final _parcelValueNotifier = ValueNotifier<double?>(null);

  /// Champ quitté (ou bouton grisé touché) : « Indiquez la valeur » peut
  /// s'afficher. Jamais pendant la première frappe.
  final _parcelValueTouchedNotifier = ValueNotifier<bool>(false);

  /// Case de la carte douane en rouge, après un appui sur le bouton grisé.
  final _customsErrorNotifier = ValueNotifier<bool>(false);

  /// Dernier « grande valeur » vu, pour décocher la case quand il bascule.
  bool _wasHighValue = false;

  /// Contextes du champ et de la carte, pour y faire défiler. Pas de
  /// `GlobalKey` : l'AnimatedSwitcher garde un instant l'ancien formulaire à
  /// côté du nouveau au retour de l'étape paiement.
  BuildContext? _parcelValueContext;
  BuildContext? _customsCardContext;

  SupportedCurrency get _currency =>
      SupportedCurrency.fromCodeOrDefault(widget.announcement.currency);

  /// Plus de 500 € une fois converti : carte longue, case dédiée.
  bool get _isHighValue {
    final value = _parcelValueNotifier.value;
    return value != null && isHighValueParcel(value, _currency);
  }

  /// Accusé de lecture à envoyer : la signature longue n'est enregistrée que
  /// si la carte longue était celle montrée à la dernière édition de la valeur
  /// ([_wasHighValue]). Un taux qui bouge ensuite ne transforme jamais une
  /// signature de carte courte en signature longue.
  bool get _customsRiskAcknowledged =>
      _wasHighValue && _disclaimerNotifier.value;

  // ── Garde-fou de sortie ─────────────────────────────────────────────────────
  /// Signature du formulaire à l'ouverture. Nulle tant que les post-frames
  /// d'initialisation n'ont pas été purgés (cf. `_captureInitialSignature`).
  String? _initialSignature;

  /// Évite d'empiler deux dialogues si le retour système est répété.
  bool _confirmingExit = false;

  /// État saisissable de l'offre. Exclut la mécanique interne (étape courante,
  /// devis calculé, catalogue chargé en asynchrone).
  String get _formSignature => [
    _descCtrl.text,
    _recipientNameCtrl.text,
    _recipientPhoneCtrl.text,
    _recipientSection.username ?? '',
    _promoCtrl.text,
    _weightNotifier.value,
    (_categoriesNotifier.value.toList()..sort()).join(','),
    _disclaimerNotifier.value,
    _parcelValueCtrl.text,
    (_gridQuantitiesNotifier.value.entries
            .map((e) => '${e.key}:${e.value}')
            .toList()
          ..sort())
        .join(','),
    _methodNotifier.value,
    _photosCubit.state.length,
  ].join('|');

  // ── Multi-step state ────────────────────────────────────────────────────────
  final _stepNotifier = ValueNotifier<_FormStep>(_FormStep.form);
  _CollectedFormData? _formData;

  // ── Code promo ──────────────────────────────────────────────────────────────
  final _promoCtrl = TextEditingController();
  final _quoteNotifier = ValueNotifier<Object?>(null);

  /// Message d'un code promo refusé, affiché sous le champ. Séparé du devis :
  /// après un refus, le devis de fond (sous grille) peut s'afficher sans
  /// effacer le message.
  final _promoErrorNotifier = ValueNotifier<String?>(null);

  /// Attente avant le devis automatique sous grille : un devis par geste
  /// posé, pas un par cran du curseur de poids.
  static const _autoQuoteDebounce = Duration(milliseconds: 400);
  Timer? _autoQuoteTimer;

  /// Code envoyé par le dernier « Appliquer », en attente du devis.
  String? _requestedPromoCode;

  /// Code accepté par le serveur (devis utilisateur reçu) : le devis de fond
  /// le reprend, pour que le total affiché reste celui qui sera prélevé.
  /// Retiré par un refus du code ou un champ vidé.
  String? _appliedPromoCode;

  // ── Picker step fields ──────────────────────────────────────────────────────
  // Initialisé dans initState : le défaut dépend de widget.announcement
  // (cash si le trajet n'accepte pas Stripe).
  late final ValueNotifier<BidPaymentMethod> _methodNotifier;

  double get _maxKg => widget.announcement.availableKg;

  /// Net voyageur. `null` seulement pour un lecteur anonyme (le backend
  /// masque le net) ; cet écran de création d'offre exige d'être connecté,
  /// donc `null` n'arrive pas en pratique, mais le type suit le modèle.
  double? get _pricePerKg => widget.announcement.pricePerKg;

  /// Grille pure (pas de prix/kg) : le contenu se déduit des articles
  /// choisis, l'expéditeur ne saisit plus de catégorie à la main. Un net
  /// absent compte comme « pas de tarif au kilo », même bucket que `0.0`.
  bool get _isGridOnly {
    final price = _pricePerKg;
    return widget.announcement.priceGridItems.isNotEmpty &&
        (price == null || price <= 0);
  }

  /// Libellés des articles de grille sélectionnés (quantité > 0), utilisés
  /// comme `contentCategory` en grille pure — remplace le combobox masqué.
  /// En proposition de prix, les articles hors grille ajoutés par
  /// l'expéditeur en font partie : il peut envoyer un contenu absent de la
  /// liste du voyageur (FLUTTER-4A).
  Set<String> get _gridDerivedCategories {
    final q = _gridQuantitiesNotifier.value;
    return {
      for (final item in widget.announcement.priceGridItems)
        if ((q[item.id] ?? 0) > 0) item.label,
      if (widget.negotiation)
        for (final item in _customItemsNotifier.value)
          if (item.label.trim().isNotEmpty)
            item.label.replaceAll(',', ' ').trim(),
    };
  }

  /// L'expéditeur n'a choisi que des articles de la grille du voyageur (pas
  /// de poids au kilo, pas d'article hors grille) : les articles disent déjà
  /// ce que contient le colis. Ni catégorie ni description ne sont alors
  /// réclamées (FLUTTER-B7).
  bool get _onlyGridSelected =>
      widget.announcement.priceGridItems.isNotEmpty &&
      _gridQuantitiesNotifier.value.values.any((q) => q > 0) &&
      _weightNotifier.value <= 0 &&
      (!widget.negotiation || _customItemsNotifier.value.isEmpty);

  /// Le contenu se déduit des articles de grille choisis.
  bool get _contentFromGrid => _isGridOnly || _onlyGridSelected;

  /// Au moins un article de la grille du voyageur est coché.
  bool get _hasGridItemsSelected =>
      _gridQuantitiesNotifier.value.values.any((q) => q > 0);

  /// Articles de la grille du voyageur qui semblent décrire un colis déclaré
  /// au kilo (un téléphone déclaré « 1 kg » alors que le voyageur facture
  /// « Téléphone » à l'article). Tant qu'il en reste, l'expéditeur doit
  /// l'ajouter ou répondre « Mon colis n'en contient pas » : sinon le
  /// voyageur découvrait l'écart à la remise, sans pouvoir corriger le prix.
  List<AnnouncementGridItemModel> get _gridSuggestions {
    if (widget.announcement.priceGridItems.isEmpty || _isGridOnly) {
      return const [];
    }
    if (_weightNotifier.value <= 0) return const [];
    return GridItemDeclarationMatcher.suggest(
      items: widget.announcement.priceGridItems,
      categories: _categoriesNotifier.value,
      description: _descCtrl.text,
      quantities: _gridQuantitiesNotifier.value,
      dismissed: _dismissedSuggestionsNotifier.value,
    );
  }

  /// Au moins une photo du colis envoyée : elle sert de preuve aux deux
  /// parties si le colis remis ne correspond pas à la déclaration.
  bool get _hasReadyPhoto => _photosCubit.readyKeys.isNotEmpty;

  void _addSuggestedItem(AnnouncementGridItemModel item) {
    final q = _gridQuantitiesNotifier.value;
    _gridQuantitiesNotifier.value = {...q, item.id: (q[item.id] ?? 0) + 1};
  }

  void _dismissSuggestedItem(AnnouncementGridItemModel item) {
    _dismissedSuggestionsNotifier.value = {
      ..._dismissedSuggestionsNotifier.value,
      item.id,
    };
  }

  /// Contenu déclaré. En mixte avec un poids, les articles de grille cochés
  /// comptent comme contenu à côté des catégories choisies : ils ne
  /// remplissaient pas « Contenu du colis » et le bouton restait grisé
  /// (FLUTTER-ET).
  String get _contentCategoryValue =>
      (_contentFromGrid
              ? _gridDerivedCategories
              : {..._categoriesNotifier.value, ..._gridDerivedCategories})
          .join(', ');

  /// Description envoyée au voyageur. Laissée vide alors que des articles de
  /// grille sont cochés (seuls, ou avec un poids en mixte), elle reprend les
  /// articles choisis (« 2 × Valise ») : le back l'exige (`@NotBlank`), et le
  /// voyageur lit ainsi ce que contient le colis.
  String get _descriptionValue {
    final typed = _descCtrl.text.trim();
    if (typed.isNotEmpty || !_hasGridItemsSelected) return typed;
    final q = _gridQuantitiesNotifier.value;
    return [
      for (final item in widget.announcement.priceGridItems)
        if ((q[item.id] ?? 0) > 0) '${q[item.id]} × ${item.label}',
    ].join(', ');
  }

  /// Catalogue proposé à l'expéditeur, sans jamais un type refusé par le
  /// voyageur : sans liste d'acceptés, tout le catalogue était proposé, refus
  /// compris, et le choix refusé s'effaçait aussitôt (Sentry FLUTTER-8C).
  List<String> get _acceptedCategories {
    final refusedLower = _refusedCategories.map((e) => e.toLowerCase()).toSet();
    final accepted = widget.announcement.acceptedContentTypes;
    final base = (accepted != null && accepted.isNotEmpty)
        ? accepted
        : _catalogNotifier.value.map((c) => c.label).toList();
    return base.where((l) => !refusedLower.contains(l.toLowerCase())).toList();
  }

  List<String> get _refusedCategories =>
      widget.announcement.refusedTypes ?? const [];

  /// Une alternative à la carte justifie l'étape « Comment veux-tu payer ? »,
  /// en offre directe comme en négociation (le back accepte le mobile money
  /// sur un fil de négociation depuis yadony-back #331).
  bool get _hasAlternativePaymentMethods =>
      _isCashAvailable || _isMobileMoneyAvailable;

  @override
  void initState() {
    super.initState();
    // Nul tant que `_syncFormButtonState` (postFrameCallback ci-dessous) n'a
    // pas tourné : `context.l10n` est interdit dans `initState`. Le repli
    // affiché entre-temps par `_StickyBottom` vient de `context.l10n`, lu
    // dans son propre `build`.
    _btnConfigNotifier = ValueNotifier<_BtnConfig?>(null);
    _bidBloc = getIt<BidBloc>();
    _paymentBloc = getIt<PaymentBloc>();
    _photosCubit = getIt<BidPhotosCubit>();
    _negotiationBloc = widget.negotiation ? getIt<BidNegotiationBloc>() : null;

    // Une annonce n'offre que les moyens que sa devise autorise (pas de carte en
    // zone CFA, pas de mobile money ailleurs) : le backend filtre à l'écriture,
    // l'app n'affiche jamais un moyen qu'une demande ne pourra pas honorer.
    final accepted = widget.announcement.acceptedPaymentMethods;
    final currency = widget.announcement.currency;
    _isCashAvailable = accepted.contains(BidPaymentMethod.cash);
    _isStripeAvailable =
        accepted.contains(BidPaymentMethod.stripe) &&
        BidPaymentMethod.stripe.isAllowedIn(currency);
    _isMobileMoneyAvailable =
        accepted.contains(BidPaymentMethod.mobileMoney) &&
        BidPaymentMethod.mobileMoney.isAllowedIn(currency);
    _methodNotifier = ValueNotifier<BidPaymentMethod>(
      _isStripeAvailable
          ? BidPaymentMethod.stripe
          : _isCashAvailable
          ? BidPaymentMethod.cash
          : BidPaymentMethod.mobileMoney,
    );

    // Toujours 0 au départ, y compris en tarification kilo pure : la
    // grille et le kilo-libre partent aussi de 0 désormais. Sur un trajet
    // sans grille (kilo pur), le CTA reste désactivé tant que le poids n'est
    // pas > 0 — cf. `_syncFormButtonState` (weightOk = hasKgPricing &&
    // weight > 0) qui ne dépend pas de cette valeur de départ.
    _weightNotifier = ValueNotifier<double>(0.0);

    _weightNotifier.addListener(_syncFormButtonState);
    _categoriesNotifier.addListener(_syncFormButtonState);
    _disclaimerNotifier.addListener(_syncFormButtonState);
    _gridQuantitiesNotifier.addListener(_syncFormButtonState);
    _customItemsNotifier.addListener(_syncFormButtonState);
    _dismissedSuggestionsNotifier.addListener(_syncFormButtonState);
    _descCtrl.addListener(_syncFormButtonState);
    _recipientPhoneCtrl.addListener(_syncFormButtonState);
    _recipientPhoneCtrl.addListener(_clearRecipientPhoneErrorIfFixed);
    _recipientSection.designatedUsername.addListener(_syncFormButtonState);
    _parcelValueCtrl.addListener(_onParcelValueTextChanged);
    _parcelValueNotifier.addListener(_onParcelValueChanged);
    _parcelValueNotifier.addListener(_syncFormButtonState);
    _disclaimerNotifier.addListener(_clearCustomsError);

    _weightNotifier.addListener(_invalidateQuote);
    _gridQuantitiesNotifier.addListener(_invalidateQuote);
    _weightNotifier.addListener(_scheduleAutoQuote);
    _gridQuantitiesNotifier.addListener(_scheduleAutoQuote);
    // Poids prérempli à l'ouverture : le devis serveur part aussi sans
    // attendre un premier changement, pour que les frais de service affichés
    // soient ceux qui seront prélevés.
    _scheduleAutoQuote();

    _stepNotifier.addListener(_onStepChanged);
    _methodNotifier.addListener(_syncPickerButtonState);

    WidgetsBinding.instance.addPostFrameCallback((_) => _syncFormButtonState());

    if (widget.negotiation) {
      _customItemsNotifier.addListener(_syncProposal);
      _weightNotifier.addListener(_syncProposal);
      _gridQuantitiesNotifier.addListener(_syncProposal);
      _quoteNotifier.addListener(_syncProposal);
      _syncProposal();
      // L'ouverture du mode est un début d'entonnoir : elle se mesure même si
      // aucune proposition n'est finalement envoyée.
      _negotiationBloc!.add(
        BidNegotiationOpenRequested(widget.announcement.id),
      );
    }

    unawaited(_loadCatalog());
    for (final l in _dirtySources) {
      l.addListener(_recomputeDirty);
    }
    _photosSub = _photosCubit.stream.listen((_) {
      _recomputeDirty();
      _syncFormButtonState();
    });
    _captureInitialSignature();
  }

  /// Prend la référence de comparaison une fois les post-frames
  /// d'initialisation passés (le premier build en enregistre lui-même), pour
  /// qu'une feuille fraîchement ouverte ne soit jamais considérée comme
  /// saisie. Aucune saisie utilisateur ne tient en deux frames.
  void _captureInitialSignature() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _initialSignature = _formSignature;
        _recomputeDirty();
      });
    });
  }

  /// Saleté observable. `PopScope.canPop` est lu au build : taper dans un
  /// champ ne provoquant aucun rebuild, sans ce notifier le garde-fou
  /// resterait figé sur sa valeur d'ouverture.
  final _isDirtyNotifier = ValueNotifier<bool>(false);

  void _recomputeDirty() {
    _isDirtyNotifier.value =
        _initialSignature != null && _formSignature != _initialSignature;
  }

  /// Tout ce que l'utilisateur peut saisir, pour brancher `_recomputeDirty`.
  List<Listenable> get _dirtySources => [
    _descCtrl,
    _recipientNameCtrl,
    _recipientPhoneCtrl,
    _recipientSection.designatedUsername,
    _promoCtrl,
    _parcelValueCtrl,
    _weightNotifier,
    _categoriesNotifier,
    _disclaimerNotifier,
    _gridQuantitiesNotifier,
    _methodNotifier,
  ];

  /// Les photos vivent dans un `Cubit`, pas un `Listenable` : on suit son flux.
  StreamSubscription<void>? _photosSub;

  /// Sortie demandée depuis l'étape formulaire (croix ou retour système).
  Future<void> _handleExitRequest() async {
    if (!_isDirtyNotifier.value) {
      if (mounted) context.pop();
      return;
    }
    if (_confirmingExit) return;
    _confirmingExit = true;
    final confirmed = await DonyDialog.confirmDiscard(context);
    _confirmingExit = false;
    if (!mounted || confirmed != true) return;
    context.pop();
  }

  Future<void> _loadCatalog() async {
    final categories = await getIt<IContentCategoryRepository>()
        .getCategories();
    if (!mounted) return;
    _catalogNotifier.value = categories;
  }

  @override
  void dispose() {
    for (final l in _dirtySources) {
      l.removeListener(_recomputeDirty);
    }
    unawaited(_photosSub?.cancel());
    if (widget.negotiation) {
      _customItemsNotifier.removeListener(_syncProposal);
      _weightNotifier.removeListener(_syncProposal);
      _gridQuantitiesNotifier.removeListener(_syncProposal);
      _quoteNotifier.removeListener(_syncProposal);
      _negotiationBloc?.close();
    }
    _customItemsNotifier.dispose();
    _submittingNotifier.dispose();
    unawaited(_kycGate?.close());
    _proposalCtrl.dispose();
    _isDirtyNotifier.dispose();
    _btnConfigNotifier.dispose();
    _bidBloc.close();
    _paymentBloc.close();
    _photosCubit.close();
    _descCtrl.dispose();
    _recipientNameCtrl.dispose();
    _recipientPhoneCtrl.removeListener(_syncFormButtonState);
    _recipientPhoneCtrl.removeListener(_clearRecipientPhoneErrorIfFixed);
    _recipientPhoneCtrl.dispose();
    _recipientPhoneErrorNotifier.dispose();
    _recipientSection.designatedUsername.removeListener(_syncFormButtonState);
    _recipientSection.dispose();
    _promoCtrl.dispose();
    _parcelValueCtrl.removeListener(_onParcelValueTextChanged);
    _parcelValueCtrl.dispose();
    _parcelValueNotifier.removeListener(_onParcelValueChanged);
    _parcelValueNotifier.removeListener(_syncFormButtonState);
    _parcelValueNotifier.dispose();
    _parcelValueTouchedNotifier.dispose();
    _disclaimerNotifier.removeListener(_clearCustomsError);
    _customsErrorNotifier.dispose();
    _weightNotifier.removeListener(_syncFormButtonState);
    _categoriesNotifier.removeListener(_syncFormButtonState);
    _disclaimerNotifier.removeListener(_syncFormButtonState);
    _gridQuantitiesNotifier.removeListener(_syncFormButtonState);
    _customItemsNotifier.removeListener(_syncFormButtonState);
    _dismissedSuggestionsNotifier.removeListener(_syncFormButtonState);
    _descCtrl.removeListener(_syncFormButtonState);
    _weightNotifier.removeListener(_invalidateQuote);
    _gridQuantitiesNotifier.removeListener(_invalidateQuote);
    _weightNotifier.removeListener(_scheduleAutoQuote);
    _gridQuantitiesNotifier.removeListener(_scheduleAutoQuote);
    _autoQuoteTimer?.cancel();
    _stepNotifier.removeListener(_onStepChanged);
    _methodNotifier.removeListener(_syncPickerButtonState);
    _quoteNotifier.dispose();
    _promoErrorNotifier.dispose();
    _weightNotifier.dispose();
    _categoriesNotifier.dispose();
    _catalogNotifier.dispose();
    _disclaimerNotifier.dispose();
    _gridQuantitiesNotifier.dispose();
    _dismissedSuggestionsNotifier.dispose();
    _stepNotifier.dispose();
    _methodNotifier.dispose();
    super.dispose();
  }

  // ── Button state sync ───────────────────────────────────────────────────────

  void _onStepChanged() {
    if (_stepNotifier.value == _FormStep.paymentPicker) {
      _syncPickerButtonState();
    } else {
      _syncFormButtonState();
    }
  }

  void _syncFormButtonState() {
    if (_stepNotifier.value != _FormStep.form) return;
    final kgPrice = widget.announcement.pricePerKg;
    final hasKgPricing = kgPrice != null && kgPrice > 0;
    final hasGridPricing = widget.announcement.priceGridItems.isNotEmpty;
    final weightOk = hasKgPricing && _weightNotifier.value > 0;
    // En proposition de prix, des articles hors grille suffisent : le
    // voyageur les chiffre dans le fil (le back les accepte seuls).
    final customOk =
        widget.negotiation && _customItemsNotifier.value.isNotEmpty;
    final gridOk =
        hasGridPricing &&
        (_gridQuantitiesNotifier.value.isNotEmpty || customOk);
    // En grille pure, le contenu se déduit des articles choisis (gridOk le
    // couvre déjà) — pas de combobox à remplir séparément.
    final categoriesOk =
        _contentFromGrid ||
        _categoriesNotifier.value.isNotEmpty ||
        _gridDerivedCategories.isNotEmpty;
    // Poids manquant sur un trajet au kilo, sans article de grille pour le
    // remplacer : le bouton reste grisé, on dit pourquoi (FLUTTER-7Q).
    final missingWeight =
        hasKgPricing &&
        !weightOk &&
        !gridOk &&
        (widget.announcement.isKgFree || _maxKg > 0);
    // Trajet mixte, poids saisi mais ni catégorie ni article : sans cette
    // aide, le bouton grisé ne disait pas ce qui manque (FLUTTER-ET).
    final missingContent =
        hasKgPricing && hasGridPricing && weightOk && !categoriesOk;
    final suggestions = _gridSuggestions;
    final photoOk = _hasReadyPhoto;
    final weightHint = missingWeight
        ? context.l10n.bidCreateWeightRequiredHint
        : missingContent
        ? context.l10n.bidCreateContentRequiredHint
        : suggestions.isNotEmpty
        ? context.l10n.bidCreateGridSuggestionPendingHint(
            suggestions.first.label,
          )
        : !photoOk
        ? context.l10n.bidCreatePhotoRequiredHint
        : null;
    final othersOk =
        (weightOk || gridOk) &&
        categoriesOk &&
        suggestions.isEmpty &&
        photoOk &&
        // Numéro saisi mais pas international, même après l'indicatif du
        // pays d'arrivée : bloqué, l'erreur s'affiche sous le champ. Vide, il
        // reste réclamé à l'envoi par « Téléphone du destinataire
        // obligatoire ».
        (_recipientPhoneCtrl.text.trim().isEmpty || _recipientPhoneValid);
    // Valeur estimée obligatoire, et case de la carte douane cochée (version
    // courte ou longue selon la valeur).
    final canSubmit =
        othersOk &&
        _parcelValueNotifier.value != null &&
        _disclaimerNotifier.value;
    // Seules la valeur ou la case manquent : l'appui sur le bouton grisé y
    // amène l'utilisateur.
    final onDisabledTap = othersOk && !canSubmit ? _showCustomsBlocker : null;

    if (widget.negotiation) {
      // Comme l'offre directe : le formulaire mène à l'étape « Comment veux-tu
      // payer ? » dès qu'il existe une alternative à la carte, et c'est elle
      // qui envoie la proposition.
      _btnConfigNotifier.value = _hasAlternativePaymentMethods
          ? _BtnConfig(
              label: context.l10n.commonContinue,
              iconAsset: 'arrow-right',
              onPressed: canSubmit ? _goToNegotiationPicker : null,
              hint: weightHint,
              onDisabledTap: onDisabledTap,
            )
          : _BtnConfig(
              label: context.l10n.bidCreateSendProposalButton,
              iconAsset: 'send',
              onPressed: canSubmit ? _goToNegotiationPicker : null,
              hint: weightHint,
              onDisabledTap: onDisabledTap,
            );
      return;
    }

    _btnConfigNotifier.value = _BtnConfig(
      label: context.l10n.commonSend,
      iconAsset: 'send',
      onPressed: canSubmit ? _goToPicker : null,
      hint: weightHint,
      onDisabledTap: onDisabledTap,
    );
  }

  // ── Valeur du colis et carte douane ─────────────────────────────────────────

  void _onParcelValueTextChanged() {
    _parcelValueNotifier.value = readParcelValue(
      _parcelValueCtrl.text,
      _currency,
    );
  }

  /// Franchir 500 € dans un sens ou l'autre décoche la case : une signature
  /// donnée pour un texte ne vaut pas pour l'autre.
  void _onParcelValueChanged() {
    final high = _isHighValue;
    if (high == _wasHighValue) return;
    _wasHighValue = high;
    _customsErrorNotifier.value = false;
    _disclaimerNotifier.value = false;
  }

  void _clearCustomsError() => _customsErrorNotifier.value = false;

  /// Appui sur le bouton grisé alors que seules la valeur ou la case
  /// manquent : on amène au champ (valeur absente) ou à la carte (case non
  /// cochée), le message en rouge.
  void _showCustomsBlocker() {
    if (_parcelValueNotifier.value == null) {
      _parcelValueTouchedNotifier.value = true;
      _scrollTo(_parcelValueContext, alignment: 0.5);
      return;
    }
    _customsErrorNotifier.value = true;
    // Bas de la carte en bas de l'écran : la case reste visible même quand la
    // version longue dépasse la hauteur disponible.
    _scrollTo(_customsCardContext, alignment: 1);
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

  // ── Numéro du destinataire ──────────────────────────────────────────────────

  /// Numéro saisi au format international, indicatif du pays d'arrivée du
  /// trajet ajouté s'il manque (cf. [internationalizeRecipientPhone]).
  String get _recipientPhoneIntl => internationalizeRecipientPhone(
    _recipientPhoneCtrl.text,
    widget.announcement.arrivalCountryCode,
  );

  bool get _recipientPhoneValid =>
      kRecipientPhoneE164.hasMatch(_recipientPhoneIntl);

  /// Réécrit le champ au format international quand la saisie le permet, puis
  /// signale une saisie qui reste invalide. À la perte de focus et à la
  /// soumission.
  void _applyRecipientPhoneFormat() {
    final raw = _recipientPhoneCtrl.text;
    if (raw.trim().isEmpty) {
      _recipientPhoneErrorNotifier.value = false;
      return;
    }
    final intl = _recipientPhoneIntl;
    final valid = kRecipientPhoneE164.hasMatch(intl);
    if (valid && intl != raw) _recipientPhoneCtrl.text = intl;
    _recipientPhoneErrorNotifier.value = !valid;
  }

  void _clearRecipientPhoneErrorIfFixed() {
    if (_recipientPhoneErrorNotifier.value && _recipientPhoneValid) {
      _recipientPhoneErrorNotifier.value = false;
    }
  }

  /// Contrôle du numéro avant envoi : `false` (et message) s'il n'est pas
  /// international après préfixage.
  /// Destinataire choisi par son identifiant Yadony : nom et numéro ne sont
  /// ni demandés ni envoyés.
  bool get _hasDesignatedUser => _recipientSection.username != null;

  bool _checkRecipientPhone() {
    _applyRecipientPhoneFormat();
    if (_recipientPhoneValid) return true;
    _showError(context.l10n.bidCreateRecipientPhoneInvalidError);
    return false;
  }

  void _syncPickerButtonState() {
    if (_stepNotifier.value != _FormStep.paymentPicker) return;
    if (widget.negotiation) {
      // Rien n'est payé à cette étape : le mode choisi est figé sur la
      // proposition et ne sert qu'une fois le prix accepté.
      _btnConfigNotifier.value = _BtnConfig(
        label: context.l10n.bidCreateSendProposalButton,
        iconAsset: 'send',
        onPressed: _submitNegotiation,
      );
      return;
    }
    final method = _methodNotifier.value;

    final String label;
    final String iconAsset;
    final total = _computeStripeTotal();
    final amount = formatPriceIn(total, widget.announcement.currency);
    if (method == BidPaymentMethod.cash) {
      // Le montant figure aussi sur le bouton espèces : c'est exactement la
      // somme à remettre en main propre, et la masquer laissait l'expéditeur
      // confirmer sans savoir combien il devra sortir. Même total qu'en carte —
      // en espèces le voyageur encaisse le brut, et Yadony prélève ensuite la
      // commission sur son solde.
      label = context.l10n.bidCreateConfirmCashButton(amount);
      iconAsset = 'banknote';
    } else if (method == BidPaymentMethod.mobileMoney) {
      // Comme en espèces : cette étape ENVOIE seulement l'offre
      // (BidCreateRequested) — aucun paiement n'est bloqué avant que le
      // voyageur accepte. Le CTA ne doit donc jamais dire « Bloquer & payer »,
      // réservé au checkout Stripe immédiat.
      label = context.l10n.bidCreateConfirmMobileMoneyButton(amount);
      iconAsset = 'smartphone';
    } else {
      label = context.l10n.bidCreateLockAndPayButton(amount);
      iconAsset = 'lock';
    }

    _btnConfigNotifier.value = _BtnConfig(
      label: label,
      iconAsset: iconAsset,
      onPressed: _confirmPayment,
      feeNotice: method != BidPaymentMethod.cash,
    );
  }

  // ── Mode négociation ────────────────────────────────────────────────────────

  /// Total expéditeur calculé localement, sans attendre le devis serveur.
  double _localSenderTotal() {
    if (commissionGridActive) return _localGridPrice().gross;
    final price = _pricePerKg;
    // Sans grille : taux unique historique sur le net au kilo.
    final kg = (price != null && price > 0)
        ? flatRateGross(_weightNotifier.value * price)
        : 0.0;
    return kg + _gridDisplayTotal();
  }

  /// Net du voyageur pour la saisie courante : poids × prix au kilo plus les
  /// articles de grille. Valable sous grille de commission seulement, où le
  /// serveur sert `pricePerKgDisplay` et `unitPriceDisplay` au net ; sans
  /// grille ces prix portent déjà la commission.
  double _netTotal() => _kgNet(_weightNotifier.value) + _gridDisplayTotal();

  /// Net au kilo du voyageur pour [weightKg], calculé comme le back :
  /// `pricePerKg × weightKg` en décimal exact, arrondi HALF_UP à l'unité
  /// mineure de la devise (le produit en `double` peut s'en écarter d'un
  /// centime). Seul calcul du net au kilo de l'écran sous grille.
  double _kgNet(double weightKg) {
    final price = _pricePerKg;
    if (price == null || price <= 0 || weightKg <= 0) return 0;
    return exactProductHalfUp(
      weightKg,
      price,
      SupportedCurrency.fromCodeOrDefault(
        widget.announcement.currency,
      ).minorUnit,
    );
  }

  /// Prix expéditeur local sous grille : les frais de service se calculent
  /// une fois sur le net total (palier, minimum), jamais ligne par ligne.
  SenderPrice _localGridPrice() =>
      senderPriceForNet(_netTotal(), widget.announcement.currency);

  /// Prix suggéré : ce que coûterait le colis au tarif du voyageur, plus ce que
  /// l'expéditeur a lui-même chiffré hors grille. Le devis serveur prime dès
  /// qu'il existe (il porte les promos).
  double get _suggestedTotalEur {
    final quote = _quoteNotifier.value;
    final base = quote is BidQuoteResponse
        ? quote.totalEur
        : _localSenderTotal();
    return base + customItemsTotalEur(_customItemsNotifier.value);
  }

  /// Réaligne le champ sur la suggestion, sauf si l'expéditeur y a saisi son
  /// propre montant : sa proposition est le cœur de la négociation, la
  /// recalculer sous ses doigts serait la lui confisquer.
  void _syncProposal() {
    final next = _suggestedTotalEur.toStringAsFixed(2);
    if (_proposalCtrl.text.isNotEmpty &&
        _proposalCtrl.text != _lastWrittenSuggestion) {
      return;
    }
    _lastWrittenSuggestion = next;
    _proposalCtrl.text = next;
  }

  double? _readProposal() => parsePriceInput(_proposalCtrl.text);

  /// Première proposition, étape 1 : valide le formulaire. Le destinataire et
  /// le disclaimer sont demandés dès maintenant : décision produit assumée, le
  /// voyageur doit pouvoir juger le colis complet avant d'accepter un prix.
  void _goToNegotiationPicker() {
    if (_handoverClosed()) return;
    if (_descriptionValue.isEmpty) {
      _showError(context.l10n.bidCreateDescriptionRequiredError);
      return;
    }
    if (!_hasDesignatedUser) {
      if (_recipientNameCtrl.text.trim().isEmpty) {
        _showError(context.l10n.bidCreateRecipientNameRequiredError);
        return;
      }
      if (_recipientPhoneCtrl.text.trim().isEmpty) {
        _showError(context.l10n.bidCreateRecipientPhoneRequiredError);
        return;
      }
      if (!_checkRecipientPhone()) return;
    }
    if (_readProposal() == null) {
      _showError(context.l10n.bidCreatePriceRequiredError);
      return;
    }

    // Tant que RecipientSection est montée : l'étape paiement la démonte (même
    // raison que _goToPicker).
    _recipientSection.maybeSaveManualEntry();
    // Plus de devis de fond une fois le formulaire quitté : il recouvrirait
    // l'envoi en cours dans le BLoC.
    _autoQuoteTimer?.cancel();

    if (!_hasAlternativePaymentMethods) {
      _submitNegotiation();
      return;
    }
    _stepNotifier.value = _FormStep.paymentPicker;
  }

  /// Première proposition, étape 2 : l'envoie avec le mode choisi, après la
  /// vérification d'identité si le voyageur l'exige.
  void _submitNegotiation() =>
      unawaited(_sendWithIdentityCheck(_sendNegotiation));

  /// Envoi de la proposition. Les champs du formulaire vivent dans ce State et
  /// survivent au changement d'étape comme à la vérification d'identité.
  void _sendNegotiation() {
    _autoQuoteTimer?.cancel();
    final proposed = _readProposal();
    final parcelValue = _parcelValueNotifier.value;
    if (proposed == null || parcelValue == null) {
      _submittingNotifier.value = false;
      return;
    }
    final method = _methodNotifier.value;
    final weight = _weightNotifier.value;
    _negotiationBloc!.add(
      BidNegotiationProposeRequested(
        announcementId: widget.announcement.id,
        weightKg: weight > 0 ? weight : null,
        description: _descriptionValue,
        contentCategory: _contentCategoryValue,
        recipientName: _hasDesignatedUser
            ? null
            : _recipientNameCtrl.text.trim(),
        recipientPhone: _hasDesignatedUser
            ? null
            : _recipientPhoneCtrl.text.trim(),
        recipientUsername: _recipientSection.username,
        proposedTotalEur: proposed,
        // Figé sur le bid dès la proposition : c'est ce mode que le back
        // appliquera à l'accord (carte → escrow à payer, espèces → commission
        // réglée par le voyageur, mobile money → dépôt à confirmer).
        paymentMethod: method,
        photoKeys: _photosCubit.readyKeys,
        customItems: _customItemsNotifier.value
            .map((item) => item.toJson())
            .toList(),
        gridItems: _selectedGridItems(),
        parcelValue: parcelValue,
        customsRiskAcknowledged: _customsRiskAcknowledged,
      ),
    );
  }

  void _onNegotiationState(BuildContext context, BidNegotiationState state) {
    if (state is BidNegotiationLoaded &&
        state.action == BidNegotiationAction.proposed) {
      _kycGate?.publicationSucceeded();
      context.pop();
      DonySnackbar.show(
        context,
        message: context.l10n.bidCreateProposalSentMessage,
        type: DonySnackbarType.success,
      );
    } else if (state is BidNegotiationError) {
      _submittingNotifier.value = false;
      if (_isContactKycRequired(state.error)) {
        unawaited(_onIdentityRefused(state.error));
        return;
      }
      unawaited(ErrorPresenter.show(context, state.error));
    }
  }

  double _computeStripeTotal() {
    final quote = _quoteNotifier.value;
    if (quote is BidQuoteResponse) return quote.totalEur;
    final data = _formData;
    if (data == null) return 0.0;
    if (commissionGridActive) return _localGridPrice().gross;
    final price = _pricePerKg;
    final kg = price == null ? 0.0 : data.weightKg * price;
    return flatRateGross(kg) + _gridDisplayTotal();
  }

  // ── Content helpers ─────────────────────────────────────────────────────────

  /// Sélection émise par le combobox de contenu. Les types refusés par le
  /// voyageur sont écartés (le catalogue proposé ne les liste pas, mais un
  /// ajout libre peut retomber sur un libellé refusé), et l'expéditeur en est
  /// averti : un choix qui disparaît sans un mot passait pour un blocage de
  /// l'app (Sentry FLUTTER-8C).
  void _onCategoriesChanged(List<String> labels) {
    final refusedLower = _refusedCategories.map((e) => e.toLowerCase()).toSet();
    final kept = <String>{};
    String? dropped;
    for (final label in labels) {
      if (refusedLower.contains(label.toLowerCase())) {
        dropped ??= label;
      } else {
        kept.add(label);
      }
    }
    _categoriesNotifier.value = kept;
    if (dropped != null && mounted) {
      DonySnackbar.show(
        context,
        message: context.l10n.bidCreateContentRefusedByTraveler(
          contentCategoryDisplayName(context.l10n, dropped),
        ),
        type: DonySnackbarType.warning,
      );
    }
  }

  List<Map<String, dynamic>>? _selectedGridItems() {
    final q = _gridQuantitiesNotifier.value;
    final items = <Map<String, dynamic>>[];
    for (final item in widget.announcement.priceGridItems) {
      final qty = q[item.id] ?? 0;
      if (qty > 0) {
        items.add({'announcementGridItemId': item.id, 'quantity': qty});
      }
    }
    return items.isEmpty ? null : items;
  }

  double _gridDisplayTotal() {
    final q = _gridQuantitiesNotifier.value;
    return widget.announcement.priceGridItems.fold<double>(
      0,
      (sum, item) => sum + item.unitPriceDisplay * (q[item.id] ?? 0),
    );
  }

  void _applyPromoCode() {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) {
      _requestedPromoCode = null;
      _appliedPromoCode = null;
      _promoErrorNotifier.value = null;
      _quoteNotifier.value = null;
      _scheduleAutoQuote();
      return;
    }
    _requestedPromoCode = code;
    final weight = _weightNotifier.value;
    _bidBloc.add(
      BidQuoteRequested(
        announcementId: widget.announcement.id,
        weightKg: weight > 0 ? weight : null,
        promoCode: code,
        gridItems: _selectedGridItems(),
      ),
    );
  }

  void _invalidateQuote() {
    if (_quoteNotifier.value != null) _quoteNotifier.value = null;
    if (_promoErrorNotifier.value != null) _promoErrorNotifier.value = null;
  }

  /// Clé de la saisie qui détermine un devis (poids, articles) : une réponse
  /// d'arrière-plan pour une autre clé est périmée.
  String get _quoteInputsKey {
    final grid =
        _gridQuantitiesNotifier.value.entries
            .where((e) => e.value > 0)
            .map((e) => '${e.key}:${e.value}')
            .toList()
          ..sort();
    return '${_weightNotifier.value}|${grid.join(',')}';
  }

  /// Sous grille de commission seulement : le back applique au total le taux
  /// spécial et le bon de parrainage de l'expéditeur, que l'app ne connaît
  /// pas. Un devis est donc demandé après chaque changement de poids ou
  /// d'articles, avec le code promo accepté s'il y en a un, sans code sinon ;
  /// le calcul local s'affiche en attendant. Sans grille, aucun appel (le
  /// devis ne sert qu'au code promo).
  void _scheduleAutoQuote() {
    _autoQuoteTimer?.cancel();
    if (!commissionGridActive ||
        _stepNotifier.value != _FormStep.form ||
        _netTotal() <= 0) {
      return;
    }
    _autoQuoteTimer = Timer(_autoQuoteDebounce, _requestAutoQuote);
  }

  void _requestAutoQuote() {
    if (!mounted) return;
    final weight = _weightNotifier.value;
    _bidBloc.add(
      BidQuoteRequested(
        announcementId: widget.announcement.id,
        weightKg: weight > 0 ? weight : null,
        // Seulement si le champ porte encore le code accepté, normalisé comme
        // à l'envoi : un code effacé ou changé sans « Appliquer » ne part pas
        // avec l'offre, il ne doit pas baisser le total affiché.
        promoCode:
            _appliedPromoCode != null &&
                _promoCtrl.text.trim() == _appliedPromoCode
            ? _appliedPromoCode
            : null,
        gridItems: _selectedGridItems(),
        backgroundKey: _quoteInputsKey,
      ),
    );
  }

  // ── Step navigation ─────────────────────────────────────────────────────────

  void _goToPicker() {
    if (_handoverClosed()) return;
    final parcelValue = _parcelValueNotifier.value;
    if (parcelValue == null) {
      _showCustomsBlocker();
      return;
    }
    if (_descriptionValue.isEmpty) {
      _showError(context.l10n.bidCreateDescriptionRequiredError);
      return;
    }
    if (!_hasDesignatedUser) {
      if (_recipientNameCtrl.text.trim().isEmpty) {
        _showError(context.l10n.bidCreateRecipientNameRequiredError);
        return;
      }
      if (_recipientPhoneCtrl.text.trim().isEmpty) {
        _showError(context.l10n.bidCreateRecipientPhoneRequiredError);
        return;
      }
      if (!_checkRecipientPhone()) return;
    }

    // Validation passed — save the manually-entered recipient now, while
    // RecipientSection is still mounted. Unlike the single-step hosts, this
    // screen swaps the form step out for the payment-picker step via
    // AnimatedSwitcher when alternative payment methods are available,
    // which disposes RecipientSection (and clears its save hook) before
    // BidCreated/BidCheckoutReady ever arrive.
    _recipientSection.maybeSaveManualEntry();
    // Plus de devis de fond une fois le formulaire validé : il recouvrirait
    // l'envoi de l'offre dans le BLoC.
    _autoQuoteTimer?.cancel();

    final promoCode = _promoCtrl.text.trim().isNotEmpty
        ? _promoCtrl.text.trim()
        : null;
    _formData = _CollectedFormData(
      weightKg: _weightNotifier.value,
      description: _descriptionValue,
      contentCategory: _contentCategoryValue,
      recipientName: _hasDesignatedUser ? null : _recipientNameCtrl.text.trim(),
      recipientPhone: _hasDesignatedUser
          ? null
          : _recipientPhoneCtrl.text.trim(),
      recipientUsername: _recipientSection.username,
      gridItems: _selectedGridItems(),
      promoCode: promoCode,
      photoKeys: _photosCubit.readyKeys,
      parcelValue: parcelValue,
      customsRiskAcknowledged: _customsRiskAcknowledged,
    );

    if (!_hasAlternativePaymentMethods) {
      _confirmPayment();
      return;
    }

    _stepNotifier.value = _FormStep.paymentPicker;
  }

  /// Bouton final de l'offre : envoie, après la vérification d'identité si le
  /// voyageur l'exige.
  void _confirmPayment() => unawaited(_sendWithIdentityCheck(_sendBid));

  void _sendBid() {
    _autoQuoteTimer?.cancel();
    final data = _formData;
    if (data == null) {
      _submittingNotifier.value = false;
      return;
    }
    final method = _methodNotifier.value;

    if (method == BidPaymentMethod.cash ||
        method == BidPaymentMethod.mobileMoney) {
      _bidBloc.add(
        BidCreateRequested(
          announcementId: widget.announcement.id,
          weightKg: data.weightKg,
          description: data.description,
          contentCategory: data.contentCategory,
          recipientName: data.recipientName,
          recipientPhone: data.recipientPhone,
          recipientUsername: data.recipientUsername,
          paymentMethod: method,
          promoCode: data.promoCode,
          gridItems: data.gridItems,
          photoKeys: data.photoKeys,
          parcelValue: data.parcelValue,
          customsRiskAcknowledged: data.customsRiskAcknowledged,
        ),
      );
    } else {
      _bidBloc.add(
        BidCheckoutRequested(
          announcementId: widget.announcement.id,
          weightKg: data.weightKg,
          description: data.description,
          contentCategory: data.contentCategory,
          recipientName: data.recipientName,
          recipientPhone: data.recipientPhone,
          recipientUsername: data.recipientUsername,
          gridItems: data.gridItems,
          photoKeys: data.photoKeys,
          parcelValue: data.parcelValue,
          customsRiskAcknowledged: data.customsRiskAcknowledged,
        ),
      );
    }
  }

  /// La date limite de dépôt a pu passer formulaire ouvert : on le dit
  /// clairement au lieu d'envoyer une demande vouée au 409
  /// `handover-deadline-passed` (PROD-1R).
  bool _handoverClosed() {
    if (!widget.announcement.isHandoverClosed) return false;
    _showError(context.l10n.errorHandoverDeadlinePassedMessage);
    return true;
  }

  void _showError(String message) {
    DonySnackbar.show(context, message: message, type: DonySnackbarType.error);
  }

  // ── Vérification d'identité au moment d'envoyer ────────────────────────────

  /// Le voyageur n'accepte que les profils vérifiés (« profils vérifiés
  /// uniquement », actif par défaut). Le serveur reste l'arbitre : il refuse
  /// la demande en 403 `contact-kyc-required` (cf. [_onIdentityRefused]).
  bool get _travelerRequiresVerified =>
      !(widget.announcement.traveler?.acceptsUnverified ?? false);

  static bool _isContactKycRequired(AppException error) =>
      error.code == 'contact-kyc-required';

  PublishKycGateCubit? _ensureKycGate() {
    if (_kycGate != null) return _kycGate;
    if (!getIt.isRegistered<PublishKycGateCubit>()) return null;
    return _kycGate = getIt<PublishKycGateCubit>(
      param1: KycGateSubject.bid,
      param2: false,
    );
  }

  /// Bouton final (envoyer, payer, proposer). Le formulaire s'ouvre sans
  /// vérification d'identité : elle n'est demandée qu'ici, si le voyageur
  /// l'exige, après relecture du serveur (identité validée hors de l'app).
  Future<void> _sendWithIdentityCheck(VoidCallback send) async {
    if (_submittingNotifier.value) return;
    _submittingNotifier.value = true;
    _lastSend = send;
    final authBloc = maybeRead<AuthBloc>(context);
    final user = authBloc?.state.currentUser;
    if (_identityConfirmed ||
        !_travelerRequiresVerified ||
        authBloc == null ||
        user == null ||
        user.isKycVerified) {
      send();
      return;
    }
    final status = await recheckKycStatus(authBloc);
    if (!mounted) return;
    if (status == kKycVerifiedStatus) {
      _identityConfirmed = true;
      send();
      return;
    }
    await _openKycGate(send, kycStatus: status ?? user.kycStatus);
  }

  /// Feuille « Dernière étape » (ou « Vérification en cours »). Le formulaire
  /// reste ouvert dessous : la vérification s'ouvre par-dessus et revient ici
  /// ([_openVerification]), l'envoi reprend sans ressaisie.
  Future<void> _openKycGate(
    VoidCallback send, {
    required String kycStatus,
  }) async {
    final gate = _ensureKycGate();
    if (gate == null) {
      _submittingNotifier.value = false;
      return;
    }
    _pendingSend = send;
    // Rien à écrire : la saisie reste dans cet écran.
    await gate.open(kycStatus: kycStatus, saveDraft: () async => true);
    if (!mounted) return;
    _submittingNotifier.value = false;
    await PublishKycGateSheet.show(
      context,
      gate: gate,
      onVerificationReady: _openVerification,
    );
  }

  /// Page du fournisseur puis écran de statut, ouverts par-dessus le
  /// formulaire (`kycBackParam`) : chacun se referme par un `pop`, l'un sur
  /// `true` (parcours terminé), l'autre sur l'URL d'une nouvelle tentative.
  Future<void> _openVerification(String url) async {
    String? next = url;
    var showStatus = false;
    while (next != null || showStatus) {
      if (!mounted) return;
      if (next != null) {
        final done = await context.push<Object?>(
          kycVerifyLocation(back: true),
          extra: next,
        );
        next = null;
        showStatus = done == true;
      } else {
        final retry = await context.push<Object?>(
          kycVerifyLocation(back: true),
        );
        showStatus = false;
        next = retry is String ? retry : null;
      }
    }
    if (mounted) await _onKycReturn();
  }

  /// Retour de la vérification : identité vérifiée, l'envoi arrêté repart ;
  /// décision en attente, la feuille le dit (la demande reste prête ici).
  Future<void> _onKycReturn() async {
    final authBloc = maybeRead<AuthBloc>(context);
    final send = _pendingSend;
    if (authBloc == null || send == null) return;
    _submittingNotifier.value = true;
    final status = await recheckKycStatus(authBloc);
    if (!mounted) return;
    if (status == kKycVerifiedStatus) {
      _identityConfirmed = true;
      _pendingSend = null;
      DonySnackbar.show(
        context,
        message: context.l10n.bidKycGateVerifiedMessage,
        type: DonySnackbarType.success,
      );
      send();
      return;
    }
    _submittingNotifier.value = false;
    if (status == 'PENDING') await _openKycGate(send, kycStatus: status!);
  }

  /// 403 `contact-kyc-required` malgré le contrôle (profil en cache périmé,
  /// réglage du voyageur changé) : la feuille de vérification plutôt qu'une
  /// erreur brute.
  Future<void> _onIdentityRefused(AppException error) async {
    final send = _lastSend;
    final authBloc = maybeRead<AuthBloc>(context);
    if (send == null || authBloc == null) {
      unawaited(ErrorPresenter.show(context, error));
      return;
    }
    _identityConfirmed = false;
    _submittingNotifier.value = true;
    final status = await recheckKycStatus(authBloc);
    if (!mounted) return;
    if (status == kKycVerifiedStatus) {
      _submittingNotifier.value = false;
      unawaited(ErrorPresenter.show(context, error));
      return;
    }
    await _openKycGate(
      send,
      kycStatus:
          status ?? authBloc.state.currentUser?.kycStatus ?? 'NOT_STARTED',
    );
  }

  // ── BLoC listeners ──────────────────────────────────────────────────────────

  void _onBidState(BuildContext context, BidState state) {
    if (state is BidCreated) {
      _kycGate?.publicationSucceeded();
      context.pop();
      if (context.mounted) {
        _showOfflinePaymentSuccess(context, state.bid);
      }
    } else if (state is BidCheckoutReady) {
      _kycGate?.publicationSucceeded();
      context.read<PaymentBloc>().add(
        BidCheckoutPaymentRequested(
          clientSecret: state.response.clientSecret,
          publishableKey: state.response.publishableKey,
          bidId: state.response.bidId,
          amountEur: _computeStripeTotal(),
          currencyCode: state.response.currency,
          paymentMethodTypes: state.response.paymentMethodTypes,
        ),
      );
    } else if (state is BidQuoteLoaded) {
      final key = state.backgroundKey;
      // Devis d'arrière-plan : écarté s'il répond pour une saisie qui a
      // changé, ou si un devis demandé par l'utilisateur (code promo) est
      // déjà affiché pour la saisie courante.
      // Écarté aussi hors de l'étape formulaire (offre en cours d'envoi).
      if (key != null &&
          (key != _quoteInputsKey ||
              _quoteNotifier.value != null ||
              _stepNotifier.value != _FormStep.form)) {
        return;
      }
      if (key == null) {
        _appliedPromoCode = _requestedPromoCode;
        _promoErrorNotifier.value = null;
      }
      _quoteNotifier.value = state.quote;
    } else if (state is BidQuoteBackgroundPromoRejected) {
      // Le code accepté plus tôt ne l'est plus : le devis de fond repart sans
      // code (BLoC) et le message promo habituel prévient, sans bloquer.
      _appliedPromoCode = null;
      if (state.backgroundKey == _quoteInputsKey) {
        ErrorPresenter.show(context, state.error);
      }
    } else if (state is BidPromoError) {
      _appliedPromoCode = null;
      _quoteNotifier.value = null;
      _promoErrorNotifier.value = ErrorPresenter.resolve(
        state.error,
        l10n: context.l10n,
      ).message;
      ErrorPresenter.show(context, state.error);
      // Sous grille, le total redevient celui du serveur sans code (taux
      // spécial, bon), pas le calcul local.
      _scheduleAutoQuote();
    } else if (state is BidError) {
      _submittingNotifier.value = false;
      if (_isContactKycRequired(state.error)) {
        unawaited(_onIdentityRefused(state.error));
        return;
      }
      ErrorPresenter.show(context, state.error);
      // Trajet parti, complet ou fermé entre-temps : la demande ne pourra plus
      // aboutir, on rend la main au lieu de laisser un formulaire bloqué
      // (FLUTTER-NR).
      if (state.error.code == 'announcement-not-active' && context.canPop()) {
        context.pop();
      }
    }
  }

  /// Affiche l'écran de succès pour une offre créée en CASH/Wave/Orange Money.
  ///
  /// À ce stade le bid est PENDING : le voyageur n'a pas encore accepté.
  /// Le message doit donc parler d'une offre ENVOYÉE, pas d'un paiement
  /// effectué, et expliquer ce qui se passera pour le moyen de paiement choisi.
  void _showOfflinePaymentSuccess(BuildContext context, BidModel bid) {
    final l = context.l10n;
    final title = l.bidCreateOfferSentTitle;
    final subtitle = switch (bid.paymentMethod) {
      BidPaymentMethod.cash => l.bidCreateCashSuccessSubtitle,
      BidPaymentMethod.mobileMoney => l.bidCreateMobileMoneySuccessSubtitle,
      _ => l.bidCreateReviewPendingSubtitle,
    };
    final ctaLabel = l.bidCreateSeeMyShipmentButton;

    Navigator.of(context).push(
      MaterialPageRoute(
        // Le contexte de CreateBidScreen vient d'être poppé — au moment
        // du tap CTA son element est désactivé et GoRouter.of(context)
        // jetterait « Looking up a deactivated widget's ancestor is
        // unsafe ». On navigue donc via le contexte de la route succès,
        // toujours monté sous le Navigator racine.
        builder: (routeContext) => DonySuccessScreen(
          mascotteType: DonyMascotteType.succes,
          title: title,
          subtitle: subtitle,
          ctaLabel: ctaLabel,
          onCta: () => routeContext.go('/bids/${bid.id}?from=payment'),
          analyticsContext: 'bid_created_offline_payment',
        ),
      ),
    );
  }

  Future<void> _onPaymentState(BuildContext context, PaymentState state) async {
    if (state is CheckoutPaymentSheetReady) {
      await _presentPaymentSheet(context, state);
      // Feuille de paiement refermée sans payer : le bouton revient.
      if (mounted) _submittingNotifier.value = false;
    } else if (state is PaymentError) {
      _submittingNotifier.value = false;
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return MultiBlocProvider(
      providers: [
        BlocProvider<BidBloc>.value(value: _bidBloc),
        BlocProvider<PaymentBloc>.value(value: _paymentBloc),
        BlocProvider<BidPhotosCubit>.value(value: _photosCubit),
      ],
      // Un seul builder pour les deux signaux : le fichier utilise déjà cet
      // idiome plus bas, et deux ValueListenableBuilder imbriqués ajoutaient
      // un niveau d'indentation sans rien apporter.
      child: ListenableBuilder(
        listenable: Listenable.merge([_stepNotifier, _isDirtyNotifier]),
        builder: (context, _) {
          final step = _stepNotifier.value;
          return PopScope(
            // À l'étape paiement, le retour revient au formulaire. À l'étape
            // formulaire il ferme la feuille : on ne l'autorise directement que
            // si rien n'a été saisi.
            canPop: step == _FormStep.form && !_isDirtyNotifier.value,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (step != _FormStep.form) {
                _stepNotifier.value = _FormStep.form;
              } else {
                unawaited(_handleExitRequest());
              }
            },
            child: Scaffold(
              backgroundColor: cs.surface,
              appBar: AppBar(
                backgroundColor: cs.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: DonyAppBarBackButton(
                  onBack: () {
                    if (step == _FormStep.paymentPicker) {
                      _stepNotifier.value = _FormStep.form;
                    } else {
                      unawaited(_handleExitRequest());
                    }
                  },
                ),
                title: Text(
                  // « Faire une demande », comme le bouton qui ouvre cette
                  // feuille. « Publier un colis » désigne ailleurs la
                  // publication d'une demande publique, ouverte à tous les
                  // voyageurs — pas l'envoi d'une demande à celui-ci.
                  step == _FormStep.paymentPicker
                      ? context.l10n.listingRowLabelPayment
                      : context.l10n.listingMakeRequestButton,
                  style: tt.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                centerTitle: false,
                actions: const [DonyFeedbackButton()],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Divider(height: 1, color: cs.outlineVariant),
                ),
              ),
              resizeToAvoidBottomInset: true,
              // La CTA sticky est dans `body` (pas `bottomNavigationBar`) :
              // Flutter ne remonte pas fiablement `bottomNavigationBar`
              // au-dessus du clavier, ce qui la cachait derrière sur ce
              // formulaire (description, destinataire...). Même fix que
              // phone_auth_screen.dart.
              body: Column(
                children: [
                  Expanded(
                    child: MultiBlocListener(
                      listeners: [
                        BlocListener<BidBloc, BidState>(listener: _onBidState),
                        BlocListener<PaymentBloc, PaymentState>(
                          listener: _onPaymentState,
                        ),
                        if (_negotiationBloc != null)
                          BlocListener<BidNegotiationBloc, BidNegotiationState>(
                            bloc: _negotiationBloc,
                            listener: _onNegotiationState,
                          ),
                      ],
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(
                          DonySpacing.lg,
                          DonySpacing.xl,
                          DonySpacing.lg,
                          DonySpacing.xxl,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(opacity: animation, child: child),
                          child: step == _FormStep.paymentPicker
                              ? _buildPickerStep(context)
                              : _buildFormStep(context),
                        ),
                      ),
                    ),
                  ),
                  _StickyBottom(
                    btnConfigNotifier: _btnConfigNotifier,
                    submittingNotifier: _submittingNotifier,
                    bidBloc: _bidBloc,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Form step ───────────────────────────────────────────────────────────────

  Widget _buildFormStep(BuildContext context) {
    return ListenableBuilder(
      key: const ValueKey('form'),
      listenable: Listenable.merge([
        _weightNotifier,
        _categoriesNotifier,
        _gridQuantitiesNotifier,
      ]),
      builder: (context, _) {
        final weightKg = _weightNotifier.value;
        final gridQuantities = _gridQuantitiesNotifier.value;
        final hasGridPricing = widget.announcement.priceGridItems.isNotEmpty;
        final kgPrice = widget.announcement.pricePerKg;
        final hasKgPricing = kgPrice != null && kgPrice > 0;

        final gridTotal = hasGridPricing
            ? widget.announcement.priceGridItems.fold<double>(
                0,
                (sum, item) =>
                    sum +
                    item.unitPriceDisplay * (gridQuantities[item.id] ?? 0),
              )
            : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Articles grille ───────────────────────────────────────────
            if (hasGridPricing) ...[
              _SectionLabel(label: context.l10n.bidCreateArticlesSectionLabel),
              const SizedBox(height: DonySpacing.sm),
              ValueListenableBuilder<Map<String, int>>(
                valueListenable: _gridQuantitiesNotifier,
                builder: (context, quantities, _) {
                  final totalSelected = quantities.values.fold<int>(
                    0,
                    (s, q) => s + q,
                  );
                  final subtotal = widget.announcement.priceGridItems
                      .fold<double>(
                        0.0,
                        (s, item) =>
                            s +
                            item.unitPriceDisplay * (quantities[item.id] ?? 0),
                      );
                  final hasSelection = quantities.isNotEmpty;
                  final cs = Theme.of(context).colorScheme;
                  final tt = Theme.of(context).textTheme;

                  return GestureDetector(
                    onTap: () async {
                      final result = await GridItemSelectionSheet.show(
                        context,
                        items: widget.announcement.priceGridItems,
                        initialQuantities: quantities,
                        corridor:
                            '${widget.announcement.departureCity} → ${widget.announcement.arrivalCity}',
                        currency: widget.announcement.currency,
                      );
                      if (result != null) {
                        _gridQuantitiesNotifier.value = result;
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: double.infinity,
                      padding: const EdgeInsets.all(DonySpacing.base),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(DonyRadius.card),
                        border: hasSelection
                            ? Border.all(color: cs.success, width: 1.5)
                            : Border.all(color: cs.warning, width: 1.5),
                      ),
                      child: hasSelection
                          ? Row(
                              children: [
                                DonyIcon(
                                  'circle-check',
                                  color: cs.success,
                                  size: 18,
                                ),
                                const SizedBox(width: DonySpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.l10n.bidCreateSelectedItems(
                                          totalSelected,
                                        ),
                                        style: tt.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        context.l10n.bidCreateSubtotalLabel(
                                          formatPriceIn(
                                            subtotal,
                                            widget.announcement.currency,
                                          ),
                                        ),
                                        style: tt.bodySmall?.copyWith(
                                          color: cs.success,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  context.l10n.commonEdit,
                                  style: tt.labelSmall?.copyWith(
                                    color: cs.primary,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                const DonyEmoji.parcel(size: 18),
                                const SizedBox(width: DonySpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.l10n.bidCreateChooseItemsLabel,
                                        key: const Key('choose-articles-btn'),
                                        style: tt.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        context.l10n.bidCreateItemsRequiredHint,
                                        style: tt.bodySmall?.copyWith(
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DonyIcon(
                                  'chevron-right',
                                  color: cs.onSurfaceVariant,
                                ),
                              ],
                            ),
                    ),
                  );
                },
              ),
              const SizedBox(height: DonySpacing.xxl),
            ],

            // ── Poids ─────────────────────────────────────────────────────
            if (hasKgPricing) ...[
              _WeightSection(
                weightKg: weightKg,
                maxKg: _maxKg,
                isMixed: hasGridPricing,
                isKgFree: widget.announcement.isKgFree,
                onChanged: (v) => _weightNotifier.value = v,
              ).animate().fadeIn(duration: 250.ms),
              const SizedBox(height: DonySpacing.xxl),
            ],

            // ── Contenu ───────────────────────────────────────────────────
            // Masqué en grille pure, ou quand seuls des articles de la grille
            // sont choisis : le contenu se déduit des articles choisis
            // ci-dessus (cf. `_contentCategoryValue`), pas besoin de le
            // ressaisir dans un combobox séparé.
            if (!_contentFromGrid) ...[
              ListenableBuilder(
                listenable: Listenable.merge([
                  _categoriesNotifier,
                  _catalogNotifier,
                ]),
                builder: (_, _) =>
                    _buildContentSection(context, _categoriesNotifier.value),
              ),
              const SizedBox(height: DonySpacing.xxl),
            ],

            // ── Article de la grille à confirmer ──────────────────────────
            ListenableBuilder(
              listenable: Listenable.merge([
                _descCtrl,
                _dismissedSuggestionsNotifier,
              ]),
              builder: (context, _) {
                final suggestions = _gridSuggestions;
                if (suggestions.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: DonySpacing.xxl),
                  child: _GridSuggestionCard(
                    key: ValueKey('grid-suggestion-${suggestions.first.id}'),
                    item: suggestions.first,
                    currency: widget.announcement.currency,
                    onAdd: () => _addSuggestedItem(suggestions.first),
                    onDismiss: () => _dismissSuggestedItem(suggestions.first),
                  ),
                );
              },
            ),

            // ── Photos ────────────────────────────────────────────────────
            _SectionLabel(label: context.l10n.bidCreatePhotosSectionLabel),
            const SizedBox(height: DonySpacing.xs),
            Text(
              context.l10n.bidCreatePhotosRequiredHelp,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: DonySpacing.md),
            const PhotoSection(),
            const SizedBox(height: DonySpacing.xxl),

            // ── Description ───────────────────────────────────────────────
            _SectionLabel(
              label: _hasGridItemsSelected
                  ? context.l10n.bidCreateDescriptionSectionLabelOptional
                  : context.l10n.bidCreateDescriptionSectionLabel,
            ),
            const SizedBox(height: DonySpacing.sm),
            DonyTextField(
              key: const Key('bid-description-field'),
              controller: _descCtrl,
              hint: context.l10n.bidCreateDescriptionHint,
              maxLines: 4,
              minLines: 2,
            ).animate().fadeIn(delay: 100.ms),
            // Non bloquant : rappel des CGU si la description évoque de
            // l'argent (le back signale la demande à la modération).
            MoneyKeywordWarning(controller: _descCtrl),
            const SizedBox(height: DonySpacing.xxl),

            // ── Politique de remboursement ────────────────────────────────
            const ReimbursementInfoBanner().animate().fadeIn(delay: 140.ms),
            const SizedBox(height: DonySpacing.xxl),

            // ── Destinataire ──────────────────────────────────────────────
            _SectionLabel(label: context.l10n.bidCreateRecipientSectionLabel),
            const SizedBox(height: DonySpacing.md),
            RecipientSection(
              controller: _recipientSection,
              nameCtrl: _recipientNameCtrl,
              phoneCtrl: _recipientPhoneCtrl,
              fallbackCity: widget.announcement.arrivalCity,
              fallbackCountry: widget.announcement.arrivalCountryCode,
              allowYadonyUser: true,
              children: [
                DonyTextField(
                  controller: _recipientNameCtrl,
                  label: context.l10n.bidCreateRecipientNameLabel,
                  hint: context.l10n.bidCreateRecipientNameHint,
                ).animate().fadeIn(delay: 160.ms),
                const SizedBox(height: DonySpacing.md),
                Focus(
                  onFocusChange: (focused) {
                    if (!focused) _applyRecipientPhoneFormat();
                  },
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _recipientPhoneErrorNotifier,
                    builder: (context, invalid, _) => DonyTextField(
                      key: const Key('bid-recipient-phone-field'),
                      controller: _recipientPhoneCtrl,
                      label: context.l10n.bidCreateRecipientPhoneLabel,
                      hint: context.l10n.bidCreateRecipientPhoneHint,
                      keyboardType: TextInputType.phone,
                      errorText: invalid
                          ? context.l10n.bidCreateRecipientPhoneInvalidError
                          : null,
                    ),
                  ),
                ).animate().fadeIn(delay: 180.ms),
              ],
            ),
            const SizedBox(height: DonySpacing.xxl),

            // ── Valeur estimée et carte douane ────────────────────────────
            // Le champ juste au-dessus de la carte : elle change sous les yeux
            // de l'expéditeur pendant qu'il tape, sans défiler. Builder à
            // part : une frappe ne reconstruit pas tout le formulaire.
            ListenableBuilder(
              listenable: Listenable.merge([
                _parcelValueNotifier,
                _parcelValueTouchedNotifier,
                _disclaimerNotifier,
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
                          key: const Key('bid-parcel-value-section'),
                          fieldKey: const Key('bid-parcel-value-field'),
                          controller: _parcelValueCtrl,
                          currency: _currency,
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
                    const SizedBox(height: DonySpacing.md),
                    Builder(
                      builder: (cardContext) {
                        _customsCardContext = cardContext;
                        return CustomsNoticeCard(
                          highValue: highValue,
                          currency: _currency,
                          accepted: _disclaimerNotifier.value,
                          onChanged: (v) => _disclaimerNotifier.value = v,
                          showError: _customsErrorNotifier.value,
                        );
                      },
                    ),
                  ],
                );
              },
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: DonySpacing.md),
            // Voyageur particulier : le droit de la consommation ne s'applique
            // pas à leur accord. Information seule, rien ne bloque. Absent pour
            // un professionnel et pour un statut inconnu (ancien back).
            if (widget.announcement.traveler?.travelerStatus ==
                TravelerStatus.individual) ...[
              DonyStatusBanner(
                type: DonyStatusBannerType.info,
                title: context.l10n.bidCreateIndividualTravelerTitle,
                message: context.l10n.bidCreateIndividualTravelerBody,
              ),
              const SizedBox(height: DonySpacing.md),
            ],
            DonyStatusBanner(
              type: DonyStatusBannerType.info,
              iconAsset: 'package',
              message: context.l10n.bidCreateHandoverCheckNotice,
            ),
            const SizedBox(height: DonySpacing.xxl),

            // ── Code promo ────────────────────────────────────────────────
            _SectionLabel(label: context.l10n.bidCreatePromoSectionLabel),
            const SizedBox(height: DonySpacing.sm),
            BlocBuilder<BidBloc, BidState>(
              bloc: _bidBloc,
              builder: (context, bidState) {
                final isQuoteLoading = bidState is BidQuoteLoading;
                return ListenableBuilder(
                  listenable: Listenable.merge([
                    _quoteNotifier,
                    _promoErrorNotifier,
                  ]),
                  builder: (_, _) {
                    final quoteVal = _quoteNotifier.value;
                    final quote = quoteVal is BidQuoteResponse
                        ? quoteVal
                        : null;
                    final promoError = _promoErrorNotifier.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DonyReplayMask(
                          child: TextFormField(
                            controller: _promoCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              hintText: context.l10n.bidCreatePromoCodeHint,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: DonySpacing.base,
                                vertical: DonySpacing.md,
                              ),
                              suffixIcon: isQuoteLoading
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            onFieldSubmitted: (_) => _applyPromoCode(),
                          ),
                        ),
                        const SizedBox(height: DonySpacing.sm),
                        SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: isQuoteLoading ? null : _applyPromoCode,
                            child: Text(
                              context.l10n.commonApply,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ),
                        const SizedBox(height: DonySpacing.xs),
                        Text(
                          context.l10n.promoCodeNotReferralHint,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        if (quote != null && quote.promoApplied) ...[
                          const SizedBox(height: DonySpacing.xs),
                          Row(
                            children: [
                              const DonyIcon(
                                'circle-check',
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  quote.promoLabel ??
                                      context
                                          .l10n
                                          .bidCreatePromoAppliedDefaultLabel,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFF16A34A),
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        // Code valide mais sans effet : le minimum de frais
                        // annule le gain. Simple information (le code reste
                        // saisi et part avec l'offre), jamais une erreur.
                        if (quote != null &&
                            quote.promoIneffectiveBecauseMinimum) ...[
                          const SizedBox(height: DonySpacing.xs),
                          Row(
                            key: const Key('bid-promo-ineffective'),
                            children: [
                              DonyIcon(
                                'info',
                                size: 16,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  context
                                      .l10n
                                      .promoIneffectiveCommissionMinimum,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (promoError != null) ...[
                          const SizedBox(height: DonySpacing.xs),
                          Row(
                            children: [
                              const DonyIcon(
                                'circle-alert',
                                size: 16,
                                color: Color(0xFFE53935),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  promoError,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFFE53935),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                );
              },
            ).animate().fadeIn(delay: 220.ms),
            const SizedBox(height: DonySpacing.xxl),

            // ── Prix live ─────────────────────────────────────────────────
            ValueListenableBuilder<Object?>(
              valueListenable: _quoteNotifier,
              builder: (_, quoteVal, _) {
                final quote = quoteVal is BidQuoteResponse ? quoteVal : null;
                if (commissionGridActive) {
                  return _buildGridPriceBreakdown(weightKg, quote);
                }
                // Sans grille : taux unique historique, comme avant.
                final kgDisplayLocal = hasKgPricing
                    ? flatRateGross(weightKg * kgPrice)
                    : 0.0;
                final localTotal = kgDisplayLocal + gridTotal;

                // Tout le récapitulatif est exprimé du point de vue de
                // l'EXPÉDITEUR, commission comprise. C'est la somme qu'il
                // remettra dans les deux modes : en carte il règle le brut à
                // Yadony, en espèces il remet ce même brut au voyageur, sur le
                // solde duquel Yadony prélève ensuite sa commission. Le net du
                // voyageur ne doit apparaître nulle part ici — il n'appartient
                // qu'au voyageur.
                double kgNet = hasKgPricing ? weightKg * kgPrice : 0.0;
                double gridNet = hasGridPricing
                    ? netForSenderGross(
                        gridTotal,
                        widget.announcement.currency,
                        legacy: true,
                      )
                    : 0.0;
                double total = localTotal;
                double? original;
                bool promoApplied = false;
                if (quote != null) {
                  kgNet = quote.kgNetEur;
                  gridNet = quote.gridNetEur;
                  total = quote.totalEur;
                  promoApplied = quote.promoApplied;
                  original = promoApplied ? localTotal : null;
                }
                // Les lignes se répartissent le TOTAL au prorata des parts
                // nettes, plutôt que d'appliquer un taux : sous promo, le taux
                // porté par le devis n'est pas toujours celui qui produit le
                // total, et les lignes ne sommeraient plus au montant annoncé.
                // Partir du total garantit l'égalité dans tous les cas.
                final netTotal = kgNet + gridNet;
                final kgLine = netTotal > 0 ? total * (kgNet / netTotal) : 0.0;
                final gridLine = netTotal > 0
                    ? total * (gridNet / netTotal)
                    : 0.0;
                if (total <= 0) return const SizedBox.shrink();
                return _PriceBreakdown(
                  weightKg: weightKg,
                  // Tarif/kg dérivé de la ligne expéditeur, jamais lu sur
                  // l'annonce : sous promo le taux diffère du taux global, et
                  // « 5 kg × tarif » doit toujours valoir la ligne affichée.
                  // Miroir de pricePerKgSenderEur côté backend (brut / poids).
                  // Repli jamais rendu : `_PriceBreakdown` n'affiche cette
                  // valeur que si `weightKg > 0` (cf. sa méthode `build`), donc
                  // `0` ici ne mentira jamais à l'écran.
                  pricePerKg: weightKg > 0
                      ? kgLine / weightKg
                      : (widget.announcement.senderPricePerKg ?? 0),
                  kgDisplay: kgLine,
                  gridDisplay: gridLine,
                  totalPrice: total,
                  originalTotal: original,
                  promoApplied: promoApplied,
                  // Le devis déclare la devise de ses montants : c'est elle qui
                  // fait foi dès qu'il existe, l'annonce ne sert que de repli
                  // (estimation locale, backend antérieur au champ).
                  currency: quote?.currency ?? widget.announcement.currency,
                );
              },
            ),
            if (widget.negotiation) ...[
              const SizedBox(height: DonySpacing.xxl),
              CustomItemsSection(
                notifier: _customItemsNotifier,
                currencyCode: widget.announcement.currency,
              ),
              const SizedBox(height: DonySpacing.xxl),
              _buildProposalSection(context),
            ],
            const SizedBox(height: DonySpacing.md),
          ],
        );
      },
    );
  }

  /// Récapitulatif sous grille de commission : lignes au net du voyageur
  /// (poids, articles), puis une ligne « Frais de service Yadony » calculée
  /// une seule fois sur le total. Le devis serveur prime dès qu'il existe :
  /// c'est lui qui applique le code promo, l'app ne recalcule aucune remise.
  /// Sans devis, le total montré est celui sans code.
  Widget _buildGridPriceBreakdown(double weightKg, BidQuoteResponse? quote) {
    final local = _localGridPrice();
    final kgNet = quote?.kgNetEur ?? _kgNet(weightKg);
    final gridNet = quote?.gridNetEur ?? _gridDisplayTotal();
    final total = quote?.totalEur ?? local.gross;
    if (total <= 0) return const SizedBox.shrink();
    final promoApplied = quote?.promoApplied ?? false;
    return _PriceBreakdown(
      weightKg: weightKg,
      pricePerKg: weightKg > 0 ? kgNet / weightKg : 0,
      kgDisplay: kgNet,
      gridDisplay: gridNet,
      totalPrice: total,
      // Prix avant code : net + frais au barème, tels que le devis les sert.
      originalTotal: (quote != null && promoApplied)
          ? quote.netEur + quote.commissionEur
          : null,
      promoApplied: promoApplied,
      serviceFee: quote != null
          ? quote.totalEur - quote.netEur
          : local.commission,
      currency: quote?.currency ?? widget.announcement.currency,
    );
  }

  /// Champ de prix proposé, avec le rappel de la suggestion juste en dessous :
  /// l'expéditeur doit voir en permanence de quoi il s'écarte.
  Widget _buildProposalSection(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(label: context.l10n.bidCreateYourProposalSectionLabel),
        const SizedBox(height: DonySpacing.sm),
        DonyTextField(
          key: const Key('negotiation-proposal-field'),
          controller: _proposalCtrl,
          label: context.l10n.bidCreateProposedPriceLabel(
            SupportedCurrency.symbolOf(widget.announcement.currency),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: DonySpacing.xs),
        ListenableBuilder(
          listenable: Listenable.merge([
            _customItemsNotifier,
            _weightNotifier,
            _gridQuantitiesNotifier,
            _quoteNotifier,
          ]),
          builder: (context, _) => Text(
            context.l10n.bidCreateSuggestedPriceLabel(
              formatPriceIn(_suggestedTotalEur, widget.announcement.currency),
            ),
            key: const Key('negotiation-suggested-hint'),
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildContentSection(BuildContext context, Set<String> categories) {
    final accepted = _acceptedCategories;
    final refused = _refusedCategories;
    // Catalogue proposé = uniquement ce que CE voyageur accepte (avec emoji).
    // Un libellé accepté hors catalogue embarqué retombe sur 📦.
    final catalog = _catalogNotifier.value;
    final acceptedCatalog = [
      for (final label in accepted)
        catalog.firstWhere(
          (c) => c.label == label,
          orElse: () => ContentCategory(
            code: 'CUSTOM',
            label: label,
            emoji: emojiForLabel(label),
          ),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(label: context.l10n.bidCreateContentSectionLabel),
        const SizedBox(height: DonySpacing.md),
        // Auto-suggestion (même composant que la feuille de filtres) : le
        // voyageur choisit le contenu de son colis avant la demande. Multi-
        // sélection, ajout libre autorisé, tags supprimables au-dessus.
        ContentCategoryComboBox(
          catalog: acceptedCatalog,
          selected: categories.toList(),
          onChanged: _onCategoriesChanged,
          hint: context.l10n.homeComposerContentHint,
          keyPrefix: 'bid-content',
          // L'expéditeur peut toujours saisir un contenu hors de la liste
          // proposée par le voyageur (sauf types explicitement refusés).
          alwaysAllowCustom: true,
        ).animate().fadeIn(delay: 60.ms),
        const SizedBox(height: DonySpacing.sm),
        _ContentHint(
          text: context.l10n.bidCreateContentHintText,
        ).animate().fadeIn(delay: 90.ms),
        if (refused.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.md),
          _SectionLabel(
            label: context.l10n.bidCreateRefusedByTravelerSectionLabel,
          ),
          const SizedBox(height: DonySpacing.sm),
          Wrap(
            spacing: DonySpacing.sm,
            runSpacing: DonySpacing.sm,
            children: [
              for (final cat in refused)
                _RefusedChip(
                  label: contentCategoryDisplayName(context.l10n, cat),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // ── Picker step ─────────────────────────────────────────────────────────────

  Widget _buildPickerStep(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    // Même somme que sur le bouton collant (_syncPickerButtonState) : la carte
    // ouverte et le CTA ne doivent jamais annoncer deux montants différents.
    // En négociation, aucun montant : le prix peut encore changer avant
    // l'accord.
    final total = widget.negotiation ? null : _computeStripeTotal();

    return Column(
      key: const ValueKey('picker'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.bidCreateHowToPayTitle,
          style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          // En négociation, rien n'est payé ici : le mode ne sert qu'une fois
          // le prix accepté.
          widget.negotiation
              ? context.l10n.bidCreatePaymentMethodHint
              : context.l10n.bidCreateChoosePaymentSubtitle,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.lg),

        // Une carte par mode ; celle qu'on touche s'ouvre sur sa conséquence
        // (montant, ce qu'il advient de l'argent, champs propres au mode).
        ValueListenableBuilder<BidPaymentMethod>(
          valueListenable: _methodNotifier,
          builder: (context, method, _) => _PaymentMethodSelector(
            selectedMethod: method,
            onChanged: (m) => _methodNotifier.value = m,
            isCashAvailable: _isCashAvailable,
            isStripeAvailable: _isStripeAvailable,
            isMobileMoneyAvailable: _isMobileMoneyAvailable,
            total: total,
            currency: widget.announcement.currency,
            negotiation: widget.negotiation,
          ),
        ),

        const SizedBox(height: DonySpacing.md),
      ],
    ).animate().fadeIn(duration: 220.ms);
  }

  // ── Stripe payment sheet ────────────────────────────────────────────────────

  Future<void> _presentPaymentSheet(
    BuildContext context,
    CheckoutPaymentSheetReady state,
  ) async {
    final authenticated = await requirePaymentAuth(
      context,
      authService: getIt<LocalAuthService>(),
      userPrefs: getIt<HiveService>().userPrefs,
    );
    if (!context.mounted) return;
    if (!authenticated) {
      _showError(context.l10n.bidCreatePaymentNotConfirmedError);
      return;
    }

    await DonyPaymentSheet.show(
      context,
      config: PaymentSheetConfig(
        clientSecret: state.clientSecret,
        amountEur: state.amountEur,
        currencyCode: state.currencyCode,
        paymentMethodTypes: state.paymentMethodTypes,
        analyticsContext: 'bid',
      ),
      contextLabel: context.l10n.bidCreateShipmentToLabel(
        widget.announcement.arrivalCity,
      ),
      onSuccess: () async {
        // AUCUNE garde `context.mounted` avant la confirmation : elle ne
        // dépend d'aucun BuildContext, et la subordonner au montage de l'écran
        // rejouerait le bug corrigé ici (bid resté AWAITING_PAYMENT côté
        // serveur alors que l'escrow Stripe est actif). Seul le `pop` est
        // conditionné au montage, juste en dessous.
        await confirmBidPaymentSafely(state.bidId);
        if (!context.mounted) return;
        context.pop();
        if (context.mounted) {
          final l = context.l10n;
          // unawaited : l'écran de succès vit sa propre vie, on ne bloque pas
          // la fermeture de la feuille de paiement sur sa durée d'affichage.
          unawaited(
            Navigator.of(context).push(
              MaterialPageRoute(
                // Le contexte de CreateBidScreen vient d'être poppé — au moment
                // du tap CTA son element est désactivé et GoRouter.of(context)
                // jetterait « Looking up a deactivated widget's ancestor is
                // unsafe ». On navigue donc via le contexte de la route succès,
                // toujours monté sous le Navigator racine.
                builder: (routeContext) => DonySuccessScreen(
                  mascotteType: DonyMascotteType.securise,
                  title: l.bidCreateOfferPaidTitle,
                  subtitle: l.bidCreateOfferPaidSubtitle,
                  ctaLabel: l.bidCreateSeeMyShipmentButton,
                  onCta: () =>
                      routeContext.go('/bids/${state.bidId}?from=payment'),
                  analyticsContext: 'bid_payment',
                  modalMoment: VideoModalMoment.action(
                    VideoModalTrigger.paymentSucceeded,
                  ),
                ),
              ),
            ),
          );
        }
      },
    );
  }
}

// ── Sticky bottom (bottomNavigationBar) ────────────────────────────────────────

class _StickyBottom extends StatelessWidget {
  const _StickyBottom({
    required this.btnConfigNotifier,
    required this.submittingNotifier,
    required this.bidBloc,
  });

  final ValueNotifier<_BtnConfig?> btnConfigNotifier;

  /// Envoi lancé (cf. `_submittingNotifier`) : chargement, bouton inactif.
  final ValueListenable<bool> submittingNotifier;
  final BidBloc bidBloc;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return ListenableBuilder(
      listenable: Listenable.merge([btnConfigNotifier, submittingNotifier]),
      builder: (ctx, _) => BlocBuilder<BidBloc, BidState>(
        bloc: bidBloc,
        builder: (ctx, state) {
          final config = btnConfigNotifier.value;
          final isLoading = state is BidLoading || submittingNotifier.value;
          return Container(
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
              boxShadow: [
                BoxShadow(
                  color: cs.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
              DonySpacing.lg,
              DonySpacing.md,
              DonySpacing.lg,
              bottomInset + DonySpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (config?.hint case final hint?) ...[
                  Row(
                    key: const Key('bid-submit-hint'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DonyIcon('info', size: 14, color: cs.onSurfaceVariant),
                      const SizedBox(width: DonySpacing.xs),
                      Expanded(
                        child: Text(
                          hint,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DonySpacing.sm),
                ],
                if (config?.feeNotice ?? false) ...[
                  const CancellationFeeScaleNotice(),
                  const SizedBox(height: DonySpacing.xs),
                ],
                Stack(
                  fit: StackFit.passthrough,
                  children: [
                    DonyButton(
                      key: const Key('bid-submit-btn'),
                      label: config?.label ?? context.l10n.commonSend,
                      iconAsset: config?.iconAsset ?? 'send',
                      isLoading: isLoading,
                      onPressed: isLoading ? null : config?.onPressed,
                    ),
                    // Bouton grisé : un appui montre ce qui manque (valeur,
                    // case) au lieu de ne rien faire. Translucide : le bouton
                    // reçoit aussi l'appui et perd l'arène. Hors sémantique :
                    // le lecteur d'écran garde le bouton désactivé.
                    if (!isLoading && config?.onPressed == null)
                      if (config?.onDisabledTap case final onDisabledTap?)
                        Positioned.fill(
                          child: GestureDetector(
                            key: const Key('bid-submit-disabled-tap'),
                            behavior: HitTestBehavior.translucent,
                            excludeFromSemantics: true,
                            onTap: onDisabledTap,
                          ),
                        ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Section label ──────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Text(
      label,
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
    );
  }
}

// ── Content hint ───────────────────────────────────────────────────────────────

/// Note explicative sous le sélecteur de contenu : rappelle que les
/// suggestions sont les contenus acceptés par le voyageur, et qu'un contenu
/// libre reste possible (soumis à l'accord du voyageur).
class _ContentHint extends StatelessWidget {
  const _ContentHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DonyIcon('info', size: 14, color: cs.onSurfaceVariant),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            text,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ── Weight section with slider ─────────────────────────────────────────────────

class _WeightSection extends StatefulWidget {
  const _WeightSection({
    required this.weightKg,
    required this.maxKg,
    required this.onChanged,
    this.isMixed = false,
    this.isKgFree = false,
  });

  final double weightKg;
  final double maxKg;
  final ValueChanged<double> onChanged;
  final bool isMixed;
  final bool isKgFree;

  @override
  State<_WeightSection> createState() => _WeightSectionState();
}

class _WeightSectionState extends State<_WeightSection> {
  TextEditingController? _kgCtrl;
  FocusNode? _kgFocus;

  // Le plancher de saisie est toujours 0 : sur un trajet kilo pur (non
  // mixte), le poids reste obligatoire pour envoyer (cf. `weightOk` dans
  // `_syncFormButtonState`), mais c'est le CTA qui l'impose, pas le champ —
  // l'utilisateur doit pouvoir revenir à 0 en le vidant/décrémentant.
  double get _min => 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.isKgFree) {
      // Texte posé dans didChangeDependencies : il dépend de la langue, que
      // le contexte ne fournit pas encore ici.
      _kgCtrl = TextEditingController();
      _kgFocus = FocusNode()..addListener(_onFocusChanged);
    }
  }

  String _localeName = 'fr';
  bool _fieldTextInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _localeName = context.l10n.localeName;
    final ctrl = _kgCtrl;
    if (ctrl != null && !_fieldTextInitialized) {
      _fieldTextInitialized = true;
      ctrl.text = _fieldText(widget.weightKg);
    }
  }

  /// Poids tel qu'affiché dans le champ, au séparateur décimal de la langue
  /// (« 0,5 » en français, « 0.5 » en anglais ; entier sans décimale).
  String _fieldText(double kg) => formatWeightValue(_localeName, kg);

  @override
  void didUpdateWidget(covariant _WeightSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ctrl = _kgCtrl;
    if (ctrl != null && !(_kgFocus?.hasFocus ?? false)) {
      final current = _parseWeight(ctrl.text);
      if (current == null || current != widget.weightKg) {
        final text = _fieldText(widget.weightKg);
        ctrl.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _kgFocus?.removeListener(_onFocusChanged);
    _kgFocus?.dispose();
    _kgCtrl?.dispose();
    super.dispose();
  }

  void _setWeight(double value) {
    final clamped = value < _min ? _min : value;
    widget.onChanged(_snapWeight(clamped));
  }

  void _onFocusChanged() {
    if (_kgFocus?.hasFocus ?? false) return;
    final ctrl = _kgCtrl;
    if (ctrl == null) return;
    final parsed = _parseWeight(ctrl.text);
    final value = parsed == null ? _min : (parsed < _min ? _min : parsed);
    if (value != widget.weightKg) widget.onChanged(value);
    final text = _fieldText(value);
    if (ctrl.text != text) {
      ctrl.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  void _onFieldChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final parsed = _parseWeight(trimmed);
    if (parsed == null) return;
    final value = parsed < _min ? _min : parsed;
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return widget.isKgFree ? _buildKgFree(context) : _buildSlider(context);
  }

  Widget _buildKgFree(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final weightKg = widget.weightKg;
    final canDecrement = weightKg > _min;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.isMixed
              ? context.l10n.bidCreateWeightLabelOptional
              : context.l10n.bidCreateWeightLabel,
          style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.xxs),
        Text(
          context.l10n.bidCreateFreeKgHint,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        Row(
          children: [
            _StepperButton(
              key: const Key('weight-decrement'),
              iconAsset: 'minus',
              onPressed: canDecrement
                  ? () => _setWeight(weightKg - _kWeightStep)
                  : null,
            ),
            const SizedBox(width: DonySpacing.base),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IntrinsicWidth(
                    child: DonyReplayMask(
                      child: TextField(
                        key: const Key('weight-field'),
                        controller: _kgCtrl,
                        focusNode: _kgFocus,
                        onChanged: _onFieldChanged,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [_WeightInputFormatter()],
                        textAlign: TextAlign.center,
                        style: tt.displayLarge?.copyWith(color: cs.onSurface),
                        cursorColor: cs.primary,
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: DonySpacing.xs),
                  Padding(
                    padding: const EdgeInsets.only(bottom: DonySpacing.sm),
                    child: Text(
                      'kg',
                      style: tt.headlineMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: DonySpacing.base),
            _StepperButton(
              key: const Key('weight-increment'),
              iconAsset: 'plus',
              onPressed: () => _setWeight(weightKg + _kWeightStep),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSlider(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final isMixed = widget.isMixed;
    final maxKg = widget.maxKg;
    final weightKg = widget.weightKg;
    final onChanged = widget.onChanged;
    // Toujours 0 : sur un trajet kilo pur (non mixte), le poids reste
    // obligatoire pour envoyer (le CTA l'impose, cf. `_syncFormButtonState`),
    // mais le slider doit pouvoir afficher sa valeur de départ à 0.
    const sliderMin = 0.0;

    if (maxKg <= sliderMin) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isMixed
                ? context.l10n.bidCreateWeightLabelOptional
                : context.l10n.bidCreateWeightLabel,
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            context.l10n.bidCreateNoCapacityAvailable,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      );
    }

    // Un cran tous les 0,5 kg. Le slider s'arrête au dernier demi-kilo
    // entier sous la capacité (10,3 kg → 10 kg) pour que chaque cran tombe
    // juste ; une capacité inférieure au pas reste en continu.
    final divisions = ((maxKg - sliderMin) / _kWeightStep).floor();
    final sliderMax = divisions > 0
        ? sliderMin + divisions * _kWeightStep
        : maxKg;
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              isMixed
                  ? context.l10n.bidCreateWeightLabelOptional
                  : context.l10n.bidCreateWeightLabel,
              style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: DonySpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatWeightValue(l.localeName, weightKg),
              key: const Key('weight-value'),
              style: tt.displayLarge?.copyWith(color: cs.onSurface),
            ),
            const SizedBox(width: DonySpacing.xs),
            Padding(
              padding: const EdgeInsets.only(bottom: DonySpacing.sm),
              child: Text(
                'kg',
                style: tt.headlineMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            // Expanded+Align plutôt que Spacer + Text non contraint : à
            // 200 %, le gros chiffre de poids peut à lui seul approcher la
            // largeur de la ligne. Expanded donne au libellé « max X kg »
            // toute la place réellement restante (identique à Spacer quand
            // il y en a assez) et l'aligne à droite ; s'il n'y en a plus, il
            // passe à la ligne au lieu de déborder.
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  context.l10n.bidCreateMaxWeightLabel(
                    maxKg.toStringAsFixed(0),
                  ),
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: DonySpacing.sm),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: cs.primary,
            inactiveTrackColor: cs.outline,
            thumbColor: cs.primary,
            overlayColor: cs.primary.withValues(alpha: 0.1),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(),
          ),
          child: Slider(
            value: weightKg.clamp(sliderMin, sliderMax),
            max: sliderMax,
            divisions: divisions > 0 ? divisions : null,
            onChanged: (v) => onChanged(divisions > 0 ? _snapWeight(v) : v),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '0 kg',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            Text(
              '${maxKg.toStringAsFixed(0)} kg',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Stepper button ─────────────────────────────────────────────────────────────

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    super.key,
    required this.iconAsset,
    required this.onPressed,
  });

  final String iconAsset;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? cs.primaryContainer : cs.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: DonyIcon(
                iconAsset,
                size: 22,
                color: enabled ? cs.primary : cs.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Disclaimer card ────────────────────────────────────────────────────────────

/// Article de la grille du voyageur qui semble décrire le colis déclaré au
/// kilo : l'expéditeur l'ajoute, ou répond qu'il n'en contient pas.
class _GridSuggestionCard extends StatelessWidget {
  const _GridSuggestionCard({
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
      action: Wrap(
        spacing: DonySpacing.sm,
        runSpacing: DonySpacing.sm,
        children: [
          DonyButton(
            label: l.bidCreateGridSuggestionAdd(item.label),
            iconAsset: 'plus',
            fullWidth: false,
            onPressed: onAdd,
          ),
          DonyButton(
            label: l.bidCreateGridSuggestionDismiss,
            variant: DonyButtonVariant.ghost,
            fullWidth: false,
            onPressed: onDismiss,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }
}

// ── Payment method selector ────────────────────────────────────────────────────

class _PaymentMethodSelector extends StatelessWidget {
  const _PaymentMethodSelector({
    required this.selectedMethod,
    required this.onChanged,
    this.isCashAvailable = false,
    this.isStripeAvailable = true,
    this.isMobileMoneyAvailable = false,
    this.total,
    this.currency,
    this.negotiation = false,
  });

  final BidPaymentMethod selectedMethod;
  final ValueChanged<BidPaymentMethod> onChanged;
  final bool isCashAvailable;
  final bool isStripeAvailable;
  final bool isMobileMoneyAvailable;

  /// Montant à afficher dans la carte ouverte. Absent en négociation : le
  /// prix n'y est pas encore connu, la carte n'explique alors que le mode.
  final double? total;
  final String? currency;

  /// Proposition de prix : la carte n'est débitée qu'une fois le prix accepté.
  final bool negotiation;

  @override
  Widget build(BuildContext context) {
    // Du plus immédiat au plus manuel : carte, mobile money, espèces. Les
    // clés vivent sur les en-têtes : tests et accessibilité s'y attachent.
    final l = context.l10n;
    final choices = <DonyChoice<BidPaymentMethod>>[
      if (isStripeAvailable)
        DonyChoice(
          value: BidPaymentMethod.stripe,
          title: l.paymentMethodCard,
          subtitle: l.bidCreateCardModeSubtitle,
          iconAsset: 'credit-card',
          key: const Key('payment-method-stripe'),
          expanded: (context) => _CardModeContent(
            total: total,
            currency: currency,
            negotiation: negotiation,
          ),
        ),
      if (isMobileMoneyAvailable)
        DonyChoice(
          value: BidPaymentMethod.mobileMoney,
          title: l.paymentMethodMobileMoney,
          subtitle: l.bidCreateMobileMoneySubtitle,
          iconAsset: 'smartphone',
          key: const Key('payment-method-mobile-money'),
          expanded: (context) =>
              _MobileMoneyModeContent(total: total, currency: currency),
        ),
      if (isCashAvailable)
        DonyChoice(
          value: BidPaymentMethod.cash,
          title: l.paymentMethodCash,
          subtitle: l.bidCreateCashModeSubtitle,
          iconAsset: 'banknote',
          key: const Key('payment-method-cash'),
          expanded: (context) =>
              _CashModeContent(total: total, currency: currency),
        ),
    ];
    if (choices.isEmpty) return const SizedBox.shrink();
    return DonyExpandableChoice<BidPaymentMethod>(
      choices: choices,
      value: selectedMethod,
      onChanged: onChanged,
    );
  }
}

// ── Cash escrow warning (D5) ────────────────────────────────────────────────────
//
// Contenu informatif uniquement (jamais de DonyButton ici) — reste dans le
// `child` scrollable du picker, jamais dans le _StickyBottom.
class _CashEscrowWarning extends StatelessWidget {
  const _CashEscrowWarning();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DonyIcon('triangle-alert', size: 16, color: cs.warning),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            context.l10n.bidCreateCashEscrowWarning,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ── Contenu des cartes ouvertes ────────────────────────────────────────────────
//
// Du contenu et des champs seulement — jamais de DonyButton ici, le CTA reste
// dans le _StickyBottom. Le montant n'est rendu que s'il est connu (pas en
// négociation).

class _CardModeContent extends StatelessWidget {
  const _CardModeContent({
    required this.total,
    required this.currency,
    this.negotiation = false,
  });

  final double? total;
  final String? currency;
  final bool negotiation;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null && currency != null) ...[
          _ModeAmountRow(
            total: total!,
            currency: currency!,
            tag: context.l10n.bidCreateEscrowTag,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        Text(
          negotiation
              ? context.l10n.bidCreateCardModeNegotiationBody
              : context.l10n.bidCreateCardModeBody,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        const PaymentMethodNames(compact: true),
        const SizedBox(height: DonySpacing.md),
        _PanelAssurance(text: context.l10n.bidCreateRefundAssurance),
      ],
    );
  }
}

class _MobileMoneyModeContent extends StatelessWidget {
  const _MobileMoneyModeContent({required this.total, required this.currency});

  final double? total;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null && currency != null) ...[
          _ModeAmountRow(
            total: total!,
            currency: currency!,
            tag: context.l10n.bidCreateEscrowTag,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        Text(
          context.l10n.bidCreateMobileMoneyModeBody,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        const _OperatorChips(),
        const SizedBox(height: DonySpacing.md),
        _PanelAssurance(text: context.l10n.bidCreateRefundAssurance),
      ],
    );
  }
}

class _CashModeContent extends StatelessWidget {
  const _CashModeContent({required this.total, required this.currency});

  final double? total;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null && currency != null) ...[
          _ModeAmountRow(
            total: total!,
            currency: currency!,
            tag: context.l10n.bidCreateHandToHandTag,
            amber: true,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        Text(
          context.l10n.bidCreateCashModeBody,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        // L'avertissement (D5) en encart ambré, dans la carte, jamais détaché.
        Container(
          padding: const EdgeInsets.all(DonySpacing.md),
          decoration: BoxDecoration(
            color: cs.warning.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(DonyRadius.md),
          ),
          child: const _CashEscrowWarning(),
        ),
      ],
    );
  }
}

/// Montant en grand, et un tag qui dit l'essentiel en un mot : « Séquestre »
/// (l'argent est bloqué chez Yadony) ou « En main propre ».
class _ModeAmountRow extends StatelessWidget {
  const _ModeAmountRow({
    required this.total,
    required this.currency,
    required this.tag,
    this.amber = false,
  });

  final double total;
  final String currency;
  final String tag;
  final bool amber;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final tagColor = amber ? cs.warning : cs.primary;
    return Row(
      children: [
        Expanded(
          child: Text(
            formatPriceIn(total, currency),
            key: const Key('payment-panel-amount'),
            style: tt.headlineLarge?.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: cs.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.sm + 1,
            vertical: DonySpacing.xs,
          ),
          decoration: BoxDecoration(
            color: tagColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(DonyRadius.full),
          ),
          child: Text(
            tag.toUpperCase(),
            style: tt.labelSmall?.copyWith(
              color: tagColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}

// Couleurs de marque des opérateurs (comme _payPalGold dans la feuille de
// paiement) : reconnues avant d'être lues, jamais sémantiques.
const _orangeMoneyBrand = Color(0xFFFF7900);
const _mtnBrand = Color(0xFFFFCC00);
const _moovBrand = Color(0xFF0072BC);

class _OperatorChips extends StatelessWidget {
  const _OperatorChips();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: DonySpacing.xs + 2,
      runSpacing: DonySpacing.xs + 2,
      children: [
        _OperatorChip(
          label: 'Orange Money', // i18n-ignore — nom de marque
          brand: _orangeMoneyBrand,
        ),
        _OperatorChip(
          label: 'MTN', // i18n-ignore — nom de marque
          brand: _mtnBrand,
        ),
        _OperatorChip(
          label: 'Moov', // i18n-ignore — nom de marque
          brand: _moovBrand,
        ),
      ],
    );
  }
}

class _OperatorChip extends StatelessWidget {
  const _OperatorChip({required this.label, required this.brand});

  final String label;
  final Color brand;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.xs + 2,
        DonySpacing.xs + 1,
        DonySpacing.sm + 2,
        DonySpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(shape: BoxShape.circle, color: brand),
          ),
          const SizedBox(width: DonySpacing.xs + 2),
          Text(
            label,
            style: tt.labelMedium?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelAssurance extends StatelessWidget {
  const _PanelAssurance({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        DonyIcon('shield-check', size: 14, color: cs.success),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            text,
            style: tt.bodySmall?.copyWith(
              color: cs.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Price breakdown ────────────────────────────────────────────────────────────

class _PriceBreakdown extends StatelessWidget {
  const _PriceBreakdown({
    required this.weightKg,
    required this.pricePerKg,
    required this.kgDisplay,
    required this.gridDisplay,
    required this.totalPrice,
    required this.currency,
    this.originalTotal,
    this.promoApplied = false,
    this.serviceFee,
  });

  final double weightKg;

  /// Tarif au kilo de la ligne poids. Sans grille : payé par l'expéditeur,
  /// commission comprise. Sous grille ([serviceFee] non nul) : net du
  /// voyageur, les frais de service s'ajoutant sur leur propre ligne.
  final double pricePerKg;

  /// Ligne poids (= [weightKg] × [pricePerKg]), commission comprise sans
  /// grille, au net sous grille.
  final double kgDisplay;

  /// Ligne articles, commission comprise sans grille, au net sous grille.
  final double gridDisplay;

  final double totalPrice;
  final double? originalTotal;
  final bool promoApplied;
  final String currency;

  /// Frais de service Yadony, sous grille de commission seulement : les
  /// lignes ci-dessus sont alors au net et cette ligne s'y ajoute. `null`
  /// sans grille, où les lignes portent déjà la commission (aucune ligne).
  final double? serviceFee;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final resolvedCurrency = SupportedCurrency.fromCodeOrDefault(currency);
    // Récap comptable : décimales toujours visibles, contrairement au compact
    // de [formatPriceIn] utilisé pour les prix unitaires de la même sheet.
    String fmt(num v) => CurrencyFormatter.format(v, resolvedCurrency);
    // L'économie n'est réelle que si le taux promo est strictement inférieur
    // au taux "sans promo" (originalTotal) — un code promo au même taux que
    // le taux global courant (ex. WELCOME05 = 5 % = taux par défaut actuel)
    // ne fait gagner rien, et l'afficher comme une remise serait trompeur.
    final savings = (promoApplied && originalTotal != null)
        ? originalTotal! - totalPrice
        : 0.0;
    final hasRealSavings = savings > 0.005;

    final lines = <Widget>[];
    if (weightKg > 0 && kgDisplay > 0) {
      lines.add(
        _line(
          tt,
          '${formatWeightValue(context.l10n.localeName, weightKg)} kg × '
          '${formatPriceIn(pricePerKg, currency)}',
          fmt(kgDisplay),
        ),
      );
    }
    if (gridDisplay > 0) {
      lines.add(
        _line(tt, context.l10n.bidCreateArticlesLineLabel, fmt(gridDisplay)),
      );
    }
    // Sans grille, pas de ligne de frais en addition : ils sont déjà compris
    // dans les lignes ci-dessus, l'ajouter les compterait deux fois. Leur
    // présence reste annoncée sous le total (« Frais de service Yadony
    // inclus »). Sous grille, les lignes sont au net et les frais s'ajoutent.
    final fee = serviceFee;
    if (fee != null) {
      lines.add(
        _line(
          tt,
          context.l10n.bidCreateServiceFeeLineLabel,
          serviceFeeAmountLabel(fee, currency),
          valueKey: const Key('bid-service-fee-amount'),
        ),
      );
    }
    // Sous grille, la ligne de frais est déjà après code : une ligne de
    // réduction en plus ferait sommer les lignes sous le total. La remise se
    // lit alors au prix barré.
    if (hasRealSavings && fee == null) {
      lines.add(
        _line(
          tt,
          context.l10n.bidCreatePromoDiscountLabel,
          '−${fmt(savings)}',
          valueColor: const Color(0xFF16A34A),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines) ...[l, const SizedBox(height: DonySpacing.xs)],
          if (lines.isNotEmpty) ...[
            Divider(color: cs.outline),
            const SizedBox(height: DonySpacing.xs),
          ],
          // Wrap plutôt que Row spaceBetween : ni le libellé (avec badge
          // promo) ni le prix (avec original barré) n'étaient contraints —
          // à 200 % leur somme peut dépasser la largeur de la carte. Sur
          // une ligne quand ça tient (rendu identique à 100 %), le prix
          // passe sous le libellé sinon.
          // SizedBox(width: double.infinity) : un Wrap seul ne s'étire pas
          // à la largeur du parent (Column crossAxisAlignment.start), donc
          // spaceBetween n'avait aucun espace libre à répartir et "Total"
          // se retrouvait collé au prix.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: DonySpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.bidCreateTotalLabel,
                      style: tt.titleLarge,
                    ),
                    // Le badge "Promo" ne s'affiche que si le code a
                    // réellement fait baisser le prix — sinon il
                    // annoncerait une remise qui n'existe pas.
                    if (hasRealSavings) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5EE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          context.l10n.bidCreatePromoBadge,
                          style: tt.labelSmall?.copyWith(
                            color: const Color(0xFF16A34A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (hasRealSavings) ...[
                      Text(
                        fmt(originalTotal!),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      fmt(totalPrice),
                      key: const Key('bid-total-amount'),
                      style: tt.titleLarge?.copyWith(color: cs.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (fee == null) ...[
            const SizedBox(height: DonySpacing.xs),
            Text(
              context.l10n.bidCreateServiceFeeIncludedLabel,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  // Expanded sur le libellé (variable, ex: "5.0 kg × 8.00€") plutôt qu'un
  // Row spaceBetween non contraint : à 200 % il passe à la ligne au lieu de
  // pousser le montant hors de la carte.
  Widget _line(
    TextTheme tt,
    String label,
    String value, {
    Color? valueColor,
    Key? valueKey,
  }) => Row(
    children: [
      Expanded(child: Text(label, style: tt.bodyMedium)),
      const SizedBox(width: DonySpacing.sm),
      Text(
        value,
        key: valueKey,
        style: tt.titleMedium?.copyWith(color: valueColor),
      ),
    ],
  );

  /// Libellé pourcentage : entier si rond, sinon 1 décimale virgule FR
  /// (ex. 0.05 → « 5 », 0.065 → « 6,5 »).
}

// ── Refused chip ───────────────────────────────────────────────────────────────

class _RefusedChip extends StatelessWidget {
  const _RefusedChip({required this.label});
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
        borderRadius: BorderRadius.circular(20),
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
