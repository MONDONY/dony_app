import 'dart:async';
import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/content_categories/presentation/content_category_selector.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_form_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_share_sheet.dart';
import 'package:dony/features/external_parcels/presentation/widgets/phone_with_dial_code_field.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/_shared_widgets.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

/// Formulaire plein écran « Nouveau colis » : le voyageur enregistre un colis
/// hors Yadony sur son trajet ([announcementId]). Photo, poids, nature,
/// expéditeur et destinataire sont obligatoires ; aucun prix.
///
/// Lit [ExternalParcelFormCubit] depuis le provider ambiant. Après
/// l'enregistrement, la feuille « Prévenir l'expéditeur » s'ouvre
/// ([openExternalParcelShare]) ; à sa fermeture, l'écran se ferme sur
/// `pop(true)` : le trajet se relit.
/// Les contrôleurs de texte vivent ici et sont libérés par `dispose`.
class ExternalParcelFormScreen extends StatefulWidget {
  const ExternalParcelFormScreen({
    super.key,
    required this.announcementId,
    this.categoryRepository,
    this.shareOpener,
  });

  final String announcementId;

  /// Ouvre la feuille de partage du colis enregistré ; [openExternalParcelShare]
  /// par défaut (remplacé en test).
  final Future<void> Function(BuildContext context, ExternalParcel parcel)?
  shareOpener;

  /// Catalogue des natures de colis ; celui de l'application par défaut.
  final IContentCategoryRepository? categoryRepository;

  @override
  State<ExternalParcelFormScreen> createState() =>
      _ExternalParcelFormScreenState();
}

class _ExternalParcelFormScreenState extends State<ExternalParcelFormScreen> {
  final _weight = TextEditingController();
  final _senderName = TextEditingController();
  final _senderPhone = TextEditingController();
  final _recipientName = TextEditingController();
  final _recipientPhone = TextEditingController();

  /// Un repère par champ, pour défiler jusqu'au premier en erreur.
  final _fieldKeys = {
    for (final f in ExternalParcelField.values) f: GlobalKey(),
  };

  @override
  void dispose() {
    _weight.dispose();
    _senderName.dispose();
    _senderPhone.dispose();
    _recipientName.dispose();
    _recipientPhone.dispose();
    super.dispose();
  }

