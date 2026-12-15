import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/commission_calculator.dart';
import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/kyc/data/kyc_recheck.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/bloc/create_bid_wizard_cubit.dart';
import 'package:dony/features/matching/data/bid_content_category.dart';
import 'package:dony/features/matching/data/confirm_bid_payment.dart';
import 'package:dony/features/matching/data/grid_item_declaration_matcher.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_nav_bar.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_wizard_scaffold.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/promo_code_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/recipient_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart';
import 'package:dony/features/matching/presentation/widgets/custom_items_section.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/bloc/payment_sheet_bloc.dart';
import 'package:dony/features/payments/presentation/payment_auth.dart';
import 'package:dony/features/payments/presentation/widgets/dony_payment_sheet.dart';
import 'package:dony/features/publish_gate/bloc/publish_kyc_gate_cubit.dart';
import 'package:dony/features/publish_gate/presentation/publish_kyc_gate_sheet.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_buy_online_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/features/shopping/presentation/shopping_progress_header.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_step.dart';
import 'package:dony/features/shopping/presentation/shopping_summary_card.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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
    this.shopping,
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

  /// Achat en ligne : boutique, date de livraison et panier. Nul sinon.
  final ShoppingDetails? shopping;
}

// ── Public API ─────────────────────────────────────────────────────────────────

/// Arguments de la route `/bids/new`.
///
/// Le mode négociation double la route plutôt que de la dupliquer : c'est le
/// même formulaire, avec en plus les articles hors grille et le prix proposé.
class CreateBidArgs {
  const CreateBidArgs({
    required this.announcement,
    this.negotiation = false,
    this.initialGridQuantities = const {},
  });

  final AnnouncementModel announcement;
  final bool negotiation;

  /// Articles déjà choisis (sur le profil d'un GP Pro) : identifiant d'article
  /// de la grille du trajet → quantité. Voir `GridPrefill`.
  final Map<String, int> initialGridQuantities;
}

class CreateBidBottomSheet {
  static Future<void> show(
    BuildContext context, {
    required AnnouncementModel announcement,
    bool negotiation = false,
    Map<String, int> initialGridQuantities = const {},
  }) => context.push<void>(
    '/bids/new',
    extra: CreateBidArgs(
      announcement: announcement,
      negotiation: negotiation,
      initialGridQuantities: initialGridQuantities,
    ),
  );
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class CreateBidScreen extends StatefulWidget {
  const CreateBidScreen({
    super.key,
    required this.announcement,
    this.negotiation = false,
    this.initialGridQuantities = const {},
  });

  final AnnouncementModel announcement;

  /// Articles déjà choisis : identifiant d'article de la grille → quantité.
  final Map<String, int> initialGridQuantities;

  /// L'expéditeur propose son prix au lieu de payer le tarif affiché.
  /// Le trajet doit être `negotiable`, le backend en reste l'arbitre.
  final bool negotiation;

  @override
  State<CreateBidScreen> createState() => _CreateBidScreenState();
}

class _CreateBidScreenState extends State<CreateBidScreen> {
  // ── BLoCs (créés ici, fermés dans dispose) ──────────────────────────────────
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

  // ── Achat en ligne (shopping, lot 1) ────────────────────────────────────────
  /// Réglages lus à l'ouverture. Éteints : l'écran reste exactement celui
  /// d'avant (aucun choix, aucun champ, corps des requêtes inchangés).
  ShoppingConfig _shoppingConfig = const ShoppingConfig.off();

  /// Éligibilité du trajet, nulle quand l'achat en ligne est éteint.
  ShoppingEligibility? _shoppingEligibility;

  /// Saisie de l'achat en ligne, créée seulement pour un trajet éligible.
  ShoppingPurchaseController? _shopping;

  /// « Je l'achète en ligne » est choisi.
  bool get _isShopping => _shopping?.online.value ?? false;

  /// Moyen choisi dans le parcours ordinaire au passage à l'achat en ligne,
  /// rendu au retour à « J'ai déjà le colis » : un aller-retour ne change ni
  /// le paiement ni la saisie (garde-fou de sortie).
  BidPaymentMethod? _ordinaryMethod;

  /// Parcours en quatre écrans : écran affiché et champs manquants surlignés.
  /// Les valeurs saisies restent dans ce State, le cubit les reçoit en
  /// [CreateBidSnapshot] ([_snapshot]).
  late final CreateBidWizardCubit _wizard;

  /// Sens du dernier changement d'écran, pour le glissement : avancer vient de
  /// la droite, reculer de la gauche. Bookkeeping d'animation, aucun état
  /// métier (l'écran affiché vit dans [_wizard]).
  int _shownStepIndex = 0;
  bool _forward = true;

  /// Défilement du corps des quatre écrans : remis en haut à chaque
  /// changement d'écran ([_onStepChanged]).
  final _scrollCtrl = ScrollController();

  // ── Saisie du parcours ──────────────────────────────────────────────────────
  final _recipientNameCtrl = TextEditingController();
  final _recipientPhoneCtrl = TextEditingController();
  final _recipientSection = RecipientSectionController();

  /// Case « Le destinataire a un compte Yadony » de l'écran 3.
  final _yadonyAccountNotifier = ValueNotifier<bool>(false);
  late final ValueNotifier<double> _weightNotifier;

  /// Contenus cochés à l'écran 2 (libellés envoyés au back).
  final _categoriesNotifier = ValueNotifier<Set<String>>({});

  /// Puce « Autre » de l'écran 2, et son texte libre. Le contrôleur vit dans
  /// ce State et n'est disposé que dans [dispose].
  final _otherSelectedNotifier = ValueNotifier<bool>(false);
  final _otherCtrl = TextEditingController();

  // Seedé synchrone avec le catalogue embarqué (fallbackCatalog) — jamais
  // vide au premier frame — puis remplacé par le catalogue live du
  // repository dès qu'il répond (avec repli automatique hors ligne, voir
  // ContentCategoryRepository.getCategories()).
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

  /// Dernier « grande valeur » vu, pour décocher la case quand il bascule.
  bool _wasHighValue = false;

  SupportedCurrency get _currency =>
      SupportedCurrency.fromCodeOrDefault(widget.announcement.currency);

  /// Plus de 500 € une fois converti : carte longue, case dédiée.
  bool get _isHighValue {
    final value = _parcelValueNotifier.value;
    return value != null && isHighValueParcel(value, _currency);
  }

  /// Accusé de lecture à envoyer : l'encart montre le risque de saisie
  /// douanière quelle que soit la valeur, la case cochée part donc toujours.
  /// Le back l'exige au-delà de 500 € et l'enregistre en dessous.
  bool get _customsRiskAcknowledged => _disclaimerNotifier.value;

  // ── Garde-fou de sortie ─────────────────────────────────────────────────────
  /// Signature du formulaire à l'ouverture. Nulle tant que les post-frames
  /// d'initialisation n'ont pas été purgés (cf. `_captureInitialSignature`).
  String? _initialSignature;

