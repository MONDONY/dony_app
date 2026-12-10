// Étape 2 du formulaire "Publier un trajet" : Prix & Conditions.
// Extrait de create_announcement_bottom_sheet.dart — refactor pur, zéro changement
// de comportement.
import 'dart:async';

import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_field_mark.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/presentation/content_category_selector.dart';
import 'package:dony/features/matching/bloc/announcement_form_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_form_event.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/presentation/widgets/cash_commission_notice.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/_shared_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/currency_switch_confirm_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/payment_setup_notice.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_price_section.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/stripe_account/presentation/residence_country_settings.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Corps de l'étape 2 (Prix & Conditions) du formulaire de création d'annonce.
///
/// Tous les [ValueNotifier] et [TextEditingController] restent la propriété de
/// [_CreateAnnouncementContentState] — ils sont simplement passés en paramètre.
/// Le cycle de vie (create / dispose) reste entièrement dans le state parent.
class PrixConditionsStep extends StatelessWidget {
  final SupportedCurrency? currency;

  /// Devise de la grille de prix du profil (devise ACTIVE du voyageur),
  /// `null` si inconnue. Quand elle diffère de [currency], l'aperçu de grille
  /// montre les prix convertis comme le fera le backend à la publication.
  final SupportedCurrency? gridCurrency;
  final ValueNotifier<int> priceOptionNotifier;
  final ValueNotifier<double> customPriceNotifier;
  final ValueNotifier<double> availableKgNotifier;
  final ValueNotifier<bool> cashEnabledNotifier;

  /// Le voyageur garde la carte sur ce trajet (FLUTTER-FT). Coché par défaut,
  /// décochable seulement quand la carte est disponible (Stripe Connect prêt,
  /// devise éligible). Null : la carte suit le seul statut Stripe, comme
  /// avant FLUTTER-FT.
  final ValueNotifier<bool>? cardEnabledNotifier;

  /// Le voyageur accepte le paiement par mobile money (Orange Money, Wave,
  /// MTN via pawaPay). Bascule visible même hors zone CFA, mais désactivée
  /// (cf. [currencyNotifier] et [mobileMoneyAccountActive]).
  final ValueNotifier<bool> mobileMoneyEnabledNotifier;

  /// Devise courante, écoutée en direct pour activer/désactiver la bascule
  /// mobile money : seuls XOF et XAF (zone CFA) y sont éligibles. Distinct de
  /// [currency] (valeur déjà résolue, utilisée pour l'affichage des prix) —
  /// le parent transmet les deux.
  final ValueNotifier<SupportedCurrency> currencyNotifier;

  /// Le voyageur a activé son compte de versement mobile money
  /// (`MobileMoneyAccountBloc` côté écran). Tant que ce n'est pas le cas, la
  /// bascule reste désactivée même en zone CFA.
  final bool mobileMoneyAccountActive;

  /// Devises (codes ISO, ex. `XOF`) reçues par les comptes mobile money du
  /// voyageur, vide si inconnues ou sans compte. Le trajet ne peut accepter
  /// le mobile money que dans l'une d'elles ; sert aussi à proposer de le
  /// publier dans cette devise quand ce n'est pas le cas.
  final Set<String> mobileMoneyCurrencies;

  /// Devises des étapes ajoutées au voyage (FLUTTER-HP), lues au moment de
  /// confirmer un changement de devise : elles ne changent pas avec le
  /// premier trajet. `null` hors création d'un voyage.
  final List<SupportedCurrency> Function()? legCurrencies;

  /// Appelé au retour de l'écran d'activation du mobile money, ouvert depuis
  /// l'encart « Activer le mobile money ». Le parent y recharge son
  /// `MobileMoneyAccountBloc`, sans quoi la bascule resterait désactivée
  /// après une activation réussie.
  final VoidCallback? onMobileMoneySetupReturned;

  /// Le voyageur accepte les propositions de prix des expéditeurs.
  /// Propriété du parent, comme les autres notifiers de cette étape.
  final ValueNotifier<bool> negotiableNotifier;
  final ValueNotifier<Set<String>> selectedContentNotifier;
  final ValueNotifier<Set<String>> customAcceptedNotifier;
  final ValueNotifier<Set<String>> refusedTypesNotifier;

  /// Catalogue de labels de types de contenu — piloté par le repository
  /// (`ContentCategoryRepository`), avec repli embarqué. Remplace l'ancienne
  /// liste figée de types de contenu. Propriété du parent (host
  /// `create_announcement_bottom_sheet.dart` / `create_trip_screen.dart`)
  /// comme les autres notifiers.
  final ValueNotifier<List<String>> catalogLabelsNotifier;
  final TextEditingController descriptionCtrl;
  final TextEditingController customAcceptedCtrl;
  final TextEditingController refusedCtrl;
  final TextEditingController customPriceCtrl;

