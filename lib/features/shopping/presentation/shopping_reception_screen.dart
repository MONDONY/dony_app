import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart'
    show kWeightStep;
import 'package:dony/features/shopping/bloc/shopping_reception_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart'
    show shoppingItemExtrasLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

/// Issue de l'écran de réception, rendue à la fiche par `pop`.
sealed class ShoppingReceptionOutcome {
  const ShoppingReceptionOutcome();
}

/// Réception enregistrée : [bid] est la fiche rendue par le back, [weightKg]
/// le poids saisi, [conform] le choix du voyageur.
final class ShoppingReceptionDone extends ShoppingReceptionOutcome {
  const ShoppingReceptionDone({
    required this.bid,
    required this.weightKg,
    required this.conform,
  });

  final BidModel bid;
  final double weightKg;
  final bool conform;
}

/// Le back a refusé la réception parce que le colis a changé (409 : déjà
/// reçu, réception plus possible, remise bloquée) : message montré, la fiche
/// doit être relue.
final class ShoppingReceptionStale extends ShoppingReceptionOutcome {
  const ShoppingReceptionStale();
}

/// Écran « Réception du colis » d'un achat en ligne, côté voyageur : trois
/// gestes, dont rien n'est fait d'avance. Il coche ce qui est dans le carton
/// (information pour lui seul), prend une à quatre photos, pèse au pas de
/// 0,5 kg ; « Tout est bon, je le garde » s'allume alors. « Il y a un
/// problème » remplace les gestes par un motif (obligatoire), une photo
/// (obligatoire) et un mot.
///
/// Les deux boutons vivent dans le pied collant. L'écran se ferme sur un [ShoppingReceptionOutcome] ; la suite
/// (supplément, report, problème) est proposée par la fiche
/// (`openShoppingReception`). Route sous `/bids/…`, hors du replay ; ni photo
/// ni adresse dans un journal.
class ShoppingReceptionScreen extends StatelessWidget {
  const ShoppingReceptionScreen({super.key, required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ShoppingReceptionCubit>()
      ..init(
        bid.displayWeightKg ?? 0,
        bidId: bid.id,
        itemIds: [
          for (final item in bid.shopping?.items ?? const <ShoppingItem>[])
            item.id,
        ],
        // Code d'une boutique connue seulement, jamais le nom libre.
        merchant: shoppingMerchantAnalyticsCode(
          code: bid.shopping?.merchantCode,
          name: bid.shopping?.merchantName,
        ),
      ),
    child: _ReceptionView(bid: bid),
  );
}

class _ReceptionView extends StatefulWidget {
  const _ReceptionView({required this.bid});

  final BidModel bid;

  @override
  State<_ReceptionView> createState() => _ReceptionViewState();
}

class _ReceptionViewState extends State<_ReceptionView> {
  final TextEditingController _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _close(BuildContext context, ShoppingReceptionOutcome outcome) {
    if (context.canPop()) {
      context.pop(outcome);
    } else {
      context.go('/bids/${widget.bid.id}');
    }
  }

  Future<void> _onState(
    BuildContext context,
    ShoppingReceptionState state,
  ) async {
    final result = state.result;
    if (result != null) {
      _close(
        context,
        ShoppingReceptionDone(
          bid: result,
          weightKg: state.weightKg,
          conform: !state.problem,
        ),
      );
      return;
    }
    final error = state.error;
    if (error == null) return;
    if (error is ShoppingReceptionPhotoError) {
      final l = context.l10n;
      DonySnackbar.show(
        context,
        message: error.upload
            ? l.shoppingReceivePhotoUploadFailed
            : l.requestCreatePhotoUnsupported,
        type: DonySnackbarType.error,
      );
      return;
    }
    // Une demande attend (supplément, modification, absence en examen) : le
    // back refuse la remise, pas la réception. L'écran reste ouvert, saisie
    // intacte, avec un message de l'achat en ligne (le catalogue parle de
    // scan, sans objet ici). Le problème reste signalable.
    final guard = error is ConflictException
        ? _handoverGuardMessage(context, error.code)
        : null;
    if (guard != null) {
      DonySnackbar.show(
        context,
        title: context.l10n.shoppingReceiveGuardTitle,
        message: guard,
        type: DonySnackbarType.warning,
        duration: const Duration(seconds: 6),
      );
      return;
    }
    await ErrorPresenter.show(context, error);
    // Le colis a changé entre-temps : la fiche est relue, le formulaire n'a
    // plus d'objet.
    if (error is ConflictException && context.mounted) {
      _close(context, const ShoppingReceptionStale());
    }
  }

