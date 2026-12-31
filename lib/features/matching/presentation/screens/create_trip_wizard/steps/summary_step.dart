import 'dart:async';

import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/currency_labels.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_payment_rules.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/trip_wizard_publisher.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/currency_selection_banner.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/currency_switch_confirm_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/mobile_money_only_notice.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_legs_section.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_active.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_event.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:dony/features/shopping/presentation/shopping_option_publish_card.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Écran 9 « Tout est bon ? » : d'abord ce que les écrans d'avant ne
/// montraient pas, les moyens de paiement (règles de l'ancien formulaire) et
/// la somme (kilos × prix au kilo), puis la ligne devise et le lien vers le
/// voyage à plusieurs étapes. Le résumé complet de la saisie, avec un crayon
/// par ligne, est dans la feuille de confirmation ouverte par « Publier le
/// trajet » ([SummaryNavBar], [showTripPublishConfirmSheet]).
///
/// La saisie vit dans le [TripWizardCubit] du contexte. Les comptes de
/// paiement sont lus dans `StripeAccountBloc` et `MobileMoneyAccountBloc`
/// quand ils sont fournis ; sans eux (tests isolés), carte et mobile money
/// restent indisponibles. État local : l'ouverture de la section des étapes
/// ajoutées (geste du voyageur) et la récurrence retirée par ces étapes.
///
/// Comme l'ancien formulaire, un voyage en plusieurs étapes n'a pas de
/// récurrence : la première étape ajoutée éteint le [TripRecurrenceCubit]
/// (et le rythme de la saisie), et l'explication s'affiche sous les étapes.
class SummaryStep extends StatefulWidget {
  const SummaryStep({super.key});

  @override
  State<SummaryStep> createState() => _SummaryStepState();
}

class _SummaryStepState extends State<SummaryStep> {
  final ValueNotifier<bool> _legsOpen = ValueNotifier<bool>(false);

  /// La récurrence a été éteinte par des étapes ajoutées : l'explication
  /// reste affichée sous les étapes.
  final ValueNotifier<bool> _recurrenceDropped = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    // Brouillon repris avec des étapes et un rythme : même règle, après
    // l'image (les cubits émettent vers des parents qui se reconstruisent).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _dropRecurrenceIfMultiLeg();
    });
  }

  @override
  void dispose() {
    _legsOpen.dispose();
    _recurrenceDropped.dispose();
    super.dispose();
  }

  void _dropRecurrenceIfMultiLeg() {
    final legs = maybeRead<TripLegsCubit>(context)?.state.legs;
    if (legs == null || legs.isEmpty) return;
    final recurrence = maybeRead<TripRecurrenceCubit>(context);
    final wizard = context.read<TripWizardCubit>();
    final on =
        (recurrence?.state.enabled ?? false) ||
        wizard.state.data.recurrence != null;
    if (!on) return;
    recurrence?.setEnabled(false);
    wizard.update((d) => d.copyWith(recurrence: null));
    _recurrenceDropped.value = true;
  }

  @override
  Widget build(BuildContext context) {
    final content = _content(context);
    if (maybeRead<TripLegsCubit>(context) == null) return content;
    return BlocListener<TripLegsCubit, TripLegsState>(
      listenWhen: (a, b) => a.legs.isEmpty && b.legs.isNotEmpty,
      listener: (context, _) => _dropRecurrenceIfMultiLeg(),
      child: content,
    );
  }

  Widget _content(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return BlocBuilder<TripWizardCubit, TripWizardState>(
      builder: (context, state) {
        final data = state.data;
        final currency = wizardCurrency(data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.tripWizardStepSummaryTitle,
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                height: 1.15,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.xl),
            _PaymentCard(
              data: data,
              currency: currency,
              missing: state.highlighted.contains(
                TripWizardField.paymentMethod,
              ),
              attempt: state.attempt,
            ),
            const SizedBox(height: DonySpacing.md),
            _AmountCard(data: data, currency: currency),
            ShoppingOptionPublishCard(
              // Le parcours en étapes ne publie que des trajets en avion.
              transportMode: TransportMode.plane,
              hasDepartureStore: storeIdOf(data.pickup) != null,
              netPricePerKg: data.pricePerKg,
              currency: currency,
              refusedTypes: refusedContentForPublish(data),
            ),
            const SizedBox(height: DonySpacing.base),
            _CurrencyLine(data: data, currency: currency),
            if (maybeRead<TripLegsCubit>(context) != null)
              _LegsBlock(
                data: data,
                currency: currency,
                open: _legsOpen,
                recurrenceDropped: _recurrenceDropped,
              ),
          ],
        );
      },
    );
  }
}

