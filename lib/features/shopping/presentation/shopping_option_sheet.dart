import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_weight_field.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/shopping/bloc/shopping_option_form_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/presentation/reception_address_fields.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Achats en ligne » : le voyageur dit une fois où il reçoit les achats, à
/// quel nom, quel numéro le livreur appelle et jusqu'à quel poids. Ouverte à la publication ([tripId] nul :
/// l'option part avec le trajet) ou depuis son trajet.
///
/// Rend l'option enregistrée, `null` si la feuille est fermée. L'adresse, le
/// nom et le numéro restent hors du replay (`maskReplay`), des mesures et des journaux.
abstract final class ShoppingOptionSheet {
  static const analyticsName = 'shopping/trip-option';

  static Future<TripShoppingOption?> show(
    BuildContext context, {
    required TripShoppingOption current,
    required String? tripId,
    String? example,
    List<String> refusedTypes = const [],
  }) {
    final l = context.l10n;
    VoidCallback? submit;
    // Disposé par le State du contenu : le carnet peut répondre pendant
    // l'animation de sortie.
    final canSubmit = ValueNotifier<bool>(false);
    return DonyBottomSheet.show<TripShoppingOption>(
      context,
      maskReplay: true,
      enableDrag: false,
      analyticsName: analyticsName,
      title: l.shoppingOptionTitle,
      subtitle: l.shoppingOptionPitch,
      wrapper: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<ShoppingOptionFormCubit>(
            create: (_) => getIt<ShoppingOptionFormCubit>(),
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
            BlocBuilder<ShoppingOptionFormCubit, ShoppingOptionFormState>(
              builder: (context, state) {
                final busy =
                    state is ShoppingOptionFormSaving ||
                    state is ShoppingOptionFormSaved;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DonySpacing.sm,
                  children: [
                    DonyButton(
                      key: const Key('shopping-option-save'),
                      label: current.enabled
                          ? l.commonSave
                          : l.shoppingOptionEnable,
                      isLoading: busy,
                      onPressed: busy || !enabled ? null : () => submit?.call(),
                    ),
                    if (current.enabled)
                      DonyButton(
                        key: const Key('shopping-option-disable'),
                        label: l.shoppingOptionDisable,
                        variant: DonyButtonVariant.ghost,
                        onPressed: busy
                            ? null
                            : () => unawaited(
                                context.read<ShoppingOptionFormCubit>().disable(
                                  tripId: tripId,
                                  current: current,
                                ),
                              ),
                      ),
                  ],
                );
              },
            ),
      ),
      child: _OptionForm(
        current: current,
        tripId: tripId,
        example: example,
        refusedTypes: refusedTypes,
        canSubmit: canSubmit,
        onSubmitReady: (fn) => submit = fn,
      ),
    );
  }
}

class _OptionForm extends StatefulWidget {
  const _OptionForm({
    required this.current,
    required this.tripId,
    required this.example,
    required this.refusedTypes,
    required this.canSubmit,
    required this.onSubmitReady,
  });

  final TripShoppingOption current;
  final String? tripId;
  final String? example;
  final List<String> refusedTypes;
  final ValueNotifier<bool> canSubmit;
  final void Function(VoidCallback) onSubmitReady;

  @override
  State<_OptionForm> createState() => _OptionFormState();
}

class _OptionFormState extends State<_OptionForm> {
  late final ReceptionAddressController _address = ReceptionAddressController(
    recipientName: widget.current.recipientName.isNotEmpty
        ? widget.current.recipientName
        : _travelerName(),
    // Option déjà réglée sans numéro : le voyageur l'a voulu ainsi.
    phone:
        widget.current.phone ??
        (widget.current.recipientName.isNotEmpty
            ? ''
            : suggestedDeliveryPhone(
                maybeRead<AuthBloc>(context)?.state.currentUser,
              )),
    preferredId: widget.current.pickupAddressId,
    known: _knownAddress(widget.current),
  );
  late final _maxKg = ValueNotifier<double>(
    widget.current.maxKg ?? kShoppingOptionDefaultMaxKg,
  );

  @override
  void initState() {
    super.initState();
    _address.addListener(_revalidate);
    widget.onSubmitReady(_submit);
  }

