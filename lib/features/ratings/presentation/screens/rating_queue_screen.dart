import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/ratings/bloc/rating_queue_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_queue_event.dart';
import 'package:dony/features/ratings/bloc/rating_queue_state.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/rating_tag_catalog.dart';
import 'package:dony/features/ratings/presentation/utf16_length_formatter.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_context_card.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_meaning_box.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_queue_colors.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_queue_done_view.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_tag_chips.dart';
import 'package:dony/features/ratings/presentation/widgets/star_selector.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Vos avis à donner » : la file des avis après livraison, un avis à la
/// fois (maquette validée du 10/12, planches 1 à 3).
///
/// Le [RatingQueueBloc] est fourni par la route. L'écran ne garde que le
/// contrôleur du commentaire (d'où le `StatefulWidget`) ; tout le reste vit
/// dans le bloc.
class RatingQueueScreen extends StatefulWidget {
  const RatingQueueScreen({super.key, this.focusBidId, required this.source});

  /// Colis dont l'avis passe en tête (ouverture depuis un colis ou un push).
  final String? focusBidId;

  /// D'où l'on arrive, pour la mesure `rating_queue_shown`.
  final String source;

  @override
  State<RatingQueueScreen> createState() => _RatingQueueScreenState();
}

class _RatingQueueScreenState extends State<RatingQueueScreen> {
  final _comment = TextEditingController();

  /// Le report est déjà mesuré (« plus tard », croix) : la fermeture qui suit
  /// ne le compte pas une seconde fois.
  bool _snoozed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _load() {
    context.read<RatingQueueBloc>().add(
      RatingQueueLoadRequested(
        focusBidId: widget.focusBidId,
        source: widget.source,
      ),
    );
  }

  /// Retour à l'écran précédent ; ouvert à la racine (lien profond par
  /// `go`), il n'y en a pas : on rejoint l'accueil.
  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  /// « Plus tard » (et la croix pendant la file) : le bloc le mesure, puis
  /// l'écran se ferme.
  void _snooze() {
    _markSnoozed();
    _close();
  }

  void _markSnoozed() {
    if (_snoozed) return;
    _snoozed = true;
    context.read<RatingQueueBloc>().add(const RatingQueueSnoozed());
  }

  /// Retour du système (bouton ou geste Android, balayage iOS) : pendant la
  /// file, il vaut « plus tard ».
  void _onPop(bool didPop) {
    final state = context.read<RatingQueueBloc>().state;
    if (didPop) {
      if (state is RatingQueueReady) _markSnoozed();
      return;
    }
    // Bloqué pendant un envoi : l'avis part peut-être.
    if (state is RatingQueueReady) {
      if (!state.submitting) _snooze();
    } else {
      _close();
    }
  }

  void _submit() {
    context.read<RatingQueueBloc>().add(
      RatingQueueSubmitRequested(comment: _comment.text),
    );
  }

  void _report(RatingRequest request) {
    if (request.bidIds.isEmpty) return;
    context.push(
      '/settings/report-incident',
      extra: {
        'targetType': IncidentTargetType.bid,
        'targetId': request.bidIds.last,
      },
    );
  }

  /// Nouvel avis : le commentaire du précédent ne le suit pas.
  bool _isNextItem(RatingQueueState previous, RatingQueueState current) =>
      previous is RatingQueueReady &&
      current is RatingQueueReady &&
      previous.index != current.index;

  bool _hasNewNotice(RatingQueueState previous, RatingQueueState current) =>
      current is RatingQueueReady &&
      current.notice != null &&
      (previous is! RatingQueueReady || previous.notice != current.notice);