// ── Somme ───────────────────────────────────────────────────────────────────

/// Ce que le voyageur recevra si tous ses kilos partent (kilos × prix au
/// kilo, sans frais de service, même calcul que l'écran du prix), avec les
/// kilos, le prix au kilo, les prix par article et les propositions.
class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.data, required this.currency});

  final TripWizardData data;
  final SupportedCurrency currency;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final price = data.pricePerKg;
    String money(double v) =>
        CurrencyFormatter.formatOrPlain(v, currency, compact: true);
    final details = [
      l.tripWizardCapacityKgValue('${data.availableKg.round()}'),
      if (price != null)
        l.tripWizardSummaryPricePerKg(
          CurrencyFormatter.formatOrPlain(price, currency),
        ),
      if (_itemPricesSent(context, data)) l.tripWizardSummaryItemPrices,
      if (data.negotiable) l.tripWizardSummaryNegotiable,
    ].join(' · ');
    // Le montant tient lieu de titre : la carte reste courte, pour que les
    // moyens de paiement et la somme tiennent ensemble sur un petit écran.
    return DonyCard(
      key: const Key('summary-amount-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (price != null) ...[
            Text(
              l.tripWizardCapacityGain(money(data.availableKg * price)),
              key: const Key('summary-amount-gain'),
              style: tt.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: DonySpacing.xs),
          ],
          Text(
            details,
            key: const Key('summary-amount-details'),
            style: tt.bodySmall?.copyWith(
              fontSize: 13,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Même règle que la requête (`wizardPricingMode`) : les prix par article
/// sont annoncés seulement s'ils partent (grille lue vide : non ; grille
/// illisible : oui).
bool _itemPricesSent(BuildContext context, TripWizardData data) {
  final grid = maybeRead<TripWizardGridCubit>(context)?.state;
  return wizardPricingMode(
        itemPricesOn: data.itemPricesOn,
        hasGrid: grid?.hasGrid ?? false,
        gridLoaded: grid?.loaded ?? true,
      ) ==
      PricingMode.mixed;
}

// ── Feuille de confirmation ─────────────────────────────────────────────────

/// Choix fait dans la feuille de confirmation.
sealed class TripPublishConfirmChoice {
  const TripPublishConfirmChoice();
}

/// « Publier mon trajet ».
class TripPublishConfirmed extends TripPublishConfirmChoice {
  const TripPublishConfirmed();
}

/// « Enregistrer en brouillon » (brouillon serveur).
class TripDraftConfirmed extends TripPublishConfirmChoice {
  const TripDraftConfirmed();
}

/// Crayon d'une ligne : retour à l'écran qui porte cette saisie.
class TripPublishEditRequested extends TripPublishConfirmChoice {
  const TripPublishEditRequested(this.step);

  final TripWizardStep step;
}

/// Une ligne du résumé complet.
typedef TripSummaryRow = ({
  String id,
  TripWizardStep step,
  String title,
  List<String> lines,
  bool muted,
});

/// Résumé complet de la saisie, dans l'ordre des écrans : trajet, départ,
/// lieux, kilos et prix, prix par article, contenu, moyens de paiement, puis
/// « Achats en ligne » si l'option part avec le trajet.
/// Chaque ligne nomme l'écran où la changer.
List<TripSummaryRow> tripSummaryRows(
  BuildContext context,
  TripWizardData data,
) {
  final l = context.l10n;
  final locale = l.localeName;
  final currency = wizardCurrency(data);
  String clean(String? s) => s?.trim() ?? '';

  final route = '${clean(data.departureCity)} → ${clean(data.arrivalCity)}';
  final fromCountry = data.departureCountryCode;
  final toCountry = data.arrivalCountryCode;
  final countries = fromCountry != null && toCountry != null
      ? '${countryName(l, fromCountry)} → ${countryName(l, toCountry)}'
      : null;

  final date = data.departureDate;
  final time = data.departureTime;
  final deadline = data.handoverDeadline;
  final when = [
    if (date != null) DateFormat('EEE d MMM', locale).format(date),
    if (time != null)
      DateFormat.Hm(
        locale,
      ).format(DateTime(2000, 1, 1, time.hour, time.minute)),
  ].join(' · ');

  final price = data.pricePerKg;
  final itemPricesSent = _itemPricesSent(context, data);
  final accepted = acceptedContentForPublish(data);
  final refused = refusedContentForPublish(data);
  String labels(List<String> list) =>
      list.map((c) => contentCategoryDisplayName(l, c)).join(', ');

  final flags = tripWizardPaymentFlags(context, data);
  final methods = [
    if (data.cash) l.tripPublishCashLabel,
    if (data.card && flags.cardUsable) l.tripPublishCardPaymentTitle,
    if (data.mobileMoney && flags.mobileMoneyUsable)
      'Mobile money', // i18n-ignore : mot identique en anglais
  ];
  final noContent = accepted.isEmpty && refused.isEmpty;
  final shopping = pendingShoppingOptionSummary(
    context,
    transportMode: TransportMode.plane,
    hasDepartureStore: storeIdOf(data.pickup) != null,
  );

  return [
    (
      id: 'route',
      step: TripWizardStep.route,
      title: l.tripWizardSummaryTileRoute,
      lines: [route, ?countries],
      muted: false,
    ),
    (
      id: 'when',
      step: TripWizardStep.when,
      title: l.tripWizardSummaryTileDeparture,
      lines: [
        when,
        if (deadline != null)
          l.tripWizardSummaryHandover(
            l.commonDateAtTime(
              DateFormat('EEE d MMM', locale).format(deadline),
              DateFormat.Hm(locale).format(deadline),
            ),
          ),
      ],
      muted: false,
    ),
    // Les lieux ramènent à l'adresse de départ ; « Suivant » passe ensuite
    // par celle de l'arrivée et ses modalités.
    (
      id: 'pickup',
      step: TripWizardStep.pickup,
      title: l.tripWizardSummaryTilePlaces,
      lines: [
        '${data.pickup?.label ?? ''} → ${data.delivery?.label ?? ''}',
        if (data.description.trim().isNotEmpty) l.tripWizardSummaryModalities,
      ],
      muted: false,
    ),
    (
      id: 'kilos',
      step: TripWizardStep.kilos,
      title: l.tripWizardSummaryTileKg,
      lines: [
        l.tripWizardCapacityKgValue('${data.availableKg.round()}'),
        if (price != null)
          l.tripWizardSummaryPricePerKg(
            CurrencyFormatter.formatOrPlain(price, currency),
          ),
        if (data.negotiable) l.tripWizardSummaryNegotiable,
      ],
      muted: false,
    ),
    (
      id: 'itemPrices',
      step: TripWizardStep.itemPrices,
      title: l.tripWizardSummaryTileItemPrices,
      lines: [
        itemPricesSent
            ? l.tripWizardSummaryItemPrices
            : l.tripWizardCapacityItemsOffHint,
      ],
      muted: !itemPricesSent,
    ),
    (
      id: 'content',
      step: TripWizardStep.content,
      title: l.tripWizardSummaryTileContent,
      lines: noContent
          ? [l.tripWizardSummaryNotSpecified]
          : [
              if (accepted.isNotEmpty)
                l.tripWizardSummaryAccepted(labels(accepted)),
              if (refused.isNotEmpty)
                l.tripWizardSummaryRefused(labels(refused)),
            ],
      muted: noContent,
    ),
    // Les moyens de paiement se règlent sur l'écran du récapitulatif, sous
    // la feuille.
    (
      id: 'payment',
      step: TripWizardStep.summary,
      title: l.tripWizardSummaryTilePayment,
      lines: methods.isEmpty
          ? [l.tripWizardPaymentMissing]
          : [methods.join(', ')],
      muted: methods.isEmpty,
    ),
    // « Je reçois des achats en ligne », réglée sur le récapitulatif aussi.
    if (shopping != null)
      (
        id: _kShoppingRow,
        step: TripWizardStep.summary,
        title: l.tripSummaryShoppingLabel,
        lines: [shopping],
        muted: false,
      ),
  ];
}

/// Ligne qui porte le nom d'une adresse du voyageur : hors du replay.
const _kShoppingRow = 'shopping'; // i18n-ignore

/// Feuille « Vérifiez votre trajet » (`trip-create/publish-confirm`),
/// ouverte par « Publier le trajet » : le résumé complet de la saisie, un
/// crayon par ligne, puis « Publier mon trajet » et « Enregistrer en
/// brouillon », empilés dans le pied. Rend le choix fait, `null` si la
/// feuille est fermée sans choix. Le résumé est calculé avec [context] (le
/// parcours) : la feuille, sur le navigateur racine, ne lit aucun cubit.
Future<TripPublishConfirmChoice?> showTripPublishConfirmSheet(
  BuildContext context,
) {
  final l = context.l10n;
  final rows = tripSummaryRows(
    context,
    context.read<TripWizardCubit>().state.data,
  );
  return DonyBottomSheet.show<TripPublishConfirmChoice>(
    context,
    title: l.tripWizardPublishSheetTitle,
    analyticsName: 'trip-create/publish-confirm',
    stickyBottom: Builder(
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonyButton(
            key: const Key('summary-publish'),
            label: l.tripWizardPublishButton,
            onPressed: () =>
                Navigator.of(sheetContext).pop(const TripPublishConfirmed()),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('summary-save-draft'),
            label: l.tripWizardSaveDraft,
            variant: DonyButtonVariant.secondary,
            onPressed: () =>
                Navigator.of(sheetContext).pop(const TripDraftConfirmed()),
          ),
        ],
      ),
    ),
    child: Builder(
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: DonySpacing.sm),
              child: DonyReplayMask(
                enabled: row.id == _kShoppingRow,
                child: _SummaryTile(
                  key: Key('summary-tile-${row.id}'),
                  title: row.title,
                  lines: row.lines,
                  muted: row.muted,
                  onEdit: () => Navigator.of(
                    sheetContext,
                  ).pop(TripPublishEditRequested(row.step)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Une ligne du résumé de la feuille de confirmation : titre, valeurs et
/// crayon. Posée sur le blanc de la feuille : fond gris clair, sans ombre.
class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    super.key,
    required this.title,
    required this.lines,
    required this.onEdit,
    this.muted = false,
  });

  final String title;
  final List<String> lines;
  final VoidCallback onEdit;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shown = lines.where((s) => s.trim().isNotEmpty).toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: donyInsetCardColor(context),
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.base,
          DonySpacing.md,
          DonySpacing.xs,
          DonySpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: tt.bodySmall?.copyWith(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  for (var i = 0; i < shown.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        shown[i],
                        style: i == 0 && !muted
                            ? tt.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface,
                              )
                            : tt.bodySmall?.copyWith(
                                fontSize: 13,
                                color: cs.onSurfaceVariant,
                              ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: context.l10n.tripWizardSummaryEdit(title),
              onPressed: onEdit,
              icon: DonyIcon('pencil', size: 18, color: cs.primary),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Paiement ────────────────────────────────────────────────────────────────

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.data,
    required this.currency,
    required this.missing,
    required this.attempt,
  });

  final TripWizardData data;
  final SupportedCurrency currency;
  final bool missing;
  final int attempt;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cubit = context.read<TripWizardCubit>();
    return MissingFieldFrame(
      active: missing,
      message: l.tripWizardPaymentMissing,
      attempt: attempt,
      scrollTarget: true,
      child: DonyCard(
        key: const Key('summary-payment-card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.tripWizardPaymentTitle,
              style: tt.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.sm),
            _PaymentRow(
              key: const Key('summary-payment-cash'),
              icon: 'banknote',
              title: l.tripPublishCashLabel,
              subtitle: l.tripWizardPaymentCashSubtitle,
              trailing: Switch(
                key: const Key('summary-cash-switch'),
                value: data.cash,
                activeThumbColor: cs.primary,
                onChanged: (v) => cubit.update((d) => d.copyWith(cash: v)),
              ),
            ),
            _CardRow(data: data, currency: currency),
            if (currency.isMobileMoneyEligible) ...[
              _MobileMoneyRow(data: data, currency: currency),
              _MobileMoneyOnlyNotice(data: data, currency: currency),
            ],
          ],
        ),
      ),
    );
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({required this.data, required this.currency});

  final TripWizardData data;
  final SupportedCurrency currency;

  @override
  Widget build(BuildContext context) {
    final stripe = maybeRead<StripeAccountBloc>(context);
    if (stripe == null) return _build(context, const StripeAccountInitial());
    return BlocBuilder<StripeAccountBloc, StripeAccountState>(
      bloc: stripe,
      builder: _build,
    );
  }

  Widget _build(BuildContext context, StripeAccountState stripe) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final status = tripCardStatusFor(stripe, currency);
    final residence =
        maybeRead<BusinessPrefsBloc>(
          context,
        )?.state.country?.trim().toUpperCase() ??
        '';
    final (subtitle, trailing) = switch (status) {
      TripCardStatus.active => (
        l.tripWizardPaymentCardSubtitle,
        Switch(
              key: const Key('summary-card-switch'),
              value: data.card,
              activeThumbColor: cs.primary,
              onChanged: (v) => context.read<TripWizardCubit>().update(
                (d) => d.copyWith(card: v),
              ),
            )
            as Widget?,
      ),
      TripCardStatus.checking => (
        l.tripPublishCardCheckingSubtitle,
        const SizedBox.square(
          key: Key('summary-card-checking'),
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      TripCardStatus.notConfigured => (
        l.tripPublishCardNotConfiguredSubtitle,
        _LightButton(
          key: const Key('summary-card-activate'),
          label: l.tripWizardPaymentActivate,
          onTap: () => unawaited(context.push('/connect/onboarding/intro')),
        ),
      ),
      TripCardStatus.countryUnavailable => (
        residence.isEmpty
            ? l.tripPublishCashOnlyBannerNoConnect
            : l.tripPublishCashOnlyBannerNoConnectCountry(
                countryName(l, residence),
              ),
        null,
      ),
      TripCardStatus.currencyUnavailable => (
        l.tripPublishCardCurrencyUnavailableNotice(currency.code),
        null,
      ),
    };
    return _PaymentRow(
      key: const Key('summary-payment-card-row'),
      icon: 'credit-card',
      title: l.tripPublishCardPaymentTitle,
      subtitle: subtitle,
      trailing: trailing,
      greyed: trailing == null,
    );
  }
}

class _MobileMoneyRow extends StatelessWidget {
  const _MobileMoneyRow({required this.data, required this.currency});

  final TripWizardData data;
  final SupportedCurrency currency;

  @override
  Widget build(BuildContext context) {
    final bloc = maybeRead<MobileMoneyAccountBloc>(context);
    if (bloc == null) {
      return _build(context, const MobileMoneyAccountInitial());
    }
    return BlocBuilder<MobileMoneyAccountBloc, MobileMoneyAccountState>(
      bloc: bloc,
      builder: _build,
    );
  }

  Widget _build(BuildContext context, MobileMoneyAccountState state) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final active = mobileMoneyAccountActiveFrom(state);
    final currencies = mobileMoneyAccountCurrenciesFrom(state);
    final usable = tripMobileMoneyUsable(
      currency,
      accountActive: active,
      accountCurrencies: currencies,
    );
    const title = 'Mobile money'; // i18n-ignore : mot identique en anglais
    if (usable) {
      return _PaymentRow(
        key: const Key('summary-payment-mobile-money'),
        icon: 'smartphone',
        title: title,
        subtitle: 'Orange Money, MTN, Moov', // i18n-ignore : noms de marques
        trailing: Switch(
          key: const Key('summary-mobile-money-switch'),
          value: data.mobileMoney,
          activeThumbColor: cs.primary,
          onChanged: (v) => context.read<TripWizardCubit>().update(
            (d) => d.copyWith(mobileMoney: v),
          ),
        ),
      );
    }
    if (!active) {
      return _PaymentRow(
        key: const Key('summary-payment-mobile-money'),
        icon: 'smartphone',
        title: title,
        subtitle: l.tripPublishMobileMoneyInactiveSubtitle,
        trailing: _LightButton(
          key: const Key('summary-mobile-money-activate'),
          label: l.tripWizardPaymentActivate,
          onTap: () async {
            await context.push<void>('/payments/mobile-money/account');
            // L'écran d'activation a sa propre instance du bloc : on relit
            // les comptes au retour.
            if (context.mounted) {
              maybeRead<MobileMoneyAccountBloc>(
                context,
              )?.add(const MobileMoneyAccountsRequested());
            }
          },
        ),
      );
    }
    // Compte dans une autre devise : on l'explique et, s'il n'y en a qu'une,
    // on propose de publier dans celle-ci (« Publier en XOF »).
    final targets = {
      for (final code in currencies)
        if (SupportedCurrency.fromCode(code)?.isMobileMoneyEligible ?? false)
          SupportedCurrency.fromCode(code)!,
    };
    final target = targets.length == 1 ? targets.first : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PaymentRow(
          key: const Key('summary-payment-mobile-money'),
          icon: 'smartphone',
          title: title,
          subtitle: target == null
              ? l.tripPublishMobileMoneyCurrencyNoticeGeneric(currency.code)
              : l.tripPublishMobileMoneyCurrencyNotice(
                  target.code,
                  currency.code,
                ),
          trailing: null,
          greyed: true,
        ),
        if (target != null)
          Align(
            alignment: Alignment.centerLeft,
            child: _LightButton(
              key: const Key('summary-mobile-money-switch-currency'),
              label: l.tripPublishSwitchCurrencyCta(target.code),
              onTap: () async {
                final legs = maybeRead<TripLegsCubit>(context)?.state.legs;
                final confirmed = await CurrencySwitchConfirmSheet.show(
                  context,
                  target: target,
                  legCurrencies: [
                    for (final leg in legs ?? const <TripLegDraft>[])
                      TripLegCurrency.of(leg, currency),
                  ],
                );
                if (confirmed && context.mounted) {
                  context.read<TripWizardCubit>().setCurrency(target);
                }
              },
            ),
          ),
      ],
    );
  }
}

