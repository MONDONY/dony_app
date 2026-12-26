import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/reception_address_input.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/presentation/reception_address_fields.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/features/shopping/presentation/shopping_request_block.dart'
    show shoppingRequestTitleText;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille d'accord de réception du voyageur pour un achat en ligne :
/// l'adresse où le marchand le livrera (carnet d'adresses, ou nouvelle
/// adresse), le nom sur le colis, le numéro que le livreur appelle (facultatif)
/// et la case « J'accepte de recevoir ce colis… ». « Confirmer » (pied collant)
/// ne s'allume qu'avec une adresse choisie, un nom, un numéro complet ou vide
/// et la case cochée ; l'accord part par
/// [ShoppingConsentCubit] (`PUT /bids/{id}/shopping/reception-consent`).
///
/// Transport payé en espèces à la livraison ([cashLabel], montant brut
/// formaté) : le rappel en tête le dit, avant l'accord du voyageur.
///
/// Rend `true` seulement si le back a enregistré l'accord ; fermée, `false`.
///
/// Vie privée : la feuille est masquée en entier dans le replay
/// (`maskReplay`), et ni l'adresse, ni le nom, ni le numéro ne sont logués ou
/// mesurés.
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
  late final ReceptionAddressController _address = ReceptionAddressController(
    recipientName: _travelerName(),
    phone: suggestedDeliveryPhone(context.read<AuthBloc?>()?.state.currentUser),
  );
  final _accepted = ValueNotifier<bool>(false);

  late final Listenable _form = Listenable.merge([_address, _accepted]);

  @override
  void initState() {
    super.initState();
    _form.addListener(_revalidate);
    widget.onSubmitReady(_submit);
  }

  @override
  void dispose() {
    _form.removeListener(_revalidate);
    _address.dispose();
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

  bool get _valid => _address.isValid && _accepted.value;

  void _revalidate() => widget.canSubmit.value = _valid;

  void _submit() {
    if (!_valid) return;
    final name = _address.recipientName;
    final phone = _address.deliveryPhone;
    final input = switch (_address.input(newLabel: '')) {
      SavedReceptionAddress(:final address) => ReceptionConsentInput(
        pickupAddressId: address.id,
        recipientName: name,
        phone: phone,
      ),
      final NewReceptionAddress a => ReceptionConsentInput(
        street: a.street,
        extra: a.extra,
        postalCode: a.postalCode,
        city: a.city,
        country: a.country,
        recipientName: name,
        phone: phone,
      ),
      null => null,
    };
    if (input == null) return;
    FocusScope.of(context).unfocus();
    context.read<ShoppingConsentCubit>().submit(
      widget.bidId,
      input,
      // Code d'une boutique connue seulement, jamais le nom saisi.
      merchant: shoppingMerchantAnalyticsCode(name: widget.recapMerchant),
    );
  }

  void _onConsent(BuildContext context, ShoppingConsentState state) {
    switch (state) {
      case ShoppingConsentDone():
        Navigator.of(context).pop(true);
      case ShoppingConsentFailure(:final error)
          when error.code == 'shopping-pickup-address-not-found':
        // Adresse retirée du carnet entre-temps : elle quitte le choix tout
        // de suite (même si la relecture échoue), et le carnet est relu.
        _address.dropSelected();
        context.read<PickupAddressBloc>().add(const PickupAddressLoaded());
      case ShoppingConsentInitial() ||
          ShoppingConsentSubmitting() ||
          ShoppingConsentFailure():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ShoppingConsentCubit, ShoppingConsentState>(
          listener: _onConsent,
        ),
        BlocListener<PickupAddressBloc, PickupAddressState>(
          listener: (_, state) => _address.onAddresses(state),
        ),
      ],
      child: BlocBuilder<ShoppingConsentCubit, ShoppingConsentState>(
        builder: (context, consent) => PopScope(
          // Pas de fermeture pendant l'envoi : l'accord partirait sans que
          // le voyageur sache s'il est enregistré.
          canPop: consent is! ShoppingConsentSubmitting,
          child: ListenableBuilder(
            listenable: _accepted,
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
        ReceptionAddressFields(controller: _address),
        const SizedBox(height: DonySpacing.xl),
        ReceptionNameField(controller: _address),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.shoppingConsentNameHelp,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.base),
        ReceptionPhoneField(controller: _address),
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
