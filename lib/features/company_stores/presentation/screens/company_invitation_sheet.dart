import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/company_stores/bloc/company_invitations_cubit.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/invitation_summary.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille d'une invitation par pseudo (écran 10) : « {société} vous
/// invite », le rôle et le magasin, puis « Accepter » et « Refuser » empilés
/// dans le pied collant. La feuille se ferme une fois la réponse acceptée
/// par le serveur ; l'appelant affiche le message.
///
/// Magasinier sans identité vérifiée : il peut accepter (règle du back),
/// une note dit que l'identité sera demandée pour scanner.
abstract final class CompanyInvitationSheet {
  static Future<void> show(
    BuildContext context, {
    required CompanyInvitationsCubit cubit,
    required CompanyInvitationModel invitation,
    required bool kycVerified,
  }) => DonyBottomSheet.show<void>(
    context,
    analyticsName: 'team/invitation',
    wrapper: (child) => BlocProvider.value(
      value: cubit,
      child: BlocListener<CompanyInvitationsCubit, CompanyInvitationsState>(
        listenWhen: (a, b) =>
            a.busyId == invitation.linkId &&
            b.busyId == null &&
            b.byId(invitation.linkId) == null,
        listener: (context, _) => Navigator.of(context).pop(),
        child: child,
      ),
    ),
    stickyBottom: _Footer(linkId: invitation.linkId),
    child: InvitationSummary(
      companyName: invitation.companyName,
      isStorekeeper: invitation.isStorekeeper,
      storeName: invitation.storeName,
      notes: [
        if (invitation.isStorekeeper && !kycVerified)
          InvitationNote(
            context.l10n.invitationStorekeeperKycNotice,
            key: const Key('invitation-kyc-notice'),
            icon: 'badge-check',
          ),
      ],
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer({required this.linkId});

  final String linkId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<CompanyInvitationsCubit, CompanyInvitationsState>(
      builder: (context, state) {
        final cubit = context.read<CompanyInvitationsCubit>();
        final busy = state.busyId == linkId;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DonyButton(
              key: const Key('invitation-accept'),
              label: l.inviteAccept,
              iconAsset: 'check',
              isLoading: busy,
              onPressed: state.busyId == null
                  ? () => unawaited(cubit.answer(linkId, accept: true))
                  : null,
            ),
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              key: const Key('invitation-refuse'),
              label: l.inviteRefuse,
              variant: DonyButtonVariant.secondary,
              onPressed: state.busyId == null
                  ? () => unawaited(cubit.answer(linkId, accept: false))
                  : null,
            ),
          ],
        );
      },
    );
  }
}