/// Encart sous les moyens de paiement quand seul le mobile money partirait
/// avec le trajet ([tripMobileMoneyOnly]).
class _MobileMoneyOnlyNotice extends StatelessWidget {
  const _MobileMoneyOnlyNotice({required this.data, required this.currency});

  final TripWizardData data;
  final SupportedCurrency currency;

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<MobileMoneyAccountBloc?>()?.state;
    final stripe = context.watch<StripeAccountBloc?>()?.state;
    if (accounts == null) return const SizedBox.shrink();
    final only = tripMobileMoneyOnly(
      cash: data.cash,
      card: data.card,
      cardStatus: tripCardStatusFor(
        stripe ?? const StripeAccountInitial(),
        currency,
      ),
      mobileMoney: data.mobileMoney,
      mobileMoneyUsable: tripMobileMoneyUsable(
        currency,
        accountActive: mobileMoneyAccountActiveFrom(accounts),
        accountCurrencies: mobileMoneyAccountCurrenciesFrom(accounts),
      ),
    );
    if (!only) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: DonySpacing.sm),
      child: MobileMoneyOnlyNotice(
        onAcceptCash: context.read<TripWizardCubit>().acceptCashFromNotice,
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.greyed = false,
  });

  final String icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  /// Moyen indisponible sur ce trajet : la ligne est grisée et dit pourquoi.
  final bool greyed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final color = greyed ? cs.onSurfaceVariant : cs.onSurface;
    final action = trailing;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
      child: Row(
        children: [
          DonyIcon(icon, size: 20, color: color),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                    if (greyed) ...[
                      const SizedBox(width: DonySpacing.xs),
                      DonyIcon('lock', size: 14, color: cs.onSurfaceVariant),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: tt.bodySmall?.copyWith(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: DonySpacing.sm),
            action,
          ],
        ],
      ),
    );
  }
}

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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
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

