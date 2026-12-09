import 'dart:async';

import 'package:dony/core/currency/country_catalog.dart';
import 'package:dony/core/currency/country_picker.dart';
import 'package:dony/core/currency/currency_labels.dart';
import 'package:dony/core/currency/currency_selector.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:dony/features/settings/presentation/widgets/settings_flat_group.dart';
import 'package:dony/features/settings/presentation/widgets/settings_section_header.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class BusinessPrefsScreen extends StatefulWidget {
  const BusinessPrefsScreen({super.key});

  @override
  State<BusinessPrefsScreen> createState() => _BusinessPrefsScreenState();
}

class _BusinessPrefsScreenState extends State<BusinessPrefsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<BusinessPrefsBloc>().add(const BusinessPrefsSyncRequested());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    return Scaffold(
      appBar: DonyAppBar(title: l.prefsTitle),
      body: BlocConsumer<BusinessPrefsBloc, BusinessPrefsState>(
        listenWhen: (prev, curr) =>
            (curr.countryChangeError != null &&
                curr.countryChangeError != prev.countryChangeError) ||
            curr.countrySavedCount != prev.countrySavedCount,
        listener: _onCountryOutcome,
        builder: (context, state) =>
            ListView(
                  padding: const EdgeInsets.fromLTRB(
                    DonySpacing.lg,
                    DonySpacing.lg,
                    DonySpacing.lg,
                    DonySpacing.huge,
                  ),
                  children: [
                    // Un refus du pays a son propre message, plus précis
                    // (snackbar) : le bandeau générique le doublerait.
                    if (state.hasSyncError &&
                        state.countryChangeError == null) ...[
                      _ErrorBanner(message: l.settingsSyncFailed),
                      const SizedBox(height: DonySpacing.lg),
                    ],
                    SettingsSectionHeader(l.prefsSectionUnits),
                    SettingsFlatGroup(
                      children: [
                        DonyListTile(
                          iconAsset: 'scale',
                          iconColor: cs.primary,
                          iconBgColor: cs.primaryContainer,
                          label: l.prefsWeightUnitLabel,
                          trailing: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value:
                                    'kg', // i18n-ignore: code d'unité stocké/envoyé, identique en anglais
                                label: Text(
                                  'kg',
                                ), // i18n-ignore: unité identique en anglais
                              ),
                              ButtonSegment(
                                value:
                                    'lbs', // i18n-ignore: code d'unité stocké/envoyé, identique en anglais
                                label: Text(
                                  'lbs',
                                ), // i18n-ignore: unité identique en anglais
                              ),
                            ],
                            selected: {state.weightUnit},
                            onSelectionChanged: (s) => context
                                .read<BusinessPrefsBloc>()
                                .add(WeightUnitChanged(s.first)),
                          ),
                        ),
                      ],
                    ),
                    SettingsSectionHeader(l.prefsSectionCurrency),
                    SettingsFlatGroup(
                      children: [
                        DonyListTile(
                          iconAsset: 'globe',
                          iconColor: cs.primary,
                          iconBgColor: cs.primaryContainer,
                          label: l.prefsCountryLabel,
                          subtitle: state.countryLocked
                              ? l.prefsCountryLockedSubtitle
                              : null,
                          trailing: Text(
                            CountryCatalog.byCode(state.country) != null
                                ? countryName(l, state.country!)
                                : l.prefsCountryPlaceholder,
                            style: tt.labelMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          // Verrouillé, la ligne reste touchable : elle
                          // explique pourquoi et oriente vers le support,
                          // seul recours (FLUTTER-EE, comme la devise).
                          onTap: () => unawaited(
                            state.countryLocked
                                ? _showCountryLockedSheet(context)
                                : _openCountryPicker(context, state),
                          ),
                        ),
                        DonyListTile(
                          iconAsset: 'euro',
                          iconColor: cs.primary,
                          iconBgColor: cs.primaryContainer,
                          label: l.prefsCurrencyLabel,
                          subtitle: state.currencyLocked
                              ? l.prefsCurrencyLockedSubtitle
                              : l.prefsCurrencySubtitle,
                          trailing: Text(
                            state.currencyCode,
                            style: tt.labelMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          // Verrouillée, la ligne reste touchable : elle
                          // explique comment la débloquer. Inerte, elle
                          // passait pour un bug (Sentry FLUTTER-8A).
                          onTap: () => unawaited(
                            state.currencyLocked
                                ? _showCurrencyLockedSheet(context, state)
                                : _openCurrencySelector(context, state),
                          ),
                        ),
                        DonyListTile(
                          iconAsset: 'eye',
                          iconColor: cs.primary,
                          iconBgColor: cs.primaryContainer,
                          label: l.prefsDisplayCurrencyLabel,
                          subtitle: l.prefsDisplayCurrencySubtitle,
                          trailing: Text(
                            state.displayCurrencyCode == 'AUTO'
                                ? l.prefsAutoLabel
                                : state.displayCurrencyCode,
                            style: tt.labelMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          showDivider: false,
                          onTap: () => unawaited(
                            _openDisplayCurrencyPicker(context, state),
                          ),
                        ),
                      ],
                    ),
                    // « Rayon de collecte » retiré (recette du 2026-10-11) : le
                    // réglage n'avait aucun effet. Sa section n'avait que lui.
                    const SizedBox(height: DonySpacing.lg),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, authState) {
                        if (authState is! AuthAuthenticated) {
                          return const SizedBox.shrink();
                        }
                        if (!authState.user.isTraveler) {
                          return const SizedBox.shrink();
                        }
                        return _TravelerSection(state: state);
                      },
                    ),
                  ],
                )
                .animate()
                .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
                .slideY(
                  begin: 0.04,
                  duration: 280.ms,
                  curve: Curves.easeOutCubic,
                ),
      ),
    );
  }
}

