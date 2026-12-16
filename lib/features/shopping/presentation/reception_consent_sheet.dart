import 'package:dony/core/currency/country_picker.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/address/address_country_tile.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/features/shopping/presentation/shopping_request_block.dart'
    show shoppingRequestTitleText;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pays proposé pour une nouvelle adresse : le marchand livre le voyageur au
/// départ, presque toujours en France.
const _kDefaultCountry = 'FR';

/// Longueur maximale du nom sur le colis acceptée par le back.
const kShoppingRecipientNameMaxLength = 120;

/// Feuille d'accord de réception du voyageur pour un achat en ligne :
/// l'adresse où le marchand le livrera (carnet d'adresses, ou nouvelle
/// adresse), le nom sur le colis et la case « J'accepte de recevoir ce
/// colis… ». « Confirmer » (pied collant) ne s'allume qu'avec une adresse
/// choisie, un nom et la case cochée ; l'accord part par
/// [ShoppingConsentCubit] (`PUT /bids/{id}/shopping/reception-consent`).
///
/// Transport payé en espèces à la livraison ([cashLabel], montant brut
/// formaté) : le rappel en tête le dit, avant l'accord du voyageur.
///
/// Rend `true` seulement si le back a enregistré l'accord ; fermée, `false`.
///
/// Vie privée : la feuille est masquée en entier dans le replay
/// (`maskReplay`), et ni l'adresse ni le nom ne sont logués ou mesurés.
abstract final class ReceptionConsentSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/reception-consent';

  static Future<bool> show(
    BuildContext context, {
    required String bidId,
    String? senderName,
    String? merchantName,
    DateTime? expectedDeliveryDate,
    double? parcelValue,
    String? parcelValueCurrency,
    String? cashLabel,
  }) async {
    final l = context.l10n;
    final first = firstNameOf(senderName);
    // Début de phrase (« L'expéditeur verra… ») et milieu de phrase
    // (« Après votre accord, l'expéditeur passe commande… »).
    final sender = first.isEmpty ? l.shoppingSenderFallback : first;
    final senderMid = first.isEmpty ? l.shoppingSenderFallbackMid : first;
    final merchant = merchantName?.trim() ?? '';
    VoidCallback? submit;
    // Disposé par le State du contenu : le carnet peut répondre pendant
    // l'animation de sortie et le réécrire après le pop (FLUTTER-1C).
    final canSubmit = ValueNotifier<bool>(false);
    final recorded = await DonyBottomSheet.show<bool>(
      context,
      maskReplay: true,
      // Pas de fermeture d'un glissement pendant l'envoi : la croix et le
      // retour passent par `PopScope`, qui les bloque le temps de l'envoi.
      enableDrag: false,
      analyticsName: analyticsName,
      title: l.shoppingConsentTitle,
      subtitle: l.shoppingConsentSubtitle(
        sender,
        merchant.isEmpty ? l.shoppingMerchantFallback : merchant,
      ),
      wrapper: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<ShoppingConsentCubit>(
            create: (_) => getIt<ShoppingConsentCubit>(),
          ),
          BlocProvider<PickupAddressBloc>(
            create: (_) =>
                getIt<PickupAddressBloc>()..add(const PickupAddressLoaded()),
          ),
        ],
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<bool>(
        valueListenable: canSubmit,
        builder: (_, enabled, _) =>
            BlocBuilder<ShoppingConsentCubit, ShoppingConsentState>(
              builder: (_, state) {
                final busy =
                    state is ShoppingConsentSubmitting ||
                    state is ShoppingConsentDone;
                return DonyButton(
                  key: const Key('shopping-consent-confirm'),
                  label: l.commonConfirm,
                  isLoading: busy,
                  onPressed: busy || !enabled ? null : () => submit?.call(),
                );
              },
            ),
      ),
      child: _ReceptionConsentForm(
        bidId: bidId,
        sender: sender,
        senderMid: senderMid,
        merchant: merchant.isEmpty ? l.shoppingMerchantFallback : merchant,
        recapMerchant: merchant,
        expectedDeliveryDate: expectedDeliveryDate,
        parcelValue: parcelValue,
        parcelValueCurrency: parcelValueCurrency,
        cashLabel: cashLabel,
        canSubmit: canSubmit,
        onSubmitReady: (fn) => submit = fn,
      ),
    );
    return recorded ?? false;
  }
}

