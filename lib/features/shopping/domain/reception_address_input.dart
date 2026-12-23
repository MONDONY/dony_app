import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:equatable/equatable.dart';

/// Adresse où le voyageur reçoit un achat : une de son carnet, ou une nouvelle.
/// [toString] n'en montre rien.
sealed class ReceptionAddressInput extends Equatable {
  const ReceptionAddressInput();

  @override
  bool get stringify => false;
}

final class SavedReceptionAddress extends ReceptionAddressInput {
  const SavedReceptionAddress(this.address);

  final PickupAddress address;

  @override
  List<Object?> get props => [address.id];
}

final class NewReceptionAddress extends ReceptionAddressInput {
  const NewReceptionAddress({
    required this.label,
    required this.street,
    required this.extra,
    required this.postalCode,
    required this.city,
    required this.country,
  });

  final String label;
  final String street;
  final String? extra;
  final String postalCode;
  final String city;
  final String country;

  @override
  List<Object?> get props => [label, street, extra, postalCode, city, country];
}
