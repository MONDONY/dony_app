import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/profile/bloc/profile_public_bloc.dart';
import 'package:dony/features/profile/bloc/profile_public_state.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/profile/presentation/widgets/profile_sections.dart';
import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/data/models/my_vitrine.dart';
import 'package:dony/features/vitrine/data/vitrine_refresh_notifier.dart';
import 'package:dony/features/vitrine/presentation/poster_placement_screen.dart';
import 'package:dony/features/vitrine/presentation/tagline_sheet.dart';
import 'package:dony/features/vitrine/presentation/vitrine_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

/// « Ma vitrine » (`/profile/vitrine`) : ce que les clients voient du GP Pro,
/// son affiche de couverture (vérifiée par l'équipe) et sa phrase d'accroche.
class MyVitrineScreen extends StatefulWidget {
  const MyVitrineScreen({super.key, this.refreshNotifier});

  /// Fourni par un test ; sinon celui de l'injection.
  final VitrineRefreshNotifier? refreshNotifier;

  @override
  State<MyVitrineScreen> createState() => _MyVitrineScreenState();
}

/// Relit la vitrine au retour dans l'app et à l'arrivée d'une notification
/// d'affiche : l'équipe peut valider pendant que l'écran est ouvert.
class _MyVitrineScreenState extends State<MyVitrineScreen> {
  late final AppLifecycleListener _lifecycle;
  VitrineRefreshNotifier? _notifier;

