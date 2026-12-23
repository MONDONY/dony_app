import 'package:dony/core/currency/country_picker.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/address/address_country_tile.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/shopping/domain/reception_address_input.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pays proposé pour une nouvelle adresse : le marchand livre le voyageur au
/// départ, presque toujours en France.
const _kDefaultCountry = 'FR';

/// Longueur maximale du nom sur le colis acceptée par le back.
const kShoppingRecipientNameMaxLength = 120;

/// Longueurs acceptées par le back pour une adresse. Le complément du carnet
/// est plus court que celui d'un accord de réception.
const kReceptionStreetMaxLength = 255;
const kReceptionPostalMaxLength = 20;
const kReceptionCityMaxLength = 100;
const kReceptionExtraMaxLength = 200;
const kPickupAddressExtraMaxLength = 50;

/// Saisie de l'endroit où un voyageur reçoit un achat : une adresse de son
/// carnet ou une nouvelle, et le nom sur le colis. Partagée par l'accord de
/// réception d'une demande et par l'option « Je reçois des achats en ligne ».
///
/// Tenue et libérée par un `State`. Prévient à chaque changement qui touche
/// [isValid].
class ReceptionAddressController extends ChangeNotifier {
  /// [preferredId] : adresse du carnet choisie d'office si elle y est encore.
  /// [known] : cette adresse, telle que le trajet la connaît ; elle sert quand
  /// le carnet est illisible, plutôt qu'un formulaire vide.
  ReceptionAddressController({
    String recipientName = '',
    this.preferredId,
    this.known,
  }) {
    name.text = recipientName;
    for (final field in _texts) {
      field.addListener(notifyListeners);
    }
  }

  /// Choix « Nouvelle adresse » (aucun identifiant du carnet n'est vide).
  static const newAddress = '';

  final String? preferredId;
  final PickupAddress? known;
  final street = TextEditingController();
  final extra = TextEditingController();
  final postal = TextEditingController();
  final city = TextEditingController();
  final name = TextEditingController();

  late final List<TextEditingController> _texts = [
    street,
    extra,
    postal,
    city,
    name,
  ];

  String? _choice;
  String _country = _kDefaultCountry;
  List<PickupAddress> _addresses = const [];

  /// Adresses que le back dit introuvables (404) : retirées du choix, même
  /// si la relecture du carnet échoue et garde l'ancienne liste.
  final Set<String> _removed = {};

  /// Identifiant de l'adresse du carnet, [newAddress], ou `null` tant que le
  /// carnet n'a pas répondu.
  String? get choice => _choice;
  String get country => _country;

  /// Adresses du carnet encore utilisables. Une relecture en échec garde les
  /// dernières lues.
  List<PickupAddress> get saved =>
      _addresses.where((a) => !_removed.contains(a.id)).toList();

  PickupAddress? get selected =>
      saved.where((a) => a.id == _choice).firstOrNull;

  String get recipientName => name.text.trim();

  bool get isValid {
    if (_choice == null || recipientName.isEmpty) return false;
    if (_choice != newAddress) return selected != null;
    return street.text.trim().isNotEmpty &&
        postal.text.trim().isNotEmpty &&
        city.text.trim().isNotEmpty &&
        _country.length == 2;
  }

  void choose(String choice) {
    if (choice == _choice) return;
    _choice = choice;
    notifyListeners();
  }

  void setCountry(String code) {
    _country = code;
    notifyListeners();
  }

  /// Réponse du carnet : le choix part de [preferredId], sinon de l'adresse par
  /// défaut, sinon de la première, sinon d'une saisie. Un choix encore présent
  /// reste.
  void onAddresses(PickupAddressState state) {
    if (state.status != PickupAddressStatus.success &&
        state.status != PickupAddressStatus.error) {
      return;
    }
    final known = this.known;
    _addresses =
        state.status == PickupAddressStatus.error &&
            state.addresses.isEmpty &&
            known != null
        ? [known]
        : state.addresses;
    if (_choice == null || (_choice != newAddress && selected == null)) {
      _choice = _defaultChoice();
    }
    notifyListeners();
  }

  /// L'adresse choisie n'est plus au carnet (404 du back) : elle quitte le
  /// choix tout de suite, qui repart d'une adresse restante.
  void dropSelected() {
    final gone = _choice;
    if (gone != null && gone != newAddress) _removed.add(gone);
    _choice = _defaultChoice();
    notifyListeners();
  }

  String _defaultChoice() {
    final all = saved;
    if (all.isEmpty) return newAddress;
    return (all.where((a) => a.id == preferredId).firstOrNull ??
            all.where((a) => a.isDefault).firstOrNull ??
            all.first)
        .id;
  }