class _ReceptionConsentForm extends StatefulWidget {
  const _ReceptionConsentForm({
    required this.bidId,
    required this.sender,
    required this.senderMid,
    required this.merchant,
    required this.recapMerchant,
    required this.expectedDeliveryDate,
    required this.parcelValue,
    required this.parcelValueCurrency,
    required this.cashLabel,
    required this.canSubmit,
    required this.onSubmitReady,
  });

  final String bidId;

  /// Prénom de l'expéditeur, ou « L'expéditeur » (début de phrase).
  final String sender;

  /// Prénom de l'expéditeur, ou « l'expéditeur » (milieu de phrase).
  final String senderMid;

  /// Boutique, ou « le marchand ».
  final String merchant;

  /// Boutique telle que saisie (vide si inconnue), pour le rappel en tête.
  final String recapMerchant;
  final DateTime? expectedDeliveryDate;
  final double? parcelValue;
  final String? parcelValueCurrency;

  /// Espèces à la livraison : brut formaté que le voyageur encaissera.
  final String? cashLabel;
  final ValueNotifier<bool> canSubmit;
  final void Function(VoidCallback) onSubmitReady;

  @override
  State<_ReceptionConsentForm> createState() => _ReceptionConsentFormState();
}

class _ReceptionConsentFormState extends State<_ReceptionConsentForm> {
  /// Choix « Nouvelle adresse » (aucun identifiant du carnet n'est vide).
  static const _newAddress = '';

  final _street = TextEditingController();
  final _extra = TextEditingController();
  final _postal = TextEditingController();
  final _city = TextEditingController();
  final _name = TextEditingController();

  /// Identifiant de l'adresse du carnet, [_newAddress], ou `null` tant que le
  /// carnet n'a pas répondu.
  final _choice = ValueNotifier<String?>(null);
  final _country = ValueNotifier<String>(_kDefaultCountry);
  final _accepted = ValueNotifier<bool>(false);

  /// Adresses que le back dit introuvables (404) : retirées du choix, même
  /// si la relecture du carnet échoue et garde l'ancienne liste.
  final Set<String> _removed = {};

  late final Listenable _form = Listenable.merge([
    _choice,
    _country,
    _accepted,
    _street,
    _postal,
    _city,
    _name,
  ]);

  @override
  void initState() {
    super.initState();
    _name.text = _travelerName();
    _form.addListener(_revalidate);
    widget.onSubmitReady(_submit);
  }

  @override
  void dispose() {
    _form.removeListener(_revalidate);
    _street.dispose();
    _extra.dispose();
    _postal.dispose();
    _city.dispose();
    _name.dispose();
    _choice.dispose();
    _country.dispose();
    _accepted.dispose();
    widget.canSubmit.dispose();
    super.dispose();
  }

  /// Prénom et nom du voyageur connecté, modifiables ; vide sans nom.
  String _travelerName() {
    final user = context.read<AuthBloc?>()?.state.currentUser;
    return [
      user?.firstName,
      user?.lastName,
    ].map((p) => p?.trim() ?? '').where((p) => p.isNotEmpty).join(' ');
  }

  bool get _valid {
    final choice = _choice.value;
    if (choice == null) return false;
    if (choice == _newAddress &&
        (_street.text.trim().isEmpty ||
            _postal.text.trim().isEmpty ||
            _city.text.trim().isEmpty ||
            _country.value.length != 2)) {
      return false;
    }
    return _name.text.trim().isNotEmpty && _accepted.value;
  }

  void _revalidate() => widget.canSubmit.value = _valid;

  void _submit() {
    if (!_valid) return;
    final choice = _choice.value!;
    final name = _name.text.trim();
    final extra = _extra.text.trim();
    final input = choice == _newAddress
        ? ReceptionConsentInput(
            street: _street.text.trim(),
            extra: extra.isEmpty ? null : extra,
            postalCode: _postal.text.trim(),
            city: _city.text.trim(),
            country: _country.value,
            recipientName: name,
          )
        : ReceptionConsentInput(pickupAddressId: choice, recipientName: name);
    FocusScope.of(context).unfocus();
    context.read<ShoppingConsentCubit>().submit(
      widget.bidId,
      input,
      // Code d'une boutique connue seulement, jamais le nom saisi.
      merchant: shoppingMerchantAnalyticsCode(name: widget.recapMerchant),
    );
  }

