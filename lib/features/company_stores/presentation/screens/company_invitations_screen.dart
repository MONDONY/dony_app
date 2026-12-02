import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/company_stores/bloc/company_invitations_cubit.dart';
import 'package:dony/features/company_stores/presentation/screens/company_invitation_sheet.dart';
import 'package:dony/features/company_stores/presentation/widgets/company_invitation_banner.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Invitations par pseudo reçues (écran 10), ouvert par la bannière de Moi
/// ou la notification. Avec [openLinkId], la feuille de cette invitation
/// s'ouvre dès la lecture. Back sans la route : l'écran se referme.
///
/// L'identité est lue en direct dans l'[AuthBloc] à chaque ouverture d'une
/// feuille (comme `InvitePreviewScreen`) : vérifiée pendant que l'écran
/// reste ouvert, la note « Vérifiez votre identité » disparaît aussitôt.
class CompanyInvitationsScreen extends StatefulWidget {
  const CompanyInvitationsScreen({
    super.key,
    this.openLinkId,
    this.kycVerified,
  });

  final String? openLinkId;

  /// Valeur imposée (tests, bannière) ; `null` : lue en direct.
  final bool? kycVerified;

  @override
  State<CompanyInvitationsScreen> createState() =>
      _CompanyInvitationsScreenState();
}

class _CompanyInvitationsScreenState extends State<CompanyInvitationsScreen> {
  /// La feuille demandée par le lien ne s'ouvre qu'une fois.
  bool _opened = false;

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  /// Identité de l'utilisateur à cet instant ; sans [AuthBloc] (écran isolé),
  /// vérifiée, comme l'ancienne valeur par défaut.
  bool _liveKycVerified() {
    final auth = maybeRead<AuthBloc>(context);
    if (auth == null) return true;
    return auth.state.currentUser?.isKycVerified ?? false;
  }

  void _open(CompanyInvitationsState state, String linkId) {
    final invitation = state.byId(linkId);
    if (invitation == null) return;
    unawaited(
      CompanyInvitationSheet.show(
        context,
        cubit: context.read<CompanyInvitationsCubit>(),
        invitation: invitation,
        kycVerified: widget.kycVerified ?? _liveKycVerified(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyInvitationMessages(
      child: BlocConsumer<CompanyInvitationsCubit, CompanyInvitationsState>(
        listener: (context, state) {
          if (state.status == CompanyInvitationsStatus.hidden) {
            _leave();
            return;
          }
          final linkId = widget.openLinkId;
          if (!_opened &&
              linkId != null &&
              state.status == CompanyInvitationsStatus.loaded) {
            // `_opened` ne commande aucun rendu : simple garde.
            _opened = true;
            _open(state, linkId);
          }
        },
        builder: (context, state) => DonyPageScaffold(
          title: l.invitationsTitle,
          onBack: _leave,
          body: switch (state.status) {
            CompanyInvitationsStatus.loaded when state.invitations.isEmpty =>
              DonyEmptyState(
                mascotte: DonyMascotteType.assis,
                title: l.invitationsEmpty,
              ),
            CompanyInvitationsStatus.loaded => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final invitation in state.invitations) ...[
                  CompanyInvitationTile(
                    invitation: invitation,
                    onTap: () => _open(state, invitation.linkId),
                  ),
                  const SizedBox(height: DonySpacing.md),
                ],
              ],
            ),
            _ => const DonyEmptyState(
              type: DonyEmptyStateType.loading,
              title: '',
            ),
          },
        ),
      ),
    );
  }
}

/// Messages après une réponse (feuille ou liste) : succès ou refus du
/// serveur. Partagé par l'écran et la bannière de Moi.
class CompanyInvitationMessages extends StatelessWidget {
  const CompanyInvitationMessages({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return MultiBlocListener(
      listeners: [
        BlocListener<CompanyInvitationsCubit, CompanyInvitationsState>(
          listenWhen: (a, b) => a.answerId != b.answerId,
          listener: (context, state) => DonySnackbar.show(
            context,
            message: state.answered == CompanyInvitationAnswer.accepted
                ? l.invitationAcceptedMessage
                : l.invitationRefusedMessage,
            type: state.answered == CompanyInvitationAnswer.accepted
                ? DonySnackbarType.success
                : DonySnackbarType.info,
          ),
        ),
        BlocListener<CompanyInvitationsCubit, CompanyInvitationsState>(
          listenWhen: (a, b) => a.errorId != b.errorId && b.error != null,
          listener: (context, state) =>
              unawaited(ErrorPresenter.show(context, state.error)),
        ),
      ],
      child: child,
    );
  }
}
