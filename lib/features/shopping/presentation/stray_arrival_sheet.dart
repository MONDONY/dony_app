import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/stray_arrival_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_screen.dart'
    show
        ShoppingAddPhotoTile,
        ShoppingFormLabel,
        ShoppingPhotoSourceChoice,
        ShoppingPhotoThumb;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Issue de la feuille « J'ai reçu le carton », rendue à la fiche par `pop`.
sealed class StrayArrivalOutcome {
  const StrayArrivalOutcome();
}

/// Carton déclaré : [bid] est la fiche rendue par le back.
final class StrayArrivalDone extends StrayArrivalOutcome {
  const StrayArrivalDone(this.bid);

  final BidModel bid;
}

/// Le back dit que la fiche a changé (carton déjà déclaré, ou plus
/// déclarable) : la fiche est relue. [error] n'est posé que quand le refus
/// mérite un message (`shopping-stray-not-allowed`) ; un carton déjà déclaré
/// ne dit rien, la fiche relue le montre.
final class StrayArrivalStale extends StrayArrivalOutcome {
  const StrayArrivalStale({this.error});

  final AppException? error;
}

/// Feuille « J'ai reçu le carton » du voyageur : un carton est arrivé après
/// l'annulation de l'achat en ligne. Zéro à quatre photos et un commentaire
/// (500 caractères), tous facultatifs ; « Déclarer » (pied collant) part par
/// [StrayArrivalCubit] (`POST /bids/{id}/shopping/stray-arrival`).
///
/// Rend [StrayArrivalDone] une fois déclaré, [StrayArrivalStale] si la fiche a
/// changé, `null` si la feuille est fermée sans rien envoyer. Masquée en
/// entier dans le replay (`maskReplay`) ; ni photo, ni commentaire, ni adresse
/// ne partent aux analytics.
abstract final class StrayArrivalSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/stray-arrival';

  static Future<StrayArrivalOutcome?> show(BuildContext context, BidModel bid) {
    final l = context.l10n;
    final sender = shoppingSenderMid(l, bid);
    return DonyBottomSheet.show<StrayArrivalOutcome>(
      context,
      maskReplay: true,
      // Pas de fermeture d'un glissement pendant l'envoi : le retour passe par
      // `PopScope`, qui le bloque le temps de l'envoi.
      enableDrag: false,
      analyticsName: analyticsName,
      title: l.shoppingStraySheetTitle,
      subtitle: l.shoppingStraySheetSubtitle(sender),
      wrapper: (child) => BlocProvider<StrayArrivalCubit>(
        create: (_) => getIt<StrayArrivalCubit>()
          ..init(
            bid.id,
            merchant: shoppingMerchantAnalyticsCode(
              code: bid.shopping?.merchantCode,
              name: bid.shopping?.merchantName,
            ),
          ),
        child: child,
      ),
      stickyBottom: BlocBuilder<StrayArrivalCubit, StrayArrivalState>(
        builder: (context, state) {
          final busy =
              state.phase == StrayArrivalPhase.submitting ||
              state.phase == StrayArrivalPhase.done;
          return DonyButton(
            key: const Key('shopping-stray-submit'),
            label: l.shoppingStraySubmit,
            isLoading: busy,
            onPressed: busy || !state.canSubmit
                ? null
                : () => unawaited(context.read<StrayArrivalCubit>().submit()),
          );
        },
      ),
      child: _StrayForm(sender: sender),
    );
  }
}

class _StrayForm extends StatefulWidget {
  const _StrayForm({required this.sender});

  /// Prénom de l'expéditeur, ou « l'expéditeur » (milieu de phrase).
  final String sender;

  @override
  State<_StrayForm> createState() => _StrayFormState();
}

class _StrayFormState extends State<_StrayForm> {
  // Le contrôleur vit dans le State du contenu : la feuille reste affichée
  // pendant son animation de sortie (FLUTTER-18).
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _addPhoto(BuildContext context) async {
    final cubit = context.read<StrayArrivalCubit>();
    final source = await DonyBottomSheet.show<ImageSource>(
      context,
      child: const ShoppingPhotoSourceChoice(),
    );
    if (source == null) return;
    await cubit.addPhoto(source);
  }

