import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/presentation/address_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// « Ma position » : demande la permission de localisation, relève la
/// position puis cherche son adresse.
///
/// Rend l'adresse (les coordonnées brutes si le géocodage ne répond rien), ou
/// `null` quand rien n'est choisi : permission refusée (la feuille qui
/// l'explique s'ouvre), GPS coupé ou illisible (idem), ou [context] démonté.
/// Partagé par `AddressPickerField` et l'écran des lieux du parcours
/// « Publier un trajet ».
Future<AddressData?> pickCurrentLocationAddress(
  BuildContext context,
  AddressAutocompleteService service,
) async {
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    if (!context.mounted) return null;
    _showLocationSheet(
      context,
      _PermissionSheet(
        permanent: permission == LocationPermission.deniedForever,
      ),
    );
    return null;
  }
  try {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final addr = await service.reverseGeocode(pos.latitude, pos.longitude);
    if (!context.mounted) return null;
    return addr ??
        AddressData(
          label: gpsPositionLabel(context.l10n, pos.latitude, pos.longitude),
          lat: pos.latitude,
          lng: pos.longitude,
        );
  } catch (_) {
    if (!context.mounted) return null;
    _showLocationSheet(context, const _GpsDisabledSheet());
    return null;
  }
}

void _showLocationSheet(BuildContext context, Widget sheet) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(DonyRadius.sheet),
      ),
    ),
    builder: (_) => sheet,
  );
}

// ─── Permission sheet ─────────────────────────────────────────────────────────

class _PermissionSheet extends StatelessWidget {
  const _PermissionSheet({required this.permanent});
  final bool permanent;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.lg,
        MediaQuery.of(context).padding.bottom + DonySpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: cs.warningLight,
              borderRadius: BorderRadius.circular(DonyRadius.md),
            ),
            child: DonyIcon('map-pin-off', color: cs.warning),
          ),
          const SizedBox(height: DonySpacing.base),
          Text(
            permanent
                ? l10n.addressLocationDeniedForeverTitle
                : l10n.addressLocationDeniedTitle,
            style: tt.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l10n.addressLocationDeniedMessage,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DonySpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openAppSettings();
              },
              child: Text(l10n.addressOpenSettingsButton),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── GPS désactivé sheet ──────────────────────────────────────────────────────

class _GpsDisabledSheet extends StatelessWidget {
  const _GpsDisabledSheet();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.lg,
        MediaQuery.of(context).padding.bottom + DonySpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: cs.warningLight,
              borderRadius: BorderRadius.circular(DonyRadius.md),
            ),
            child: DonyIcon('map-pin-off', color: cs.warning),
          ),
          const SizedBox(height: DonySpacing.base),
          Text(
            l10n.addressGpsDisabledTitle,
            style: tt.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l10n.addressGpsDisabledMessage,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DonySpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openAppSettings();
              },
              child: Text(l10n.addressOpenSettingsButton),
            ),
          ),
        ],
      ),
    );
  }
}
