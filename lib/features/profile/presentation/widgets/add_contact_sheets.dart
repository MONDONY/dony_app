import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/phone_code_channel.dart';
import 'package:dony/features/auth/presentation/screens/phone_auth_screen.dart'
    show phoneNotOnWhatsAppCode;
import 'package:dony/features/auth/presentation/widgets/dial_code_picker.dart';
import 'package:dony/features/auth/presentation/widgets/no_whatsapp_button.dart';
import 'package:dony/features/auth/presentation/widgets/otp_code_field.dart';
import 'package:dony/features/auth/presentation/widgets/paste_code_button.dart';
import 'package:dony/features/support/data/support_models.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:dony/l10n/rich_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constante interne : étape de la sheet (saisie → OTP)
// ─────────────────────────────────────────────────────────────────────────────

enum _ContactStep { input, otp }

/// Pourquoi l'app propose d'enregistrer le numéro sans le vérifier.
enum _DeclareReason { smsBlocked, noWhatsApp }

/// Vrai dès qu'un `declare` a répondu 404 ou 405 : le back déployé n'a pas
/// encore la route (il renvoie déjà `country-blocked`, mais pas `declare`).
/// L'offre est alors masquée pour toute la session et l'écran garde le
/// comportement d'avant : le refus SMS du serveur, tel quel.
bool _declareRouteMissing = false;

@visibleForTesting
void resetDeclareRouteMissing() => _declareRouteMissing = false;

/// Le back ne connaît pas la route `declare` (404, ou 405 qui n'a pas de code).
bool _isDeclareRouteMissing(AppException e) =>
    e is NotFoundException || e.code == '405';

// ─────────────────────────────────────────────────────────────────────────────
// EditPhoneScreen / EditEmailScreen — écrans plein écran, même flow OTP que les
// sheets ci-dessous. Le numéro et l'email exigent une preuve de possession
// (code reçu par SMS/email) : contrairement aux autres champs de « Modifier le
// profil », ils ne peuvent jamais être des champs de saisie libre au milieu
// d'un formulaire — d'où un écran dédié, poussé au tap sur leur ligne.
// ─────────────────────────────────────────────────────────────────────────────

class EditPhoneScreen extends StatelessWidget {
  const EditPhoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stepNotifier = ValueNotifier(_ContactStep.input);
    VoidCallback? submit;