  /// Verrouille la section prix (lecture seule) : utilisé quand le prix est déjà
  /// fixé par une négociation (modification d'un trajet à lier, ou trajet dédié).
  /// La section prix éditable est masquée et remplacée par une note ; le prix
  /// déjà saisi reste inchangé à l'enregistrement. La capacité (étape 1) et les
  /// autres champs restent éditables.
  final bool lockPrice;

  /// Trajet dédié : prix total convenu avec l'expéditeur. Si non-null et
  /// [lockPrice] actif, la note générique est remplacée par une carte affichant
  /// ce montant. Sinon, la note générique « Prix fixé par la négociation ».
  final double? lockedTotalPriceEur;

  /// Affiche la section « Modes de paiement acceptés ». Masquée dans le flux
  /// trajet dédié (le mode de paiement est déjà fixé par la négociation).
  final bool showPaymentMethods;

  /// Devise figée (modification d'un trajet publié, trajet dédié) : l'avis
  /// mobile money explique la devise au lieu de proposer d'en changer.
  final bool currencyLocked;

  /// Sans carte, les espèces restent cochées et verrouillées (règle des
  /// modèles de trajet). À `false` (création et modification d'un trajet),
  /// chaque moyen se décoche librement : la publication vérifie qu'il en
  /// reste au moins un (cf. [paymentErrorNotifier]).
  final bool lockCashWithoutCard;

  /// Passe à `true` quand une publication a été arrêtée faute de moyen de
  /// paiement : la section passe en orange avec son message. Propriété de
  /// l'écran hôte, qui la remet à `false` dès qu'un moyen est coché.
  final ValueListenable<bool>? paymentErrorNotifier;

  /// Clé posée sur la section des moyens de paiement, pour que l'hôte y fasse
  /// défiler l'écran quand la publication est arrêtée.
  final Key? paymentSectionKey;

  /// Modification d'un trajet publié sans prix au kilo (prix par article
  /// seuls) : `false` tant que le voyageur n'a pas ajouté de prix au kilo, la
  /// carte « − / + » cède alors la place à une ligne d'information. `null`
  /// partout ailleurs : le prix au kilo est toujours présent.
  final ValueNotifier<bool>? kgPriceAddedNotifier;

  const PrixConditionsStep({
    super.key,
    this.currency,
    this.gridCurrency,
    required this.priceOptionNotifier,
    required this.customPriceNotifier,
    required this.availableKgNotifier,
    required this.cashEnabledNotifier,
    this.cardEnabledNotifier,
    required this.mobileMoneyEnabledNotifier,
    required this.currencyNotifier,
    this.mobileMoneyAccountActive = false,
    this.mobileMoneyCurrencies = const {},
    this.legCurrencies,
    this.onMobileMoneySetupReturned,
    required this.negotiableNotifier,
    required this.selectedContentNotifier,
    required this.customAcceptedNotifier,
    required this.refusedTypesNotifier,
    required this.catalogLabelsNotifier,
    required this.descriptionCtrl,
    required this.customAcceptedCtrl,
    required this.refusedCtrl,
    required this.customPriceCtrl,
    this.lockPrice = false,
    this.lockedTotalPriceEur,
    this.showPaymentMethods = true,
    this.currencyLocked = false,
    this.lockCashWithoutCard = true,
    this.paymentErrorNotifier,
    this.paymentSectionKey,
    this.kgPriceAddedNotifier,
  });

  SupportedCurrency get _currency => currency ?? SupportedCurrency.eur;