  /// Évite d'empiler deux dialogues si le retour système est répété.
  bool _confirmingExit = false;

  /// État saisissable de l'offre. Exclut la mécanique interne (écran courant,
  /// devis calculé, catalogue chargé en asynchrone).
  String get _formSignature => [
    _otherSelectedNotifier.value,
    _otherCtrl.text,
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
    _yadonyAccountNotifier.value,
    _proposalCtrl.text,
    _customItemsNotifier.value.map((item) => item.toJson()).join(';'),
    ?_shopping?.signature,
  ].join('|');

  // ── Code promo ──────────────────────────────────────────────────────────────
  final _promoCtrl = TextEditingController();
  final _quoteNotifier = ValueNotifier<Object?>(null);

  /// Message d'un code promo refusé, affiché dans la feuille du code. Séparé
  /// du devis : après un refus, le devis de fond (sous grille) peut
  /// s'afficher sans effacer le message.
  final _promoErrorNotifier = ValueNotifier<String?>(null);

  /// Devis en cours : le bouton « Appliquer » de la feuille du code attend.
  final _quoteLoadingNotifier = ValueNotifier<bool>(false);

  /// Code accepté (libellé du devis), ou code sans effet à cause du minimum
  /// de frais : affiché dans la feuille du code ([_syncPromoApplied]).
  final _promoAppliedLabelNotifier = ValueNotifier<String?>(null);

  /// Attente avant le devis automatique sous grille : un devis par geste
  /// posé, pas un par cran du poids.
  static const _autoQuoteDebounce = Duration(milliseconds: 400);
  Timer? _autoQuoteTimer;

  /// Code envoyé par le dernier « Appliquer », en attente du devis.
  String? _requestedPromoCode;

  /// Code accepté par le serveur (devis utilisateur reçu) : le devis de fond
  /// le reprend, pour que le total affiché reste celui qui sera prélevé.
  /// Retiré par un refus du code ou un champ vidé.
  String? _appliedPromoCode;

  // ── Bouton de paiement ──────────────────────────────────────────────────────
  /// `BidLoading` du BLoC : la demande part.
  bool _bidLoading = false;

  /// Bouton de paiement en chargement : envoi lancé ([_submittingNotifier])
  /// ou demande en cours côté BLoC ([_bidLoading]).
  final _payBusyNotifier = ValueNotifier<bool>(false);

  // ── Moyen de paiement ───────────────────────────────────────────────────────
  // Initialisé dans initState : le défaut dépend de widget.announcement
  // (carte si le trajet l'accepte, sinon le premier moyen disponible).
  late final ValueNotifier<BidPaymentMethod> _methodNotifier;

  /// Moyens proposés au récapitulatif, dans l'ordre de l'ancien sélecteur.
  /// Jamais vide : un trajet sans moyen honorable garde l'ancien repli.
  List<BidPaymentMethod> get _paymentMethods {
    final methods = [
      if (_isStripeAvailable) BidPaymentMethod.stripe,
      if (_isMobileMoneyAvailable) BidPaymentMethod.mobileMoney,
      if (_isCashAvailable) BidPaymentMethod.cash,
    ];
    // Achat en ligne : jamais les espèces au lot 1. Seule source de la liste :
    // celle de l'éligibilité (`shoppingEligibilityFor`), donc jamais vide ;
    // vide malgré tout, le parcours ordinaire garde la main plutôt que
    // d'offrir une liste vide au récapitulatif.
    if (_isShopping) {
      final online = shoppingTransportMethods(widget.announcement);
      if (online.isNotEmpty) return online;
    }
    return methods.isEmpty ? const [BidPaymentMethod.mobileMoney] : methods;
  }

  /// Moyen envoyé pour un achat en ligne : le choix du récapitulatif, ramené
  /// sur un moyen proposé (jamais les espèces, même choisies avant).
  BidPaymentMethod get _shoppingMethod {
    final methods = _paymentMethods;
    final chosen = _methodNotifier.value;
    return methods.contains(chosen) ? chosen : defaultSummaryMethod(methods);
  }

  /// Passage à l'achat en ligne : le moyen du parcours ordinaire est gardé,
  /// et remplacé tout de suite s'il n'est pas proposé (espèces). Retour au
  /// colis ordinaire : ce moyen revient s'il est toujours proposé, sinon le
  /// défaut du parcours ordinaire.
  void _onShoppingToggled() {
    final methods = _paymentMethods;
    if (_isShopping) {
      _ordinaryMethod = _methodNotifier.value;
      if (!methods.contains(_methodNotifier.value)) {
        _methodNotifier.value = defaultSummaryMethod(methods);
      }
      _prefillShoppingValue();
      return;
    }
    final saved = _ordinaryMethod;
    _ordinaryMethod = null;
    _methodNotifier.value = saved != null && methods.contains(saved)
        ? saved
        : defaultSummaryMethod(methods);
  }

  /// Achat en ligne incomplet au moment d'envoyer (capture retirée, valeur
  /// effacée) : rien ne part, le message le dit et l'écran 2 revient.
  void _onShoppingIncomplete() {
    _showError(context.l10n.shoppingIncompleteError);
    _wizard.goTo(CreateBidStep.parcel);
  }

  /// Valeur de la commande proposée à partir des articles de la sélection
  /// (somme de leurs prix dans la devise du trajet), seulement si le champ
  /// est vide : une valeur saisie n'est jamais écrasée. Au passage en achat
  /// en ligne, dont celui du brouillon à l'ouverture.
  void _prefillShoppingValue() {
    final shopping = _shopping;
    if (shopping == null || _parcelValueCtrl.text.trim().isNotEmpty) return;
    final suggested = shopping.suggestedParcelValue(_currency.code);
    if (suggested == null) return;
    _parcelValueCtrl.text = ParcelValueField.initialText(suggested, _currency);
  }

  /// Refus du back sur l'achat en ligne (preuve du panier, article refusé,
  /// champ de l'achat invalide) : un message de l'app, jamais le texte
  /// technique du serveur, et retour à l'écran 2. Faux pour toute autre
  /// erreur, qui garde le catalogue habituel.
  ///
  /// Preuve refusée alors que des articles partaient : le back est antérieur
  /// à yadony-back #846 et ignore `items`. La capture devient obligatoire
  /// pour cette demande ([ShoppingPurchaseController.requireCapture]), son
  /// cadre est signalé d'office et « Suivant » attend la capture : sans
  /// elle, la même demande serait refusée en boucle.
  bool _onShoppingRefused(AppException error) {
    final shopping = _shopping;
    if (shopping == null || !_isShopping) return false;
    final refusal = shoppingRequestRefusalOf(error);
    if (refusal == null) return false;
    final l = context.l10n;
    final withItems = shopping.items.value.isNotEmpty;
    if (refusal == ShoppingRequestRefusal.proof && withItems) {
      shopping.requireCapture();
    }
    _showError(switch (refusal) {
      ShoppingRequestRefusal.proof when withItems =>
        l.shoppingCartCaptureAlsoRequired,
      ShoppingRequestRefusal.proof => l.shoppingMissingCapture,
      ShoppingRequestRefusal.items => l.shoppingItemsRefused,
      ShoppingRequestRefusal.incomplete => l.shoppingIncompleteError,
    });
    final missing = missingFieldsFor(CreateBidStep.parcel, _snapshot());
    _wizard.goTo(
      CreateBidStep.parcel,
      highlighted: {
        if (refusal == ShoppingRequestRefusal.proof &&
            missing.contains(CreateBidField.cartProof))
          CreateBidField.cartProof,
      },
    );
    return true;
  }

