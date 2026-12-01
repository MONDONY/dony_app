import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Mauvais magasin » (maquette 29) : 403 `wrong-store`. Le colis va à un
/// autre magasin (`expectedStoreName` du back, jamais son téléphone) ; le
/// magasinier ne le prend pas et le rend.
class WrongStoreScreen extends StatelessWidget {
  const WrongStoreScreen({super.key, required this.state});

  final StoreScanState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreNoticeHeader(
          icon: 'triangle-alert',
          text: l.storeWrongLead,
          warning: true,
        ),
        const SizedBox(height: DonySpacing.base),
        StoreParcelCard(
          number: state.label,
          rows: [
            (l.storeRowGoesTo, state.expectedStoreName),
            (l.storeRowYouAreAt, state.currentStoreName),
          ],
        ),
        const SizedBox(height: DonySpacing.base),
        Text(
          l.storeWrongNote,
          style: tt.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

/// Feuille « Mauvais magasin » : un seul bouton, « Fermer ».
Future<StoreSheetAction?> showWrongStoreSheet(
  BuildContext context,
  StoreScanState state,
) {
  final l = context.l10n;
  return DonyBottomSheet.show<StoreSheetAction>(
    context,
    title: l.storeWrongTitle,
    analyticsName: 'store/wrong-store',
    maskReplay: true,
    stickyBottom: Builder(
      builder: (context) => DonyButton(
        key: const Key('store-wrong-close'),
        label: l.commonClose,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ),
    child: WrongStoreScreen(state: state),
  );
}