  /// Une photo refusée ou non envoyée : un message, une fois par échec.
  void _onPhotoError(BuildContext context, StrayArrivalState state) {
    final photoError = state.photoError;
    if (photoError == null) return;
    final l = context.l10n;
    DonySnackbar.show(
      context,
      message: photoError.upload
          ? l.shoppingReceivePhotoUploadFailed
          : l.requestCreatePhotoUnsupported,
      type: DonySnackbarType.error,
    );
  }

  /// Suite de la déclaration : fiche rendue, fiche à relire, ou refus. Rien
  /// à voir avec les erreurs de photo, qui ont leur propre écoute.
  void _onPhase(BuildContext context, StrayArrivalState state) {
    switch (state.phase) {
      case StrayArrivalPhase.done:
        Navigator.of(context).pop(StrayArrivalDone(state.bid!));
      case StrayArrivalPhase.failure when state.isStale:
        // Déjà déclaré : la fiche relue le montre, sans message bloquant.
        final error = state.error;
        Navigator.of(context).pop(
          StrayArrivalStale(
            error: error?.code == 'shopping-stray-already-declared'
                ? null
                : error,
          ),
        );
      case StrayArrivalPhase.failure:
        final error = state.error;
        if (error != null) unawaited(ErrorPresenter.show(context, error));
      case StrayArrivalPhase.idle || StrayArrivalPhase.submitting:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return MultiBlocListener(
      listeners: [
        // L'erreur de photo ne réagit qu'à un nouvel échec, jamais à la suite
        // de la déclaration.
        BlocListener<StrayArrivalCubit, StrayArrivalState>(
          listenWhen: (prev, curr) =>
              curr.photoError != null && prev.photoError != curr.photoError,
          listener: _onPhotoError,
        ),
        BlocListener<StrayArrivalCubit, StrayArrivalState>(
          listenWhen: (prev, curr) => prev.phase != curr.phase,
          listener: _onPhase,
        ),
      ],
      child: BlocBuilder<StrayArrivalCubit, StrayArrivalState>(
        builder: (context, state) {
          final cubit = context.read<StrayArrivalCubit>();
          final uploading = state.uploadingPath;
          return PopScope(
            // Pas de retour pendant l'envoi : la déclaration partirait sans que
            // le voyageur sache si elle est enregistrée.
            canPop: state.phase != StrayArrivalPhase.submitting,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                ShoppingFormLabel(
                  text: l.shoppingStrayPhotosLabel,
                  detail: l.shoppingStrayPhotosHint,
                ),
                Wrap(
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.sm,
                  children: [
                    for (final (i, photo) in state.photos.indexed)
                      ShoppingPhotoThumb(
                        path: photo.localPath,
                        label: l.shoppingReceivePhoto(i + 1),
                        onRemove: state.canSubmit
                            ? () => cubit.removePhoto(i)
                            : null,
                      ),
                    if (uploading != null)
                      ShoppingPhotoThumb(
                        path: uploading,
                        label: l.shoppingReceivePhotoUploading,
                        uploading: true,
                      ),
                    if (state.canAddPhoto)
                      ShoppingAddPhotoTile(onTap: () => _addPhoto(context)),
                  ],
                ),
                ShoppingFormLabel(
                  text: l.shoppingStrayCommentLabel,
                  detail: l.shoppingStrayCommentOptional,
                ),
                DonyTextField(
                  key: const Key('shopping-stray-comment'),
                  controller: _comment,
                  hint: l.shoppingStrayCommentHint,
                  maxLines: 4,
                  minLines: 2,
                  enabled:
                      state.phase != StrayArrivalPhase.submitting &&
                      state.phase != StrayArrivalPhase.done,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(kStrayCommentMax),
                  ],
                  onChanged: cubit.setComment,
                ),
                const SizedBox(height: DonySpacing.base),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DonyIcon('lock', size: 18, color: cs.primary),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(
                      child: Text(
                        l.shoppingStrayAddressHidden(widget.sender),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