  /// Carte « − / + » du prix au kilo et gain du voyageur.
  Widget _kgPriceCard() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KgPriceStepperCard(
        currency: _currency,
        priceOptionNotifier: priceOptionNotifier,
        customPriceNotifier: customPriceNotifier,
        customPriceCtrl: customPriceCtrl,
      ).animate().fadeIn(delay: 50.ms),
      const SizedBox(height: DonySpacing.md),
      KgPriceEarningsBlock(
        currency: _currency,
        priceOptionNotifier: priceOptionNotifier,
        customPriceNotifier: customPriceNotifier,
        customPriceCtrl: customPriceCtrl,
        availableKgNotifier: availableKgNotifier,
      ).animate().fadeIn(delay: 80.ms),
      const SizedBox(height: DonySpacing.md),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Prix fixé par la négociation → section prix masquée (note + prix
        // existant conservé). La capacité (étape 1) reste éditable.
        // Trajet dédié : on affiche le prix total convenu ; modification-pour-
        // négo : note générique (pas de total à afficher).
        if (lockPrice)
          lockedTotalPriceEur != null
              ? _LockedAgreedPriceCard(
                  amount: lockedTotalPriceEur!,
                  currency: currency,
                )
              : const _LockedPriceNote(),
        if (!lockPrice) ...[
          // ── PRIX AU KILO ──────────────────────────────────────────────────
          // Un seul prix au kilo, réglé par « − / + » autour du prix conseillé
          // de la route. Le mode de tarification n'est plus un choix : il se
          // déduit des prix par article (grille remplie → MIXED).
          AiFieldMark(
            fields: const ['pricePerKg', 'pricingMode'],
            child: CaSectionLabel(
              label: l.tripPublishPricePerKgSectionLabel,
              iconAsset: 'tag',
            ),
          ),
          const SizedBox(height: DonySpacing.md),
          if (kgPriceAddedNotifier case final added?)
            // Trajet publié sans prix au kilo (modification) : il le reste,
            // sauf si le voyageur en ajoute un.
            ValueListenableBuilder<bool>(
              valueListenable: added,
              builder: (context, isAdded, _) => isAdded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _kgPriceCard(),
                        _OptionalKgPriceLink(
                          linkKey: const Key('kg-price-remove-on-edit'),
                          icon: 'minus',
                          label: l.tripEditKgPriceRemoveCta,
                          onTap: () {
                            added.value = false;
                            context
                                .read<TripPriceSuggestionCubit?>()
                                ?.kgPriceRemovedOnEdit();
                          },
                        ),
                      ],
                    )
                  : _NoKgPriceNotice(
                      onAdd: () {
                        added.value = true;
                        context
                            .read<TripPriceSuggestionCubit?>()
                            ?.kgPriceAddedOnEdit();
                      },
                    ),
            )
          else
            _kgPriceCard(),
          // ── PRIX PAR ARTICLE (facultatif) ─────────────────────────────────
          ItemPricesCard(
            currency: _currency,
            gridCurrency: gridCurrency,
            kgPriceShown: kgPriceAddedNotifier,
            priceOptionNotifier: priceOptionNotifier,
            customPriceNotifier: customPriceNotifier,
            customPriceCtrl: customPriceCtrl,
          ).animate().fadeIn(delay: 100.ms),
          // ── OUVERTURE AUX PROPOSITIONS DE PRIX ────────────────────────────
          const SizedBox(height: DonySpacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: negotiableNotifier,
            builder: (context, negotiable, _) {
              return SwitchListTile(
                key: const Key('negotiable-toggle'),
                value: negotiable,
                onChanged: (v) {
                  negotiableNotifier.value = v;
                  context.read<AnnouncementFormBloc>().add(
                    NegotiableChanged(v),
                  );
                },
                activeThumbColor: cs.primary,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l.tripPublishNegotiableToggleTitle,
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l.tripPublishNegotiableToggleSubtitle,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              );
            },
          ),
        ], // fin du bloc prix (masqué quand lockPrice)
        const SizedBox(height: DonySpacing.xxl),

        // ── MODES DE PAIEMENT ACCEPTÉS ────────────────────────────────────────
        // Masqué dans le flux trajet dédié : le mode de paiement est déjà fixé
        // par la négociation (lockContext.paymentMethod).
        if (showPaymentMethods) ...[
          ValueListenableBuilder<bool>(
            valueListenable:
                paymentErrorNotifier ??
                const AlwaysStoppedAnimation<bool>(false),
            builder: (context, paymentError, _) => _PaymentSectionFrame(
              key: paymentSectionKey,
              error: paymentError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AiFieldMark(
                    fields: const [
                      'cardEnabled',
                      'cashEnabled',
                      'mobileMoneyEnabled',
                    ],
                    child: CaSectionLabel(
                      label: l.tripPublishPaymentMethodsSectionLabel,
                      iconAsset: 'banknote',
                    ),
                  ),
                  const SizedBox(height: DonySpacing.sm),
                  BlocBuilder<StripeAccountBloc, StripeAccountState>(
                    builder: (ctx, stripeState) =>
                        ValueListenableBuilder<SupportedCurrency>(
                          valueListenable: currencyNotifier,
                          builder: (ctx, currencyValue, _) {
                            final cardStatus = _cardStatusFor(
                              stripeState,
                              currencyValue,
                            );
                            final cardNotifier = cardEnabledNotifier;
                            if (cardNotifier == null) {
                              return _buildPaymentMethodsCard(
                                tt,
                                cs,
                                ctx,
                                l,
                                cardStatus: cardStatus,
                                currency: currencyValue,
                                cardOn: cardStatus == _CardStatus.active,
                              );
                            }
                            return ValueListenableBuilder<bool>(
                              valueListenable: cardNotifier,
                              builder: (ctx, cardWanted, _) =>
                                  _buildPaymentMethodsCard(
                                    tt,
                                    cs,
                                    ctx,
                                    l,
                                    cardStatus: cardStatus,
                                    currency: currencyValue,
                                    cardOn:
                                        cardStatus == _CardStatus.active &&
                                        cardWanted,
                                  ),
                            );
                          },
                        ),
                  ).animate().fadeIn(delay: 180.ms),
                ],
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.xxl),
        ], // fin de la section paiement (masquée quand !showPaymentMethods)
        // ── CE QUE J'ACCEPTE ──────────────────────────────────────────────────
        CaSectionLabel(
          label: l.tripPublishAcceptedContentSectionLabel,
          iconAsset: 'circle-check',
        ),
        const SizedBox(height: DonySpacing.sm),
        ListenableBuilder(
          listenable: Listenable.merge([
            selectedContentNotifier,
            customAcceptedNotifier,
            catalogLabelsNotifier,
          ]),
          builder: (context, _) {
            final catalogLabels = catalogLabelsNotifier.value;
            final catalog = catalogLabels
                .map(
                  (label) => ContentCategory(
                    code: label,
                    label: label,
                    emoji: emojiForLabel(label),
                  ),
                )
                .toList();
            final catalogSet = catalogLabels.toSet();
            final combinedSelected = <String>{
              ...selectedContentNotifier.value,
              ...customAcceptedNotifier.value,
            }.toList();

            final otherSelected = combinedSelected.contains(kOtherContentLabel);
            return CaSectionCard(
              child: Padding(
                padding: const EdgeInsets.all(DonySpacing.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ContentCategoryComboBox(
                      keyPrefix: 'accepted-content',
                      catalog: catalog,
                      selected: combinedSelected,
                      onChanged: (labels) {
                        final labelSet = labels.toSet();
                        selectedContentNotifier.value = labelSet
                            .where(catalogSet.contains)
                            .toSet();
                        customAcceptedNotifier.value = labelSet
                            .where((l) => !catalogSet.contains(l))
                            .toSet();
                      },
                    ),
                    // « Autre » seul ne dit rien à l'expéditeur : une
                    // précision est obligatoire (FLUTTER-4G).
                    if (otherSelected) ...[
                      const SizedBox(height: DonySpacing.md),
                      DonyTextField(
                        key: const Key('accepted-other-precision'),
                        label: l.tripPublishOtherContentPrecisionLabel,
                        hint: l.tripPublishOtherContentPrecisionHint,
                        controller: customAcceptedCtrl,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ).animate().fadeIn(delay: 120.ms),
        const SizedBox(height: DonySpacing.xxl),

        // ── CE QUE JE REFUSE ──────────────────────────────────────────────────
        CaSectionLabel(
          label: l.tripPublishRefusedContentSectionLabel,
          iconAsset: 'ban',
        ),
        const SizedBox(height: DonySpacing.sm),
        ListenableBuilder(
          listenable: Listenable.merge([
            refusedTypesNotifier,
            catalogLabelsNotifier,
          ]),
          builder: (context, _) {
            final catalogLabels = catalogLabelsNotifier.value;
            final catalog = catalogLabels
                .map(
                  (label) => ContentCategory(
                    code: label,
                    label: label,
                    emoji: emojiForLabel(label),
                  ),
                )
                .toList();

            return CaSectionCard(
              child: Padding(
                padding: const EdgeInsets.all(DonySpacing.base),
                child: ContentCategoryComboBox(
                  keyPrefix: 'refused-content',
                  catalog: catalog,
                  selected: refusedTypesNotifier.value.toList(),
                  hint: l.tripPublishRefusedContentHint,
                  onChanged: (labels) =>
                      refusedTypesNotifier.value = labels.toSet(),
                ),
              ),
            );
          },
        ).animate().fadeIn(delay: 140.ms),
        const SizedBox(height: DonySpacing.xxl),

        // ── NOTE AUX EXPÉDITEURS ──────────────────────────────────────────────
        CaSectionLabel(
          label: l.tripPublishNoteToSendersSectionLabel,
          iconAsset: 'notebook-pen',
        ),
        const SizedBox(height: DonySpacing.sm),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: descriptionCtrl,
          builder: (context, value, _) {
            return CaSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.base,
                      vertical: DonySpacing.xs,
                    ),
                    child: DonyReplayMask(
                      child: TextField(
                        controller: descriptionCtrl,
                        maxLines: 4,
                        maxLength: 500,
                        scrollPadding: const EdgeInsets.only(bottom: 120),
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        style: tt.bodyMedium?.copyWith(color: cs.onSurface),
                        decoration: InputDecoration(
                          hintText: l.tripPublishNoteToSendersHint,
                          hintStyle: tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: DonySpacing.md,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      right: DonySpacing.base,
                      bottom: DonySpacing.sm,
                    ),
                    child: Text(
                      '${value.text.length}/500',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            );
          },
        ).animate().fadeIn(delay: 160.ms),
        const SizedBox(height: DonySpacing.xl),
      ],
    );
  }

  /// Ce que la ligne « Carte bancaire » peut offrir sur CE trajet.
  ///
  /// L'ordre compte. La devise passe en premier : un trajet en XOF ne prendra
  /// jamais la carte, onboarding Stripe fait ou non, et y inviter serait
  /// trompeur. Le pays ensuite, puis l'onboarding lui-même. Même règle que la
  /// soumission (`create_trip_screen.dart`, `_isStripeConfigured() &&
  /// _currency.isStripeEligible`) : l'écran n'affiche jamais une carte
  /// « activée » qui ne partirait pas au serveur.
  static _CardStatus _cardStatusFor(
    StripeAccountState stripeState,
    SupportedCurrency currency,
  ) {
    if (!currency.isStripeEligible) return _CardStatus.currencyUnavailable;
    if (stripeState is StripeAccountReady &&
        stripeState.accountStatus.isComplete) {
      return _CardStatus.active;
    }
    if (stripeState is StripeAccountLoading) return _CardStatus.checking;
    if (!stripeState.connectAvailableInCountry) {
      return _CardStatus.countryUnavailable;
    }
    return _CardStatus.notConfigured;
  }

  /// Section « Modes de paiement acceptés ». Chaque mode indisponible dit
  /// pourquoi, et mène à sa configuration quand l'utilisateur peut la faire.
  Widget _buildPaymentMethodsCard(
    TextTheme tt,
    ColorScheme cs,
    BuildContext ctx,
    AppLocalizations l, {
    required _CardStatus cardStatus,
    required SupportedCurrency currency,
    required bool cardOn,
  }) {
    // Disponible (Stripe prêt, devise éligible) n'est plus synonyme de
    // cochée : le voyageur peut refuser la carte sur ce trajet (FLUTTER-FT).
    final cardActive = cardStatus == _CardStatus.active;
    final cardNotifier = cardEnabledNotifier;
    // Carte indisponible dans le pays : c'est le pays de résidence du profil
    // qui décide, pas le pays où se trouve le voyageur. On le nomme et on
    // mène à son réglage (FLUTTER-EE). Lecture tolérante : le wizard peut
    // être monté sans les préférences (tests isolés).
    final residenceCountry =
        ctx.read<BusinessPrefsBloc?>()?.state.country?.trim().toUpperCase() ??
        '';
    final noConnectMessage = residenceCountry.isEmpty
        ? l.tripPublishCashOnlyBannerNoConnect
        : l.tripPublishCashOnlyBannerNoConnectCountry(
            countryName(l, residenceCountry),
          );
    // Sans carte, les espèces sont le seul mode garanti : la soumission les
    // ajoute d'office, l'écran les montre donc activées et verrouillées. Au
    // moins un mode de paiement est requis pour publier. Post-frame pour ne
    // pas muter d'état pendant le build.
    final cashLocked = lockCashWithoutCard && !cardOn;
    if (cashLocked && !cashEnabledNotifier.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cashEnabledNotifier.value = true;
      });
    }

    return CaSectionCard(
      child: Column(
        children: [
          // ── Carte bancaire (ON seulement si utilisable) ─────────────────────
          // L'interrupteur ne bascule jamais : sa valeur vient du statut
          // Stripe. Il reste pourtant touchable, comme les espèces, pour
          // expliquer son état ou mener à l'activation. Désactivé, un toucher
          // ne faisait rien, sans un mot (Sentry FLUTTER-CS/D2).
          SwitchListTile(
            key: const Key('payment-method-stripe'),
            value: cardOn,
            onChanged: switch (cardStatus) {
              _CardStatus.checking => null,
              // Décochable (FLUTTER-FT). Les espèces prennent alors le relais,
              // verrouillées : un trajet garde toujours un moyen de paiement.
              _CardStatus.active when cardNotifier != null => (wanted) {
                cardNotifier.value = wanted;
                if (lockCashWithoutCard &&
                    !wanted &&
                    !cashEnabledNotifier.value) {
                  DonySnackbar.show(
                    ctx,
                    message: l.tripPublishPaymentMethodRequired,
                  );
                }
              },
              _CardStatus.active => (_) => DonySnackbar.show(
                ctx,
                message: l.tripPublishCardActiveExplanation,
              ),
              _CardStatus.notConfigured => (_) => ctx.push(
                '/connect/onboarding/intro',
              ),
              _CardStatus.countryUnavailable => (_) => DonySnackbar.show(
                ctx,
                message: noConnectMessage,
              ),
              _CardStatus.currencyUnavailable => (_) => DonySnackbar.show(
                ctx,
                message: l.tripPublishCardCurrencyUnavailableNotice(
                  currency.code,
                ),
              ),
            },
            activeThumbColor: cs.primary,
            title: Row(
              children: [
                DonyIcon(
                  'credit-card',
                  size: 18,
                  color: cardActive ? null : cs.onSurfaceVariant,
                ),
                const SizedBox(width: DonySpacing.sm),
                Flexible(
                  child: Text(
                    l.tripPublishCardPaymentTitle,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cardActive ? cs.onSurface : cs.onSurfaceVariant,
                    ),
                  ),
                ),
                // Le cadenas ne sert qu'à dire « pas disponible ici » : sur une
                // carte active, il se lisait comme un blocage.
                if (cardStatus == _CardStatus.checking) ...[
                  const SizedBox(width: DonySpacing.sm),
                  const SizedBox.square(
                    key: Key('card-status-checking'),
                    dimension: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ] else if (!cardActive) ...[
                  const SizedBox(width: DonySpacing.xs),
                  DonyIcon('lock', size: 14, color: cs.onSurfaceVariant),
                ],
              ],
            ),
            subtitle: Text(switch (cardStatus) {
              _CardStatus.active => l.tripPublishCardPaymentSubtitle,
              _CardStatus.checking => l.tripPublishCardCheckingSubtitle,
              _CardStatus.notConfigured =>
                l.tripPublishCardNotConfiguredSubtitle,
              _CardStatus.countryUnavailable ||
              _CardStatus.currencyUnavailable =>
                l.tripPublishCardUnavailableSubtitle,
            }, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.base,
              vertical: DonySpacing.xs,
            ),
          ),
          // Carte disponible mais décochée (FLUTTER-FT) : dire ce que le
          // voyageur perd, sans le culpabiliser.
          if (cardActive && cardNotifier != null)
            AnimatedSize(
              duration: 200.ms,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: cardOn
                  ? const SizedBox(width: double.infinity)
                  : _noticePadding(
                      Text(
                        l.tripPublishCardOffHelp,
                        key: const Key('card-off-help'),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ).animate().fadeIn(duration: 200.ms),
                    ),
            ),
          if (!cardActive && cardStatus != _CardStatus.checking)
            _noticePadding(switch (cardStatus) {
              _CardStatus.notConfigured => PaymentSetupNotice(
                key: const Key('card-setup-notice'),
                message: l.tripPublishCardConnectInactiveNotice,
                ctaLabel: l.tripPublishActivateCardPaymentsCta,
                ctaKey: const Key('activate-card-payments-cta'),
                // Le retour d'onboarding rafraîchit lui-même le
                // StripeAccountBloc global (connect_onboarding_intro_screen).
                onCtaTap: () => ctx.push('/connect/onboarding/intro'),
              ),
              _CardStatus.countryUnavailable => PaymentSetupNotice(
                key: const Key('card-setup-notice'),
                message: noConnectMessage,
                ctaLabel: l.negotiationCardCapabilityChangeCountryButton,
                ctaKey: const Key('change-residence-country-cta'),
                onCtaTap: () => unawaited(openResidenceCountrySettings(ctx)),
              ),
              _CardStatus.currencyUnavailable ||
              _CardStatus.active ||
              _CardStatus.checking => PaymentSetupNotice(
                key: const Key('card-setup-notice'),
                message: l.tripPublishCardCurrencyUnavailableNotice(
                  currency.code,
                ),
              ),
            }),
          const CaRowDivider(),
          // ── Espèces ───────────────────────────────────────────────────────
          // La carte de commission n'est plus requise à la création d'annonce.
          // La vérification (wallet ou carte) est reportée à l'acceptation du bid.
          ValueListenableBuilder<bool>(
            valueListenable: cashEnabledNotifier,
            builder: (context, cashEnabled, _) {
              final cashOn = cashLocked || cashEnabled;
              return Column(
                children: [
                  SwitchListTile(
                    key: const Key('payment-method-cash'),
                    value: cashOn,
                    // Verrouillées, les espèces restent un interrupteur
                    // actif à l'œil : désactivé, il s'affichait grisé et se
                    // lisait « espèces indisponibles » alors qu'elles sont
                    // acceptées d'office (Sentry FLUTTER-8M). Un toucher
                    // explique pourquoi elles ne se désactivent pas.
                    onChanged: cashLocked
                        ? (_) => DonySnackbar.show(
                            ctx,
                            message: l.tripPublishCashLockedExplanation,
                          )
                        : (val) => cashEnabledNotifier.value = val,
                    activeThumbColor: cs.primary,
                    title: Row(
                      children: [
                        const DonyIcon('banknote', size: 18),
                        const SizedBox(width: DonySpacing.sm),
                        Flexible(
                          child: Text(
                            l.tripPublishCashLabel,
                            style: tt.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      cashLocked
                          ? l.tripPublishCashLockedSubtitle
                          : l.tripPublishCashSubtitle,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.base,
                      vertical: DonySpacing.xs,
                    ),
                  ),
                  AnimatedSize(
                    duration: 200.ms,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: cashOn
                        ? _noticePadding(
                            const CashCommissionNotice().animate().fadeIn(
                              duration: 200.ms,
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              );
            },
          ),
          const CaRowDivider(),
          _buildMobileMoneySection(tt, cs, l, currency: currency),
        ],
      ),
    );
  }

  /// Marge commune des encarts placés sous une ligne de mode de paiement.
  Widget _noticePadding(Widget child) => Padding(
    padding: const EdgeInsets.fromLTRB(
      DonySpacing.base,
      0,
      DonySpacing.base,
      DonySpacing.md,
    ),
    child: child,
  );

  /// Bascule « Mobile money » : réservée aux trajets en franc CFA (XOF, XAF),
  /// et au voyageur qui a activé son compte de versement. Visible dans tous
  /// les cas, désactivée tant que l'une des deux conditions manque.
  Widget _buildMobileMoneySection(
    TextTheme tt,
    ColorScheme cs,
    AppLocalizations l, {
    required SupportedCurrency currency,
  }) {
    final eligible = currency.isMobileMoneyEligible;
    // Un compte existe, mais aucun dans la devise de ce trajet : le back
    // refuserait le mobile money. Vide = devises inconnues, on laisse faire.
    final covered =
        mobileMoneyCurrencies.isEmpty ||
        mobileMoneyCurrencies.contains(currency.code);
    final usable = eligible && mobileMoneyAccountActive && covered;
    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: mobileMoneyEnabledNotifier,
          builder: (context, mobileMoneyEnabled, _) {
            return SwitchListTile(
              key: const Key('payment-method-mobile-money'),
              // Jamais affichée activée quand elle n'est pas utilisable,
              // quelle que soit la valeur héritée d'un modèle ou d'une devise
              // précédente.
              value: usable && mobileMoneyEnabled,
              onChanged: usable
                  ? (v) => mobileMoneyEnabledNotifier.value = v
                  : null,
              activeThumbColor: cs.primary,
              title: Row(
                children: [
                  DonyIcon(
                    'smartphone',
                    size: 18,
                    color: usable ? null : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  Flexible(
                    child: Text(
                      'Mobile money', // i18n-ignore : mot identique en anglais (glossaire commun)
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: usable ? cs.onSurface : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                !eligible
                    ? l.tripPublishMobileMoneyIneligibleSubtitle
                    : !mobileMoneyAccountActive
                    ? l.tripPublishMobileMoneyInactiveSubtitle
                    : 'Orange Money, MTN, Moov', // i18n-ignore : noms de marques
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.xs,
              ),
            );
          },
        ),
        // Compte activé mais trajet dans une autre devise : l'option grisée
        // ne disait pas pourquoi (FLUTTER-55). On l'explique et on propose de
        // publier dans la devise du compte, comme le sélecteur de devise.
        if (mobileMoneyAccountActive && !(eligible && covered))
          Builder(
            builder: (context) => _noticePadding(
              _mobileMoneyCurrencyNotice(context, l, tripCurrency: currency),
            ),
          ),
        // Hors zone CFA sans compte, rien à activer : le sous-titre suffit.
        if (eligible && !mobileMoneyAccountActive)
          Builder(
            builder: (context) => _noticePadding(
              PaymentSetupNotice(
                key: const Key('mobile-money-setup-notice'),
                message: l.tripPublishMobileMoneyInactiveNotice,
                ctaLabel: l.tripPublishActivateMobileMoneyCta,
                ctaKey: const Key('activate-mobile-money-cta'),
                onCtaTap: () async {
                  // L'écran d'activation a sa propre instance du bloc
                  // (registerFactory) : sans rechargement au retour, l'étape
                  // afficherait encore « non activé » après l'activation.
                  await context.push<void>('/payments/mobile-money/account');
                  if (context.mounted) onMobileMoneySetupReturned?.call();
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _mobileMoneyCurrencyNotice(
    BuildContext context,
    AppLocalizations l, {
    required SupportedCurrency tripCurrency,
  }) {
    // Une seule devise de compte possible : on la propose. Plusieurs : le
    // voyageur choisit lui-même, l'encart reste générique.
    final targets = {
      for (final code in mobileMoneyCurrencies)
        if (SupportedCurrency.fromCode(code)?.isMobileMoneyEligible ?? false)
          SupportedCurrency.fromCode(code)!,
    };
    final target = targets.length == 1 ? targets.first : null;
    if (currencyLocked) {
      return PaymentSetupNotice(
        key: const Key('mobile-money-currency-notice'),
        message: l.tripEditMobileMoneyCurrencyLockedNotice(tripCurrency.code),
      );
    }
    if (target == null) {
      return PaymentSetupNotice(
        key: const Key('mobile-money-currency-notice'),
        message: l.tripPublishMobileMoneyCurrencyNoticeGeneric(
          tripCurrency.code,
        ),
      );
    }
    return PaymentSetupNotice(
      key: const Key('mobile-money-currency-notice'),
      message: l.tripPublishMobileMoneyCurrencyNotice(
        target.code,
        tripCurrency.code,
      ),
      ctaLabel: l.tripPublishSwitchCurrencyCta(target.code),
      ctaKey: const Key('switch-to-mobile-money-currency-cta'),
      // Confirmation explicite (FLUTTER-GK) : les prix ne sont pas convertis
      // et la carte disparaît hors de sa zone.
      onCtaTap: () async {
        final confirmed = await CurrencySwitchConfirmSheet.show(
          context,
          target: target,
          legCurrencies: legCurrencies?.call() ?? const [],
        );
        if (confirmed) currencyNotifier.value = target;
      },
    );
  }
}

/// Ce que la ligne « Carte bancaire » peut offrir sur un trajet donné.
enum _CardStatus {
  /// Onboarding Stripe terminé et devise compatible : la carte est acceptée.
  active,

  /// Stripe couvre le pays mais l'onboarding n'est pas fait.
  notConfigured,

  /// Stripe n'ouvre pas de compte connecté dans le pays de l'utilisateur.
  countryUnavailable,

  /// La devise du trajet ne se paie pas par carte (zone CFA notamment).
  currencyUnavailable,

  /// Statut Stripe en cours de rechargement : ni « activé » ni « non
  /// configuré » tant que la réponse n'est pas arrivée.
  checking,
}

/// Cadre de la section « Modes de paiement acceptés ». Passe en orange, avec
/// son message, quand une publication a été arrêtée faute de moyen coché.
class _PaymentSectionFrame extends StatelessWidget {
  const _PaymentSectionFrame({
    super.key,
    required this.error,
    required this.child,
  });

  final bool error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(error ? DonySpacing.md : 0),
      decoration: BoxDecoration(
        color: error ? cs.warningLight : Colors.transparent,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(
          color: error ? cs.warning : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          if (error) ...[
            const SizedBox(height: DonySpacing.sm),
            Semantics(
              liveRegion: true,
              child: Row(
                key: const Key('payment-methods-error'),
                children: [
                  DonyIcon('circle-alert', size: 16, color: cs.warning),
                  const SizedBox(width: DonySpacing.xs + 2),
                  Expanded(
                    child: Text(
                      context.l10n.tripPublishPaymentMethodMissing,
                      style: tt.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: cs.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Modification d'un trajet vendu aux seuls prix par article : pas de carte
/// prix au kilo, mais une ligne qui le dit et un lien pour en ajouter un.
class _NoKgPriceNotice extends StatelessWidget {
  const _NoKgPriceNotice({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Container(
      key: const Key('kg-price-none-on-edit'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: DonySpacing.md),
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.md,
        DonySpacing.base,
        DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DonyIcon('tag', size: 18, color: cs.onSurfaceVariant),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  l.tripEditKgPriceNoneInfo,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurface),
                ),
              ),
            ],
          ),
          _OptionalKgPriceLink(
            linkKey: const Key('kg-price-add-on-edit'),
            icon: 'plus',
            label: l.tripEditKgPriceAddCta,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}

/// Lien texte avec icône, sur une seule ligne (« Ajouter un prix au kilo »,
/// « Retirer le prix au kilo »).
class _OptionalKgPriceLink extends StatelessWidget {
  const _OptionalKgPriceLink({
    required this.linkKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  /// Posée sur le bouton lui-même (pas sur l'alignement pleine largeur).
  final Key linkKey;
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: linkKey,
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
        ),
        onPressed: onTap,
        icon: DonyIcon(icon, size: 16, color: cs.primary),
        label: Text(label, maxLines: 1, softWrap: false),
      ),
    );
  }
}

/// Note affichée à la place de la section prix quand le prix est verrouillé
/// (fixé par une négociation). Le prix existant du trajet reste inchangé.
class _LockedPriceNote extends StatelessWidget {
  const _LockedPriceNote();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Container(
      key: const Key('locked-price-note'),
      width: double.infinity,
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon('lock', size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tripPublishLockedPriceNoteTitle,
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l.tripPublishLockedPriceNoteSubtitle,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte affichant le prix total convenu (flux trajet dédié). Le montant est
/// fixé par la négociation et non modifiable dans le formulaire.
class _LockedAgreedPriceCard extends StatelessWidget {
  const _LockedAgreedPriceCard({required this.amount, required this.currency});
  final double amount;
  final SupportedCurrency? currency;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Container(
      key: const Key('locked-agreed-price-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(DonySpacing.lg),
      decoration: BoxDecoration(
        color: cs.successLight,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          DonyIcon('circle-check', color: cs.success, size: 28),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tripPublishAgreedPriceLabel,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  CurrencyFormatter.formatOrPlain(
                    amount,
                    currency,
                    compact: true,
                  ),
                  style: tt.headlineSmall?.copyWith(
                    color: cs.success,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          DonyIcon('lock', size: 16, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

/// Libellé de la catégorie « Autre » du catalogue (valeur de donnée).
const kOtherContentLabel = 'Autre'; // i18n-ignore : valeur ContentCategory

/// Contenus acceptés envoyés au back : « Autre » est remplacé par la
/// précision du voyageur (FLUTTER-4G). `null` quand « Autre » est coché sans
/// précision : l'appelant doit bloquer la publication.
List<String>? acceptedContentWithPrecision({
  required Set<String> selected,
  required Set<String> custom,
  required String otherPrecision,
}) {
  final all = {...selected, ...custom};
  if (!all.contains(kOtherContentLabel)) return all.toList();
  // Le back découpe les contenus sur « , » : pas de virgule dans un libellé.
  final precision = otherPrecision
      .replaceAll(',', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (precision.isEmpty) return null;
  return {...all.where((c) => c != kOtherContentLabel), precision}.toList();
}