  /// Colis enregistré : propose de prévenir l'expéditeur, puis ferme l'écran
  /// sur `true` (le trajet se relit), que la feuille soit utilisée ou non.
  Future<void> _afterCreated(
    BuildContext context,
    ExternalParcel created,
  ) async {
    try {
      final opener = widget.shareOpener;
      if (opener != null) {
        await opener(context, created);
      } else {
        await openExternalParcelShare(context, created, arrival: false);
      }
    } catch (error, stack) {
      // Signalée, pas avalée : le colis est enregistré, l'écran se ferme quand
      // même (`finally`).
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'external_parcels',
          context: ErrorDescription('while opening the share sheet'),
        ),
      );
    } finally {
      if (context.mounted) context.pop(true);
    }
  }

  /// Quitter l'écran (flèche de l'app bar ou retour système). Bloqué pendant
  /// l'envoi : le colis est en train d'être enregistré. Une saisie entamée
  /// passe par le dialogue de sortie de l'app (rien n'est gardé en brouillon).
  Future<void> _requestExit(BuildContext context) async {
    final state = context.read<ExternalParcelFormCubit>().state;
    if (state.submitting) return;
    if (state.hasInput && state.created == null) {
      final leave = await DonyDialog.confirmDiscard(context);
      if (leave != true || !context.mounted) return;
    }
    context.pop();
  }

  void _scrollToFirstError(Map<ExternalParcelField, String> errors) {
    for (final field in ExternalParcelField.values) {
      if (!errors.containsKey(field)) continue;
      final target = _fieldKeys[field]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ExternalParcelFormCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<ExternalParcelFormCubit, ExternalParcelFormState>(
          listenWhen: (a, b) => a.created == null && b.created != null,
          listener: (context, state) => _afterCreated(context, state.created!),
        ),
        BlocListener<ExternalParcelFormCubit, ExternalParcelFormState>(
          listenWhen: (a, b) =>
              a.errorVersion != b.errorVersion && b.fieldErrors.isNotEmpty,
          listener: (context, state) => _scrollToFirstError(state.fieldErrors),
        ),
      ],
      child: BlocBuilder<ExternalParcelFormCubit, ExternalParcelFormState>(
        buildWhen: (a, b) =>
            a.submitting != b.submitting ||
            a.hasInput != b.hasInput ||
            (a.created == null) != (b.created == null),
        builder: (context, guard) => PopScope(
          // Retour système et geste iOS interceptés tant que l'envoi court ou
          // qu'une saisie serait perdue ; l'écran se ferme seul après
          // l'enregistrement (`pop(true)`), que la garde ne retient pas.
          canPop:
              !guard.submitting && !(guard.hasInput && guard.created == null),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_requestExit(context));
          },
          child: _scaffold(context, l, cubit),
        ),
      ),
    );
  }

  Widget _scaffold(
    BuildContext context,
    AppLocalizations l,
    ExternalParcelFormCubit cubit,
  ) {
    return DonyPageScaffold(
      onBack: () => unawaited(_requestExit(context)),
      title: l.externalParcelFormTitle,
      padding: EdgeInsets.fromLTRB(
        DonyLayout.hPadding(context),
        DonySpacing.base,
        DonyLayout.hPadding(context),
        DonySpacing.lg,
      ),
      stickyBottom: _SubmitBar(onSubmit: cubit.submit),
      body: BlocBuilder<ExternalParcelFormCubit, ExternalParcelFormState>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section(
              label: l.externalParcelFormPhotoSection,
              child: KeyedSubtree(
                key: _fieldKeys[ExternalParcelField.photo],
                child: _PhotoBlock(
                  photo: state.photo,
                  errorText: _photoError(
                    l,
                    state.fieldErrors[ExternalParcelField.photo],
                  ),
                  onTap: () => _chooseSource(context),
                ),
              ),
            ),
            const SizedBox(height: DonySpacing.lg),
            _section(
              label: l.externalParcelFormParcelSection,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KeyedSubtree(
                    key: _fieldKeys[ExternalParcelField.weight],
                    child: _weightField(context, state),
                  ),
                  const SizedBox(height: DonySpacing.base),
                  KeyedSubtree(
                    key: _fieldKeys[ExternalParcelField.category],
                    child: _categoryField(context, state),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DonySpacing.lg),
            _section(
              label: l.externalParcelFormSenderSection,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KeyedSubtree(
                    key: _fieldKeys[ExternalParcelField.senderName],
                    child: DonyTextField(
                      key: const Key('external-parcel-sender-name'),
                      controller: _senderName,
                      label: l.externalParcelFormSenderNameLabel,
                      requiredLabel: true,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(80)],
                      errorText: _nameError(
                        l,
                        state.fieldErrors[ExternalParcelField.senderName],
                      ),
                      onChanged: cubit.senderNameChanged,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.base),
                  KeyedSubtree(
                    key: _fieldKeys[ExternalParcelField.senderPhone],
                    child: PhoneWithDialCodeField(
                      keyPrefix: 'external-parcel-sender-phone',
                      controller: _senderPhone,
                      country: state.senderCountry,
                      label: l.externalParcelFormSenderPhoneLabel,
                      textInputAction: TextInputAction.next,
                      errorText: _phoneError(
                        l,
                        state.fieldErrors[ExternalParcelField.senderPhone],
                      ),
                      onCountrySelected: cubit.senderCountrySelected,
                      onChanged: (v) => cubit.senderPhoneChanged(
                        state.senderCountry.dialCode,
                        v,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DonySpacing.lg),
            _section(
              label: l.externalParcelFormRecipientSection,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KeyedSubtree(
                    key: _fieldKeys[ExternalParcelField.recipientName],
                    child: DonyTextField(
                      key: const Key('external-parcel-recipient-name'),
                      controller: _recipientName,
                      label: l.externalParcelFormRecipientNameLabel,
                      requiredLabel: true,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(80)],
                      errorText: _nameError(
                        l,
                        state.fieldErrors[ExternalParcelField.recipientName],
                      ),
                      onChanged: cubit.recipientNameChanged,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.base),
                  KeyedSubtree(
                    key: _fieldKeys[ExternalParcelField.recipientPhone],
                    child: PhoneWithDialCodeField(
                      keyPrefix: 'external-parcel-recipient-phone',
                      controller: _recipientPhone,
                      country: state.recipientCountry,
                      label: l.externalParcelFormRecipientPhoneLabel,
                      textInputAction: TextInputAction.done,
                      errorText: _phoneError(
                        l,
                        state.fieldErrors[ExternalParcelField.recipientPhone],
                      ),
                      onCountrySelected: cubit.recipientCountrySelected,
                      onChanged: (v) => cubit.recipientPhoneChanged(
                        state.recipientCountry.dialCode,
                        v,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({required String label, required Widget child}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CaSectionLabel(label: label, isRequired: true),
      const SizedBox(height: DonySpacing.sm),
      CaSectionCard(
        child: Padding(
          padding: const EdgeInsets.all(DonySpacing.base),
          child: child,
        ),
      ),
    ],
  );

  Widget _weightField(BuildContext context, ExternalParcelFormState state) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final error = state.fieldErrors[ExternalParcelField.weight];
    final remaining = state.remainingKg;
    final remainingText = remaining == null
        ? null
        : l.externalParcelFormWeightRemaining(formatWeightKg(l, remaining));
    // Place restante : message du champ quand le serveur vient de refuser le
    // poids, simple indication ensuite (le champ est corrigé, pas encore
    // renvoyé).
    final errorText = error == ExternalParcelFieldError.exceedsCapacity
        ? (remainingText ?? l.externalParcelFormWeightExceeds)
        : switch (error) {
            ExternalParcelFieldError.required =>
              l.externalParcelFormWeightRequired,
            null => null,
            _ => l.externalParcelFormWeightInvalid,
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DonyTextField(
          key: const Key('external-parcel-weight'),
          controller: _weight,
          label: l.externalParcelFormWeightLabel,
          hint: l.externalParcelFormWeightHint,
          requiredLabel: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: [_WeightFormatter()],
          errorText: errorText,
          errorMaxLines: 2,
          onChanged: context.read<ExternalParcelFormCubit>().weightChanged,
        ),
        if (errorText == null && remainingText != null)
          Padding(
            padding: const EdgeInsets.only(
              top: DonySpacing.xs,
              left: DonySpacing.base,
            ),
            child: Text(
              remainingText,
              key: const Key('external-parcel-remaining'),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
      ],
    );
  }

  Widget _categoryField(BuildContext context, ExternalParcelFormState state) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final error = state.fieldErrors[ExternalParcelField.category];
    final category = state.category;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildRequiredLabel(
              context,
              l.externalParcelFormCategoryLabel,
              isRequired: true,
              style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
            ) ??
            const SizedBox.shrink(),
        const SizedBox(height: DonySpacing.sm),
        ContentCategorySelector(
          repository:
              widget.categoryRepository ?? getIt<IContentCategoryRepository>(),
          keyPrefix: 'external-parcel-category',
          singleSelection: true,
          maxLength: kExternalParcelMaxCategoryLength,
          hint: l.externalParcelFormCategoryHint,
          selected: category == null ? const [] : [category],
          onChanged: (sel) => context
              .read<ExternalParcelFormCubit>()
              .categoryChanged(sel.isEmpty ? null : sel.last),
        ),
        DonyFieldError(
          message: switch (error) {
            null => null,
            ExternalParcelFieldError.required =>
              l.externalParcelFormCategoryRequired,
            _ => l.externalParcelFormCategoryInvalid,
          },
          textKey: const Key('external-parcel-category-error'),
        ),
      ],
    );
  }

  String? _photoError(AppLocalizations l, String? reason) => switch (reason) {
    null => null,
    ExternalParcelFieldError.required => l.externalParcelFormPhotoRequired,
    ExternalParcelFieldError.tooLarge => l.externalParcelFormPhotoTooLarge,
    ExternalParcelFieldError.uploadFailed =>
      l.externalParcelFormPhotoUploadFailed,
    ExternalParcelFieldError.uploading =>
      l.externalParcelFormPhotoUploadingWait,
    _ => l.externalParcelFormPhotoInvalid,
  };

  String? _nameError(AppLocalizations l, String? reason) =>
      reason == null ? null : l.externalParcelFormNameRequired;

  String? _phoneError(AppLocalizations l, String? reason) => switch (reason) {
    null => null,
    ExternalParcelFieldError.required => l.externalParcelFormPhoneRequired,
    _ => l.externalParcelFormPhoneInvalid,
  };

  /// Feuille de choix de la source : appareil photo ou galerie. Des lignes
  /// simples, sans bouton : rien à fixer en bas.
  void _chooseSource(BuildContext context) {
    final cubit = context.read<ExternalParcelFormCubit>();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    DonyBottomSheet.show<void>(
      context,
      title: l.externalParcelFormPhotoSection,
      child: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('external-parcel-photo-camera'),
              leading: Icon(Icons.photo_camera_rounded, color: cs.primary),
              title: Text(l.externalParcelFormTakePhoto),
              onTap: () {
                Navigator.of(sheetContext).pop();
                cubit.pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              key: const Key('external-parcel-photo-gallery'),
              leading: Icon(Icons.photo_library_rounded, color: cs.primary),
              title: Text(l.externalParcelFormPickPhoto),
              onTap: () {
                Navigator.of(sheetContext).pop();
                cubit.pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Barre fixée en bas : l'échec global éventuel (trajet non éligible, limite,
/// fonction éteinte, réseau) puis « Enregistrer le colis ».
class _SubmitBar extends StatelessWidget {
  const _SubmitBar({required this.onSubmit});

  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<ExternalParcelFormCubit, ExternalParcelFormState>(
      buildWhen: (a, b) => a.error != b.error || a.submitting != b.submitting,
      builder: (context, state) {
        final error = state.error;
        final presentation = error == null
            ? null
            : ErrorPresenter.resolve(error, l10n: l);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (presentation != null) ...[
              DonyStatusBanner(
                key: const Key('external-parcel-error-banner'),
                type: _bannerType(presentation.severity),
                title: presentation.title,
                message: presentation.message,
              ),
              const SizedBox(height: DonySpacing.md),
            ],
            DonyButton(
              key: const Key('external-parcel-submit'),
              label: l.externalParcelFormSubmit,
              isLoading: state.submitting,
              onPressed: state.submitting ? null : onSubmit,
            ),
          ],
        );
      },
    );
  }

  static DonyStatusBannerType _bannerType(ErrorSeverity severity) =>
      switch (severity) {
        ErrorSeverity.info => DonyStatusBannerType.info,
        ErrorSeverity.warning => DonyStatusBannerType.warning,
        ErrorSeverity.error ||
        ErrorSeverity.critical => DonyStatusBannerType.error,
      };
}

/// Photo du colis : case vide à toucher, ou aperçu avec « Changer la photo ».
class _PhotoBlock extends StatelessWidget {
  const _PhotoBlock({
    required this.photo,
    required this.errorText,
    required this.onTap,
  });

  final ExternalParcelPhoto? photo;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final current = photo;
    final borderColor = errorText != null ? cs.error : cs.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (current == null)
          Semantics(
            button: true,
            container: true,
            excludeSemantics: true,
            label: l.externalParcelFormPhotoAdd,
            child: GestureDetector(
              key: const Key('external-parcel-add-photo'),
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: DonySpacing.lg),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.md),
                  border: Border.all(color: borderColor, width: 2),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.add_a_photo_rounded,
                      color: cs.primary,
                      size: 30,
                    ),
                    const SizedBox(height: DonySpacing.xs),
                    Text(
                      l.externalParcelFormPhotoAdd,
                      textAlign: TextAlign.center,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DonySpacing.base,
                      ),
                      child: Text(
                        l.externalParcelFormPhotoAddHint,
                        textAlign: TextAlign.center,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          _Preview(photo: current),
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            key: const Key('external-parcel-change-photo'),
            label: l.externalParcelFormPhotoChange,
            variant: DonyButtonVariant.secondary,
            iconAsset: 'image-plus',
            onPressed: current.uploading ? null : onTap,
          ),
        ],
        DonyFieldError(
          message: errorText,
          textKey: const Key('external-parcel-photo-error'),
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.photo});

  final ExternalParcelPhoto photo;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(DonyRadius.md),
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(photo.path),
              key: const Key('external-parcel-photo-preview'),
              fit: BoxFit.cover,
              cacheWidth: 1200,
              errorBuilder: (_, _, _) => ColoredBox(
                color: cs.surfaceContainerHighest,
                child: Center(
                  child: DonyIcon(
                    'image',
                    size: 32,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            if (photo.uploading)
              ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DonySpacing.base),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: DonySpacing.sm),
                        Text(
                          l.externalParcelFormPhotoUploading,
                          textAlign: TextAlign.center,
                          style: tt.bodyMedium?.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Poids en cours de frappe : quatre chiffres au plus, deux décimales au
/// plus, virgule ou point (le serveur refuse davantage).
class _WeightFormatter extends TextInputFormatter {
  static final _allowed = RegExp(r'^\d{0,4}([.,]\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _allowed.hasMatch(newValue.text) ? newValue : oldValue;
}
