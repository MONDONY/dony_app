import 'dart:async';

import 'package:dony/core/currency/country_picker.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/widgets/address/address_country_tile.dart';
import 'package:dony/core/widgets/address/address_location_status.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/store_form_cubit.dart';
import 'package:dony/features/company_stores/presentation/widgets/opening_hours_editor.dart';
import 'package:dony/features/matching/presentation/widgets/address_suggest_field.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Nouveau magasin » / « Modifier le magasin » (maquette 3) : nom, adresse
/// (recherche existante, placée sur la carte), ville et pays repris de
/// l'adresse, téléphone facultatif, jours et heures d'ouverture. Une seule
/// action, « Enregistrer », collée en bas.
///
/// Rend `true` au retour quand le magasin est enregistré.
class StoreFormScreen extends StatelessWidget {
  const StoreFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocConsumer<StoreFormCubit, StoreFormState>(
      listenWhen: (p, c) =>
          p.status != c.status || (c.error != null && p.error != c.error),
      listener: (context, state) {
        switch (state.status) {
          case StoreFormStatus.saved:
            DonySnackbar.show(
              context,
              message: l.storeFormSaved,
              type: DonySnackbarType.success,
            );
            context.pop(true);
          case StoreFormStatus.unavailable:
            // Back sans les magasins : l'écran se referme, sans erreur.
            if (context.canPop()) {
              context.pop(false);
            } else {
              context.go('/profile');
            }
          case StoreFormStatus.editing when state.error != null:
            unawaited(ErrorPresenter.show(context, state.error));
          default:
            break;
        }
      },
      buildWhen: (p, c) => p.status != c.status || p.isEditing != c.isEditing,
      builder: (context, state) {
        final title = state.isEditing
            ? l.storeFormEditTitle
            : l.storeFormNewTitle;
        return switch (state.status) {
          StoreFormStatus.loading ||
          StoreFormStatus.unavailable => DonyPageScaffold(
            title: title,
            body: const DonyEmptyState(
              type: DonyEmptyStateType.loading,
              title: '',
            ),
          ),
          StoreFormStatus.loadFailed => DonyPageScaffold(
            title: title,
            body: DonyEmptyState(
              mascotte: DonyMascotteType.erreurLegere,
              type: DonyEmptyStateType.error,
              iconAsset: 'circle-alert',
              title: l.commonLoadError,
              description: ErrorPresenter.resolve(state.error, l10n: l).message,
              actionLabel: l.commonRetry,
              onAction: () => unawaited(context.read<StoreFormCubit>().load()),
            ),
          ),
          StoreFormStatus.notFound => DonyPageScaffold(
            title: title,
            body: DonyEmptyState(
              mascotte: DonyMascotteType.aucunResultat,
              title: l.storeFormNotFound,
            ),
          ),
          _ => DonyPageScaffold(
            title: title,
            stickyBottom: const _SaveButton(),
            body: const _StoreForm(),
          ),
        };
      },
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<StoreFormCubit, StoreFormState>(
      buildWhen: (p, c) => p.status != c.status,
      builder: (context, state) => DonyButton(
        label: l.storeFormSave,
        flat: true,
        isLoading: state.status == StoreFormStatus.submitting,
        onPressed: () {
          FocusScope.of(context).unfocus();
          final cubit = context.read<StoreFormCubit>();
          final valid = cubit.state.isValid;
          unawaited(cubit.submit());
          if (!valid) {
            DonySnackbar.show(
              context,
              message: l.storeFormFixErrors,
              type: DonySnackbarType.warning,
            );
          }
        },
      ),
    );
  }
}

/// Les champs. Les contrôleurs de texte vivent ici (jamais dans la feuille ni
/// le cubit) ; le cubit porte la valeur, l'écran n'a aucun `setState`.
class _StoreForm extends StatefulWidget {
  const _StoreForm();

  @override
  State<_StoreForm> createState() => _StoreFormState();
}