// ── Sélecteur de pays ────────────────────────────────────────────────────────

/// Issue d'un changement de pays. Un refus (`country-locked`, hors ligne…)
/// s'affiche avec son vrai motif au lieu d'un retour silencieux à l'ancien
/// pays. Un succès redemande le statut Connect, qui dépend du pays côté
/// serveur : les écrans d'activation des paiements par carte suivent le
/// nouveau pays sans attendre un redémarrage.
void _onCountryOutcome(BuildContext context, BusinessPrefsState state) {
  final error = state.countryChangeError;
  if (error != null) {
    unawaited(ErrorPresenter.show(context, error));
    return;
  }
  final stripeBloc = context.read<StripeAccountBloc?>();
  if (stripeBloc != null && !stripeBloc.isClosed) {
    stripeBloc.add(const StripeAccountStatusRefreshed());
  }
}

/// Ouvre la liste des pays desservis et, si l'utilisateur en choisit un
/// nouveau, envoie [CountryChanged] au [BusinessPrefsBloc]. La devise n'est
/// jamais calculée ici : elle revient recalculée par le serveur dans la
/// réponse du `PUT`.
///
/// Quand le serveur signale qu'une activation des paiements par carte est
/// commencée mais pas terminée (`countryChangeResetsPayoutSetup`, yadony-back
/// #530), changer de pays l'annule : l'utilisateur confirme d'abord.
Future<void> _openCountryPicker(
  BuildContext context,
  BusinessPrefsState state,
) async {
  final bloc = context.read<BusinessPrefsBloc>();
  final selected = await showCountryPicker(
    context,
    title: context.l10n.prefsCountryLabel,
    selectedCode: state.country,
    showCurrency: true,
    showFlag: false,
  );
  if (selected == null || !context.mounted) {
    return;
  }
  if (state.countryChangeResetsPayoutSetup && selected != state.country) {
    final confirmed = await _confirmCountryChange(
      context,
      from: state.country,
      to: selected,
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
  }
  bloc.add(CountryChanged(selected));
}

/// Prévient que le changement annule l'activation des paiements par carte
/// commencée dans l'ancien pays, à relancer depuis le nouveau. Rend `true`
/// seulement sur « Changer de pays ».
Future<bool?> _confirmCountryChange(
  BuildContext context, {
  required String? from,
  required String to,
}) {
  final l = context.l10n;
  final tt = Theme.of(context).textTheme;
  final cs = Theme.of(context).colorScheme;
  final newName = countryName(l, to);
  final body = CountryCatalog.byCode(from) != null
      ? l.prefsCountryChangeConfirmBody(countryName(l, from!), newName)
      : l.prefsCountryChangeConfirmBodyNoOrigin(newName);
  return DonyBottomSheet.show<bool>(
    context,
    title: l.prefsCountryChangeConfirmTitle,
    stickyBottom: Builder(
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            key: const Key('prefs-country-change-confirm'),
            label: l.prefsCountryChangeConfirmCta,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('prefs-country-change-cancel'),
            label: l.commonCancel,
            variant: DonyButtonVariant.ghost,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    ),
    child: Column(
      key: const Key('prefs-country-change-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(body, style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
      ],
    ),
  );
}

// ── Sélecteur de devise ──────────────────────────────────────────────────────

/// Ouvre le sélecteur de devise partagé et, si l'utilisateur en choisit une
/// nouvelle, envoie [CurrencyChanged] au [BusinessPrefsBloc]. Aucun voyageur
/// précis n'est engagé à ce stade des Réglages : le rail carte prévisualisé
/// dépend seulement de [SupportedCurrency.isStripeEligible], pas d'un compte
/// Connect (même approximation que le wizard de demande de colis). Le
/// serveur reste seul décideur au paiement réel.
/// Pourquoi la devise est figée et comment la libérer : le solde détenu, quel
/// qu'il soit, ancre la devise (`CurrencyLockService` côté serveur). Une fois
/// le portefeuille dépensé ou remboursé, le choix se rouvre de lui-même.
Future<void> _showCurrencyLockedSheet(
  BuildContext context,
  BusinessPrefsState state,
) {
  final l = context.l10n;
  final tt = Theme.of(context).textTheme;
  final cs = Theme.of(context).colorScheme;
  return DonyBottomSheet.show<void>(
    context,
    title: l.prefsCurrencyLockedSheetTitle(state.currencyCode),
    stickyBottom: Builder(
      builder: (sheetContext) => DonyButton(
        key: const Key('prefs-currency-locked-open-wallet'),
        label: l.prefsCurrencyLockedSheetWalletCta,
        onPressed: () {
          Navigator.of(sheetContext).pop();
          unawaited(context.push('/payments/wallet'));
        },
      ),
    ),
    child: Column(
      key: const Key('prefs-currency-locked-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.prefsCurrencyLockedSheetBody(state.currencyCode),
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    ),
  );
}

/// Pourquoi le pays de résidence est figé (paiements par carte déjà activés
/// dans ce pays, ou compte de paiement déjà utilisé : son pays est immuable,
/// yadony-back #530) et qui peut le changer : le support.
Future<void> _showCountryLockedSheet(BuildContext context) {
  final l = context.l10n;
  final tt = Theme.of(context).textTheme;
  final cs = Theme.of(context).colorScheme;
  return DonyBottomSheet.show<void>(
    context,
    title: l.errorCountryLockedTitle,
    stickyBottom: Builder(
      builder: (sheetContext) => DonyButton(
        key: const Key('prefs-country-locked-support'),
        label: l.prefsCountryLockedSupportCta,
        onPressed: () {
          Navigator.of(sheetContext).pop();
          unawaited(context.push('/support'));
        },
      ),
    ),
    child: Column(
      key: const Key('prefs-country-locked-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.errorCountryLockedMessage,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    ),
  );
}

Future<void> _openCurrencySelector(
  BuildContext context,
  BusinessPrefsState state,
) async {
  final bloc = context.read<BusinessPrefsBloc>();
  final selected = await CurrencySelector.show(
    context,
    options: [
      for (final currency in SupportedCurrency.values)
        CurrencyPaymentOption(
          currency: currency,
          availablePaymentMethods: {
            BidPaymentMethod.cash,
            if (currency.isStripeEligible) BidPaymentMethod.stripe,
            if (currency.isMobileMoneyEligible) BidPaymentMethod.mobileMoney,
          },
        ),
    ],
    initialCurrency: SupportedCurrency.fromCodeOrDefault(state.currencyCode),
  );
  if (selected == null || !context.mounted) {
    return;
  }
  bloc.add(CurrencyChanged(selected.code));
}

// ── Sélecteur de devise d'affichage (presentment, lot 8) ─────────────────────

/// Contrairement à la devise de paiement ci-dessus, ce choix n'engage aucun
/// rail de paiement et n'est jamais verrouillé : « Automatique » suit la
/// devise active, une devise concrète fige les équivalents convertis que le
/// backend sert sur les annonces et demandes publiées dans une autre devise.
Future<void> _openDisplayCurrencyPicker(
  BuildContext context,
  BusinessPrefsState state,
) async {
  final bloc = context.read<BusinessPrefsBloc>();
  final selected = await DonyBottomSheet.show<String>(
    context,
    title: context.l10n.prefsDisplayCurrencyLabel,
    child: _DisplayCurrencyPickerList(selectedCode: state.displayCurrencyCode),
  );
  if (selected == null || !context.mounted) {
    return;
  }
  bloc.add(DisplayCurrencyChanged(selected));
}

class _DisplayCurrencyPickerList extends StatelessWidget {
  const _DisplayCurrencyPickerList({required this.selectedCode});

  final String selectedCode;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    Widget tile({
      required String code,
      required String label,
      String? subtitle,
      bool showDivider = true,
    }) {
      final isSelected = selectedCode == code;
      return DonyListTile(
        iconAsset: code == 'AUTO'
            ? 'refresh-cw'
            : 'euro', // i18n-ignore: code de devise technique (R49)
        iconColor: cs.primary,
        iconBgColor: cs.primaryContainer,
        label: label,
        subtitle: subtitle,
        trailing: isSelected
            ? DonyIcon('check', color: cs.primary, size: 20)
            : null,
        showDivider: showDivider,
        onTap: () => Navigator.of(context).pop(code),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        tile(
          code: 'AUTO', // i18n-ignore: code de devise technique (R49)
          label: l.prefsAutoLabel,
          subtitle: l.prefsAutoCurrencySubtitle,
        ),
        for (final (index, currency) in SupportedCurrency.values.indexed)
          tile(
            code: currency.code,
            label: '${currency.name(l)} (${currency.symbol})',
            showDivider: index < SupportedCurrency.values.length - 1,
          ),
        SizedBox(height: tt.bodySmall?.fontSize ?? 12),
      ],
    );
  }
}

// ── Error banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.sm,
      ),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      child: Row(
        children: [
          DonyIcon('wifi-off', color: cs.onErrorContainer, size: 18),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              message,
              style: tt.bodySmall?.copyWith(color: cs.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Traveler section ──────────────────────────────────────────────────────────

class _TravelerSection extends StatefulWidget {
  const _TravelerSection({required this.state});

  final BusinessPrefsState state;

  @override
  State<_TravelerSection> createState() => _TravelerSectionState();
}

class _TravelerSectionState extends State<_TravelerSection> {
  late final TextEditingController _delayController;

  @override
  void initState() {
    super.initState();
    _delayController = TextEditingController(
      text: widget.state.responseDelayHours != null
          ? '${widget.state.responseDelayHours}'
          : '',
    );
  }

  @override
  void didUpdateWidget(_TravelerSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newHours = widget.state.responseDelayHours;
    final oldHours = oldWidget.state.responseDelayHours;
    if (newHours != oldHours) {
      final newText = newHours != null ? '$newHours' : '';
      if (_delayController.text != newText) {
        _delayController.text = newText;
      }
    }
  }

  @override
  void dispose() {
    _delayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final state = widget.state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row with badge
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.sm,
            DonySpacing.lg,
            DonySpacing.sm,
            DonySpacing.sm,
          ),
          child: Row(
            children: [
              Text(
                l.prefsSectionMyTrips,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.full),
                ),
                child: Text(
                  l.prefsTravelerBadge,
                  style: tt.labelSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Flat group container
        SettingsFlatGroup(
          children: [
            // ── Poids par défaut ──────────────────────────────────────────
            DonyListTile(
              iconAsset: 'package',
              iconColor: cs.primary,
              iconBgColor: cs.primaryContainer,
              label: l.prefsDefaultWeightLabel,
              subtitle: l.prefsDefaultWeightSubtitle,
              trailing: Text(
                '${state.defaultPackageWeightKg} kg',
                style: tt.labelMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              showDivider: false,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.base,
                0,
                DonySpacing.base,
                DonySpacing.sm,
              ),
              child: Slider(
                value: state.defaultPackageWeightKg.toDouble(),
                min: 1,
                max: 50,
                divisions: 49,
                activeColor: cs.primary,
                onChanged: (v) => context.read<BusinessPrefsBloc>().add(
                  DefaultWeightChanged(v.round()),
                ),
              ),
            ),
            Divider(height: 1, color: cs.outline),

            // ── Prix minimum ──────────────────────────────────────────────
            DonyListTile(
              iconAsset: 'euro',
              iconColor: cs.primary,
              iconBgColor: cs.primaryContainer,
              label: l.prefsMinPriceLabel,
              // Appliqué par le serveur (422 bid-below-min-price) depuis le
              // 2026-10-11 ; la liste « À traiter » garde son filtre en repli.
              subtitle: l.prefsMinPriceSubtitle,
              trailing: Text(
                state.minBidPriceEur == 0
                    ? l.prefsMinPriceValueNone
                    : formatPriceIn(
                        state.minBidPriceEur.toDouble(),
                        state.currencyCode,
                      ),
                style: tt.labelMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              showDivider: false,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.base,
                0,
                DonySpacing.base,
                DonySpacing.sm,
              ),
              child: Slider(
                value: state.minBidPriceEur.toDouble(),
                max: 50,
                divisions: 50,
                activeColor: cs.primary,
                onChanged: (v) => context.read<BusinessPrefsBloc>().add(
                  MinBidPriceChanged(v.round()),
                ),
              ),
            ),
            Divider(height: 1, color: cs.outline),

            // ── Mode de contact ───────────────────────────────────────────
            DonyListTile(
              iconAsset: 'phone',
              iconColor: cs.primary,
              iconBgColor: cs.primaryContainer,
              label: l.prefsContactModeLabel,
              showDivider: false,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.base,
                0,
                DonySpacing.base,
                DonySpacing.base,
              ),
              child: SegmentedButton<String>(
                emptySelectionAllowed: true,
                segments: [
                  ButtonSegment(
                    value:
                        'call', // i18n-ignore: code contact_mode envoyé au serveur
                    label: Text(l.prefsContactModeCall),
                  ),
                  ButtonSegment(
                    value:
                        'message', // i18n-ignore: code contact_mode envoyé au serveur
                    label: Text(l.prefsContactModeMessage),
                  ),
                  ButtonSegment(
                    value:
                        'both', // i18n-ignore: code contact_mode envoyé au serveur
                    label: Text(l.prefsContactModeBoth),
                  ),
                ],
                selected: state.contactMode != null
                    ? {state.contactMode!}
                    : const <String>{},
                onSelectionChanged: (s) => context
                    .read<BusinessPrefsBloc>()
                    .add(ContactModeChanged(s.isEmpty ? null : s.first)),
              ),
            ),
            Divider(height: 1, color: cs.outline),

            // ── Délai de réponse ──────────────────────────────────────────
            DonyListTile(
              iconAsset: 'timer',
              iconColor: cs.primary,
              iconBgColor: cs.primaryContainer,
              label: l.prefsResponseDelayLabel,
              showDivider: false,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.base,
                0,
                DonySpacing.base,
                DonySpacing.base,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: DonySpacing.xs,
                      runSpacing: DonySpacing.xs,
                      children: [
                        for (final h in [1, 2, 6, 24])
                          ChoiceChip(
                            label: Text('${h}h'),
                            selected: state.responseDelayHours == h,
                            onSelected: (selected) {
                              context.read<BusinessPrefsBloc>().add(
                                ResponseDelayChanged(selected ? h : null),
                              );
                              if (selected) {
                                _delayController.text = '$h';
                              } else {
                                _delayController.clear();
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  SizedBox(
                    width: 64,
                    child: DonyReplayMask(
                      child: TextField(
                        controller: _delayController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          hintText: l.prefsResponseDelayHint,
                          suffixText:
                              'h', // i18n-ignore: unité, identique en anglais
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: DonySpacing.sm,
                            vertical: DonySpacing.sm,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              DonyRadius.field,
                            ),
                          ),
                        ),
                        onChanged: (v) {
                          if (v.isEmpty) {
                            context.read<BusinessPrefsBloc>().add(
                              const ResponseDelayChanged(null),
                            );
                          } else {
                            final parsed = int.tryParse(v);
                            if (parsed != null && parsed >= 1) {
                              context.read<BusinessPrefsBloc>().add(
                                ResponseDelayChanged(parsed),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn(duration: 280.ms, curve: Curves.easeOutCubic);
  }
}