  @override
  void dispose() {
    _address
      ..removeListener(_revalidate)
      ..dispose();
    _maxKg.dispose();
    widget.canSubmit.dispose();
    super.dispose();
  }

  static PickupAddress? _knownAddress(TripShoppingOption option) {
    final id = option.pickupAddressId;
    final address = option.address;
    if (id == null || address == null) return null;
    final label = address.label?.trim() ?? '';
    return PickupAddress(
      id: id,
      label: label.isEmpty ? address.street : label,
      street: address.street,
      floorApartment: address.extra,
      postalCode: address.postalCode,
      city: address.city,
      country: address.country,
      isDefault: false,
    );
  }

  String _travelerName() {
    final user = maybeRead<AuthBloc>(context)?.state.currentUser;
    return [
      user?.firstName,
      user?.lastName,
    ].map((p) => p?.trim() ?? '').where((p) => p.isNotEmpty).join(' ');
  }

  void _revalidate() => widget.canSubmit.value = _address.isValid;

  void _submit() {
    final address = _address.input(
      newLabel: context.l10n.shoppingOptionHomeLabel,
    );
    if (address == null) return;
    FocusScope.of(context).unfocus();
    unawaited(
      context.read<ShoppingOptionFormCubit>().enable(
        tripId: widget.tripId,
        address: address,
        recipientName: _address.recipientName,
        phone: _address.deliveryPhone,
        maxKg: _maxKg.value,
      ),
    );
  }

  void _onState(BuildContext context, ShoppingOptionFormState state) {
    switch (state) {
      case ShoppingOptionFormSaved(:final option):
        Navigator.of(context).pop(option);
      case ShoppingOptionFormFailed(:final error)
          when error.code == 'shopping-pickup-address-not-found':
        _address.dropSelected();
        context.read<PickupAddressBloc>().add(const PickupAddressLoaded());
      case ShoppingOptionFormIdle() ||
          ShoppingOptionFormSaving() ||
          ShoppingOptionFormFailed():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<ShoppingOptionFormCubit, ShoppingOptionFormState>(
        listener: _onState,
      ),
      BlocListener<PickupAddressBloc, PickupAddressState>(
        listener: (_, state) => _address.onAddresses(state),
      ),
    ],
    child: BlocBuilder<ShoppingOptionFormCubit, ShoppingOptionFormState>(
      builder: (context, state) => PopScope(
        canPop: state is! ShoppingOptionFormSaving,
        child: _content(context, state),
      ),
    ),
  );

  Widget _content(BuildContext context, ShoppingOptionFormState state) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final example = widget.example;
    final refused = widget.refusedTypes
        .map((c) => contentCategoryDisplayName(l, c))
        .join(', ');
    final muted = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (example != null) ...[
          Text(
            example,
            key: const Key('shopping-option-example'),
            style: tt.titleSmall?.copyWith(
              color: cs.success,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: DonySpacing.lg),
        ],
        Text(l.shoppingOptionAddressTitle, style: tt.titleMedium),
        const SizedBox(height: DonySpacing.sm),
        ReceptionAddressFields(
          controller: _address,
          extraMaxLength: kPickupAddressExtraMaxLength,
        ),
        const SizedBox(height: DonySpacing.lg),
        ReceptionNameField(controller: _address),
        const SizedBox(height: DonySpacing.lg),
        ReceptionPhoneField(controller: _address),
        const SizedBox(height: DonySpacing.md),
        // Sous l'adresse, le nom et le numéro : elle vaut pour les trois.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: DonyIcon('lock', size: 16, color: cs.success),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(child: Text(l.shoppingOptionAddressPrivate, style: muted)),
          ],
        ),
        const SizedBox(height: DonySpacing.lg),
        BidWeightField(
          weight: _maxKg,
          maxKg: kShoppingOptionMaxKg,
          label: l.shoppingOptionMaxWeight,
        ),
        if (refused.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.md),
          Text(
            l.shoppingOptionRefused(refused),
            key: const Key('shopping-option-refused'),
            style: muted,
          ),
        ],
        if (state is ShoppingOptionFormFailed) ...[
          const SizedBox(height: DonySpacing.md),
          Builder(
            builder: (context) {
              final p = ErrorPresenter.resolve(state.error, l10n: l);
              return DonyStatusBanner(
                key: const Key('shopping-option-error'),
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
