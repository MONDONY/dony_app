import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/company_stores/bloc/invite_accept_cubit.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/company_stores/presentation/widgets/invitation_summary.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Aperçu d'un lien d'invitation (écrans 20 à 23) : « {société} vous
/// invite », le rôle proposé, puis « Accepter » (principal) et « Refuser »
/// empilés en bas.
///
/// Le jeton n'est jamais dans la route : le cubit le lit dans le store.
/// Identité non vérifiée : « Accepter » ouvre la vérification (422
/// `kyc-required`), qui revient ici. Accepté : « En attente de la
/// société » ; lien invalide : écran générique.
class InvitePreviewScreen extends StatelessWidget {
  const InvitePreviewScreen({super.key, this.kycVerified = true});

  /// Identité vérifiée : sinon une note prévient que la vérification sera
  /// demandée pour accepter.
  final bool kycVerified;

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _listen(BuildContext context, InviteAcceptState state) {
    final l = context.l10n;
    switch (state.status) {
      case InviteAcceptStatus.accepted:
        context.go(kInviteWaitingRoute);
      case InviteAcceptStatus.invalid:
        context.go(kInviteInvalidRoute);
      case InviteAcceptStatus.refused:
        DonySnackbar.show(context, message: l.invitationRefusedMessage);
        _leave(context);
      case InviteAcceptStatus.closed:
        unawaited(ErrorPresenter.show(context, state.error));
        _leave(context);
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return MultiBlocListener(
      listeners: [
        BlocListener<InviteAcceptCubit, InviteAcceptState>(
          listenWhen: (a, b) => a.status != b.status,
          listener: _listen,
        ),
        BlocListener<InviteAcceptCubit, InviteAcceptState>(
          listenWhen: (a, b) => a.kycRequestId != b.kycRequestId,
          listener: (context, _) => unawaited(
            context.push(kycVerifyLocation(returnTo: kInviteRoute)),
          ),
        ),
        BlocListener<InviteAcceptCubit, InviteAcceptState>(
          listenWhen: (a, b) => a.errorId != b.errorId && b.error != null,
          listener: (context, state) =>
              unawaited(ErrorPresenter.show(context, state.error)),
        ),
      ],
      child: BlocBuilder<InviteAcceptCubit, InviteAcceptState>(
        builder: (context, state) => DonyPageScaffold(
          title: l.inviteScreenTitle,
          onBack: () => _leave(context),
          stickyBottom: state.status == InviteAcceptStatus.preview
              ? _Actions(state: state)
              : null,
          body: _Body(state: state, kycVerified: kycVerified),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state, required this.kycVerified});

  final InviteAcceptState state;
  final bool kycVerified;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final preview = state.preview;
    switch (state.status) {
      case InviteAcceptStatus.failure:
        return DonyEmptyState(
          mascotte: DonyMascotteType.erreurLegere,
          type: DonyEmptyStateType.error,
          iconAsset: 'circle-alert',
          title: l.commonLoadError,
          description: ErrorPresenter.resolve(state.error, l10n: l).message,
          actionLabel: l.commonRetry,
          onAction: context.read<InviteAcceptCubit>().load,
        );
      case InviteAcceptStatus.preview ||
              InviteAcceptStatus.accepted ||
              InviteAcceptStatus.refused ||
              InviteAcceptStatus.closed
          when preview != null:
        return InvitationSummary(
          companyName: preview.companyName,
          isStorekeeper: preview.isStorekeeper,
          storeName: preview.storeName,
          notes: [
            if (!kycVerified)
              InvitationNote(
                l.inviteKycNotice,
                key: const Key('invite-kyc-notice'),
                icon: 'badge-check',
              ),
            InvitationNote(l.inviteConfirmNote),
          ],
        );
      case _:
        return const DonyEmptyState(
          type: DonyEmptyStateType.loading,
          title: '',
        );
    }
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state});

  final InviteAcceptState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<InviteAcceptCubit>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyButton(
          key: const Key('invite-accept'),
          label: l.inviteAccept,
          iconAsset: 'check',
          isLoading: state.accepting,
          onPressed: cubit.accept,
        ),
        const SizedBox(height: DonySpacing.sm),
        DonyButton(
          key: const Key('invite-refuse'),
          label: l.inviteRefuse,
          variant: DonyButtonVariant.secondary,
          onPressed: state.accepting ? null : cubit.refuse,
        ),
      ],
    );
  }
}
