import 'package:dony/features/ratings/bloc/rating_prompt_cubit.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/widgets/pending_ratings_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Invite du shell à donner ses avis : vérifie la file au montage et à
/// chaque retour au premier plan ([RatingPromptCubit], au plus une feuille
/// par 24 h), puis ouvre [PendingRatingsSheet] si rien ne s'y oppose.
class RatingPromptHost extends StatefulWidget {
  const RatingPromptHost({
    super.key,
    required this.cubit,
    required this.enabled,
    required this.canPresent,
    required this.onLegacy,
    required this.child,
    this.onSheetClosed,
  });

  final RatingPromptCubit cubit;

  /// Vrai pour un compte connecté (un visiteur n'a pas d'avis à donner).
  final bool Function() enabled;

  /// Vrai quand la feuille peut s'ouvrir : pas de fenêtre des confirmations,
  /// pas d'écran-porte, pas d'appel en cours, aucune autre feuille ouverte.
  final bool Function(BuildContext context) canPresent;

  /// Back antérieur à la file : l'ancien chemin (`PendingRatingChecked`).
  final VoidCallback onLegacy;

  /// Feuille refermée (après avoir été montrée).
  final void Function(List<RatingRequest> requests)? onSheetClosed;

  final Widget child;

  @override
  State<RatingPromptHost> createState() => _RatingPromptHostState();
}

class _RatingPromptHostState extends State<RatingPromptHost> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  void _check() {
    if (!mounted || widget.cubit.isClosed || !widget.enabled()) return;
    widget.cubit.check();
  }

  void _onState(BuildContext context, RatingPromptState state) {
    switch (state) {
      case RatingPromptLegacy():
        widget.onLegacy();
      case RatingPromptSheet(:final requests):
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          final cubit = widget.cubit;
          if (!mounted || cubit.isClosed) return;
          if (!widget.canPresent(this.context)) {
            cubit.skipped();
            return;
          }
          cubit.shown();
          await PendingRatingsSheet.show(this.context, requests);
          widget.onSheetClosed?.call(requests);
        });
      case RatingPromptIdle():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RatingPromptCubit, RatingPromptState>(
      bloc: widget.cubit,
      listener: _onState,
      child: widget.child,
    );
  }
}