class _StoreFormState extends State<_StoreForm> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final s = context.read<StoreFormCubit>().state;
    _name = TextEditingController(text: s.name);
    _address = TextEditingController(text: s.addressText);
    _city = TextEditingController(text: s.city);
    _phone = TextEditingController(text: s.phone);
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    _phone.dispose();
    super.dispose();
  }

  static bool _isOffline(AppException error) =>
      error.code == 'OFFLINE' || error.code == 'TIMEOUT';

  Future<void> _pickCountry(BuildContext context, String current) async {
    final cubit = context.read<StoreFormCubit>();
    final picked = await showCountryPicker(
      context,
      title: context.l10n.storeFormCountryPickerTitle,
      selectedCode: current,
    );
    if (picked != null && !cubit.isClosed) cubit.countryChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final cubit = context.read<StoreFormCubit>();
    return BlocConsumer<StoreFormCubit, StoreFormState>(
      // La ville vient de l'adresse choisie : le champ suit.
      listenWhen: (p, c) => p.city != c.city && _city.text != c.city,
      listener: (_, state) => _city.text = state.city,
      buildWhen: (p, c) =>
          p.showErrors != c.showErrors ||
          p.country != c.country ||
          p.lat != c.lat ||
          p.addressText.isEmpty != c.addressText.isEmpty ||
          p.addressError != c.addressError ||
          (c.showErrors &&
              (p.nameMissing != c.nameMissing ||
                  p.addressMissing != c.addressMissing ||
                  p.addressNotLocated != c.addressNotLocated ||
                  p.cityError != c.cityError ||
                  p.phoneInvalid != c.phoneInvalid)),
      builder: (context, state) {
        final errors = state.showErrors;
        final resolveError = state.addressError;
        final String? addressError = resolveError != null
            ? (_isOffline(resolveError)
                  ? l.storeFormAddressOffline
                  : l.storeFormAddressResolveFailed)
            : !errors
            ? null
            : state.addressMissing
            ? l.storeFormAddressMissing
            : state.addressNotLocated
            ? l.storeFormAddressNotLocated
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DonyTextField(
              controller: _name,
              label: l.storeFormNameLabel,
              hint: l.storeFormNameHint,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              prefixWidget: DonyIcon('store', size: 20, color: cs.primary),
              errorText: errors && state.nameMissing
                  ? l.storeFormNameMissing
                  : null,
              onChanged: cubit.nameChanged,
            ),
            const SizedBox(height: DonySpacing.base),
            AddressSuggestField(
              controller: _address,
              service: getIt<AddressAutocompleteService>(),
              label: l.storeFormAddressLabel,
              hint: l.storeFormAddressHint,
              prefixIconAsset: 'map-pin',
              prefixIconColor: cs.primary,
              onChanged: cubit.addressTextChanged,
              onResolved: (data) =>
                  cubit.addressResolved(data, displayedText: _address.text),
              onResolveFailed: cubit.addressResolveFailed,
            ),
            AddressLocationStatus(
              state: state.lat != null && !state.addressMissing
                  ? AddressLocationState.localized
                  : AddressLocationState.hidden,
            ),
            if (addressError != null) StoreFormErrorText(addressError),
            const SizedBox(height: DonySpacing.base),
            AddressCountryTile(
              countryCode: state.country,
              label: l.storeFormCountryLabel,
              onTap: () => unawaited(_pickCountry(context, state.country)),
            ),
            const SizedBox(height: DonySpacing.base),
            DonyTextField(
              controller: _city,
              label: l.storeFormCityLabel,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [LengthLimitingTextInputFormatter(120)],
              prefixWidget: DonyIcon('building-2', size: 20, color: cs.primary),
              errorText: errors && state.cityError
                  ? l.storeFormCityMissing
                  : null,
              onChanged: cubit.cityChanged,
            ),
            const SizedBox(height: DonySpacing.base),
            DonyTextField(
              controller: _phone,
              label: l.storeFormPhoneLabel,
              hint: l.storeFormPhoneHint,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              prefixWidget: DonyIcon('phone', size: 20, color: cs.primary),
              errorText: errors && state.phoneInvalid
                  ? l.storeFormPhoneInvalid
                  : null,
              errorMaxLines: 3,
              onChanged: cubit.phoneChanged,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.xs,
                DonySpacing.xs,
                DonySpacing.xs,
                0,
              ),
              child: Text(
                l.storeFormPhoneHelp,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: DonySpacing.xl),
            const OpeningHoursEditor(),
          ],
        );
      },
    );
  }
}
