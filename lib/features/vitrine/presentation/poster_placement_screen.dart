import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/bloc/poster_placement_cubit.dart';
import 'package:dony/features/vitrine/data/poster_band.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Arguments de `/profile/vitrine/poster`.
class PosterPlacementArgs {
  const PosterPlacementArgs({required this.filePath, required this.vitrine});

  final String filePath;
  final MyVitrineCubit vitrine;
}

/// « Placer l'affiche » : la photo entière, un cadre qui glisse pour choisir
/// la partie visible dans le bandeau, puis l'envoi à la vérification.
class PosterPlacementScreen extends StatelessWidget {
  const PosterPlacementScreen({super.key, required this.args, this.cubit});

  final PosterPlacementArgs args;

  /// Cubit fourni par un test.
  @visibleForTesting
  final PosterPlacementCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PosterPlacementCubit>(
      create: (_) =>
          cubit ??
          (PosterPlacementCubit(vitrine: args.vitrine, filePath: args.filePath)
            ..init()),
      child: BlocConsumer<PosterPlacementCubit, PosterPlacementState>(
        listenWhen: (p, c) =>
            p.status != c.status && c.status == PlacementStatus.failed,
        listener: (context, _) => DonySnackbar.show(
          context,
          message: context.l10n.vitrinePlaceFailed,
          type: DonySnackbarType.error,
        ),
        builder: (context, state) {
          final l = context.l10n;
          final sent = state.status == PlacementStatus.sent;
          return Scaffold(
            appBar: DonyAppBar(
              title: sent ? l.vitrineTitle : l.vitrinePlaceTitle,
            ),
            body: sent
                ? _Sent(filePath: args.filePath, focalY: state.focalY)
                : _Placement(filePath: args.filePath, state: state),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  DonySpacing.base,
                  DonySpacing.sm,
                  DonySpacing.base,
                  DonySpacing.base,
                ),
                child: sent
                    ? DonyButton(
                        key: const Key('vitrine-sent-back'),
                        label: l.vitrineSentBack,
                        onPressed: () => context.pop(true),
                      )
                    : DonyButton(
                        key: const Key('vitrine-place-send'),
                        label: l.vitrinePlaceSend,
                        iconAsset: 'send',
                        isLoading: state.status == PlacementStatus.sending,
                        onPressed: state.status == PlacementStatus.sending
                            ? null
                            : () => context.read<PosterPlacementCubit>().send(),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Placement extends StatelessWidget {
  const _Placement({required this.filePath, required this.state});

  final String filePath;
  final PosterPlacementState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.xl,
      ),
      children: [
        Text(
          l.vitrinePlaceHeading,
          style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.vitrinePlaceBody,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.base),
        LayoutBuilder(
          builder: (context, c) =>
              _Frame(filePath: filePath, state: state, maxWidth: c.maxWidth),
        ),
        const SizedBox(height: DonySpacing.base),
        Text(
          l.vitrinePlacePreview,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        _BandPreview(filePath: filePath, focalY: state.focalY),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.vitrinePlaceHiddenNote,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// La photo entière (au plus 460 de haut), assombrie, et le cadre du bandeau
/// que l'on fait glisser.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.filePath,
    required this.state,
    required this.maxWidth,
  });

  final String filePath;
  final PosterPlacementState state;
  final double maxWidth;

  static const double _maxHeight = 460;

  @override
  Widget build(BuildContext context) {
    final size = state.imageSize;
    final ratio = size == null || size.width == 0
        ? 1.25
        : size.height / size.width;
    var width = maxWidth;
    var height = width * ratio;
    if (height > _maxHeight) {
      height = _maxHeight;
      width = height / ratio;
    }
    final frameHeight = (width * PosterBand.ratio).clamp(0.0, height);
    final travel = height - frameHeight;
    final top = travel * state.focalY;
    final cubit = context.read<PosterPlacementCubit>();

    return Center(
      child: GestureDetector(
        key: const Key('vitrine-place-frame'),
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (d) =>
            cubit.drag(deltaPx: d.delta.dy, travelPx: travel),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DonyRadius.card),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                Positioned.fill(child: _LocalImage(filePath: filePath)),
                Positioned.fill(
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.5)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: top,
                  height: frameHeight,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      border: Border.symmetric(
                        horizontal: BorderSide(color: Colors.white, width: 2),
                      ),
                    ),
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        maxHeight: height,
                        minHeight: height,
                        child: Transform.translate(
                          offset: Offset(0, -top),
                          child: SizedBox(
                            width: width,
                            height: height,
                            child: _LocalImage(filePath: filePath),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Bas du cadre caché par la carte du profil : voilé.
                Positioned(
                  key: const Key('vitrine-frame-hidden'),
                  left: 0,
                  right: 0,
                  top: top + frameHeight * (1 - PosterBand.hiddenFraction),
                  height: frameHeight * PosterBand.hiddenFraction,
                  child: ColoredBox(color: Colors.white.withValues(alpha: 0.7)),
                ),
                Positioned(
                  right: DonySpacing.md,
                  top: top + frameHeight / 2 - 18,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const DonyIcon(
                      'grip-vertical',
                      size: 18,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocalImage extends StatelessWidget {
  const _LocalImage({
    required this.filePath,
    this.alignment = Alignment.center,
  });

  final String filePath;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Image.file(
      File(filePath),
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (_, _, _) => ColoredBox(color: cs.surfaceContainerHighest),
    );
  }
}

class _BandPreview extends StatelessWidget {
  const _BandPreview({required this.filePath, required this.focalY});

  final String filePath;
  final double focalY;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Même format que le bandeau du profil, avec la bande recouverte par la
    // carte d'identité voilée : l'aperçu montre ce qu'un client verra.
    return ClipRRect(
      key: const Key('vitrine-band-preview'),
      borderRadius: BorderRadius.circular(DonyRadius.tripCard),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: cs.outline),
          borderRadius: BorderRadius.circular(DonyRadius.tripCard),
        ),
        child: AspectRatio(
          aspectRatio: 1 / PosterBand.ratio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _LocalImage(
                filePath: filePath,
                alignment: Alignment(0, focalY * 2 - 1),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  key: const Key('vitrine-band-hidden'),
                  heightFactor: PosterBand.hiddenFraction,
                  widthFactor: 1,
                  child: ColoredBox(color: cs.surface.withValues(alpha: 0.85)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sent extends StatelessWidget {
  const _Sent({required this.filePath, required this.focalY});

  final String filePath;
  final double focalY;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListView(
      key: const Key('vitrine-sent'),
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.xl,
        DonySpacing.huge,
        DonySpacing.xl,
        DonySpacing.xl,
      ),
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: cs.warning.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: DonyIcon('clock', size: 34, color: cs.warning),
          ),
        ),
        const SizedBox(height: DonySpacing.lg),
        Text(
          l.vitrineSentTitle,
          textAlign: TextAlign.center,
          style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.vitrineSentBody,
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.xl),
        Center(
          child: SizedBox(
            width: 260,
            child: _BandPreview(filePath: filePath, focalY: focalY),
          ),
        ),
      ],
    );
  }
}
