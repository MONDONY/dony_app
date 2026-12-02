import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/company_invitations_cubit.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/company_stores/presentation/screens/company_invitation_sheet.dart';
import 'package:dony/features/company_stores/presentation/screens/company_invitations_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Bannière en tête de Moi tant qu'une invitation d'équipe par pseudo
/// attend une réponse (écran 10). Une invitation : sa feuille s'ouvre ;
/// plusieurs : l'écran des invitations.
///
/// Porte son propre espacement bas et ne laisse aucun vide quand rien
/// n'attend : sans invitation, back ancien (404), lecture en échec ou
/// cubit non enregistré, Moi reste strictement comme avant.
class CompanyInvitationBannerHost extends StatelessWidget {
  const CompanyInvitationBannerHost({super.key, required this.kycVerified});

  final bool kycVerified;

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<CompanyInvitationsCubit>()) {
      return const SizedBox.shrink();
    }
    return BlocProvider<CompanyInvitationsCubit>(
      create: (_) => getIt<CompanyInvitationsCubit>()..load(trackBanner: true),
      child: CompanyInvitationMessages(
        child: CompanyInvitationBanner(kycVerified: kycVerified),
      ),
    );
  }
}

/// Bannière seule, sous un [CompanyInvitationsCubit] déjà fourni.
class CompanyInvitationBanner extends StatelessWidget {
  const CompanyInvitationBanner({super.key, required this.kycVerified});

  final bool kycVerified;

  Future<void> _open(
    BuildContext context,
    CompanyInvitationsState state,
  ) async {
    final cubit = context.read<CompanyInvitationsCubit>();
    if (state.count == 1) {
      await CompanyInvitationSheet.show(
        context,
        cubit: cubit,
        invitation: state.invitations.single,
        kycVerified: kycVerified,
      );
      return;
    }
    await context.push<void>(kCompanyInvitationsRoute);
    if (!cubit.isClosed) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyInvitationsCubit, CompanyInvitationsState>(
      builder: (context, state) {
        if (!state.hasPending) return const SizedBox.shrink();
        final l = context.l10n;
        final single = state.count == 1 ? state.invitations.single : null;
        final company = single?.companyName.trim() ?? '';
        final title = single == null
            ? l.invitationBannerMany(state.count)
            : (company.isEmpty ? l.inviteTitleAnon : l.inviteTitle(company));
        return Padding(
          padding: const EdgeInsets.only(bottom: DonySpacing.lg),
          child: _BannerCard(
            key: const Key('company-invitation-banner'),
            title: title,
            subtitle: l.invitationBannerHint,
            onTap: () => unawaited(_open(context, state)),
          ),
        );
      },
    );
  }
}

/// Ligne d'une invitation dans l'écran des invitations.
class CompanyInvitationTile extends StatelessWidget {
  const CompanyInvitationTile({
    super.key,
    required this.invitation,
    required this.onTap,
  });

  final CompanyInvitationModel invitation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final company = invitation.companyName.trim();
    final store = invitation.storeName?.trim() ?? '';
    return _BannerCard(
      title: company.isEmpty ? l.inviteTitleAnon : l.inviteTitle(company),
      subtitle: invitation.isStorekeeper
          ? (store.isEmpty
                ? l.teamRoleStorekeeper
                : l.inviteRoleStorekeeperAt(store))
          : l.teamRoleTraveler,
      onTap: onTap,
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primaryContainer,
      borderRadius: BorderRadius.circular(DonyRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(DonyRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(DonySpacing.base),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.surface,
                  shape: BoxShape.circle,
                ),
                child: DonyIcon('user-plus', size: 22, color: cs.primary),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xxs),
                    Text(
                      subtitle,
                      style: tt.bodyMedium?.copyWith(color: cs.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              DonyIcon('chevron-right', size: 20, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}
