import 'dart:async';

import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/currency/country_catalog.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/kg_price_stepper.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_city.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Les prix par article du profil sont-ils inclus d'office dans le trajet ?
///
/// Seulement pour un GP Pro ou une société qui a déjà une grille : sans
/// grille, il n'y a rien à inclure, et un particulier choisit lui-même.
bool itemPricesDefaultOn({
  required bool hasGrid,
  required bool isCompany,
  required bool isGpPro,
}) => hasGrid && (isCompany || isGpPro);

/// Devise d'un trajet qui part de [countryCode] : celle du pays de départ,
/// à défaut la devise active du profil, à défaut l'euro.
SupportedCurrency tripCurrencyForCountry(String? countryCode) =>
    CountryCatalog.byCode(countryCode)?.currency ??
    ActiveCurrency.current ??
    SupportedCurrency.eur;

/// Pilote l'écran courant, la saisie et les champs manquants surlignés du
/// parcours « Publier un trajet » en neuf écrans ([TripWizardStep]).
class TripWizardCubit extends Cubit<TripWizardState> {
  TripWizardCubit(
    this._analytics, {
    required bool isCompany,
    required bool isGpPro,
    TripWizardData initialData = const TripWizardData(),
    DateTime Function()? now,
  }) : _baseline = initialData,
       _now = now ?? DateTime.now,
       super(
         TripWizardState(
           step: TripWizardStep.route,
           data: initialData,
           highlighted: const {},
           attempt: 0,
           isCompany: isCompany,
           isGpPro: isGpPro,
         ),
       );

  /// `null` quand l'analytics n'est pas enregistrée (tests d'écran) : rien
  /// n'est mesuré.
  final AnalyticsService? _analytics;
  final DateTime Function() _now;

  /// Saisie de départ : sert à savoir si le voyageur a changé quelque chose
  /// (confirmation à la sortie).
  TripWizardData _baseline;

  // Derniers drapeaux reçus de l'écran : le surlignage du moyen de paiement
  // se retire quand la saisie le rend valide.
  bool _cardUsable = false;
  bool _mobileMoneyUsable = false;

  // Côtés dont le serveur a figé le magasin (409 `…-store-locked`) : leur
  // adresse ne doit plus bouger, même quand la ville change.
  bool _departureLocked = false;
  bool _arrivalLocked = false;

  // Le choix des prix par article est arrêté (grille connue, geste du
  // voyageur ou brouillon repris) : la valeur d'office ne le réécrit plus.
  bool _itemPricesSettled = false;

  /// Le serveur a figé le magasin d'un côté (ou levé le verrou) : l'adresse
  /// de ce côté n'est plus retirée quand sa ville change. Appelé par l'écran
  /// du parcours quand `TripStoresCubit` change.
  void setLockedSides({required bool departure, required bool arrival}) {
    _departureLocked = departure;
    _arrivalLocked = arrival;
  }

  // Le parcours s'est affiché ([opened]) : avant, une reprise ([restore]) ne
  // mesure pas d'écran, [opened] mesure celui où elle a placé le voyageur.
  bool _opened = false;

  /// Le voyageur a changé quelque chose depuis l'ouverture ou la dernière
  /// reprise ([restore]). Les réglages faits d'office par les écrans
  /// ([adjust] : adresse présélectionnée, porteur périmé retiré, devise et
  /// prix conseillé posés) n'en sont pas.
  bool get isDirty => state.data != _baseline;

  /// Réglage fait d'office par un écran, sans geste du voyageur : comme
  /// [update], mais une saisie encore intacte le reste.
  void adjust(TripWizardData Function(TripWizardData data) change) {
    final clean = !isDirty;
    update(change);
    if (clean) _baseline = state.data;
  }