// ── Devise ──────────────────────────────────────────────────────────────────

class _CurrencyLine extends StatelessWidget {
  const _CurrencyLine({required this.data, required this.currency});

  final TripWizardData data;
  final SupportedCurrency currency;

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<TripWizardCubit>();
    // Le sélecteur partagé écrit dans un notifier : il ne sert qu'à ce geste.
    final notifier = ValueNotifier<SupportedCurrency>(currency);
    try {
      await CurrencySelectionBanner.openSelector(context, notifier);
      if (notifier.value != currency) cubit.setCurrency(notifier.value);
    } finally {
      notifier.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final name = currency.name(l);
    final text = data.currencyChosen
        ? l.tripWizardCurrencyLine(name, currency.code)
        : l.tripWizardCurrencyLineDefault(name, currency.code);
    final canChange = maybeRead<StripeAccountBloc>(context) != null;
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            key: const Key('summary-currency-line'),
            style: tt.bodySmall?.copyWith(
              fontSize: 13,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        if (canChange)
          TextButton(
            key: const Key('summary-currency-change'),
            onPressed: () => unawaited(_change(context)),
            child: Text(
              l.tripWizardCurrencyChange,
              maxLines: 1,
              softWrap: false,
            ),
          ),
      ],
    );
  }
}

// ── Voyage à plusieurs étapes ───────────────────────────────────────────────