    return Scaffold(
      appBar: DonyAppBar(title: context.l10n.contactEditPhoneTitle),
      body: Column(
        children: [
          Expanded(
            child: _AddPhoneContent(
              onSubmitReady: (fn) => submit = fn,
              stepNotifier: stepNotifier,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.sm,
                DonySpacing.lg,
                DonySpacing.base,
              ),
              child: ValueListenableBuilder<_ContactStep>(
                valueListenable: stepNotifier,
                builder: (_, step, _) => BlocBuilder<AuthBloc, AuthState>(
                  builder: (ctx, state) => DonyButton(
                    label: step == _ContactStep.input
                        ? ctx.l10n.contactSendCodeAction
                        : ctx.l10n.contactVerifyAction,
                    isLoading: state is AuthLoading,
                    onPressed: state is AuthLoading
                        ? null
                        : () => submit?.call(),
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

class EditEmailScreen extends StatelessWidget {
  const EditEmailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // L'adresse identifie le compte Firebase : elle s'ajoute, jamais ne se
    // remplace (409 `email-already-set`). Lue une fois à l'ouverture : la
    // saisie ne doit pas basculer sur cette vue au moment où l'ajout réussit.
    final existing = context.read<AuthBloc>().state.currentUser?.email?.trim();
    if (existing != null && existing.isNotEmpty) {
      return _EmailAlreadySetScreen(email: existing);
    }
    final stepNotifier = ValueNotifier(_ContactStep.input);
    VoidCallback? submit;

    return Scaffold(
      appBar: DonyAppBar(title: context.l10n.contactEditEmailTitle),
      body: Column(
        children: [
          Expanded(
            child: _AddEmailContent(
              onSubmitReady: (fn) => submit = fn,
              stepNotifier: stepNotifier,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.sm,
                DonySpacing.lg,
                DonySpacing.base,
              ),
              child: ValueListenableBuilder<_ContactStep>(
                valueListenable: stepNotifier,
                builder: (_, step, _) => BlocBuilder<AuthBloc, AuthState>(
                  builder: (ctx, state) => DonyButton(
                    label: step == _ContactStep.input
                        ? ctx.l10n.contactSendCodeAction
                        : ctx.l10n.contactVerifyAction,
                    isLoading: state is AuthLoading,
                    onPressed: state is AuthLoading
                        ? null
                        : () => submit?.call(),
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

/// Origine analytics de la demande support ouverte depuis l'écran d'une adresse
/// déjà définie ([SupportTicketDraft.origin]).
const emailChangeSupportOrigin = 'email_change';

/// Compte qui porte déjà une adresse : l'écran l'affiche et explique qu'elle ne
/// se remplace pas, au lieu d'un champ qui enverrait un code pour rien avant le
/// refus du serveur. Le changement passe par le support.
class _EmailAlreadySetScreen extends StatelessWidget {
  const _EmailAlreadySetScreen({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: DonyAppBar(title: l.contactEditEmailTitle),
      body: ListView(
        padding: const EdgeInsets.all(DonySpacing.lg),
        children: [
          Text(l.profileFieldEmailAllCaps, style: tt.labelSmall),
          const SizedBox(height: DonySpacing.xs),
          SelectableText(
            email,
            key: const Key('email-already-set-address'),
            style: tt.titleMedium,
          ),
          const SizedBox(height: DonySpacing.lg),
          DonyStatusBanner(
            key: const Key('email-already-set-banner'),
            type: DonyStatusBannerType.info,
            title: l.errorEmailAlreadySetTitle,
            message: l.errorEmailAlreadySetMessage,
            action: TextButton(
              key: const Key('email-already-set-support-cta'),
              onPressed: () => context.push(
                '/support',
                extra: SupportTicketDraft(
                  category: 'ACCOUNT',
                  subject: l.contactEmailChangeSupportSubject,
                  message: l.contactEmailChangeSupportMessage(email),
                  origin: emailChangeSupportOrigin,
                ),
              ),
              child: Text(l.supportContactCta),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AddPhoneSheet — ajouter / mettre à jour le numéro depuis le profil
// ─────────────────────────────────────────────────────────────────────────────

abstract final class AddPhoneSheet {
  static Future<void> show(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    VoidCallback? submit;
    final stepNotifier = ValueNotifier(_ContactStep.input);

    return DonyBottomSheet.show<void>(
      context,
      title: context.l10n.contactAddPhoneTitle,
      wrapper: (child) => BlocProvider.value(value: authBloc, child: child),
      stickyBottom: ValueListenableBuilder<_ContactStep>(
        valueListenable: stepNotifier,
        builder: (_, step, _) => BlocBuilder<AuthBloc, AuthState>(
          builder: (ctx, state) => DonyButton(
            label: step == _ContactStep.input
                ? ctx.l10n.contactSendCodeAction
                : ctx.l10n.contactVerifyAction,
            isLoading: state is AuthLoading,
            onPressed: state is AuthLoading ? null : () => submit?.call(),
          ),
        ),
      ),
      child: _AddPhoneContent(
        onSubmitReady: (fn) => submit = fn,
        stepNotifier: stepNotifier,
      ),
    ).whenComplete(stepNotifier.dispose);
  }
}

class _AddPhoneContent extends StatefulWidget {
  const _AddPhoneContent({
    required this.onSubmitReady,
    required this.stepNotifier,
  });

  final void Function(VoidCallback) onSubmitReady;
  final ValueNotifier<_ContactStep> stepNotifier;

  @override
  State<_AddPhoneContent> createState() => _AddPhoneContentState();
}

class _AddPhoneContentState extends State<_AddPhoneContent> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  PhoneCountry _country = kDefaultPhoneCountry;
  String _pendingPhone = '';

  /// Vrai entre l'envoi du code de vérification et sa réponse.
  bool _verifySubmitted = false;

  /// Refus « numéro déjà pris » reçu sur cet écran (code dans
  /// [phoneConflictCodes]), `null` sinon. Possédé par le [State] : seul le
  /// listener du BLoC y écrit, et il est disposé avec lui.
  final _conflict = ValueNotifier<AppException?>(null);

  /// Le code ne peut pas arriver (pas de SMS vers ce pays, ou pas de WhatsApp
  /// sur ce numéro) : le bandeau propose alors d'enregistrer le numéro sans le
  /// vérifier. Possédé par le [State], disposé avec lui.
  final _declareOffer = ValueNotifier<_DeclareReason?>(null);

  /// Canal du dernier code envoyé.
  PhoneCodeChannel _channel = PhoneCodeChannel.sms;

  /// Vrai entre la demande « Enregistrer sans vérifier » et sa réponse.
  bool _declareSubmitted = false;

  /// Dernier refus `country-blocked` : réaffiché tel quel si `declare` n'existe
  /// pas sur le back déployé.
  AppException? _blockedError;

  @override
  void initState() {
    super.initState();
    widget.onSubmitReady(_handleSubmit);
    _phoneCtrl.addListener(_dropStaleOffer);
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _conflict.dispose();
    _declareOffer.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (widget.stepNotifier.value == _ContactStep.input) {
      _sendOtp();
    } else {
      _verifyOtp();
    }
  }

  /// Retire l'offre dès que le numéro du champ (ou son pays) n'est plus celui
  /// pour lequel le code SMS a été refusé : `_declare` enverrait sinon un autre
  /// numéro que celui affiché.
  void _dropStaleOffer() {
    if (_declareOffer.value == null) return;
    final number = _phoneCtrl.text.trim();
    if (number.isEmpty || toE164(_country.dialCode, number) != _pendingPhone) {
      _declareOffer.value = null;
    }
  }

  void _sendOtp() {
    final number = _phoneCtrl.text.trim();
    if (number.isEmpty) return;
    _pendingPhone = toE164(_country.dialCode, number);
    _conflict.value = null;
    _declareOffer.value = null;
    context.read<AuthBloc>().add(AuthSendOtpRequested(_pendingPhone));
  }

  /// Enregistre le numéro sans code : la voie n'est offerte qu'après un refus
  /// `country-blocked` du back, ou à qui n'a pas WhatsApp.
  void _declare() {
    if (_pendingPhone.isEmpty) return;
    _declareSubmitted = true;
    context.read<AuthBloc>().add(AuthPhoneDeclared(_pendingPhone));
  }

  /// Refus de `declare`. 404/405 : le back n'a pas la route, retour au
  /// comportement d'avant (le refus SMS du serveur) et plus d'offre de la
  /// session. 409/422 : l'offre est retirée et l'erreur affichée. Panne
  /// passagère (503, hors ligne, délai) : l'offre reste pour réessayer.
  void _onDeclareError(AppException error) {
    if (_isDeclareRouteMissing(error)) {
      _declareRouteMissing = true;
      _declareOffer.value = null;
      ErrorPresenter.show(context, _blockedError ?? error);
      return;
    }
    if (error is ConflictException || error is ValidationException) {
      _declareOffer.value = null;
    }
    ErrorPresenter.show(context, error);
  }

  void _verifyOtp() {
    final code = _otpCtrl.text;
    if (code.length != 6) return;
    _verifySubmitted = true;
    context.read<AuthBloc>().add(
      AuthAddPhoneFromProfileRequested(phoneNumber: _pendingPhone, code: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthOtpSent) {
          _channel = state.channel;
          widget.stepNotifier.value = _ContactStep.otp;
          widget.onSubmitReady(_handleSubmit);
        } else if (state is AuthProfileUpdated) {
          // AuthProfileUpdated part aussi d'une resynchronisation du profil
          // en arrière-plan : seule la vérification lancée ici ferme l'écran
          // (FLUTTER-BX). `true` signale à l'appelant que le contact a changé.
          if (!_verifySubmitted && !_declareSubmitted) return;
          final declared = _declareSubmitted;
          _verifySubmitted = false;
          _declareSubmitted = false;
          DonySnackbar.show(
            context,
            message: declared
                ? context.l10n.contactPhoneDeclaredSuccess
                : context.l10n.contactPhoneAddedSuccess,
            type: DonySnackbarType.success,
          );
          Navigator.of(context, rootNavigator: true).pop(true);
        } else if (state is AuthError) {
          final wasDeclaring = _declareSubmitted;
          _verifySubmitted = false;
          _declareSubmitted = false;
          if (wasDeclaring) {
            _onDeclareError(state.error);
          } else if (isSmsCountryBlocked(state.error) &&
              !_declareRouteMissing) {
            // Le bandeau explique et offre « Enregistrer sans vérifier » :
            // pas de snackbar en double.
            _blockedError = state.error;
            _declareOffer.value = _DeclareReason.smsBlocked;
          } else if (state.error.code == phoneNotOnWhatsAppCode &&
              !_declareRouteMissing) {
            _blockedError = state.error;
            _declareOffer.value = _DeclareReason.noWhatsApp;
          } else if (phoneConflictCodes.contains(state.error.code)) {
            // Le bandeau ci-dessous explique quoi faire et propose le
            // support : pas de snackbar en double (YADONY-FLUTTER-PROD-Y).
            _conflict.value = state.error;
          } else {
            ErrorPresenter.show(context, state.error);
          }
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<AppException?>(
            valueListenable: _conflict,
            builder: (_, error, _) => error == null
                ? const SizedBox.shrink()
                : _PhoneConflictBanner(error: error, phone: _pendingPhone),
          ),
          ValueListenableBuilder<_DeclareReason?>(
            valueListenable: _declareOffer,
            builder: (_, reason, _) => reason == null
                ? const SizedBox.shrink()
                : _PhoneDeclareOffer(reason: reason, onDeclare: _declare),
          ),
          ValueListenableBuilder<_ContactStep>(
            valueListenable: widget.stepNotifier,
            builder: (_, step, _) {
              if (step == _ContactStep.input) {
                return _PhoneInputStep(
                  controller: _phoneCtrl,
                  country: _country,
                  onCountryChanged: (c) {
                    setState(() => _country = c);
                    _dropStaleOffer();
                  },
                  tt: tt,
                  cs: cs,
                );
              }
              final viaWhatsApp = _channel == PhoneCodeChannel.whatsapp;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OtpStep(
                    controller: _otpCtrl,
                    onCompleted: (_) => _verifyOtp(),
                    readSms: !viaWhatsApp,
                    viaWhatsApp: viaWhatsApp,
                    contact: _pendingPhone,
                    tt: tt,
                    cs: cs,
                  ),
                  if (viaWhatsApp)
                    // Le lien laisse sa place au bandeau, et disparaît si le
                    // serveur ne sait pas enregistrer un numéro non vérifié.
                    ValueListenableBuilder<_DeclareReason?>(
                      valueListenable: _declareOffer,
                      builder: (_, reason, _) =>
                          reason != null || _declareRouteMissing
                          ? const SizedBox.shrink()
                          : NoWhatsAppButton(
                              onPressed: () => _declareOffer.value =
                                  _DeclareReason.noWhatsApp,
                            ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Bandeau proposé quand le code ne peut pas arriver (pays sans SMS, ou numéro
/// sans WhatsApp) : explique, puis « Enregistrer sans vérifier ».
/// Un bouton texte (pas un `DonyButton`) : ce contenu vit aussi dans une
/// bottom sheet, où les `DonyButton` appartiennent au `stickyBottom`.
class _PhoneDeclareOffer extends StatelessWidget {
  const _PhoneDeclareOffer({required this.reason, required this.onDeclare});

  final _DeclareReason reason;
  final VoidCallback onDeclare;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) => Padding(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.sm,
          DonySpacing.lg,
          0,
        ),
        child: DonyStatusBanner(
          key: const Key('phone-declare-offer'),
          type: DonyStatusBannerType.info,
          title: switch (reason) {
            _DeclareReason.smsBlocked => l.contactPhoneDeclareTitle,
            _DeclareReason.noWhatsApp => l.contactPhoneNoWhatsAppTitle,
          },
          message: switch (reason) {
            _DeclareReason.smsBlocked => l.contactPhoneDeclareMessage,
            _DeclareReason.noWhatsApp => l.contactPhoneNoWhatsAppMessage,
          },
          // Pleine largeur du bandeau : le libellé n'est jamais coupé ni
          // rétréci, il a toute la place du bandeau.
          action: SizedBox(
            width: double.infinity,
            child: TextButton(
              key: const Key('phone-declare-cta'),
              onPressed: state is AuthLoading ? null : onDeclare,
              child: Text(
                l.contactPhoneDeclareAction,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Refus du rattachement parce que le numéro appartient déjà à un autre
/// compte : actif (`phone-already-exists`) ou en cours de suppression
/// (`phone-pending-deletion`). L'écran montre alors quoi faire et un accès au
/// support, au lieu d'une simple snackbar.
const phoneConflictCodes = {'phone-already-exists', 'phone-pending-deletion'};

/// Origine analytics de la demande support ouverte depuis ce bandeau
/// ([SupportTicketDraft.origin]).
const phoneConflictSupportOrigin = 'phone_already_used';

/// Bandeau d'un numéro déjà pris : titre et message du catalogue d'erreurs,
/// puis « Contacter le support », qui ouvre une demande préremplie (catégorie
/// Compte, sujet et message modifiables avant l'envoi).
class _PhoneConflictBanner extends StatelessWidget {
  const _PhoneConflictBanner({required this.error, required this.phone});

  final AppException error;
  final String phone;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final presentation = ErrorCatalog.lookup(error, l10n: l);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        0,
      ),
      child: DonyStatusBanner(
        key: const Key('phone-conflict-banner'),
        type: DonyStatusBannerType.warning,
        title: presentation.title,
        message: presentation.message,
        action: TextButton(
          key: const Key('phone-conflict-support-cta'),
          onPressed: () => context.push(
            '/support',
            extra: SupportTicketDraft(
              category: 'ACCOUNT',
              subject: l.contactPhoneConflictSupportSubject,
              message: l.contactPhoneConflictSupportMessage(phone),
              origin: phoneConflictSupportOrigin,
            ),
          ),
          child: Text(l.supportContactCta),
        ),
      ),
    );
  }
}

class _PhoneInputStep extends StatelessWidget {
  const _PhoneInputStep({
    required this.controller,
    required this.country,
    required this.onCountryChanged,
    required this.tt,
    required this.cs,
  });

  final TextEditingController controller;
  final PhoneCountry country;
  final void Function(PhoneCountry) onCountryChanged;
  final TextTheme tt;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.contactPhoneNumberLabel,
            style: tt.labelMedium?.copyWith(
              color: cs.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: cs.outline),
              borderRadius: BorderRadius.circular(DonyRadius.md),
              color: cs.surface,
            ),
            child: Row(
              children: [
                // Sélecteur indicatif
                // `opaque` : sans lui, seuls les pixels du drapeau, de
                // l'indicatif et du chevron réagissaient, pas la marge de la
                // case (rage clicks PostHog du 27/09).
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showCodePicker(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.md,
                      vertical: DonySpacing.md,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          country.flag,
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: DonySpacing.xs),
                        Text(
                          country.dialCode,
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: DonySpacing.xs),
                        DonyIcon(
                          'chevron-down',
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, height: 40, color: cs.outline),
                Expanded(
                  child: DonyReplayMask(
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: tt.bodyLarge?.copyWith(color: cs.onSurface),
                      decoration: InputDecoration(
                        hintText: country.hint,
                        hintStyle: tt.bodyLarge?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: DonySpacing.md,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            context.l10n.contactPhoneOtpNotice,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  void _showCodePicker(BuildContext context) {
    DonyBottomSheet.show<void>(
      context,
      title: context.l10n.contactDialCodeTitle,
      child: Builder(
        builder: (innerContext) => DialCodePicker(
          selectedCode: country.code,
          onSelected: (c) {
            onCountryChanged(c);
            Navigator.of(innerContext).pop();
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AddEmailSheet — ajouter / mettre à jour l'email depuis le profil
// ─────────────────────────────────────────────────────────────────────────────

abstract final class AddEmailSheet {
  static Future<void> show(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    VoidCallback? submit;
    final stepNotifier = ValueNotifier(_ContactStep.input);

    return DonyBottomSheet.show<void>(
      context,
      title: context.l10n.contactAddEmailTitle,
      wrapper: (child) => BlocProvider.value(value: authBloc, child: child),
      stickyBottom: ValueListenableBuilder<_ContactStep>(
        valueListenable: stepNotifier,
        builder: (_, step, _) => BlocBuilder<AuthBloc, AuthState>(
          builder: (ctx, state) => DonyButton(
            label: step == _ContactStep.input
                ? ctx.l10n.contactSendCodeAction
                : ctx.l10n.contactVerifyAction,
            isLoading: state is AuthLoading,
            onPressed: state is AuthLoading ? null : () => submit?.call(),
          ),
        ),
      ),
      child: _AddEmailContent(
        onSubmitReady: (fn) => submit = fn,
        stepNotifier: stepNotifier,
      ),
    ).whenComplete(stepNotifier.dispose);
  }
}

class _AddEmailContent extends StatefulWidget {
  const _AddEmailContent({
    required this.onSubmitReady,
    required this.stepNotifier,
  });

  final void Function(VoidCallback) onSubmitReady;
  final ValueNotifier<_ContactStep> stepNotifier;

  @override
  State<_AddEmailContent> createState() => _AddEmailContentState();
}

class _AddEmailContentState extends State<_AddEmailContent> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  String _pendingEmail = '';

  /// Vrai entre l'envoi du code de vérification et sa réponse.
  bool _verifySubmitted = false;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    widget.onSubmitReady(_handleSubmit);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (widget.stepNotifier.value == _ContactStep.input) {
      _sendOtp();
    } else {
      _verifyOtp();
    }
  }

  void _sendOtp() {
    final email = _emailCtrl.text.trim();
    if (!_emailRegex.hasMatch(email)) return;
    _pendingEmail = email;
    context.read<AuthBloc>().add(AuthEmailOtpSendRequested(email));
  }

  void _verifyOtp() {
    final code = _otpCtrl.text;
    if (code.length != 6) return;
    _verifySubmitted = true;
    context.read<AuthBloc>().add(
      AuthAddEmailFromProfileRequested(email: _pendingEmail, code: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthEmailOtpSent) {
          widget.stepNotifier.value = _ContactStep.otp;
          widget.onSubmitReady(_handleSubmit);
        } else if (state is AuthProfileUpdated) {
          // AuthProfileUpdated part aussi d'une resynchronisation du profil
          // en arrière-plan : seule la vérification lancée ici ferme l'écran
          // (FLUTTER-BX). `true` signale à l'appelant que le contact a changé.
          if (!_verifySubmitted) return;
          _verifySubmitted = false;
          DonySnackbar.show(
            context,
            message: context.l10n.contactEmailVerifiedSuccess,
            type: DonySnackbarType.success,
          );
          Navigator.of(context, rootNavigator: true).pop(true);
        } else if (state is AuthError) {
          _verifySubmitted = false;
          ErrorPresenter.show(context, state.error);
        }
      },
      child: ValueListenableBuilder<_ContactStep>(
        valueListenable: widget.stepNotifier,
        builder: (_, step, _) {
          if (step == _ContactStep.input) {
            return _EmailInputStep(controller: _emailCtrl, tt: tt, cs: cs);
          }
          return _OtpStep(
            controller: _otpCtrl,
            onCompleted: (_) => _verifyOtp(),
            contact: _pendingEmail,
            tt: tt,
            cs: cs,
          );
        },
      ),
    );
  }
}

class _EmailInputStep extends StatelessWidget {
  const _EmailInputStep({
    required this.controller,
    required this.tt,
    required this.cs,
  });

  final TextEditingController controller;
  final TextTheme tt;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.contactEmailAddressLabel,
            style: tt.labelMedium?.copyWith(
              color: cs.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: cs.outline),
              borderRadius: BorderRadius.circular(DonyRadius.md),
              color: cs.surface,
            ),
            child: DonyReplayMask(
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                style: tt.bodyLarge?.copyWith(color: cs.onSurface),
                decoration: InputDecoration(
                  hintText: 'exemple@email.com',
                  hintStyle: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  prefixIcon: DonyIcon(
                    'mail',
                    color: cs.onSurfaceVariant,
                    size: 20,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.md,
                    vertical: DonySpacing.md,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            context.l10n.contactEmailOtpNotice,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget partagé : saisie du code OTP à 6 chiffres
// ─────────────────────────────────────────────────────────────────────────────

class _OtpStep extends StatelessWidget {
  const _OtpStep({
    required this.controller,
    required this.onCompleted,
    required this.contact,
    this.readSms = false,
    this.viaWhatsApp = false,
    required this.tt,
    required this.cs,
  });

  final TextEditingController controller;
  final ValueChanged<String> onCompleted;
  final String contact;

  /// Vrai pour un code reçu par SMS (numéro), faux par e-mail.
  final bool readSms;

  /// Vrai pour un code parti par WhatsApp : le texte le dit, et un bouton colle
  /// le code copié depuis le message.
  final bool viaWhatsApp;
  final TextTheme tt;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    final message = viaWhatsApp
        ? context.l10n.authOtpCodeSentToWhatsApp(contact)
        : context.l10n.contactCodeSentTo(contact);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.5,
              ),
              children: emphasizedSpans(
                message,
                contact,
                style: tt.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.xl),
          Center(
            child: OtpCodeField(
              controller: controller,
              onCompleted: onCompleted,
              readSms: readSms,
              boxWidth: 44,
              boxHeight: 52,
            ),
          ),
          if (viaWhatsApp) ...[
            const SizedBox(height: DonySpacing.sm),
            Center(child: PasteCodeButton(controller: controller)),
          ],
        ],
      ),
    );
  }
}