  void _showNotice(BuildContext context, RatingQueueState state) {
    final notice = (state as RatingQueueReady).notice!;
    final l = context.l10n;
    DonySnackbar.show(
      context,
      message: switch (notice) {
        RatingQueueNotice.closed => l.ratingQueueNoticeClosed,
        RatingQueueNotice.tagsInvalid => l.ratingQueueNoticeTagsInvalid,
        RatingQueueNotice.sendFailed => l.ratingQueueNoticeSendFailed,
      },
      type: notice == RatingQueueNotice.closed
          ? DonySnackbarType.info
          : DonySnackbarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ouvert à la racine, le retour quitterait l'app : il mène à l'accueil.
    final hasPrevious = ModalRoute.of(context)?.canPop ?? false;
    return BlocSelector<RatingQueueBloc, RatingQueueState, bool>(
      selector: (state) => state is RatingQueueReady && state.submitting,
      builder: (context, submitting) => PopScope<Object?>(
        canPop: hasPrevious && !submitting,
        onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
        child: _screen(context),
      ),
    );
  }

  Widget _screen(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: MultiBlocListener(
          listeners: [
            BlocListener<RatingQueueBloc, RatingQueueState>(
              listenWhen: _isNextItem,
              listener: (_, _) => _comment.clear(),
            ),
            BlocListener<RatingQueueBloc, RatingQueueState>(
              listenWhen: _hasNewNotice,
              listener: _showNotice,
            ),
          ],
          child: BlocBuilder<RatingQueueBloc, RatingQueueState>(
            builder: (context, state) {
              final l = context.l10n;
              return switch (state) {
                RatingQueueLoading() => _Frame(
                  onClose: _close,
                  body: const Center(child: CircularProgressIndicator()),
                ),
                RatingQueueReady() => _Frame(
                  // Pas de fermeture pendant un envoi : l'avis part peut-être.
                  onClose: state.submitting ? null : _snooze,
                  progress: (state.index + 1, state.items.length),
                  body: _ReadyBody(
                    state: state,
                    comment: _comment,
                    onReport: () => _report(state.current),
                  ),
                  bottom: _ReadyActions(
                    state: state,
                    onSubmit: _submit,
                    onLater: _snooze,
                  ),
                ),
                // 0 avis envoyé : le seul avis était déjà donné ailleurs (409),
                // il n'y a personne à remercier.
                RatingQueueDone(:final submitted, :final rated)
                    when submitted > 0 =>
                  _Frame(
                    onClose: _close,
                    body: RatingQueueDoneView(
                      submitted: submitted,
                      rated: rated,
                    ),
                    bottom: DonyButton(
                      label: l.ratingQueueDoneButton,
                      flat: true,
                      onPressed: _close,
                    ),
                  ),
                RatingQueueDone() ||
                RatingQueueEmpty() ||
                RatingQueueUnavailable() => _Frame(
                  onClose: _close,
                  body: _Message(text: l.ratingQueueEmpty),
                  bottom: DonyButton(
                    label: l.ratingQueueBack,
                    variant: DonyButtonVariant.secondary,
                    flat: true,
                    onPressed: _close,
                  ),
                ),
                RatingQueueFailure() => _Frame(
                  onClose: _close,
                  body: _Message(text: l.ratingQueueLoadFailed),
                  bottom: DonyButton(
                    label: l.ratingQueueRetry,
                    flat: true,
                    onPressed: _load,
                  ),
                ),
              };
            },
          ),
        ),
      ),
    );
  }
}

/// En-tête (croix, avancement, scarabée), contenu, barre basse fixe.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.onClose,
    required this.body,
    this.progress,
    this.bottom,
  });

  final VoidCallback? onClose;
  final Widget body;
  final (int, int)? progress;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final bottom = this.bottom;
    return Column(
      children: [
        _Header(onClose: onClose, progress: progress),
        Expanded(child: body),
        if (bottom != null) _BottomBar(child: bottom),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose, this.progress});

  /// Absent : croix désactivée.
  final VoidCallback? onClose;
  final (int, int)? progress;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = RatingQueueColors.of(context);
    final progress = this.progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: l.commonClose,
            enabled: onClose != null,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onClose,
              child: AnimatedOpacity(
                opacity: onClose == null ? 0.4 : 1,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : DonyDuration.micro,
                child: Container(
                  width: kDonyMinTapTarget,
                  height: kDonyMinTapTarget,
                  decoration: BoxDecoration(
                    color: colors.blueSoft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: DonyIcon('x', size: 20, color: colors.blueStrong),
                ),
              ),
            ),
          ),
          if (progress != null) ...[
            const SizedBox(width: DonySpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.md,
                vertical: DonySpacing.xs + 2,
              ),
              decoration: BoxDecoration(
                color: colors.blueSoft,
                borderRadius: BorderRadius.circular(DonyRadius.full),
              ),
              child: Text(
                l.ratingQueueProgress(progress.$1, progress.$2),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.blueStrong,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
          const Spacer(),
          const DonyFeedbackButton(),
        ],
      ),
    );
  }
}

class _ReadyBody extends StatelessWidget {
  const _ReadyBody({
    required this.state,
    required this.comment,
    required this.onReport,
  });