  List<PickupAddress> _usable(List<PickupAddress> addresses) =>
      addresses.where((a) => !_removed.contains(a.id)).toList();

  /// Adresse par défaut du carnet, sinon la première, sinon une saisie.
  String _defaultChoice(PickupAddressState state) {
    final saved = _usable(state.addresses);
    if (saved.isEmpty) return _newAddress;
    return saved.firstWhere((a) => a.isDefault, orElse: () => saved.first).id;
  }

  void _onAddresses(PickupAddressState state) {
    if (state.status != PickupAddressStatus.success &&
        state.status != PickupAddressStatus.error) {
      return;
    }
    final choice = _choice.value;
    final gone =
        choice != null &&
        choice != _newAddress &&
        !_usable(state.addresses).any((a) => a.id == choice);
    if (choice == null || gone) _choice.value = _defaultChoice(state);
  }

  void _onConsent(BuildContext context, ShoppingConsentState state) {
    switch (state) {
      case ShoppingConsentDone():
        Navigator.of(context).pop(true);
      case ShoppingConsentFailure(:final error)
          when error.code == 'shopping-pickup-address-not-found':
        // Adresse retirée du carnet entre-temps : elle quitte le choix tout
        // de suite (même si la relecture échoue), le choix repart de
        // l'adresse par défaut restante, et le carnet est relu.
        final addresses = context.read<PickupAddressBloc>();
        final gone = _choice.value;
        if (gone != null && gone != _newAddress) _removed.add(gone);
        _choice.value = _defaultChoice(addresses.state);
        addresses.add(const PickupAddressLoaded());
      case ShoppingConsentInitial() ||
          ShoppingConsentSubmitting() ||
          ShoppingConsentFailure():
        break;
    }
  }