  /// Message d'un refus 409 d'une garde de remise, `null` pour un autre code.
  String? _handoverGuardMessage(BuildContext context, String? code) {
    final l = context.l10n;
    return switch (code) {
      'handover-supplement-pending' => l.shoppingReceiveGuardSupplement(
        shoppingSenderMid(l, widget.bid),
      ),
      'handover-amendment-pending' => l.shoppingReceiveGuardAmendment,
      'handover-sender-noshow-pending' => l.shoppingReceiveGuardSenderNoShow,
      _ => null,
    };
  }

  Future<void> _addPhoto(BuildContext context) async {
    final cubit = context.read<ShoppingReceptionCubit>();
    final source = await DonyBottomSheet.show<ImageSource>(
      context,
      child: const ShoppingPhotoSourceChoice(),
    );
    if (source == null) return;
    await cubit.addPhoto(source);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ShoppingReceptionCubit, ShoppingReceptionState>(
      listenWhen: (prev, curr) =>
          prev.result != curr.result || prev.error != curr.error,
      listener: _onState,
      child: BlocBuilder<ShoppingReceptionCubit, ShoppingReceptionState>(
        builder: (context, state) {
          final l = context.l10n;
          final cubit = context.read<ShoppingReceptionCubit>();
          final problem = state.problem;
          return PopScope(
            // Pas de retour pendant l'envoi : la réception partirait sans
            // que le voyageur sache si elle est enregistrée.
            canPop: !state.submitting,
            child: DonyPageScaffold(
              title: l.shoppingReceiveTitle,
              // La flèche de l'en-tête ferme par `pop`, sans consulter
              // `PopScope` : sans effet pendant l'envoi, elle aussi.
              onBack: () {
                if (state.submitting) return;
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/bids/${widget.bid.id}');
                }
              },
              body: _ReceptionForm(
                bid: widget.bid,
                state: state,
                comment: _comment,
                onAddPhoto: () => _addPhoto(context),
              ),
              stickyBottom: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DonySpacing.sm,
                children: [
                  DonyButton(
                    key: const Key('shopping-reception-submit'),
                    label: problem
                        ? l.shoppingReceiveSubmitProblem
                        : l.shoppingReceiveAllGood,
                    isLoading: state.submitting,
                    onPressed: state.canSubmit ? cubit.submit : null,
                  ),
                  DonyButton(
                    key: const Key('shopping-reception-problem'),
                    label: problem
                        ? l.shoppingReceiveBackToCheck
                        : l.shoppingReceiveProblemCta,
                    variant: DonyButtonVariant.ghost,
                    onPressed: state.editable
                        ? () => cubit.setProblem(problem: !problem)
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Contenu défilant de l'écran : les trois gestes, ou le motif, la photo et le
/// mot quand « Il y a un problème » est touché.
class _ReceptionForm extends StatelessWidget {
  const _ReceptionForm({
    required this.bid,
    required this.state,
    required this.comment,
    required this.onAddPhoto,
  });

  final BidModel bid;
  final ShoppingReceptionState state;
  final TextEditingController comment;
  final VoidCallback onAddPhoto;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shopping = bid.shopping;
    final merchant = (shopping?.merchantName.trim().isNotEmpty ?? false)
        ? shopping!.merchantName.trim()
        : l.shoppingMerchantFallback;
    final sender = shoppingSenderMid(l, bid);
    final items = shopping?.items ?? const <ShoppingItem>[];
    final problem = state.problem;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.shoppingReceiveOrderLine(merchant, sender),
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          problem ? l.shoppingReceiveReasonLabel : l.shoppingReceiveArrived,
          style: tt.headlineLarge,
        ),
        if (problem)
          ..._problem(context, sender)
        else ...[
          const SizedBox(height: DonySpacing.xs),
          Text(
            l.shoppingReceiveIntro,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.lg),
          _Step(
            number: 1,
            title: l.shoppingReceiveStepItems,
            done: state.itemsDone,
            child: _Checklist(items: items, state: state),
          ),
          const SizedBox(height: DonySpacing.md),
          _Step(
            number: 2,
            title: l.shoppingReceiveStepPhoto,
            done: state.photosDone,
            child: _Photos(state: state, onAdd: onAddPhoto),
          ),
          const SizedBox(height: DonySpacing.md),
          _Step(
            number: 3,
            title: l.shoppingReceiveStepWeight,
            done: state.weighed,
            child: _WeightStepper(state: state),
          ),
          // Un supplément bloque la remise : la réception conforme peut être
          // refusée tant que l'expéditeur n'a pas répondu. Simple
          // avertissement, l'envoi reste possible.
          if (bid.supplement?.blocksHandover ?? false) ...[
            const SizedBox(height: DonySpacing.md),
            _Warning(text: l.shoppingReceiveSupplementPendingWarning(sender)),
          ],
        ],
        const SizedBox(height: DonySpacing.lg),
        Text(
          problem
              ? l.shoppingReceiveNoticeProblem(shoppingSenderStart(l, bid))
              : l.shoppingReceiveNoticeConform(sender),
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  /// « Il y a un problème » : le motif, une photo, un mot.
  List<Widget> _problem(BuildContext context, String sender) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<ShoppingReceptionCubit>();
    return [
      const SizedBox(height: DonySpacing.lg),
      DonyRadioGroup<ShoppingProblemReason>(
        value: state.reason,
        onChanged: (reason) {
          if (reason != null) cubit.setReason(reason);
        },
        options: [
          for (final reason in ShoppingProblemReason.values)
            DonyRadioOption(
              value: reason,
              label: shoppingProblemReasonLabel(l, reason),
              enabled: state.editable,
            ),
        ],
      ),
      ShoppingFormLabel(
        text: l.shoppingReceivePhotosLabel,
        detail: l.shoppingReceivePhotosCount,
      ),
      _Photos(state: state, onAdd: onAddPhoto),
      const SizedBox(height: DonySpacing.sm),
      Text(
        l.shoppingReceiveProblemPhotoTip(sender),
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      ),
      const SizedBox(height: DonySpacing.base),
      DonyTextField(
        controller: comment,
        label: l.shoppingReceiveCommentLabel(sender),
        hint: l.shoppingReceiveCommentHint,
        maxLines: 4,
        minLines: 2,
        enabled: state.editable,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          LengthLimitingTextInputFormatter(kShoppingProblemCommentMax),
        ],
        onChanged: cubit.setComment,
      ),
    ];
  }
}

/// Un geste de la vérification : son numéro (une coche une fois fait), ce
/// qu'il faut faire, et de quoi le faire.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.done,
    required this.child,
  });

  final int number;
  final String title;
  final bool done;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DonyCard(
      key: Key('shopping-reception-step-$number'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? cs.success : cs.primaryContainer,
                ),
                child: done
                    ? DonyIcon(
                        'check',
                        key: Key('shopping-reception-step-$number-done'),
                        size: 16,
                        color: cs.surface,
                      )
                    : Text(
                        '$number',
                        style: tt.labelLarge?.copyWith(color: cs.primary),
                      ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Avertissement sans titre, sur fond ambre clair.
class _Warning extends StatelessWidget {
  const _Warning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: cs.warningLight,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon('clock', size: 18, color: cs.onSurface),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              text,
              style: tt.bodySmall?.copyWith(color: cs.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// Titre d'une partie du formulaire, avec une précision plus discrète.
/// Partagé avec la feuille du carton.
class ShoppingFormLabel extends StatelessWidget {
  const ShoppingFormLabel({super.key, required this.text, this.detail});

  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final more = detail;
    return Padding(
      padding: const EdgeInsets.only(
        top: DonySpacing.lg,
        bottom: DonySpacing.sm,
      ),
      child: Text.rich(
        TextSpan(
          text: text,
          style: tt.titleMedium?.copyWith(color: cs.onSurface),
          children: [
            if (more != null)
              TextSpan(
                text: '  $more',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

/// Articles commandés, à cocher en ouvrant le carton ; une seule case sans
/// liste d'articles. Sous [DonyReplayMask] : ni un nom ni une photo d'article ne
/// part dans le replay.
class _Checklist extends StatelessWidget {
  const _Checklist({required this.items, required this.state});

  final List<ShoppingItem> items;
  final ShoppingReceptionState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (items.isEmpty) {
      return _CheckRow(
        id: kShoppingReceptionContent,
        title: l.shoppingReceiveContentMatches,
        detail: null,
        state: state,
      );
    }
    return DonyReplayMask(
      child: Column(
        children: [
          for (final item in items)
            _CheckRow(
              id: item.id,
              title: item.name,
              detail: shoppingItemExtrasLabel(
                l,
                quantity: item.quantity,
                options: item.options,
              ),
              state: state,
            ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.id,
    required this.title,
    required this.detail,
    required this.state,
  });

  final String id;
  final String title;
  final String? detail;
  final ShoppingReceptionState state;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<ShoppingReceptionCubit>();
    final toggle = state.editable ? () => cubit.toggle(id) : null;
    final detail = this.detail;
    return MergeSemantics(
      child: InkWell(
        key: Key('shopping-reception-item-$id'),
        onTap: toggle,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: Row(
          children: [
            Checkbox(
              value: state.checked.contains(id),
              onChanged: toggle == null ? null : (_) => toggle(),
            ),
            const SizedBox(width: DonySpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (detail != null)
                    Text(
                      detail,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vignettes des photos envoyées, celle en cours d'envoi, puis « Ajouter »
/// tant qu'il reste de la place.
class _Photos extends StatelessWidget {
  const _Photos({required this.state, required this.onAdd});

  final ShoppingReceptionState state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ShoppingReceptionCubit>();
    final uploading = state.uploadingPath;
    return Wrap(
      spacing: DonySpacing.sm,
      runSpacing: DonySpacing.sm,
      children: [
        for (final (i, photo) in state.photos.indexed)
          ShoppingPhotoThumb(
            path: photo.localPath,
            label: l.shoppingReceivePhoto(i + 1),
            onRemove: state.editable ? () => cubit.removePhoto(i) : null,
          ),
        if (uploading != null)
          ShoppingPhotoThumb(
            path: uploading,
            label: l.shoppingReceivePhotoUploading,
            uploading: true,
          ),
        if (state.canAddPhoto) ShoppingAddPhotoTile(onTap: onAdd),
      ],
    );
  }
}

/// Côté d'une vignette de photo.
const double _thumbSize = 88;

/// Vignette d'une photo prise, utilisée aussi par la feuille du carton
/// (`StrayArrivalSheet`).
class ShoppingPhotoThumb extends StatelessWidget {
  const ShoppingPhotoThumb({
    super.key,
    required this.path,
    required this.label,
    this.onRemove,
    this.uploading = false,
  });

  final String path;
  final String label;
  final VoidCallback? onRemove;
  final bool uploading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final remove = onRemove;
    return SizedBox(
      width: _thumbSize,
      height: _thumbSize,
      child: Stack(
        children: [
          Semantics(
            image: true,
            label: label,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(DonyRadius.xl),
              child: Image.file(
                File(path),
                width: _thumbSize,
                height: _thumbSize,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: cs.surfaceContainerHighest,
                  child: Center(
                    child: DonyIcon('image', color: cs.onSurfaceVariant),
                  ),
                ),
              ),
            ),
          ),
          if (uploading)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: cs.scrim.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(DonyRadius.xl),
                ),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: cs.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          if (remove != null)
            Positioned(
              top: 0,
              right: 0,
              child: Semantics(
                button: true,
                container: true,
                excludeSemantics: true,
                label: context.l10n.requestCreateRemovePhoto,
                child: GestureDetector(
                  onTap: remove,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: cs.inverseSurface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: cs.onInverseSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Case « Ajouter » : ouvre le choix appareil photo ou galerie. Partagée avec
/// la feuille du carton.
class ShoppingAddPhotoTile extends StatelessWidget {
  const ShoppingAddPhotoTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      label: l.requestCreateAddPhotoSemantic,
      child: Material(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
        child: InkWell(
          key: const Key('shopping-reception-add-photo'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(DonyRadius.xl),
          child: Container(
            width: _thumbSize,
            height: _thumbSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DonyRadius.xl),
              border: Border.all(color: cs.primary, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DonyIcon('camera', color: cs.primary, size: 22),
                const SizedBox(height: DonySpacing.xs),
                Text(
                  l.shoppingReceivePhotoAdd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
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

/// Choix de la source d'une photo, dans une feuille du bas. Partagé avec la
/// feuille du carton.
class ShoppingPhotoSourceChoice extends StatelessWidget {
  const ShoppingPhotoSourceChoice({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: DonyIcon('camera', color: cs.primary),
          title: Text(l.requestCreateTakePhoto),
          onTap: () => Navigator.of(context).pop(ImageSource.camera),
        ),
        ListTile(
          leading: DonyIcon('image', color: cs.primary),
          title: Text(l.requestCreatePickFromGallery),
          onTap: () => Navigator.of(context).pop(ImageSource.gallery),
        ),
      ],
    );
  }
}

/// Poids réel : « − », le poids au dixième, « + », et le poids prévu dessous.
/// « À saisir » tant que le voyageur n'a rien touché.
class _WeightStepper extends StatelessWidget {
  const _WeightStepper({required this.state});

  final ShoppingReceptionState state;

  /// Le premier geste montre le poids prévu, à corriger ensuite.
  static void _step(ShoppingReceptionCubit cubit, double by) =>
      cubit.setWeight(cubit.state.weightKg + (cubit.state.weighed ? by : 0));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<ShoppingReceptionCubit>();
    final kg = state.weightKg;
    final editable = state.editable;
    return Row(
      children: [
        RoundStepButton(
          key: const Key('shopping-reception-weight-less'),
          iconAsset: 'minus',
          semanticLabel: l.bidWizardWeightLess,
          filled: false,
          size: 52,
          onPressed:
              editable && (!state.weighed || kg > kShoppingReceptionMinWeightKg)
              ? () => _step(cubit, -kWeightStep)
              : null,
        ),
        Expanded(
          child: Column(
            children: [
              if (!state.weighed)
                Text(
                  l.shoppingReceiveWeightMissing,
                  key: const Key('shopping-reception-weight-missing'),
                  style: tt.headlineSmall?.copyWith(color: cs.onSurfaceVariant),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      shoppingKgValue(l, kg),
                      style: tt.displayLarge?.copyWith(
                        color: cs.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: DonySpacing.xs),
                    Text(
                      'kg',
                      style: tt.titleMedium?.copyWith(color: cs.onSurface),
                    ),
                  ],
                ),
              // Poids prévu inconnu (absent ou nul) : pas de repère.
              if (state.plannedWeightKg > 0)
                Text(
                  l.shoppingReceiveWeightPlanned(
                    shoppingKg(l, state.plannedWeightKg),
                  ),
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
            ],
          ),
        ),
        RoundStepButton(
          key: const Key('shopping-reception-weight-more'),
          iconAsset: 'plus',
          semanticLabel: l.bidWizardWeightMore,
          filled: true,
          size: 52,
          onPressed: editable && kg < kShoppingReceptionMaxWeightKg
              ? () => _step(cubit, kWeightStep)
              : null,
        ),
      ],
    );
  }
}