  /// Adresse saisie, nulle tant qu'elle n'est pas complète. [newLabel] : nom
  /// donné à une nouvelle adresse du carnet.
  ReceptionAddressInput? input({required String newLabel}) {
    if (!isValid) return null;
    final address = selected;
    if (address != null) return SavedReceptionAddress(address);
    final more = extra.text.trim();
    return NewReceptionAddress(
      label: newLabel,
      street: street.text.trim(),
      extra: more.isEmpty ? null : more,
      postalCode: postal.text.trim(),
      city: city.text.trim(),
      country: _country,
    );
  }

  @override
  void dispose() {
    for (final field in _texts) {
      field.dispose();
    }
    super.dispose();
  }
}

/// Choix de l'adresse : une pastille par adresse du carnet et « Nouvelle
/// adresse », puis l'adresse choisie ou ses champs. Suit [controller].
class ReceptionAddressFields extends StatelessWidget {
  const ReceptionAddressFields({
    super.key,
    required this.controller,
    this.extraMaxLength = kReceptionExtraMaxLength,
  });

  final ReceptionAddressController controller;

  /// Longueur du complément : [kPickupAddressExtraMaxLength] si l'adresse
  /// saisie s'ajoute au carnet.
  final int extraMaxLength;

  Future<void> _pickCountry(BuildContext context) async {
    final picked = await showCountryPicker(
      context,
      title: context.l10n.pickupAddressCountryPickerTitle,
      selectedCode: controller.country,
    );
    if (picked != null && context.mounted) controller.setCountry(picked);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => _addresses(context),
  );

  Widget _addresses(BuildContext context) {
    final l = context.l10n;
    final choice = controller.choice;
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
    final saved = controller.saved;
    final selected = controller.selected;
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
                onTap: () => controller.choose(address.id),
              ),
            DonyChip(
              key: const Key('shopping-consent-new-address'),
              label: l.shoppingConsentNewAddress,
              selected: choice == ReceptionAddressController.newAddress,
              leading: (fg) => DonyIcon('plus', size: 16, color: fg),
              onTap: () =>
                  controller.choose(ReceptionAddressController.newAddress),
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
          controller: controller.street,
          label: l.shoppingConsentStreetLabel,
          hint: l.shoppingConsentStreetHint,
          requiredLabel: true,
          inputFormatters: [
            LengthLimitingTextInputFormatter(kReceptionStreetMaxLength),
          ],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: DonySpacing.md),
        DonyTextField(
          key: const Key('shopping-consent-extra'),
          controller: controller.extra,
          label: l.shoppingConsentExtraLabel,
          hint: l.shoppingConsentExtraHint,
          inputFormatters: [LengthLimitingTextInputFormatter(extraMaxLength)],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: DonySpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Moitié, moitié : « Code postal » tient sur une ligne à 360 dp.
            Expanded(
              child: DonyTextField(
                key: const Key('shopping-consent-postal'),
                controller: controller.postal,
                label: l.pickupAddressPostalFieldLabel,
                requiredLabel: true,
                keyboardType: TextInputType.streetAddress,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(kReceptionPostalMaxLength),
                ],
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: DonyTextField(
                key: const Key('shopping-consent-city'),
                controller: controller.city,
                label: l.pickupAddressCityFieldLabel,
                requiredLabel: true,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(kReceptionCityMaxLength),
                ],
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
              ),
            ),
          ],
        ),
        const SizedBox(height: DonySpacing.md),
        AddressCountryTile(
          key: const Key('shopping-consent-country'),
          countryCode: controller.country,
          label: l.pickupAddressCountryFieldLabel,
          onTap: () => _pickCountry(context),
        ),
      ],
    );
  }
}

/// Nom écrit sur le colis.
class ReceptionNameField extends StatelessWidget {
  const ReceptionNameField({super.key, required this.controller});

  final ReceptionAddressController controller;

  @override
  Widget build(BuildContext context) => DonyTextField(
    key: const Key('shopping-consent-name'),
    controller: controller.name,
    label: context.l10n.shoppingConsentNameLabel,
    requiredLabel: true,
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.done,
    autocorrect: false,
    inputFormatters: [
      LengthLimitingTextInputFormatter(kShoppingRecipientNameMaxLength),
    ],
  );
}

/// Adresse du carnet choisie : libellé, « rue, code postal ville », puis le
/// complément.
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
    final extra = address.floorApartment?.trim() ?? '';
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
                if (extra.isNotEmpty)
                  Text(
                    extra,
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