  Future<void> _pickCountry(BuildContext context) async {
    final picked = await showCountryPicker(
      context,
      title: context.l10n.pickupAddressCountryPickerTitle,
      selectedCode: _country.value,
    );
    if (picked != null && mounted) _country.value = picked;
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ShoppingConsentCubit, ShoppingConsentState>(
          listener: _onConsent,
        ),
        BlocListener<PickupAddressBloc, PickupAddressState>(
          listener: (_, state) => _onAddresses(state),
        ),
      ],
      child: BlocBuilder<ShoppingConsentCubit, ShoppingConsentState>(
        builder: (context, consent) => PopScope(
          // Pas de fermeture pendant l'envoi : l'accord partirait sans que
          // le voyageur sache s'il est enregistré.
          canPop: consent is! ShoppingConsentSubmitting,
          child: ListenableBuilder(
            listenable: Listenable.merge([_choice, _country, _accepted]),
            builder: (context, _) => _content(context, consent),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ShoppingConsentState consent) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = widget.expectedDeliveryDate;
    final failure = consent is ShoppingConsentFailure ? consent.error : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Recap(
          title: shoppingRequestTitleText(
            l,
            merchantName: widget.recapMerchant,
            value: widget.parcelValue,
            currency: widget.parcelValueCurrency,
          ),
          subtitle: date == null
              ? null
              : l.shoppingRequestDelivered(shoppingEstimatedDayLabel(l, date)),
          cashLine: widget.cashLabel == null
              ? null
              : l.shoppingCashConsentLine(widget.cashLabel!),
        ),
        const SizedBox(height: DonySpacing.base),
        _addresses(context),
        const SizedBox(height: DonySpacing.xl),
        DonyTextField(
          key: const Key('shopping-consent-name'),
          controller: _name,
          label: l.shoppingConsentNameLabel,
          requiredLabel: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          inputFormatters: [
            LengthLimitingTextInputFormatter(kShoppingRecipientNameMaxLength),
          ],
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.shoppingConsentNameHelp(widget.sender),
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.base),
        DonyCheckbox(
          key: const Key('shopping-consent-accept'),
          label: l.shoppingConsentCheckbox,
          value: _accepted.value,
          onChanged: (v) => _accepted.value = v ?? false,
        ),
        const SizedBox(height: DonySpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DonyIcon('info', size: 18, color: cs.primary),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Text(
                l.shoppingConsentAfter(widget.senderMid, widget.merchant),
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
        if (failure != null) ...[
          const SizedBox(height: DonySpacing.md),
          Builder(
            builder: (context) {
              final p = ErrorPresenter.resolve(failure, l10n: l);
              return DonyStatusBanner(
                key: const Key('shopping-consent-error'),
                type: DonyStatusBannerType.error,
                iconAsset: 'circle-alert',
                title: p.title,
                message: p.message,
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _addresses(BuildContext context) {
    final l = context.l10n;
    final choice = _choice.value;
    if (choice == null) {
      return Semantics(
        label: l.shoppingConsentAddressesLoading,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: DonySpacing.base),
          child: Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
      );
    }
    // Dernière liste lue : une relecture en échec garde les adresses
    // affichées, et le choix reste cohérent avec ce qui partira.
    final saved = _usable(
      context.select<PickupAddressBloc, List<PickupAddress>>(
        (b) => b.state.addresses,
      ),
    );
    final selected = saved.where((a) => a.id == choice).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: DonySpacing.sm,
          runSpacing: DonySpacing.sm,
          children: [
            for (final address in saved)
              DonyChip(
                key: Key('shopping-consent-address-${address.id}'),
                label: address.label,
                selected: choice == address.id,
                onTap: () => _choice.value = address.id,
              ),
            DonyChip(
              key: const Key('shopping-consent-new-address'),
              label: l.shoppingConsentNewAddress,
              selected: choice == _newAddress,
              leading: (fg) => DonyIcon('plus', size: 16, color: fg),
              onTap: () => _choice.value = _newAddress,
            ),
          ],
        ),
        const SizedBox(height: DonySpacing.md),
        if (selected != null)
          _SavedAddress(address: selected)
        else
          _newAddressFields(context),
      ],
    );
  }

  Widget _newAddressFields(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyTextField(
          key: const Key('shopping-consent-street'),
          controller: _street,
          label: l.shoppingConsentStreetLabel,
          hint: l.shoppingConsentStreetHint,
          requiredLabel: true,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: DonySpacing.md),
        DonyTextField(
          key: const Key('shopping-consent-extra'),
          controller: _extra,
          label: l.shoppingConsentExtraLabel,
          hint: l.shoppingConsentExtraHint,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: DonySpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: DonyTextField(
                key: const Key('shopping-consent-postal'),
                controller: _postal,
                label: l.pickupAddressPostalFieldLabel,
                requiredLabel: true,
                keyboardType: TextInputType.streetAddress,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              flex: 3,
              child: DonyTextField(
                key: const Key('shopping-consent-city'),
                controller: _city,
                label: l.pickupAddressCityFieldLabel,
                requiredLabel: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
              ),
            ),
          ],
        ),
        const SizedBox(height: DonySpacing.md),
        AddressCountryTile(
          key: const Key('shopping-consent-country'),
          countryCode: _country.value,
          label: l.pickupAddressCountryFieldLabel,
          onTap: () => _pickCountry(context),
        ),
      ],
    );
  }
}

/// Rappel de l'achat en tête de la feuille : boutique, valeur, date, et le
/// paiement en espèces à la livraison quand il y en a un.
class _Recap extends StatelessWidget {
  const _Recap({required this.title, this.subtitle, this.cashLine});

  final String title;
  final String? subtitle;
  final String? cashLine;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Row(
        children: [
          DonyIcon('store', size: 20, color: cs.onSecondaryContainer),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (subtitle case final s?)
                  Text(
                    s,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                if (cashLine case final c?)
                  Text(
                    c,
                    key: const Key('shopping-consent-cash-line'),
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Adresse du carnet choisie : libellé et « rue, code postal ville ».
class _SavedAddress extends StatelessWidget {
  const _SavedAddress({required this.address});

  final PickupAddress address;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final line = [
      address.street.trim(),
      [
        address.postalCode.trim(),
        address.city.trim(),
      ].where((p) => p.isNotEmpty).join(' '),
    ].where((p) => p.isNotEmpty).join(', ');
    return Container(
      key: const Key('shopping-consent-saved-address'),
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: donyInsetCardColor(context),
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Row(
        children: [
          DonyIcon('map-pin', size: 20, color: cs.primary),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address.label,
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (line.isNotEmpty)
                  Text(
                    line,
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