  /// Net voyageur. `null` seulement pour un lecteur anonyme (le backend
  /// masque le net) ; cet écran de création d'offre exige d'être connecté,
  /// donc `null` n'arrive pas en pratique, mais le type suit le modèle.
  double? get _pricePerKg => widget.announcement.pricePerKg;

  /// Grille pure (pas de prix/kg) : le contenu se déduit des articles
  /// choisis. Un net absent compte comme « pas de tarif au kilo », même
  /// bucket que `0.0`.
  bool get _isGridOnly {
    final price = _pricePerKg;
    return widget.announcement.priceGridItems.isNotEmpty &&
        (price == null || price <= 0);
  }

  /// Libellés des articles de grille sélectionnés (quantité > 0), comptés dans
  /// `contentCategory`. En proposition de prix, les articles hors grille
  /// ajoutés par l'expéditeur en font partie : il peut envoyer un contenu
  /// absent de la liste du voyageur (FLUTTER-4A).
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
      description: _otherText ?? '',
      quantities: _gridQuantitiesNotifier.value,
      dismissed: _dismissedSuggestionsNotifier.value,
    );
  }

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

  /// Texte de « Autre », seulement si la puce est cochée et le texte non vide.
  String? get _otherText {
    if (!_otherSelectedNotifier.value) return null;
    final text = _otherCtrl.text.trim();
    return text.isEmpty ? null : text;
  }

  /// Contenu déclaré : contenus cochés, texte de « Autre » comme catégorie
  /// libre, et articles de grille choisis (FLUTTER-ET). Jamais plus de 500
  /// caractères, la limite du back ([joinBidContentCategories]).
  String get _contentCategoryValue {
    final other = _otherText;
    return joinBidContentCategories({
      ..._categoriesNotifier.value,
      if (other != null) other.replaceAll(',', ' ').trim(),
      ..._gridDerivedCategories,
    });
  }

  /// Description envoyée au voyageur : contenus cochés puis texte de
  /// « Autre ». Sans rien de coché alors que des articles de grille sont
  /// choisis, elle reprend les articles (« 2 × Valise ») : le back l'exige
  /// (`@NotBlank`), et le voyageur lit ainsi ce que contient le colis.
  String get _descriptionValue {
    final declared = [..._categoriesNotifier.value, ?_otherText].join(', ');
    if (declared.isNotEmpty || !_hasGridItemsSelected) return declared;
    final q = _gridQuantitiesNotifier.value;
    return [
      for (final item in widget.announcement.priceGridItems)
        if ((q[item.id] ?? 0) > 0) '${q[item.id]} × ${item.label}',
    ].join(', ');
  }

  /// Catalogue proposé à l'expéditeur, sans jamais un type refusé par le
  /// voyageur : sans liste d'acceptés, tout le catalogue était proposé, refus
  /// compris, et le choix refusé s'effaçait aussitôt (Sentry FLUTTER-8C).
  List<String> get _acceptedCategories => acceptedContentLabels(
    accepted: widget.announcement.acceptedContentTypes,
    catalogLabels: _catalogNotifier.value.map((c) => c.label).toList(),
    refused: _refusedCategories,
  );

  List<String> get _refusedCategories =>
      widget.announcement.refusedTypes ?? const [];

  /// Contenu refusé par le voyageur que nomme le texte de « Autre » (même
  /// texte à la casse près, ou mot entier du texte), `null` sinon. Reprend la
  /// règle FLUTTER-8C de l'ancien choix de contenu : le back refuserait la
  /// demande au moment de payer (R11).
  String? get _otherRefusedCategory {
    final text = _otherText?.toLowerCase();
    if (text == null) return null;
    for (final refused in _refusedCategories) {
      final word = refused.trim().toLowerCase();
      if (word.isEmpty) continue;
      if (text == word) return refused;
      final whole = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(word)}(?![\\p{L}\\p{N}])',
        unicode: true,
      );
      if (whole.hasMatch(text)) return refused;
    }
    return null;
  }

  /// Le back propose la désignation d'un compte Yadony : sinon la carte « Le
  /// destinataire a un compte Yadony » n'existe pas à l'écran 3.
  bool get _designationOffered =>
      getIt.isRegistered<RecipientInvitationRepository>() &&
      getIt<RecipientInvitationRepository>().parcelDesignationOffered;

  /// Ce que l'utilisateur a saisi, pour les champs manquants du parcours.
  CreateBidSnapshot _snapshot() {
    final base = _ordinarySnapshot();
    return _shopping?.applyTo(base) ?? base;
  }

  CreateBidSnapshot _ordinarySnapshot() => CreateBidSnapshot(
    kgPricing: (_pricePerKg ?? 0) > 0,
    gridOnly: _isGridOnly,
    negotiation: widget.negotiation,
    weightKg: _weightNotifier.value,
    hasGridItems: _hasGridItemsSelected,
    hasCustomItems: widget.negotiation && _customItemsNotifier.value.isNotEmpty,
    proposalPrice: widget.negotiation ? _readProposal() : null,
    readyPhotos: _photosCubit.readyKeys.length,
    uploadingPhotos: _photosCubit.state
        .where((p) => p.status == BidPhotoUploadStatus.uploading)
        .length,
    contents: _categoriesNotifier.value,
    otherSelected: _otherSelectedNotifier.value,
    otherText: _otherCtrl.text,
    otherRefused: _otherRefusedCategory != null,
    pendingGridSuggestion: _gridSuggestions.isNotEmpty,
    recipientIsYadonyUser:
        _hasDesignatedUser ||
        (_yadonyAccountNotifier.value && _designationOffered),
    recipientUsername: _recipientSection.username,
    recipientName: _recipientNameCtrl.text,
    recipientPhone: _recipientPhoneCtrl.text,
    recipientPhoneValid: _recipientPhoneValid,
    parcelValue: _parcelValueNotifier.value,
    customsAccepted: _disclaimerNotifier.value,
  );

  /// Tout ce que l'utilisateur peut changer dans les écrans 1 à 3 : chaque
  /// changement retire du surlignage orange les champs désormais remplis.
  List<Listenable> get _wizardSources => [
    _weightNotifier,
    _gridQuantitiesNotifier,
    _customItemsNotifier,
    _proposalCtrl,
    _categoriesNotifier,
    _otherSelectedNotifier,
    _otherCtrl,
    _dismissedSuggestionsNotifier,
    _recipientNameCtrl,
    _recipientPhoneCtrl,
    _recipientSection.designatedUsername,
    _yadonyAccountNotifier,
    _parcelValueNotifier,
    _disclaimerNotifier,
    ?_shopping?.listenable,
  ];

  void _refreshWizard() {
    if (_wizard.isClosed) return;
    _wizard.refresh(_snapshot());
  }

  @override
  void initState() {
    super.initState();
    final gridIds = {
      for (final item in widget.announcement.priceGridItems) item.id,
    };
    _gridQuantitiesNotifier.value = {
      for (final e in widget.initialGridQuantities.entries)
        if (e.value > 0 && gridIds.contains(e.key)) e.key: e.value,
    };
    _bidBloc = getIt<BidBloc>();
    _paymentBloc = getIt<PaymentBloc>();
    _photosCubit = getIt<BidPhotosCubit>();
    _negotiationBloc = widget.negotiation ? getIt<BidNegotiationBloc>() : null;
    // Hors de l'app (tests d'écran sans DI du parcours) : rien n'est mesuré.
    _wizard = getIt.isRegistered<CreateBidWizardCubit>()
        ? getIt<CreateBidWizardCubit>()
        : CreateBidWizardCubit(null);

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
      defaultSummaryMethod(_paymentMethods),
    );

    // Toujours 0 au départ : « Suivant » réclame le poids (ou un article) à
    // l'écran 1.
    _weightNotifier = ValueNotifier<double>(0.0);

    _parcelValueCtrl.addListener(_onParcelValueTextChanged);
    _parcelValueNotifier.addListener(_onParcelValueChanged);
    // Après les écouteurs de la valeur : un brouillon de la sélection peut
    // la préremplir (`_prefillShoppingValue`).
    _initShopping();

    _weightNotifier.addListener(_invalidateQuote);
    _gridQuantitiesNotifier.addListener(_invalidateQuote);
    _weightNotifier.addListener(_scheduleAutoQuote);
    _gridQuantitiesNotifier.addListener(_scheduleAutoQuote);
    // Poids prérempli à l'ouverture : le devis serveur part aussi sans
    // attendre un premier changement, pour que les frais de service affichés
    // soient ceux qui seront prélevés.
    _scheduleAutoQuote();
    _quoteNotifier.addListener(_syncPromoApplied);
    _submittingNotifier.addListener(_syncPayBusy);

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

    for (final l in _wizardSources) {
      l.addListener(_refreshWizard);
    }

    unawaited(_loadCatalog());
    for (final l in _dirtySources) {
      l.addListener(_recomputeDirty);
    }
    _photosSub = _photosCubit.stream.listen((_) {
      _recomputeDirty();
      _refreshWizard();
    });
    _captureInitialSignature();
    // Premier écran du parcours : les suivants sont mesurés par le cubit.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _wizard.opened();
    });
  }

  /// Achat en ligne : rien sans le drapeau. Allumé, le choix s'affiche à
  /// l'écran 2 ; la saisie n'existe que pour un trajet éligible.
  void _initShopping() {
    final cfg = shoppingConfig();
    if (!cfg.enabled) return;
    _shoppingConfig = cfg;
    final eligibility = shoppingEligibilityFor(widget.announcement, cfg);
    _shoppingEligibility = eligibility;
    if (!eligibility.eligible) return;
    final shopping = _shopping = ShoppingPurchaseController(
      capture: getIt<BidPhotosCubit>(),
      // Images des articles de la sélection, téléversées à l'ouverture.
      repository: getIt.isRegistered<BidRepository>()
          ? getIt<BidRepository>()
          : null,
      analytics: getIt.isRegistered<AnalyticsService>()
          ? getIt<AnalyticsService>()
          : null,
    )..online.addListener(_onShoppingToggled);
    // Panier gardé par « Trouver un voyageur » de la vitrine : prérempli,
    // une fois `_shopping` posé (le passage en ligne relit le moyen et la
    // valeur suggérée).
    shopping.applyPendingDraft();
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

  /// Saleté observable, lue par la croix et le retour du premier écran.
  final _isDirtyNotifier = ValueNotifier<bool>(false);

  void _recomputeDirty() {
    _isDirtyNotifier.value =
        _initialSignature != null && _formSignature != _initialSignature;
  }

  /// Tout ce que l'utilisateur peut saisir, pour brancher `_recomputeDirty`.
  List<Listenable> get _dirtySources => [
    _otherSelectedNotifier,
    _otherCtrl,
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
    _yadonyAccountNotifier,
    _proposalCtrl,
    _customItemsNotifier,
    ?_shopping?.listenable,
  ];

  /// Les photos vivent dans un `Cubit`, pas un `Listenable` : on suit son flux.
  StreamSubscription<void>? _photosSub;

  /// Sortie demandée (croix, ou retour sur le premier écran).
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
    for (final l in _wizardSources) {
      l.removeListener(_refreshWizard);
    }
    unawaited(_photosSub?.cancel());
    _shopping?.online.removeListener(_onShoppingToggled);
    _shopping?.dispose();
    if (widget.negotiation) {
      _customItemsNotifier.removeListener(_syncProposal);
      _weightNotifier.removeListener(_syncProposal);
      _gridQuantitiesNotifier.removeListener(_syncProposal);
      _quoteNotifier.removeListener(_syncProposal);
      _negotiationBloc?.close();
    }
    _submittingNotifier.removeListener(_syncPayBusy);
    _quoteNotifier.removeListener(_syncPromoApplied);
    unawaited(_wizard.close());
    _scrollCtrl.dispose();
    _customItemsNotifier.dispose();
    _submittingNotifier.dispose();
    _payBusyNotifier.dispose();
    unawaited(_kycGate?.close());
    _proposalCtrl.dispose();
    _isDirtyNotifier.dispose();
    _bidBloc.close();
    _paymentBloc.close();
    _photosCubit.close();
    _otherCtrl.dispose();
    _otherSelectedNotifier.dispose();
    _yadonyAccountNotifier.dispose();
    _recipientNameCtrl.dispose();
    _recipientPhoneCtrl.dispose();
    _recipientSection.dispose();
    _promoCtrl.dispose();
    _parcelValueCtrl.removeListener(_onParcelValueTextChanged);
    _parcelValueCtrl.dispose();
    _parcelValueNotifier.removeListener(_onParcelValueChanged);
    _parcelValueNotifier.dispose();
    _weightNotifier.removeListener(_invalidateQuote);
    _gridQuantitiesNotifier.removeListener(_invalidateQuote);
    _weightNotifier.removeListener(_scheduleAutoQuote);
    _gridQuantitiesNotifier.removeListener(_scheduleAutoQuote);
    _autoQuoteTimer?.cancel();
    _quoteNotifier.dispose();
    _promoErrorNotifier.dispose();
    _quoteLoadingNotifier.dispose();
    _promoAppliedLabelNotifier.dispose();
    _weightNotifier.dispose();
    _categoriesNotifier.dispose();
    _catalogNotifier.dispose();
    _disclaimerNotifier.dispose();
    _gridQuantitiesNotifier.dispose();
    _dismissedSuggestionsNotifier.dispose();
    _methodNotifier.dispose();
    super.dispose();
  }

  // ── Bouton de paiement et feuille du code promo ─────────────────────────────

  void _syncPayBusy() {
    _payBusyNotifier.value = _submittingNotifier.value || _bidLoading;
  }

  /// Ligne verte (ou d'information) de la feuille du code, d'après le devis.
  void _syncPromoApplied() {
    if (!mounted) return;
    final quote = _quoteNotifier.value;
    final l = context.l10n;
    _promoAppliedLabelNotifier.value = switch (quote) {
      BidQuoteResponse(promoIneffectiveBecauseMinimum: true) =>
        l.promoIneffectiveCommissionMinimum,
      BidQuoteResponse(promoApplied: true, :final promoLabel) =>
        promoLabel ?? l.bidCreatePromoAppliedDefaultLabel,
      _ => null,
    };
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
    _disclaimerNotifier.value = false;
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

  /// Réécrit le champ au format international quand la saisie le permet. À
  /// la perte de focus et en quittant l'écran 3 : le numéro part tel quel.
  /// Une saisie invalide est signalée en orange par « Suivant ».
  void _applyRecipientPhoneFormat() {
    final raw = _recipientPhoneCtrl.text;
    if (raw.trim().isEmpty) return;
    final intl = _recipientPhoneIntl;
    if (kRecipientPhoneE164.hasMatch(intl) && intl != raw) {
      _recipientPhoneCtrl.text = intl;
    }
  }

  /// Destinataire choisi par son identifiant Yadony : nom et numéro ne sont
  /// ni demandés ni envoyés.
  bool get _hasDesignatedUser => _recipientSection.username != null;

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
    final shopping = _isShopping ? _shopping!.details() : null;
    if (proposed == null ||
        parcelValue == null ||
        (_isShopping && shopping == null)) {
      _submittingNotifier.value = false;
      if (_isShopping) _onShoppingIncomplete();
      return;
    }
    final method = _isShopping ? _shoppingMethod : _methodNotifier.value;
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
        // Achat en ligne : pas de photo du colis, le panier part à part.
        photoKeys: shopping == null ? _photosCubit.readyKeys : null,
        customItems: _customItemsNotifier.value
            .map((item) => item.toJson())
            .toList(),
        gridItems: _selectedGridItems(),
        parcelValue: parcelValue,
        customsRiskAcknowledged: _customsRiskAcknowledged,
        shopping: shopping,
      ),
    );
  }

  void _onNegotiationState(BuildContext context, BidNegotiationState state) {
    if (state is BidNegotiationLoaded &&
        state.action == BidNegotiationAction.proposed) {
      _kycGate?.publicationSucceeded();
      _shopping?.requestSent();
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
      if (_onShoppingRefused(state.error)) return;
      unawaited(ErrorPresenter.show(context, state.error));
    }
  }

  /// Total expéditeur, frais de service inclus : le devis serveur dès qu'il
  /// existe (il porte les promos), le calcul local sinon. Même somme sur
  /// l'écran 1, le récapitulatif, le bouton et la feuille de paiement.
  double _computeStripeTotal() {
    final quote = _quoteNotifier.value;
    if (quote is BidQuoteResponse) return quote.totalEur;
    return _localSenderTotal();
  }

  /// Total formaté dans la devise du trajet.
  String get _formattedTotal =>
      formatPriceIn(_computeStripeTotal(), widget.announcement.currency);

  /// Prix de l'écran 1 : `null` tant qu'il n'y a rien à payer.
  String? get _priceLabel => _computeStripeTotal() > 0 ? _formattedTotal : null;

  /// Prix au kilo de l'écran 1, frais inclus, tiré du même total que
  /// [_priceLabel] : la part du poids dans le total (au prorata des nets,
  /// comme le détail du prix), divisée par le poids. `null` sans poids ou sans
  /// tarif au kilo.
  String? get _perKgLabel {
    final kg = _weightNotifier.value;
    if (kg <= 0 || (_pricePerKg ?? 0) <= 0) return null;
    final quoteVal = _quoteNotifier.value;
    final quote = quoteVal is BidQuoteResponse ? quoteVal : null;
    final total = _computeStripeTotal();
    final kgNet = quote?.kgNetEur ?? _kgNet(kg);
    final gridNet =
        quote?.gridNetEur ??
        (commissionGridActive
            ? _gridDisplayTotal()
            : netForSenderGross(
                _gridDisplayTotal(),
                widget.announcement.currency,
                legacy: true,
              ));
    final net = kgNet + gridNet;
    if (net <= 0 || total <= 0) return null;
    return formatPriceIn(
      total * (kgNet / net) / kg,
      widget.announcement.currency,
    );
  }

  // ── Content helpers ─────────────────────────────────────────────────────────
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
        _submittingNotifier.value ||
        _netTotal() <= 0) {
      return;
    }
    _autoQuoteTimer = Timer(_autoQuoteDebounce, _requestAutoQuote);
  }

  void _requestAutoQuote() {
    if (!mounted || _submittingNotifier.value) return;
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

  // ── Navigation du parcours ──────────────────────────────────────────────────

  /// « Suivant » des écrans 1 à 3. En quittant l'écran 3 : le numéro passe au
  /// format international, puis, si l'écran est complet, le destinataire
  /// saisi est enregistré tant que `RecipientSection` est encore montée (le
  /// récapitulatif la démonte avant `BidCreated`/`BidCheckoutReady`).
  ///
  /// Le devis de fond en attente n'est pas annulé ici : le récapitulatif doit
  /// montrer le total que le serveur prélèvera. C'est l'envoi qui l'annule, et
  /// [_onBidState] écarte un devis de fond reçu pendant l'envoi.
  void _onNext() {
    final leavingRecipient = _wizard.state.step == CreateBidStep.recipient;
    if (leavingRecipient) _applyRecipientPhoneFormat();
    final advanced = _wizard.next(_snapshot());
    if (!advanced || !leavingRecipient) return;
    _recipientSection.maybeSaveManualEntry();
  }

  /// Écran précédent (bouton ou retour système), jamais pendant l'envoi :
  /// l'écran ne change pas sous une demande en cours.
  void _previous() {
    if (_payBusyNotifier.value) return;
    _wizard.previous();
  }

  /// Tuile du récapitulatif (ou ligne du prix proposé), inactive pendant
  /// l'envoi.
  void _editFromSummary(CreateBidStep step) {
    if (_payBusyNotifier.value) return;
    _wizard.goTo(step);
  }

  /// Prix proposé formaté dans la devise du trajet, pour le récapitulatif.
  String get _formattedProposal {
    final proposal = _readProposal();
    return proposal == null
        ? _proposalCtrl.text
        : formatPriceIn(proposal, widget.announcement.currency);
  }

  /// Nouvel écran (Suivant, Précédent, tuile du récapitulatif) : il s'ouvre
  /// en haut. Le défilement vers le premier champ manquant ne change pas
  /// d'écran, il n'est donc jamais annulé ici.
  void _onStepChanged() {
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
  }

  /// Bouton de l'écran 4 : la date limite de dépôt a pu passer pendant la
  /// saisie, puis offre (paiement ou envoi) ou proposition de prix.
  void _onPay() {
    if (_handoverClosed()) return;
    if (widget.negotiation) {
      _submitNegotiation();
    } else {
      _confirmPayment();
    }
  }

  void _openPromoSheet() => unawaited(
    PromoCodeSheet.show(
      context,
      ctrl: _promoCtrl,
      error: _promoErrorNotifier,
      onApply: _applyPromoCode,
      loading: _quoteLoadingNotifier,
      appliedLabel: _promoAppliedLabelNotifier,
    ),
  );

  /// Données de l'offre, lues au moment d'envoyer. `null` sans valeur
  /// estimée (le parcours la réclame à l'écran 3).
  _CollectedFormData? _collectFormData() {
    final parcelValue = _parcelValueNotifier.value;
    if (parcelValue == null) return null;
    // Achat en ligne incomplet : rien ne part, jamais une demande ordinaire
    // à la place.
    final shopping = _isShopping ? _shopping!.details() : null;
    if (_isShopping && shopping == null) return null;
    final promoCode = _promoCtrl.text.trim().isNotEmpty
        ? _promoCtrl.text.trim()
        : null;
    return _CollectedFormData(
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
      // Achat en ligne : pas de photo du colis, le panier part à part.
      photoKeys: shopping == null ? _photosCubit.readyKeys : null,
      parcelValue: parcelValue,
      customsRiskAcknowledged: _customsRiskAcknowledged,
      shopping: shopping,
    );
  }

  /// Bouton final de l'offre : envoie, après la vérification d'identité si le
  /// voyageur l'exige.
  void _confirmPayment() => unawaited(_sendWithIdentityCheck(_sendBid));

  void _sendBid() {
    _autoQuoteTimer?.cancel();
    final data = _collectFormData();
    if (data == null) {
      _submittingNotifier.value = false;
      if (_isShopping) _onShoppingIncomplete();
      return;
    }
    final method = data.shopping != null
        ? _shoppingMethod
        : _methodNotifier.value;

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
          shopping: data.shopping,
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
          shopping: data.shopping,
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
    _bidLoading = state is BidLoading;
    _syncPayBusy();
    _quoteLoadingNotifier.value = state is BidQuoteLoading;
    if (state is BidCreated) {
      _kycGate?.publicationSucceeded();
      _shopping?.requestSent();
      context.pop();
      if (context.mounted) {
        _showOfflinePaymentSuccess(context, state.bid);
      }
    } else if (state is BidCheckoutReady) {
      _kycGate?.publicationSucceeded();
      _shopping?.requestSent();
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
      // Écarté aussi pendant l'envoi de l'offre.
      if (key != null &&
          (key != _quoteInputsKey ||
              _quoteNotifier.value != null ||
              _submittingNotifier.value)) {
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
      if (_onShoppingRefused(state.error)) return;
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

  /// Sous-titre de l'en-tête : « Paris → Dakar · sam. 20 déc. ».
  String _routeLabel(BuildContext context) {
    final a = widget.announcement;
    final date = DateFormat(
      'EEE d MMM',
      context.l10n.localeName,
    ).format(a.departureDate);
    return '${a.departureCity} → ${a.arrivalCity} · $date';
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<BidBloc>.value(value: _bidBloc),
        BlocProvider<PaymentBloc>.value(value: _paymentBloc),
        BlocProvider<BidPhotosCubit>.value(value: _photosCubit),
        BlocProvider<CreateBidWizardCubit>.value(value: _wizard),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<CreateBidWizardCubit, CreateBidWizardState>(
            listenWhen: (prev, next) => prev.step != next.step,
            listener: (_, _) => _onStepChanged(),
          ),
          BlocListener<BidBloc, BidState>(listener: _onBidState),
          BlocListener<PaymentBloc, PaymentState>(listener: _onPaymentState),
          if (_negotiationBloc != null)
            BlocListener<BidNegotiationBloc, BidNegotiationState>(
              bloc: _negotiationBloc,
              listener: _onNegotiationState,
            ),
        ],
        child: BlocBuilder<CreateBidWizardCubit, CreateBidWizardState>(
          builder: (context, state) {
            final step = state.step;
            if (step.index != _shownStepIndex) {
              _forward = step.index > _shownStepIndex;
              _shownStepIndex = step.index;
            }
            void exit() => unawaited(_handleExitRequest());
            return CreateBidWizardScaffold(
              step: step,
              scrollController: _scrollCtrl,
              routeLabel: _routeLabel(context),
              onClose: exit,
              onBack: step == CreateBidStep.weight ? exit : _previous,
              body: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, ?current],
                ),
                transitionBuilder: (child, animation) => _slideFade(
                  child,
                  animation,
                  incoming: child.key == ValueKey(step),
                ),
                child: KeyedSubtree(
                  key: ValueKey(step),
                  child: _buildStep(context, state),
                ),
              ),
              bottom: step == CreateBidStep.summary
                  ? _buildSummaryBottom(context)
                  : CreateBidNavBar(
                      step: step,
                      onNext: _onNext,
                      onPrevious: _previous,
                      showMissingHint: state.highlighted.isNotEmpty,
                    ),
            );
          },
        ),
      ),
    );
  }

  /// Glissement horizontal de 24 px et fondu : l'écran suivant arrive de la
  /// droite quand on avance, de la gauche quand on recule ; l'écran quitté
  /// part du côté opposé.
  Widget _slideFade(
    Widget child,
    Animation<double> animation, {
    required bool incoming,
  }) {
    final direction = (_forward ? 1.0 : -1.0) * (incoming ? 1.0 : -1.0);
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(direction * 24 * (1 - animation.value), 0),
          child: child,
        ),
        child: child,
      ),
    );
  }

  Widget _buildStep(BuildContext context, CreateBidWizardState state) =>
      switch (state.step) {
        CreateBidStep.weight => _buildWeightStep(state),
        CreateBidStep.parcel => _buildParcelStep(state),
        CreateBidStep.recipient => _withShoppingProgress(
          _buildRecipientStep(state),
        ),
        CreateBidStep.summary => _withShoppingProgress(_buildSummaryStep()),
      };

  /// Achat en ligne : « Étape 1 sur 6 : Votre panier » en tête de l'écran,
  /// sous la barre de progression du parcours. Rien pour un colis ordinaire.
  Widget _withShoppingProgress(Widget step) {
    if (!_isShopping) return step;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ShoppingProgressHeader(step: kShoppingSenderStepCart),
        const SizedBox(height: DonySpacing.lg),
        step,
      ],
    );
  }

  /// Écran 1 : le prix suit le poids, les articles et le devis.
  Widget _buildWeightStep(CreateBidWizardState state) => ListenableBuilder(
    listenable: Listenable.merge([
      _weightNotifier,
      _gridQuantitiesNotifier,
      _quoteNotifier,
    ]),
    builder: (context, _) => WeightStep(
      announcement: widget.announcement,
      weight: _weightNotifier,
      gridQuantities: _gridQuantitiesNotifier,
      customItems: _customItemsNotifier,
      proposalCtrl: _proposalCtrl,
      negotiation: widget.negotiation,
      priceLabel: _priceLabel,
      perKgLabel: _perKgLabel,
      highlighted: state.highlighted,
      attempt: state.attempt,
    ),
  );

  /// Écran 2 : la suggestion d'article et le refus de « Autre » suivent la
  /// saisie.
  Widget _buildParcelStep(CreateBidWizardState state) => ListenableBuilder(
    listenable: Listenable.merge([
      _categoriesNotifier,
      _otherSelectedNotifier,
      _otherCtrl,
      _dismissedSuggestionsNotifier,
      _gridQuantitiesNotifier,
      _catalogNotifier,
      // Achat en ligne : changement d'écran, valeur (encart douane).
      ?_shopping?.online,
      if (_shopping != null) _parcelValueNotifier,
    ]),
    builder: (context, _) {
      final l = context.l10n;
      final refused = _otherRefusedCategory;
      final otherMessage = refused == null
          ? null
          : l.bidCreateContentRefusedByTraveler(
              contentCategoryDisplayName(l, refused),
            );
      final shopping = _shopping;
      if (shopping != null && shopping.online.value) {
        return _buildShoppingStep(state, shopping, otherMessage);
      }
      return ParcelStep(
        header: _shoppingChoice(),
        acceptedContents: _acceptedCategories,
        refusedContents: _refusedCategories,
        contents: _categoriesNotifier,
        otherSelected: _otherSelectedNotifier,
        otherCtrl: _otherCtrl,
        gridSuggestions: _gridSuggestions,
        currency: widget.announcement.currency,
        onAddSuggestion: _addSuggestedItem,
        onDismissSuggestion: _dismissSuggestedItem,
        highlighted: state.highlighted,
        attempt: state.attempt,
        otherMessage: otherMessage,
      );
    },
  );

  /// Choix « J'ai déjà le colis / Je l'achète en ligne », nul quand l'achat
  /// en ligne est éteint.
  Widget? _shoppingChoice() {
    final eligibility = _shoppingEligibility;
    if (eligibility == null) return null;
    return ShoppingBuyOnlineChoice(
      eligibility: eligibility,
      online: _shopping?.online,
      departureCity: widget.announcement.departureCity,
      minDays: shoppingMinDaysBeforeDeparture(_shoppingConfig),
    );
  }

  /// Écran 2 d'un achat en ligne : « Qu'est-ce que vous achetez ? ».
  Widget _buildShoppingStep(
    CreateBidWizardState state,
    ShoppingPurchaseController shopping,
    String? otherMessage,
  ) {
    final window = shoppingDeliveryWindow(widget.announcement, _shoppingConfig);
    return _withShoppingProgress(
      ShoppingPurchaseStep(
        controller: shopping,
        header: _shoppingChoice()!,
        acceptedContents: _acceptedCategories,
        refusedContents: _refusedCategories,
        contents: _categoriesNotifier,
        otherSelected: _otherSelectedNotifier,
        otherCtrl: _otherCtrl,
        otherMessage: otherMessage,
        valueCtrl: _parcelValueCtrl,
        currency: widget.announcement.currency,
        highValue: _isHighValue,
        firstDate: window.first,
        lastDate: window.last,
        minDays: shoppingMinDaysBeforeDeparture(_shoppingConfig),
        gridSuggestions: _gridSuggestions,
        onAddSuggestion: _addSuggestedItem,
        onDismissSuggestion: _dismissSuggestedItem,
        highlighted: state.highlighted,
        attempt: state.attempt,
      ),
    );
  }

  /// Écran 3 : l'encart douane suit la valeur saisie (grande valeur).
  Widget _buildRecipientStep(CreateBidWizardState state) =>
      ValueListenableBuilder<double?>(
        valueListenable: _parcelValueNotifier,
        builder: (context, _, _) => RecipientStep(
          recipient: _recipientSection,
          nameCtrl: _recipientNameCtrl,
          phoneCtrl: _recipientPhoneCtrl,
          valueCtrl: _parcelValueCtrl,
          currency: _currency,
          highValue: _isHighValue,
          customsAccepted: _disclaimerNotifier,
          yadonyAccount: _yadonyAccountNotifier,
          highlighted: state.highlighted,
          attempt: state.attempt,
          fallbackCity: widget.announcement.arrivalCity,
          fallbackCountry: widget.announcement.arrivalCountryCode,
          onPhoneFocusLost: _applyRecipientPhoneFormat,
          // Achat en ligne : la valeur de la commande est à l'écran 2.
          showValue: !_isShopping,
        ),
      );

  /// Écran 4 : le total suit le moyen choisi et le devis (code promo).
  Widget _buildSummaryStep() => ListenableBuilder(
    listenable: Listenable.merge([_methodNotifier, _quoteNotifier]),
    builder: (context, _) {
      final l = context.l10n;
      final method = _methodNotifier.value;
      final shopping = _isShopping ? _shopping : null;
      return SummaryStep(
        tiles: _summaryTiles(l),
        methods: _paymentMethods,
        method: _methodNotifier,
        negotiation: widget.negotiation,
        header: shopping == null
            ? null
            : ShoppingSummaryCard.of(shopping, valueLabel: _readerParcelValue),
        payQuestion: shopping == null ? null : l.shoppingSummaryPayQuestion,
        totalLabel: shopping == null
            ? summaryTotalLabel(l, method)
            : shoppingSummaryTotalLabel(l, method),
        // En négociation, pas de total : la ligne « Votre proposition »
        // montre le prix proposé, qui seul part avec la demande.
        totalAmount: widget.negotiation ? null : _formattedTotal,
        proposalAmount: widget.negotiation ? _formattedProposal : null,
        locked: _payBusyNotifier,
        priceDetail: _buildPriceDetail(),
        notices: SummaryNotices(
          method: method,
          individualTraveler:
              widget.announcement.traveler?.travelerStatus ==
              TravelerStatus.individual,
          negotiation: widget.negotiation,
          shopping: shopping != null,
        ),
        onPromo: _openPromoSheet,
        onEdit: _editFromSummary,
      );
    },
  );

  /// Bas de l'écran 4 : bouton de paiement (« Payer 47,50 € », « Envoyer ma
  /// demande », « Envoyer ma proposition ») et « Précédent ».
  Widget _buildSummaryBottom(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_methodNotifier, _quoteNotifier]),
    builder: (context, _) => SummaryBottomBar(
      ctaLabel: summaryCtaLabel(
        context.l10n,
        _methodNotifier.value,
        _formattedTotal,
        negotiation: widget.negotiation,
      ),
      onPay: _onPay,
      onPrevious: _previous,
      submitting: _payBusyNotifier,
    ),
  );

  /// Tuiles du récapitulatif : poids, colis et photos, destinataire, valeur.
  List<SummaryTile> _summaryTiles(AppLocalizations l) {
    final kg = _weightNotifier.value;
    // Articles de grille, et en proposition de prix ceux hors grille.
    final items =
        _gridQuantitiesNotifier.value.values.fold<int>(0, (sum, q) => sum + q) +
        (widget.negotiation
            ? _customItemsNotifier.value.fold<int>(
                0,
                (sum, item) => sum + item.quantity,
              )
            : 0);
    final kgLabel = '${formatWeightValue(l.localeName, kg)} kg';
    final weightValue = kg > 0 && items > 0
        ? l.bidWizardTileWeightAndItems(kgLabel, l.bidWizardTileItems(items))
        : kg > 0
        ? kgLabel
        : l.bidWizardTileItems(items);
    final contents = [
      for (final c in _categoriesNotifier.value)
        contentCategoryDisplayName(l, c),
      ?_otherText,
    ];
    final username = _recipientSection.username;
    final valueLabel = _formattedParcelValue;
    final shopping = _isShopping;
    return [
      SummaryTile(
        label: l.bidWizardTileWeight,
        value: weightValue,
        step: CreateBidStep.weight,
      ),
      SummaryTile(
        label: shopping ? l.shoppingSummaryTilePurchase : l.bidWizardTileParcel,
        // Achat en ligne : pas de photo du colis à compter.
        value: shopping
            ? (contents.isNotEmpty
                  ? contents.join(', ')
                  : l.bidCreateSelectedItems(items))
            : l.bidWizardTileParcelValue(
                contents.isNotEmpty
                    ? contents.join(', ')
                    : l.bidCreateSelectedItems(items),
                l.bidWizardTilePhotos(_photosCubit.readyKeys.length),
              ),
        step: CreateBidStep.parcel,
      ),
      SummaryTile(
        label: l.bidWizardTileRecipient,
        value: username != null ? '@$username' : _recipientNameCtrl.text.trim(),
        step: CreateBidStep.recipient,
      ),
      SummaryTile(
        label: l.bidWizardTileValue,
        value: _disclaimerNotifier.value
            ? l.bidWizardTileCustomsSigned(valueLabel)
            : valueLabel,
        // Achat en ligne : la valeur se change à l'écran 2.
        step: shopping ? CreateBidStep.parcel : CreateBidStep.recipient,
      ),
    ];
  }

  /// Valeur de l'achat en ligne pour le lecteur (« ≈ 52 411 F CFA
  /// (79,90 €) », `shoppingPriceLabel`), vide sans valeur. Affichage
  /// seulement : la demande garde la valeur dans la devise du trajet.
  String get _readerParcelValue {
    final value = _parcelValueNotifier.value;
    return value == null
        ? ''
        : shoppingPriceLabel(
            context.l10n,
            value,
            widget.announcement.currency,
            reader: shoppingReaderCurrency(),
          );
  }

  /// Valeur estimée formatée dans la devise du trajet, vide sans valeur.
  String get _formattedParcelValue {
    final value = _parcelValueNotifier.value;
    return value == null
        ? ''
        : formatPriceIn(value, widget.announcement.currency);
  }

  /// Détail du prix (« Voir le détail » du récapitulatif) : prix du voyageur
  /// et frais de service, exprimés du point de vue de l'expéditeur.
  Widget _buildPriceDetail() {
    final weightKg = _weightNotifier.value;
    final quoteVal = _quoteNotifier.value;
    final quote = quoteVal is BidQuoteResponse ? quoteVal : null;
    if (commissionGridActive) {
      return _buildGridPriceBreakdown(weightKg, quote);
    }
    final kgPrice = widget.announcement.pricePerKg;
    final hasKgPricing = kgPrice != null && kgPrice > 0;
    final hasGridPricing = widget.announcement.priceGridItems.isNotEmpty;
    final gridTotal = _gridDisplayTotal();
    // Sans grille : taux unique historique, comme avant.
    final kgDisplayLocal = hasKgPricing
        ? flatRateGross(weightKg * kgPrice)
        : 0.0;
    final localTotal = kgDisplayLocal + gridTotal;

    // Tout le récapitulatif est exprimé du point de vue de l'EXPÉDITEUR,
    // commission comprise. C'est la somme qu'il remettra dans les deux modes :
    // en carte il règle le brut à Yadony, en espèces il remet ce même brut au
    // voyageur, sur le solde duquel Yadony prélève ensuite sa commission. Le
    // net du voyageur ne doit apparaître nulle part ici.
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
    // Les lignes se répartissent le TOTAL au prorata des parts nettes, plutôt
    // que d'appliquer un taux : sous promo, le taux porté par le devis n'est
    // pas toujours celui qui produit le total, et les lignes ne sommeraient
    // plus au montant annoncé.
    final netTotal = kgNet + gridNet;
    final kgLine = netTotal > 0 ? total * (kgNet / netTotal) : 0.0;
    final gridLine = netTotal > 0 ? total * (gridNet / netTotal) : 0.0;
    if (total <= 0) return const SizedBox.shrink();
    return PriceBreakdown(
      weightKg: weightKg,
      // Tarif/kg dérivé de la ligne expéditeur, jamais lu sur l'annonce : sous
      // promo le taux diffère du taux global, et « 5 kg × tarif » doit
      // toujours valoir la ligne affichée. `PriceBreakdown` n'affiche cette
      // valeur que si `weightKg > 0`.
      pricePerKg: weightKg > 0
          ? kgLine / weightKg
          : (widget.announcement.senderPricePerKg ?? 0),
      kgDisplay: kgLine,
      gridDisplay: gridLine,
      totalPrice: total,
      originalTotal: original,
      promoApplied: promoApplied,
      // Le devis déclare la devise de ses montants : c'est elle qui fait foi
      // dès qu'il existe, l'annonce ne sert que de repli.
      currency: quote?.currency ?? widget.announcement.currency,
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
    return PriceBreakdown(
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