  /// Ouverture du parcours : `trip_create_started` et le premier écran sont
  /// mesurés une fois, par l'écran qui s'affiche. Les écrans suivants le sont
  /// par [next], [previous], [goTo], [declineItemPrices] et [skipContent].
  void opened() {
    _opened = true;
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCreateStarted,
        properties: const {'flow': 'wizard'},
      ),
    );
    _logStepViewed(state.step);
  }

  /// Remplace la saisie par `change(saisie)`. Retire du surlignage les champs
  /// devenus corrects, sans jamais en ajouter. Tant que la date limite n'a pas
  /// été choisie à la main, elle suit la date et l'heure de départ. Changer la
  /// ville d'un côté retire l'adresse de remise ou de livraison de l'ancienne
  /// ville (la ville de l'adresse, ou son libellé à défaut, ne correspond plus ;
  /// une nouvelle ville vide n'efface rien). Un côté dont le magasin est figé
  /// par le serveur (`setLockedSides`) garde son adresse.
  void update(TripWizardData Function(TripWizardData data) change) {
    final before = state.data;
    var data = change(before);
    if (!data.handoverEdited &&
        (data.departureDate != before.departureDate ||
            data.departureTime != before.departureTime)) {
      final day = data.departureDate;
      data = data.copyWith(
        handoverDeadline: day == null
            ? null
            : defaultHandoverDeadline(
                departureDate: day,
                departureTime: data.departureTime,
                now: _now(),
              ),
      );
    }
    // Une adresse n'appartient qu'à sa ville : quand la ville d'un côté
    // change, l'adresse de l'ancienne ville est retirée.
    final pickup = data.pickup;
    if (!_departureLocked &&
        data.departureCity != before.departureCity &&
        pickup != null &&
        !addressMatchesCity(pickup, data.departureCity)) {
      data = data.copyWith(pickup: null);
    }
    final delivery = data.delivery;
    if (!_arrivalLocked &&
        data.arrivalCity != before.arrivalCity &&
        delivery != null &&
        !addressMatchesCity(delivery, data.arrivalCity)) {
      data = data.copyWith(delivery: null);
    }
    // La devise suit le pays de départ tant que le voyageur ne l'a pas
    // choisie : quand le pays change pour une autre devise, la devise d'office
    // et le prix qui allait avec sont à refaire. Même devise (France →
    // Belgique) : le prix réglé à la main reste.
    if (data.departureCountryCode != before.departureCountryCode &&
        before.currency != null &&
        data.currency == before.currency &&
        !data.currencyChosen) {
      final next = CountryCatalog.byCode(data.departureCountryCode)?.currency;
      if (next != null && next.code != before.currency) {
        data = data.copyWith(
          currency: null,
          pricePerKg: null,
          priceTouched: false,
        );
      }
    }
    if (data == before) return;
    emit(state.copyWith(data: data, highlighted: _stillMissing(data)));
  }

  /// Pose la devise du trajet d'après le pays de départ quand elle n'est pas
  /// encore choisie. Sans effet sinon.
  void ensureCurrency() {
    if (state.data.currency != null) return;
    final currency = tripCurrencyForCountry(state.data.departureCountryCode);
    adjust((d) => d.copyWith(currency: currency.code));
  }

  /// Le voyageur règle le prix au kilo (« − », « + ») : le prix conseillé ne
  /// l'écrase plus.
  void setPrice(double price) =>
      update((d) => d.copyWith(pricePerKg: price, priceTouched: true));

  /// Prix conseillé de la route reçu : il remplace le prix affiché tant que
  /// le voyageur n'y a pas touché.
  void applySuggestedPrice(double price) {
    if (state.data.priceTouched) return;
    adjust((d) => d.copyWith(pricePerKg: price));
  }

  /// « Revenir au prix conseillé » : le prix suit de nouveau la route.
  void resetPriceToSuggested(double price) =>
      update((d) => d.copyWith(pricePerKg: price, priceTouched: false));

  /// La grille du profil est connue : les prix par article sont inclus
  /// d'office pour un GP Pro ou une société qui en a une
  /// ([itemPricesDefaultOn]). Une seule fois, et jamais par-dessus un choix
  /// du voyageur ou un brouillon repris.
  void applyItemPricesDefault({required bool hasGrid}) {
    if (_itemPricesSettled) return;
    _itemPricesSettled = true;
    final on = itemPricesDefaultOn(
      hasGrid: hasGrid,
      isCompany: state.isCompany,
      isGpPro: state.isGpPro,
    );
    if (on == state.data.itemPricesOn) return;
    adjust((d) => d.copyWith(itemPricesOn: on));
  }

  /// La grille connue est vide alors que les prix par article sont inclus
  /// (brouillon repris, grille vidée depuis) : ils sont écartés, sans geste
  /// du voyageur, donc sans événement.
  void dropItemPricesWithoutGrid() {
    _itemPricesSettled = true;
    if (!state.data.itemPricesOn) return;
    adjust((d) => d.copyWith(itemPricesOn: false));
  }

  /// Le voyageur inclut (ou écarte) ses prix par article dans ce trajet.
  void setItemPrices(bool on) {
    _itemPricesSettled = true;
    if (state.data.itemPricesOn == on) return;
    update((d) => d.copyWith(itemPricesOn: on));
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripItemPricesToggled,
        properties: {'enabled': on, 'flow': 'wizard'},
      ),
    );
  }

  /// « Accepter aussi les espèces », dans l'encart du trajet en mobile money
  /// seul.
  void acceptCashFromNotice() {
    update((d) => d.copyWith(cash: true));
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCashAcceptedFromNotice,
        properties: const {'flow': 'wizard'},
      ),
    );
  }

  /// « Suivant ». Avance si l'écran est complet et renvoie `true`. Sinon reste
  /// sur l'écran, surligne les champs manquants, incrémente `attempt` et
  /// renvoie `false`. Sur le dernier écran, renvoie `true` sans bouger quand
  /// rien ne manque : l'écran lance alors la publication.
  ///
  /// [cardUsable] : le compte de paiement permet la carte. [mobileMoneyUsable] :
  /// un compte mobile money actif dans la devise du trajet.
  bool next({required bool cardUsable, required bool mobileMoneyUsable}) {
    _cardUsable = cardUsable;
    _mobileMoneyUsable = mobileMoneyUsable;
    final step = state.step;
    final missing = missingFieldsFor(
      step,
      state.data,
      cardUsable: cardUsable,
      mobileMoneyUsable: mobileMoneyUsable,
    );
    if (missing.isEmpty) {
      if (step == TripWizardStep.summary) return true;
      _move(TripWizardStep.values[step.index + 1]);
      return true;
    }
    emit(
      state.copyWith(highlighted: missing.toSet(), attempt: state.attempt + 1),
    );
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripStepBlockedMissingFields,
        properties: {
          'step': step.index + 1,
          'count': missing.length,
          'fields': [for (final f in missing) f.name],
          'flow': 'wizard',
        },
      ),
    );
    return false;
  }

  /// Publication : chaque écran de saisie (avant le récapitulatif) doit être
  /// complet. Le premier incomplet s'affiche avec ses champs en orange, comme
  /// après un « Suivant » refusé (même mesure). Renvoie `true` si rien ne
  /// manque.
  bool ensureStepsComplete({
    required bool cardUsable,
    required bool mobileMoneyUsable,
  }) {
    for (final step in TripWizardStep.values) {
      if (step == TripWizardStep.summary) break;
      final missing = missingFieldsFor(
        step,
        state.data,
        cardUsable: cardUsable,
        mobileMoneyUsable: mobileMoneyUsable,
      );
      if (missing.isEmpty) continue;
      if (state.step != step) _move(step);
      next(cardUsable: cardUsable, mobileMoneyUsable: mobileMoneyUsable);
      return false;
    }
    return true;
  }

  /// Publication : au moins un moyen de paiement utilisable. Sinon le
  /// récapitulatif s'affiche avec la carte « paiement » en orange, et l'arrêt
  /// est mesuré (`trip_publish_blocked_payment`, [action] : `publish` ou
  /// `draft`, comme l'ancien formulaire). Renvoie `true` si un moyen reste.
  bool ensurePaymentMethod(
    String action, {
    required bool cardUsable,
    required bool mobileMoneyUsable,
  }) {
    _cardUsable = cardUsable;
    _mobileMoneyUsable = mobileMoneyUsable;
    final missing = missingFieldsFor(
      TripWizardStep.summary,
      state.data,
      cardUsable: cardUsable,
      mobileMoneyUsable: mobileMoneyUsable,
    );
    if (missing.isEmpty) return true;
    if (state.step != TripWizardStep.summary) _move(TripWizardStep.summary);
    emit(
      state.copyWith(highlighted: missing.toSet(), attempt: state.attempt + 1),
    );
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripPublishBlockedPayment,
        properties: {'action': action, 'flow': 'wizard'},
      ),
    );
    return false;
  }

  /// Refus du serveur qui vise un écran : on y revient, [fields] en orange.
  void showServerError(TripWizardStep step, Set<TripWizardField> fields) {
    if (state.step != step) _move(step);
    emit(state.copyWith(highlighted: fields, attempt: state.attempt + 1));
  }

  /// « Changer » de la ligne devise du récapitulatif : la devise devient un
  /// choix du voyageur (jamais remplacée ensuite par le pays de départ). Le
  /// prix n'est pas converti : un prix conseillé, ou sorti des bornes de la
  /// nouvelle devise, devient le prix conseillé de celle-ci (même règle que
  /// l'ancien formulaire). Le mobile money hors zone CFA est retiré.
  void setCurrency(SupportedCurrency currency) {
    update((d) {
      if (d.currency == currency.code) return d.copyWith(currencyChosen: true);
      final price = d.pricePerKg;
      final bounds = kgPriceStepperBoundsFor(currency);
      final keep =
          d.priceTouched &&
          price != null &&
          price >= bounds.min &&
          price <= bounds.max;
      return d.copyWith(
        currency: currency.code,
        currencyChosen: true,
        pricePerKg: keep
            ? price
            : TripPriceSuggestionState(currency: currency).suggestedPricePerKg,
        priceTouched: keep,
        mobileMoney: currency.isMobileMoneyEligible && d.mobileMoney,
      );
    });
  }

  /// Écran précédent, la saisie est gardée. Sans effet sur le premier écran.
  void previous() {
    if (state.step == TripWizardStep.route) return;
    goTo(TripWizardStep.values[state.step.index - 1]);
  }

  /// Saute à un écran (tuile du récapitulatif, retour). Efface les
  /// surlignages.
  void goTo(TripWizardStep step) {
    if (step == state.step) {
      if (state.highlighted.isNotEmpty) {
        emit(state.copyWith(highlighted: const {}));
      }
      return;
    }
    _move(step);
  }

  /// Coche ou décoche un contenu accepté. Accepter un contenu le retire des
  /// contenus refusés ; le décocher ne le remet pas dans les refusés.
  void toggleAccepted(String label) {
    update((d) {
      final on = d.accepted.contains(label);
      return d.copyWith(
        accepted: on
            ? d.accepted.where((c) => c != label).toList()
            : [...d.accepted, label],
        refused: on ? d.refused : d.refused.where((c) => c != label).toList(),
      );
    });
  }

  /// Coche ou décoche un contenu refusé. Sans effet sur un contenu déjà
  /// accepté : l'écran ne propose pas, parmi les refusés, ce qui est accepté.
  void toggleRefused(String label) {
    update((d) {
      if (d.accepted.contains(label)) return d;
      final on = d.refused.contains(label);
      return d.copyWith(
        refused: on
            ? d.refused.where((c) => c != label).toList()
            : [...d.refused, label],
      );
    });
  }

  /// Précision de « Autre » (« pièces auto, petit électroménager »). Gardée
  /// telle quelle ; le nettoyage (virgules, espaces) se fait à la publication.
  void setOtherPrecision(String precision) {
    update((d) => d.copyWith(otherPrecision: precision));
  }

  /// « Non, c'est bon comme ça » sur l'écran des prix par article : ils sont
  /// écartés de ce trajet (geste du voyageur, mesuré comme l'interrupteur
  /// s'ils étaient inclus), puis l'on passe à l'écran des contenus. L'écran
  /// compte comme passé (`trip_create_step_skipped`).
  void declineItemPrices() {
    if (state.step != TripWizardStep.itemPrices) return;
    setItemPrices(false);
    _logSkipped(TripWizardStep.itemPrices);
    _move(TripWizardStep.content);
  }

  /// « Passer » sur l'écran des contenus : la saisie est gardée, on va au
  /// récapitulatif.
  void skipContent() {
    if (state.step != TripWizardStep.content) return;
    _logSkipped(TripWizardStep.content);
    _move(TripWizardStep.summary);
  }

  void _logSkipped(TripWizardStep step) {
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCreateStepSkipped,
        properties: {'step': step.index + 1, 'flow': 'wizard'},
      ),
    );
  }

  /// Reprend un brouillon, un modèle ou une saisie enregistrée : la saisie
  /// devient la référence (rien n'a « changé ») et l'on se place sur [step].
  /// Tant que la date limite n'a pas été choisie à la main, elle est recalculée
  /// à la reprise ([defaultHandoverDeadline] avec l'heure du moment) : un
  /// brouillon repris le lendemain ne garde pas une date limite passée. Avant
  /// [opened], aucun écran n'est mesuré : [opened] mesure celui-ci.
  ///
  /// [itemPricesSettled] : la saisie reprise a déjà tranché les prix par
  /// article ; sinon la valeur d'office ([applyItemPricesDefault]) s'applique
  /// encore. [asBaseline] faux (formulaire rempli par l'IA) : la saisie compte
  /// comme modifiée.
  void restore(
    TripWizardData data,
    TripWizardStep step, {
    bool itemPricesSettled = true,
    bool asBaseline = true,
  }) {
    var restored = data;
    final day = data.departureDate;
    if (day != null && !data.handoverEdited) {
      restored = data.copyWith(
        handoverDeadline: defaultHandoverDeadline(
          departureDate: day,
          departureTime: data.departureTime,
          now: _now(),
        ),
      );
    }
    if (asBaseline) _baseline = restored;
    _itemPricesSettled = itemPricesSettled;
    final changed = step != state.step;
    emit(state.copyWith(data: restored, step: step, highlighted: const {}));
    if (changed && _opened) _logStepViewed(step);
  }

  void _move(TripWizardStep step) {
    emit(state.copyWith(step: step, highlighted: const {}));
    _logStepViewed(step);
  }

  Set<TripWizardField> _stillMissing(TripWizardData data) {
    if (state.highlighted.isEmpty) return state.highlighted;
    final missing = missingFieldsFor(
      state.step,
      data,
      cardUsable: _cardUsable,
      mobileMoneyUsable: _mobileMoneyUsable,
    ).toSet();
    return state.highlighted.intersection(missing);
  }

  void _logStepViewed(TripWizardStep step) {
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCreateStepViewed,
        properties: {
          'step': step.index + 1,
          'company': state.isCompany,
          'gp_pro': state.isGpPro,
          'flow': 'wizard',
        },
      ),
    );
  }
}