  final RatingQueueReady state;
  final TextEditingController comment;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final colors = RatingQueueColors.of(context);
    final request = state.current;
    final stars = state.stars;
    final negative = stars > 0 && stars <= 2;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bloc = context.read<RatingQueueBloc>();

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.base,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.ratingQueueTitle,
            style: DonyTypography.tabTitle.copyWith(
              fontSize: 30,
              letterSpacing: -0.9,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: DonySpacing.lg),
          RatingContextCard(request: request),
          const SizedBox(height: DonySpacing.xl),
          Text(
            l.ratingQueueQuestion(firstName(request.otherPartyName)),
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          StarSelector(
            selected: stars,
            iconSize: 40,
            targetSize: 52,
            filledColor: colors.starFilled,
            emptyColor: colors.starEmpty,
            onSelect: (value) => bloc.add(RatingQueueStarsChanged(value)),
          ),
          AnimatedSize(
            duration: reduceMotion ? Duration.zero : DonyDuration.base,
            curve: DonyCurve.easeOut,
            alignment: Alignment.topCenter,
            child: stars == 0
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: DonySpacing.base),
                      RatingMeaningBox(role: request.raterRole, stars: stars),
                      const SizedBox(height: DonySpacing.lg),
                      RatingTagChips(
                        title: negative
                            ? l.ratingQueueBadTags
                            : l.ratingQueueGoodTags,
                        options: ratingTagOptions(
                          request.raterRole,
                          negative: negative,
                        ),
                        selected: state.tags,
                        onToggle: state.submitting
                            ? null
                            : (code) => bloc.add(RatingQueueTagToggled(code)),
                      ),
                      if (negative) ...[
                        const SizedBox(height: DonySpacing.sm),
                        _SeriousProblemRow(onReport: onReport),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: DonySpacing.lg),
          // Le titre visible est aussi le nom du champ pour le lecteur
          // d'écran : lu une fois, sur le champ.
          ExcludeSemantics(
            child: Text(
              l.ratingQueueComment,
              style: text.labelLarge?.copyWith(color: cs.onSurface),
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Semantics(
            label: l.ratingQueueComment,
            // Texte libre : masqué dans le replay de session.
            child: DonyReplayMask(
              child: TextField(
                controller: comment,
                enabled: !state.submitting,
                minLines: 2,
                maxLines: 4,
                // Limite du back pour le commentaire d'un avis.
                maxLength: 200,
                inputFormatters: const [Utf16LengthLimitingFormatter(200)],
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// À 1 ou 2 étoiles : « un problème sérieux avec le colis ? signaler ».
class _SeriousProblemRow extends StatelessWidget {
  const _SeriousProblemRow({required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final colors = RatingQueueColors.of(context);
    return Row(
      children: [
        DonyIcon('flag', size: 16, color: colors.terraStrong),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            l.ratingQueueSerious,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        TextButton(
          onPressed: onReport,
          style: TextButton.styleFrom(
            foregroundColor: colors.terraStrong,
            minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
          ),
          child: Text(l.ratingQueueReport, maxLines: 1, softWrap: false),
        ),
      ],
    );
  }
}

/// Bouton principal (« suivant : Moussa » ou « envoyer ») puis « plus tard ».
class _ReadyActions extends StatelessWidget {
  const _ReadyActions({
    required this.state,
    required this.onSubmit,
    required this.onLater,
  });

  final RatingQueueReady state;
  final VoidCallback onSubmit;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final next = state.index + 1;
    final label = next < state.items.length
        ? l.ratingQueueNext(firstName(state.items[next].otherPartyName))
        : l.ratingQueueSend;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyButton(
          label: label,
          flat: true,
          isLoading: state.submitting,
          onPressed: state.canSubmit && !state.submitting ? onSubmit : null,
        ),
        const SizedBox(height: DonySpacing.xs),
        SizedBox(
          height: kDonyMinTapTarget,
          child: TextButton(
            onPressed: state.submitting ? null : onLater,
            child: Text(l.ratingQueueLater, maxLines: 1, softWrap: false),
          ),
        ),
      ],
    );
  }
}

/// Barre basse fixe : fond de surface, coins hauts de feuille, au-dessus de
/// la zone du geste système.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
        boxShadow: DonyShadow.sticky,
      ),
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.base,
        DonySpacing.lg,
        DonySpacing.sm,
      ),
      child: SafeArea(top: false, child: child),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.xl),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(color: cs.onSurface),
        ),
      ),
    );
  }
}
