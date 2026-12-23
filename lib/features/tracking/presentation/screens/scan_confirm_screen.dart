import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/button_first_name.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/matching/presentation/widgets/counterpart_call_launcher.dart';
import 'package:dony/features/ratings/bloc/delivery_rating_cubit.dart';
import 'package:dony/features/ratings/presentation/open_rating.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_bottom_sheet.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/presentation/photo_dropped_warning.dart';
import 'package:dony/features/tracking/presentation/tracking_labels.dart';
import 'package:dony/features/tracking/presentation/widgets/delivery_departure_gate.dart';
import 'package:dony/features/tracking/presentation/widgets/pickup_code_request_panel.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

// Icônes uniquement : le libellé se calcule via trackingStepLabel.
const _etapeIcons = <String, (String?, String?)>{
  'DEPART': (null, 'plane-takeoff'),
  'TRANSIT': ('arrow-left-right', null),
  'ARRIVEE': (null, 'plane-landing'),
};

class ScanConfirmScreen extends StatefulWidget {
  const ScanConfirmScreen({
    super.key,
    required this.bidId,
    required this.etape,
    required this.packageLabel,
    this.photoPath,
    this.gpsLat,
    this.gpsLon,
    this.gpsLabel,
    this.scanMethod,
    this.deliveryWindow,
    this.senderName,
    this.senderPhoneAvailable = false,
    this.cashToCollect,
  });

  final String bidId;
  final String etape;
  final String packageLabel;
  final String? photoPath;
  final double? gpsLat;
  final double? gpsLon;
  final String? gpsLabel;

  /// Provenance envoyée au back ; `null` : rien n'est envoyé.
  final ScanMethod? scanMethod;

  /// Départ du trajet (ARRIVEE) : le bouton reste désactivé tant qu'il n'est
  /// pas atteint (422 `trip-not-departed`, FLUTTER-CB). `null` : inconnu, le
  /// serveur tranche.
  final DeliveryWindow? deliveryWindow;

  /// Expéditeur du colis (ARRIVEE) : sous le champ du code, « Le destinataire
  /// n'a pas le code ? » et le lien « Appeler {prénom} ».
  final String? senderName;

  /// Le numéro de l'expéditeur est communicable (`senderPhoneAvailable` du
  /// colis, fenêtre de contact et réglage « Masquer mon numéro » compris).
  /// Faux ou inconnu (colis identifié sans fiche) : ni question ni lien.
  final bool senderPhoneAvailable;

  /// Commande en ligne payée en espèces à la livraison (ARRIVEE) : montant
  /// formaté à encaisser, le brut frais compris (`shoppingCashToCollectLabel`).
  /// Encart au-dessus du code et case « J'ai reçu … en espèces » : la
  /// validation attend la case. Rien n'est envoyé au back. `null` (colis
  /// ordinaire, colis identifié sans fiche) : écran inchangé, la livraison
  /// n'est jamais bloquée.
  final String? cashToCollect;

  @override
  State<ScanConfirmScreen> createState() => _ScanConfirmScreenState();
}

class _ScanConfirmScreenState extends State<ScanConfirmScreen> {
  final TextEditingController _codeCtrl = TextEditingController();

  /// Case « J'ai reçu … en espèces » : locale seulement, jamais envoyée.
  final ValueNotifier<bool> _cashReceived = ValueNotifier(false);

  bool get _isArrivee => widget.etape == 'ARRIVEE';