class _LegsBlock extends StatelessWidget {
  const _LegsBlock({
    required this.data,
    required this.currency,
    required this.open,
    required this.recurrenceDropped,
  });

  final TripWizardData data;
  final SupportedCurrency currency;
  final ValueNotifier<bool> open;
  final ValueNotifier<bool> recurrenceDropped;

  TripLegOrigin? _origin() {
    final city = data.arrivalCity?.trim() ?? '';
    final date = data.departureDate;
    if (city.isEmpty || date == null) return null;
    final offset = data.arrivalTime != null ? data.arrivalDayOffset : 0;
    return TripLegOrigin(
      city: city,
      countryCode: data.arrivalCountryCode,
      arrivalDay: DateUtils.dateOnly(date).add(Duration(days: offset)),
      address: data.delivery,
    );
  }

  TripLegPaymentRails Function() _rails(BuildContext context) => () {
    final flags = tripWizardPaymentFlags(context, data);
    final stripe = maybeRead<StripeAccountBloc>(context)?.state;
    final mm = maybeRead<MobileMoneyAccountBloc>(context)?.state;
    return TripLegPaymentRails(
      stripeConfigured:
          flags.cardUsable ||
          (stripe is StripeAccountReady && stripe.accountStatus.isComplete),
      mobileMoneyAccountActive: mm != null && mobileMoneyAccountActiveFrom(mm),
      mobileMoneyAccountCurrencies: mm == null
          ? const {}
          : mobileMoneyAccountCurrenciesFrom(mm),
    );
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<TripLegsCubit, TripLegsState>(
      builder: (context, legs) => ValueListenableBuilder<bool>(
        valueListenable: open,
        builder: (context, isOpen, _) {
          if (isOpen || legs.legs.isNotEmpty) {
            final section = TripLegsSection(
              origin: _origin(),
              showPrice: true,
              tripCurrency: currency,
              paymentRails: _rails(context),
              defaultKg: data.availableKg,
              defaultPrice: data.pricePerKg,
              showStops: true,
              defaultStops: data.stops,
            );
            if (legs.legs.isEmpty) return section;
            return ValueListenableBuilder<bool>(
              valueListenable: recurrenceDropped,
              builder: (context, dropped, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  section,
                  if (dropped || data.recurrence != null)
                    Padding(
                      padding: const EdgeInsets.only(top: DonySpacing.sm),
                      child: Text(
                        l.tripRecurrenceMultiLegHint,
                        key: const Key('trip-recurrence-multileg-hint'),
                        style: tt.bodySmall?.copyWith(
                          fontSize: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(top: DonySpacing.base),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l.tripWizardLegsQuestion,
                  style: tt.bodySmall?.copyWith(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  key: const Key('summary-legs-add'),
                  onPressed: () => open.value = true,
                  child: Text(
                    l.tripWizardLegsAdd,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Barre du bas ────────────────────────────────────────────────────────────

/// Barre du bas du récapitulatif (écran 9) : « Précédent » et « Publier le
/// trajet », côte à côte. « Publier le trajet » ouvre la feuille de
/// confirmation ([showTripPublishConfirmSheet]) ; son choix passe par le
/// [TripWizardPublisher] du contexte, avec le contexte du parcours (toute la
/// suite de la publication est inchangée : identité, statut, limites,
/// brouillon serveur, erreurs). Le crayon d'une ligne ramène à son écran.
class SummaryNavBar extends StatelessWidget {
  const SummaryNavBar({super.key});

  Future<void> _confirm(BuildContext context) async {
    final choice = await showTripPublishConfirmSheet(context);
    if (choice == null || !context.mounted) return;
    final publisher = maybeRead<TripWizardPublisher>(context);
    switch (choice) {
      case TripPublishEditRequested(:final step):
        context.read<TripWizardCubit>().goTo(step);
      case TripPublishConfirmed():
        if (publisher != null) {
          await publisher.publish(context, saveAsDraft: false);
        }
      case TripDraftConfirmed():
        if (publisher != null) {
          await publisher.publish(context, saveAsDraft: true);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final bloc = maybeRead<AnnouncementBloc>(context);
    Widget bar(AnnouncementState? state) {
      final busy = state is AnnouncementLoading || state is AnnouncementCreated;
      final cubit = context.read<TripWizardCubit>();
      return Row(
        children: [
          Expanded(
            flex: 10,
            child: DonyButton(
              key: const Key('summary-previous'),
              label: l.bidWizardPrevious,
              variant: DonyButtonVariant.secondary,
              onPressed: busy ? null : cubit.previous,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 14,
            child: DonyButton(
              key: const Key('summary-publish-open'),
              label: l.tripWizardPublishOpen,
              // Trajet créé : l'option « achats en ligne » part encore, l'écran
              // de succès suit.
              isLoading: busy,
              flat: true,
              onPressed: busy ? null : () => unawaited(_confirm(context)),
            ),
          ),
        ],
      );
    }

    if (bloc == null) return bar(null);
    return BlocBuilder<AnnouncementBloc, AnnouncementState>(
      bloc: bloc,
      builder: (context, state) => bar(state),
    );
  }
}