  void _refresh() => unawaited(context.read<MyVitrineCubit>().refresh());

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _notifier =
        widget.refreshNotifier ??
        (getIt.isRegistered<VitrineRefreshNotifier>()
            ? getIt<VitrineRefreshNotifier>()
            : null);
    _notifier?.addListener(_refresh);
  }

  @override
  void dispose() {
    _notifier?.removeListener(_refresh);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: DonyAppBar(title: l.vitrineTitle),
      body: BlocBuilder<MyVitrineCubit, MyVitrineState>(
        builder: (context, state) => switch (state) {
          MyVitrineLoading() => const DonyDetailSkeleton(),
          MyVitrineUnavailable() => DonyEmptyState(
            key: const Key('vitrine-unavailable'),
            iconAsset: 'image',
            title: l.vitrineUnavailable,
          ),
          MyVitrineNotGpPro() => DonyEmptyState(
            key: const Key('vitrine-not-gp-pro'),
            iconAsset: 'badge-check',
            title: l.vitrineNotGpPro,
          ),
          MyVitrineFailed() => DonyEmptyState(
            type: DonyEmptyStateType.error,
            iconAsset: 'circle-alert',
            title: l.vitrineTitle,
            actionLabel: l.commonRetry,
            onAction: () => context.read<MyVitrineCubit>().load(),
          ),
          MyVitrineLoaded(:final vitrine) => _Loaded(vitrine: vitrine),
        },
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.vitrine});

  final MyVitrine vitrine;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: () => context.read<MyVitrineCubit>().refresh(),
      child: ListView(
        // Liste plus courte que l'écran : tirer pour recharger doit marcher.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: DonySpacing.xxl),
        children: [
          _Preview(vitrine: vitrine),
          const SizedBox(height: DonySpacing.base),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: ProfileListSection(
              tiles: [
                _PosterRow(vitrine: vitrine),
                DonyListTile(
                  key: const Key('vitrine-tagline-row'),
                  iconAsset: 'pencil',
                  iconColor: cs.primary,
                  iconBgColor: cs.primaryContainer,
                  label: l.vitrineTaglineRow,
                  subtitle: vitrine.tagline ?? l.vitrineTaglineEmpty,
                  onTap: () => showTaglineSheet(
                    context,
                    cubit: context.read<MyVitrineCubit>(),
                    initial: vitrine.tagline,
                  ),
                ),
                DonyListTile(
                  key: const Key('vitrine-prices-row'),
                  iconAsset: 'tag',
                  iconColor: cs.primary,
                  iconBgColor: cs.primaryContainer,
                  label: l.vitrinePricesRow,
                  subtitle: l.vitrinePricesSubtitle,
                  onTap: () => context.push('/profile/price-grid'),
                ),
                DonyListTile(
                  key: const Key('vitrine-see-profile-row'),
                  iconAsset: 'eye',
                  iconColor: cs.primary,
                  iconBgColor: cs.primaryContainer,
                  label: l.vitrineSeeProfile,
                  subtitle: l.vitrineSeeProfileSubtitle,
                  showDivider: false,
                  onTap: () => _openProfile(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openProfile(BuildContext context) {
    final state = context.read<ProfilePublicBloc>().state;
    final id = state is ProfilePublicLoaded ? state.profile.userId : null;
    unawaited(
      context.push('/profile/public', extra: ProfilePublicArgs(userId: id)),
    );
  }
}

/// Haut du profil tel qu'un client le verra, avec l'affiche en ligne et la
/// phrase enregistrée (une affiche en attente n'y est pas encore).
class _Preview extends StatelessWidget {
  const _Preview({required this.vitrine});

  final MyVitrine vitrine;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfilePublicBloc, ProfilePublicState>(
      builder: (context, state) {
        if (state is! ProfilePublicLoaded) {
          return const SizedBox(height: 220);
        }
        final live = vitrine.livePoster;
        return IgnorePointer(
          child: GpProShowcasePreview(
            key: const Key('vitrine-preview'),
            profile: state.profile.withVitrine(
              posterUrl: live?.url,
              posterFocalY: live?.focalY ?? 0.5,
              tagline: vitrine.tagline,
            ),
          ),
        );
      },
    );
  }
}

class _PosterRow extends StatelessWidget {
  const _PosterRow({required this.vitrine});

  final MyVitrine vitrine;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final (
      String subtitle,
      String? pill,
      Color tone,
    ) = switch (vitrine.posterState) {
      PosterState.none => (l.vitrinePosterNone, null, cs.onSurfaceVariant),
      PosterState.pending => (
        l.vitrinePosterPending,
        l.vitrinePillPending,
        cs.warning,
      ),
      PosterState.rejected => (
        l.vitrinePosterRejected(
          posterRejectReasonLabel(l, vitrine.rejectedPoster!.reason),
        ),
        l.vitrinePillRejected,
        cs.error,
      ),
      PosterState.online => (
        l.vitrinePosterOnline,
        l.vitrinePillOnline,
        cs.success,
      ),
    };
    return DonyListTile(
      key: const Key('vitrine-poster-row'),
      iconAsset: 'image',
      iconColor: cs.primary,
      iconBgColor: cs.primaryContainer,
      label: l.vitrinePosterRow,
      subtitle: subtitle,
      trailing: pill == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.sm,
                vertical: DonySpacing.xs,
              ),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(DonyRadius.full),
              ),
              child: Text(
                pill,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tone,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
      onTap: () => pickPoster(context),
    );
  }
}

/// « Votre affiche » : choisir ou prendre une photo, puis la placer.
Future<void> pickPoster(BuildContext context) async {
  final l = context.l10n;
  final cubit = context.read<MyVitrineCubit>();
  final source = await DonyBottomSheet.show<ImageSource>(
    context,
    title: l.vitrinePickTitle,
    analyticsName: 'vitrine/pick-poster',
    stickyBottom: Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonyButton(
            key: const Key('vitrine-pick-gallery'),
            label: l.vitrinePickGallery,
            iconAsset: 'image',
            onPressed: () => Navigator.of(sheet).pop(ImageSource.gallery),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('vitrine-pick-camera'),
            label: l.vitrinePickCamera,
            iconAsset: 'camera',
            variant: DonyButtonVariant.secondary,
            onPressed: () => Navigator.of(sheet).pop(ImageSource.camera),
          ),
        ],
      ),
    ),
    child: Text(l.vitrinePickBody),
  );
  if (source == null || !context.mounted) return;
  String? path;
  try {
    path = (await getIt<DonyMediaService>().pick(source: source))?.path;
  } catch (_) {
    if (context.mounted) {
      DonySnackbar.show(
        context,
        message: l.vitrinePickFailed,
        type: DonySnackbarType.error,
      );
    }
    return;
  }
  if (path == null || !context.mounted) return;
  await context.push<bool>(
    '/profile/vitrine/poster',
    extra: PosterPlacementArgs(filePath: path, vitrine: cubit),
  );
}