  /// Espèces à encaisser avant de remettre le colis.
  String? get _cashToCollect => _isArrivee ? widget.cashToCollect : null;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _cashReceived.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final photo = widget.photoPath != null ? XFile(widget.photoPath!) : null;
    if (_isArrivee) {
      if (_cashToCollect != null && !_cashReceived.value) return;
      final code = _codeCtrl.text.trim();
      // Le bouton ne réagissait pas à un code incomplet, sans un mot : le
      // voyageur concluait que le code ne marchait pas (FLUTTER-BA).
      if (code.length != 6) {
        DonySnackbar.show(
          context,
          message: context.l10n.scanConfirmCodeIncomplete,
        );
        return;
      }
      context.read<TrackingBloc>().add(
        ConfirmDeliveryRequested(
          bidId: widget.bidId,
          code: code,
          photo: photo,
          scanMethod: widget.scanMethod,
          gpsLat: widget.gpsLat,
          gpsLon: widget.gpsLon,
          gpsLabel: widget.gpsLabel,
        ),
      );
    } else {
      context.read<TrackingBloc>().add(
        QrScanSubmitRequested(
          bidId: widget.bidId,
          eventType: widget.etape,
          photo: photo,
          gpsLat: widget.gpsLat,
          gpsLon: widget.gpsLon,
          gpsLabel: widget.gpsLabel,
          scanMethod: widget.scanMethod,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final etapeIcons = _etapeIcons[widget.etape];
    final etapeLabel = trackingStepLabel(l, widget.etape);
    final locationLabel = _displayLocationLabel(l);

    return BlocConsumer<TrackingBloc, TrackingState>(
      listener: (context, state) {
        if (state is QrScanSuccess) {
          if (state.photoDropped) warnTrackingPhotoDropped(context);
          _showSuccess(context, state.event.stepLabel(l));
        } else if (state is QrScanQueued) {
          _showQueued(context);
        } else if (state is DeliveryConfirmSuccess) {
          if (state.photoDropped) warnTrackingPhotoDropped(context);
          _navigateToDeliverySuccess(
            context,
            state.event.stepLabel(l),
            finalBidId: state.event.bidId,
          );
        }
      },
      builder: (context, state) {
        final isSubmitting =
            state is QrScanSubmitting || state is DeliveryConfirmLoading;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            actions: const [DonyFeedbackButton()],
            leading: const DonyAppBarBackButton(),
            backgroundColor: cs.surface,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
            title: Text(l.scanConfirmReadingLabel, style: tt.headlineLarge),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: cs.outline),
            ),
          ),
          // Le bouton principal est épinglé hors du défilement : avec le clavier
          // numérique ouvert, il restait sous la fiche du colis, hors d'écran
          // (FLUTTER-BN, BF). Le Scaffold ne remonte pas cette barre avec le
          // clavier : on la décale de sa hauteur.
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.sm,
                DonySpacing.lg,
                DonySpacing.base + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bouton principal, verrouillé avant le départ du trajet
                  // pour une remise (ARRIVEE).
                  DeliveryDepartureGate(
                    window: _isArrivee ? widget.deliveryWindow : null,
                    builder: (context, lockedHint) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Espèces à la livraison : la case « J'ai reçu… »
                        // d'abord, en plus des conditions habituelles. Le
                        // bouton éteint le dit dessous : clavier ouvert, la
                        // case est hors écran, pas cette barre (FLUTTER-BA :
                        // jamais un bouton qui ne réagit pas sans un mot).
                        ValueListenableBuilder<bool>(
                          valueListenable: _cashReceived,
                          builder: (context, cashReceived, _) {
                            final cash = _cashToCollect;
                            final awaitsCash = cash != null && !cashReceived;
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                DonyButton(
                                  key: const Key('scan-confirm-submit'),
                                  label: _isArrivee
                                      ? l.scanConfirmDeliveryButton
                                      : l.scanValidateReadingButton,
                                  iconAsset: _isArrivee
                                      ? 'badge-check'
                                      : 'check',
                                  onPressed:
                                      isSubmitting ||
                                          lockedHint != null ||
                                          awaitsCash
                                      ? null
                                      : () => _submit(context),
                                  isLoading: isSubmitting,
                                ),
                                if (awaitsCash && lockedHint == null) ...[
                                  const SizedBox(height: DonySpacing.xs),
                                  DonyReplayMask(
                                    child: Text(
                                      l.shoppingCashCollectHint(cash),
                                      key: const Key('scan-confirm-cash-hint'),
                                      textAlign: TextAlign.center,
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                        if (lockedHint != null) ...[
                          const SizedBox(height: DonySpacing.xs),
                          DeliveryLockedHint(lockedHint),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: DonySpacing.sm),

                  // Reprendre photo
                  if (widget.photoPath != null)
                    TextButton.icon(
                      onPressed: isSubmitting ? null : () => context.pop(),
                      icon: DonyIcon(
                        'refresh-cw',
                        size: 16,
                        color: cs.onSurfaceVariant,
                      ),
                      label: Text(l.scanRetakePhotoButton),
                      style: TextButton.styleFrom(
                        foregroundColor: cs.onSurfaceVariant,
                      ),
                    ),

                  // Message d'erreur
                  if (state is QrScanError ||
                      state is DeliveryConfirmError) ...[
                    const SizedBox(height: DonySpacing.md),
                    Text(
                      state is QrScanError
                          ? ErrorPresenter.resolve(
                              state.error,
                              l10n: context.l10n,
                            ).message
                          : ErrorPresenter.resolve(
                              (state as DeliveryConfirmError).error,
                              l10n: context.l10n,
                            ).message,
                      style: tt.bodySmall?.copyWith(
                        color: cs.error,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  // Code bloqué ou expiré (FLUTTER-G2) : seul l'expéditeur
                  // peut en générer un nouveau, le voyageur le lui demande
                  // d'ici au lieu de quitter l'écran pour le joindre.
                  if (state is DeliveryConfirmError &&
                      needsPickupCodeRequest(state.error.code)) ...[
                    const SizedBox(height: DonySpacing.sm),
                    PickupCodeRequestPanel(
                      key: const Key('scan-confirm-code-request'),
                      bidId: widget.bidId,
                      source: 'scan_confirm',
                    ),
                  ],
                ],
              ),
            ),
          ),
          body: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.lg,
              DonySpacing.xl,
              DonySpacing.lg,
              DonySpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Chip étape
                if (etapeIcons != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      avatar: switch (etapeIcons.$2) {
                        'plane-takeoff' => const DonyEmoji.planeTakeoff(
                          size: 14,
                        ),
                        'plane-landing' => const DonyEmoji.planeLanding(
                          size: 14,
                        ),
                        _ => DonyIcon(
                          etapeIcons.$1!,
                          size: 14,
                          color: cs.primary,
                        ),
                      },
                      label: Text(l.scanStepRecorded(widget.etape)),
                      labelStyle: tt.labelSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      backgroundColor: cs.primaryContainer,
                      side: BorderSide.none,
                    ),
                  ),

                const SizedBox(height: DonySpacing.base),

                // Carte recap
                DonyCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Miniature photo
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(DonyRadius.card),
                        ),
                        child: widget.photoPath != null
                            ? Image.file(
                                File(widget.photoPath!),
                                height: 100,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _PhotoPlaceholder(),
                              )
                            : _PhotoPlaceholder(),
                      ),
                      // Lignes méta
                      Padding(
                        padding: const EdgeInsets.all(DonySpacing.base),
                        child: Column(
                          children: [
                            _MetaRow(
                              label: l.scanConfirmParcelLabel,
                              value: widget.packageLabel,
                            ),
                            const Divider(height: DonySpacing.base),
                            _MetaRow(
                              label: l.scanConfirmStepLabel,
                              value: etapeLabel,
                            ),
                            if (locationLabel != null) ...[
                              const SizedBox(height: DonySpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: DonySpacing.sm,
                                  vertical: DonySpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    DonyRadius.sm,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    DonyIcon(
                                      'map-pin',
                                      color: cs.primary,
                                      size: 13,
                                    ),
                                    const SizedBox(width: DonySpacing.xs),
                                    // Adresse du géocodage inverse, de longueur
                                    // imprévisible : sans Flexible elle débordait
                                    // la pastille en 360 dp (Sentry FLUTTER-3W).
                                    Flexible(
                                      child: Text(
                                        locationLabel,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: tt.labelSmall?.copyWith(
                                          color: cs.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: DonySpacing.lg),

                // Champ code pour ARRIVEE. Avertissement orange (rappels à
                // chaque étape, spec §6.3) : aucune remise sans le code, et
                // le numéro de suivi DON-… n'en est pas un.
                if (_cashToCollect case final amount?) ...[
                  _CashToCollect(
                    amount: amount,
                    received: _cashReceived,
                    enabled: !isSubmitting,
                  ),
                  const SizedBox(height: DonySpacing.md),
                ],
                if (_isArrivee) ...[
                  Container(
                    key: const Key('scan-confirm-no-code-warning'),
                    padding: const EdgeInsets.all(DonySpacing.md),
                    decoration: BoxDecoration(
                      color: cs.warningLight,
                      borderRadius: BorderRadius.circular(DonyRadius.md),
                      border: Border.all(
                        color: cs.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DonyIcon('triangle-alert', color: cs.warning, size: 18),
                        const SizedBox(width: DonySpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.scanConfirmNoCodeTitle,
                                style: tt.titleSmall?.copyWith(
                                  color: cs.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l.scanConfirmConfirmationCodeHint,
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurface,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DonySpacing.md),
                  DonyReplayMask(
                    child: TextField(
                      controller: _codeCtrl,
                      enabled: !isSubmitting,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      // Chiffres seuls : un code collé avec une espace (« 123 456 »)
                      // était tronqué à 6 caractères puis refusé par le serveur.
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      autofillHints: const [AutofillHints.oneTimeCode],
                      textAlign: TextAlign.center,
                      style: tt.displayMedium?.copyWith(letterSpacing: 10),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '------',
                        hintStyle: tt.displayMedium?.copyWith(
                          color: cs.outlineVariant,
                          letterSpacing: 10,
                        ),
                        filled: true,
                        fillColor: cs.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(DonyRadius.field),
                          borderSide: BorderSide(color: cs.outline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(DonyRadius.field),
                          borderSide: BorderSide(color: cs.primary, width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: DonySpacing.base,
                        ),
                      ),
                    ),
                  ),
                  if (widget.senderPhoneAvailable) ...[
                    const SizedBox(height: DonySpacing.md),
                    _CallSenderLink(
                      bidId: widget.bidId,
                      senderName: widget.senderName,
                    ),
                  ],
                  const SizedBox(height: DonySpacing.xl),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String? _displayLocationLabel(AppLocalizations l) {
    final label = widget.gpsLabel?.trim();
    if (label != null && label.isNotEmpty) return label;
    if (widget.gpsLat != null && widget.gpsLon != null) {
      return l.scanGpsLocationSaved;
    }
    return null;
  }

  void _showSuccess(BuildContext context, String label) {
    final l = context.l10n;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DonyRadius.card),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DonyMascotteAnimated(
              type: DonyMascotteType.colisScanne,
              size: DonyMascotteSize.lg,
            ),
            const SizedBox(height: DonySpacing.base),
            Text(
              l.scanRecordedTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                ctx.pop();
                leaveScanFlow(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
              child: Text(l.commonDone),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToDeliverySuccess(
    BuildContext context,
    String label, {
    required String finalBidId,
  }) {
    final l = context.l10n;
    final ratingCubit = context.read<DeliveryRatingCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocBuilder<DeliveryRatingCubit, DeliveryRatingState>(
          bloc: ratingCubit,
          buildWhen: (a, b) => a.busy != b.busy,
          builder: (_, ratingState) => DonySuccessScreen(
            ctaLoading: ratingState.busy,
            mascotteType: DonyMascotteType.colisLivre,
            title: l.scanParcelDeliveredTitle,
            subtitle: label,
            ctaLabel: l.scanTerminateButton,
            ctaVariant: DonyButtonVariant.success,
            onCta: () async {
              // Notation réservée au voyageur titulaire de l'annonce : un
              // porteur de société ou un magasinier termine sans noter (le
              // titulaire reçoit la demande d'avis par push).
              final router = GoRouter.of(context);
              // Appui reçu pendant la lecture : ignoré (`null`).
              final target = await ratingCubit.targetFor(
                bidId: finalBidId,
                userId: context.read<AuthBloc>().state.currentUserId,
              );
              if (target == null || !context.mounted) return;
              switch (target) {
                case DeliveryRatingTarget.queue:
                  await router.push<void>(
                    ratingQueueLocation(focusBidId: finalBidId, source: 'scan'),
                  );
                case DeliveryRatingTarget.legacy:
                  await RatingBottomSheet.show(
                    context,
                    bidId: finalBidId,
                    isTravelerRating: true,
                  );
                case DeliveryRatingTarget.none:
                  break;
              }
              if (!context.mounted) return;
              context.read<AuthBloc>().add(const AuthProfileRefreshRequested());
              leaveScanFlow(context);
            },
            analyticsContext: 'delivery_confirmed',
            modalMoment: VideoModalMoment.action(
              VideoModalTrigger.deliveryConfirmed,
            ),
          ),
        ),
      ),
    );
  }

  void _showQueued(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DonyRadius.card),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(DonySpacing.base),
              decoration: BoxDecoration(
                color: cs.warning.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: DonyIcon('wifi-off', color: cs.warning, size: 40),
            ),
            const SizedBox(height: DonySpacing.base),
            Text(
              l.scanQueuedTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              l.scanConfirmQueuedNoConnectionBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                ctx.pop();
                leaveScanFlow(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: cs.warning,
                // Encre sombre fixe : l'ambre reste clair dans les deux
                // thèmes (7,15:1 en clair, 8,63:1 en sombre).
                foregroundColor: DonyColors.ink800,
              ),
              child: Text(l.scanUnderstoodButton),
            ),
          ),
        ],
      ),
    );
  }
}

/// Espèces à la livraison : « Encaissez {montant} avant de remettre le
/// colis », l'ordre des gestes (l'argent, puis le code), puis la case
/// « J'ai reçu {montant} en espèces » qui libère la validation. Montant
/// masqué du replay ; la case reste sur le téléphone.
class _CashToCollect extends StatelessWidget {
  const _CashToCollect({
    required this.amount,
    required this.received,
    required this.enabled,
  });

  final String amount;
  final ValueNotifier<bool> received;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DonyReplayMask(
      child: Container(
        key: const Key('scan-confirm-cash-collect'),
        padding: const EdgeInsets.all(DonySpacing.md),
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(DonyRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DonyIcon('banknote', color: cs.primary, size: 18),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.shoppingCashCollectTitle(amount),
                        style: tt.titleSmall?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.shoppingCashCollectBody,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurface,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: DonySpacing.xs),
            ValueListenableBuilder<bool>(
              valueListenable: received,
              builder: (context, value, _) => DonyCheckbox(
                key: const Key('scan-confirm-cash-check'),
                label: l.shoppingCashCollectCheck(amount),
                value: value,
                enabled: enabled,
                onChanged: (v) => received.value = v ?? false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Le destinataire n'a pas le code ? » puis le lien « Appeler {prénom} » :
/// seul recours quand le destinataire n'a pas son code, l'écran n'offre aucun
/// contournement. Le numéro de l'expéditeur est demandé au serveur au geste
/// ([CounterpartCallLauncher]). Lien icône + texte sur une seule ligne, prénom
/// coupé avant le libellé ([buttonFirstName]).
class _CallSenderLink extends StatelessWidget {
  const _CallSenderLink({required this.bidId, required this.senderName});

  final String bidId;
  final String? senderName;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final name = buttonFirstName(senderName);
    final label = name.isEmpty ? l.parcelCallSender : l.parcelCallPerson(name);
    return Column(
      children: [
        Text(
          l.scanConfirmNoCodeQuestion,
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        CounterpartCallLauncher(
          bidId: bidId,
          source: 'scan_confirm',
          builder: (context, onPressed, isLoading) => TextButton.icon(
            key: const Key('scan-confirm-call-sender'),
            onPressed: onPressed,
            icon: isLoading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: cs.primary,
                    ),
                  )
                : DonyIcon('phone', size: 16, color: cs.primary),
            label: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
            style: TextButton.styleFrom(
              foregroundColor: cs.primary,
              textStyle: tt.labelLarge,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 100,
      color: cs.surfaceContainerHighest,
      child: Center(
        child: DonyIcon('camera', color: cs.onSurfaceVariant, size: 32),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text(label, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(width: DonySpacing.sm),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Fin d'un scan : retour à l'écran qui l'a lancé (détail du colis, mode
/// Valider d'un trajet), en refermant les étapes du flux. Avant, un
/// `go('/tracking')` vidait la pile et le voyageur ne pouvait plus revenir
/// au colis (FLUTTER-9N). Lancé depuis l'onglet Suivi, ou ouvert sans
/// rien dessous (lien), on retombe sur l'onglet comme avant.
@visibleForTesting
void leaveScanFlow(BuildContext context) {
  final router = GoRouter.of(context);
  var landed = false;
  Navigator.of(context, rootNavigator: true).popUntil((route) {
    final name = route.settings.name;
    // Sans nom : feuilles, dialogues et écran de succès du flux.
    final inFlow = name == null || name.startsWith('/tracking/scan');
    if (!inFlow) landed = true;
    return !inFlow || route.isFirst;
  });
  if (!landed) router.go('/tracking');
}
