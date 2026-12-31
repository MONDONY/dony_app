import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/phone_code_channel.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/auth/presentation/post_signup_route.dart';
import 'package:dony/features/auth/presentation/widgets/auth_flow_chrome.dart';
import 'package:dony/features/auth/presentation/widgets/no_whatsapp_button.dart';
import 'package:dony/features/auth/presentation/widgets/otp_code_field.dart';
import 'package:dony/features/auth/presentation/widgets/paste_code_button.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

enum OtpMode { phone, email }

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    this.mode = OtpMode.phone,
    this.contact = '',
    this.fromProfile = false,
  });

  final OtpMode mode;
  final String contact;
  final bool fromProfile;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with WidgetsBindingObserver {
  final _codeController = TextEditingController();

  /// Ancre des six cases : ramenées dans la zone visible quand le clavier
  /// s'ouvre (FLUTTER-87, Redmi 360 × 820 : le clavier, ouvert d'office par
  /// l'autofocus, couvrait les cases, et sans clavier elles passaient à
  /// moitié sous la zone du bouton).
  final _codeFieldKey = GlobalKey();
  int _attemptCount = 0;

  /// Dernier canal annoncé par le serveur. Gardé pendant une vérification ou
  /// après un code faux, quand l'état n'est plus [AuthOtpSent] : sans lui,
  /// l'écran repasserait aux textes du SMS.
  PhoneCodeChannel _channel = PhoneCodeChannel.sms;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealCodeField());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _codeController.dispose();
    super.dispose();
  }

  /// Le clavier change la hauteur de la fenêtre : on attend la frame suivante
  /// (corps du Scaffold déjà réduit) avant de recaler le défilement.
  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealCodeField());
  }

  /// Saut immédiat, sans animation : pendant que le clavier monte, les
  /// métriques changent à chaque frame et le champ de saisie recale aussi le
  /// défilement. Une animation y était interrompue aussitôt et les cases
  /// restaient sous le clavier ; un saut par frame suit le clavier.
  void _revealCodeField() {
    if (!mounted) return;
    final fieldContext = _codeFieldKey.currentContext;
    if (fieldContext == null) return;
    unawaited(
      Scrollable.ensureVisible(
        fieldContext,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ),
    );
  }

  String get _otpCode => _codeController.text;

  /// Six chiffres saisis, le plus souvent d'un toucher sur la suggestion du
  /// clavier : on vérifie sans attendre le bouton, sauf si une vérification
  /// est déjà en cours.
  void _onCodeCompleted(String _) {
    if (context.read<AuthBloc>().state is AuthLoading) return;
    _verify();
  }

  void _verify() {
    if (_otpCode.length != 6) {
      DonySnackbar.show(
        context,
        message: context.l10n.authOtpEnterSixDigits,
        type: DonySnackbarType.error,
      );
      return;
    }
    _attemptCount++;
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.otpSubmitted,
        properties: {'attempt_count': _attemptCount},
      ),
    );
    if (widget.mode == OtpMode.email) {
      context.read<AuthBloc>().add(
        AuthEmailOtpVerifyRequested(email: widget.contact, code: _otpCode),
      );
    } else {
      final state = context.read<AuthBloc>().state;
      if (state is! AuthOtpSent) {
        DonySnackbar.show(
          context,
          message: context.l10n.authOtpSessionExpired,
          type: DonySnackbarType.error,
        );
        return;
      }
      context.read<AuthBloc>().add(
        AuthPhoneVerified(
          verificationId: state.verificationId,
          smsCode: _otpCode,
        ),
      );
    }
  }

  void _resend() {
    _codeController.clear();
    if (widget.mode == OtpMode.email) {
      context.read<AuthBloc>().add(
        AuthEmailOtpSendRequested(widget.contact, isResend: true),
      );
    } else {
      final state = context.read<AuthBloc>().state;
      final phoneNumber = state is AuthOtpSent
          ? state.phoneNumber
          : widget.contact;
      context.read<AuthBloc>().add(
        AuthSendOtpRequested(phoneNumber, isResend: true),
      );
    }
  }

  /// Compte créé : on enchaîne sur la suite de l'inscription.
  ///
  /// L'étape « code PIN » a quitté ce parcours, le verrouillage étant devenu un
  /// réglage facultatif (Réglages › Sécurité). C'est donc ici que l'inscription
  /// est considérée comme terminée.
  void _continueAfterSignup(BuildContext context, UserModel user) {
    unawaited(
      getIt<AnalyticsService>().logEvent(AnalyticsEvents.signupCompleted),
    );
    context.go(resolvePostSignupRoute(user));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (widget.fromProfile) {
            // ── Mode profil : après vérif → retour au profil ────────────
            if (state is AuthAuthenticated) {
              if (widget.mode == OtpMode.phone && widget.contact.isNotEmpty) {
                // Sauvegarde du numéro dans le backend
                context.read<AuthBloc>().add(
                  AuthUpdateProfileRequested(phoneNumber: widget.contact),
                );
              } else {
                // Email vérifié via OTP — déjà sauvegardé côté backend
                DonySnackbar.show(
                  context,
                  message: context.l10n.authOtpEmailVerified,
                  type: DonySnackbarType.success,
                );
                context.go('/profile');
              }
            } else if (state is AuthProfileUpdated) {
              DonySnackbar.show(
                context,
                message: context.l10n.authOtpPhoneAdded,
                type: DonySnackbarType.success,
              );
              context.go('/profile');
            } else if (state is AuthError) {
              ErrorPresenter.show(context, state.error);
            }
            return;
          }
          // ── Mode inscription (comportement existant) ─────────────────
          if (widget.mode == OtpMode.email) {
            if (state is AuthEmailOtpVerified) {
              // Email vérifié → auto-register (backend force SENDER)
              context.read<AuthBloc>().add(
                AuthRegisterWithEmailRequested(email: state.email),
              );
            } else if (state is AuthNewAccountAuthenticated) {
              _continueAfterSignup(context, state.user);
            } else if (state is AuthAuthenticated) {
              context.go(resolvePostLoginRoute());
            } else if (state is AuthError) {
              ErrorPresenter.show(context, state.error);
            }
          } else {
            if (state is AuthOtpVerified) {
              context.read<AuthBloc>().add(const AuthRegisterRequested());
            } else if (state is AuthNewAccountAuthenticated) {
              _continueAfterSignup(context, state.user);
            } else if (state is AuthAuthenticated) {
              context.go(resolvePostLoginRoute());
            } else if (state is AuthError) {
              ErrorPresenter.show(context, state.error);
            }
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;
          final secondsLeft = state is AuthOtpSent
              ? state.secondsLeft
              : (state is AuthEmailOtpSent ? state.secondsLeft : 60);
          final contact = widget.mode == OtpMode.email
              ? widget.contact
              : (state is AuthOtpSent ? state.phoneNumber : widget.contact);
          if (state is AuthOtpSent) _channel = state.channel;
          final viaWhatsApp =
              widget.mode == OtpMode.phone &&
              _channel == PhoneCodeChannel.whatsapp;
          final cs = Theme.of(context).colorScheme;
          final tt = Theme.of(context).textTheme;
          final h = DonyLayout.hPadding(context);
          final bottom = DonyLayout.actionBarBottom(context);

          return Stack(
            fit: StackFit.expand,
            children: [
              const AuthFlowBackground(),
              SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(h, DonySpacing.md, h, 0),
                      child: AuthFlowHeader(
                        current: 2,
                        total: 3,
                        label: widget.mode == OtpMode.email
                            ? context.l10n.authOtpStepEmail
                            : viaWhatsApp
                            ? context.l10n.authOtpStepWhatsApp
                            : context.l10n.authOtpStepSms,
                      ),
                    ),

                    // ── Scrollable content ───────────────────────────
                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          h,
                          DonySpacing.xl,
                          h,
                          DonySpacing.xl,
                        ),
                        child: DonyLayout.constrained(
                          context,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AuthIntroCard(
                                iconAsset: widget.mode == OtpMode.email
                                    ? 'mail'
                                    : 'key-round',
                                title: widget.mode == OtpMode.email
                                    ? context.l10n.authOtpEmailTitle
                                    : context.l10n.authOtpPhoneTitle,
                                body: widget.mode == OtpMode.email
                                    ? context.l10n.authOtpCodeSentTo(contact)
                                    : viaWhatsApp
                                    ? context.l10n.authOtpCodeSentToWhatsApp(
                                        contact,
                                      )
                                    : context.l10n.authOtpCodeSentToPhone(
                                        contact,
                                      ),
                                footnote: context.l10n.authOtpFootnote,
                              ),
                              const SizedBox(height: DonySpacing.lg),

                              // OTP 6-digit input. Pour WhatsApp, « Coller »
                              // et « Je n'ai pas WhatsApp » font partie du
                              // bloc ramené au-dessus du clavier.
                              Center(
                                key: _codeFieldKey,
                                child: Column(
                                  children: [
                                    OtpCodeField(
                                      controller: _codeController,
                                      onCompleted: _onCodeCompleted,
                                      readSms:
                                          widget.mode == OtpMode.phone &&
                                          !viaWhatsApp,
                                      boxWidth:
                                          ((DonyLayout.screenWidth(context) -
                                                      h * 2 -
                                                      DonySpacing.sm * 5) /
                                                  6)
                                              .clamp(36.0, 56.0),
                                    ),
                                    if (viaWhatsApp) ...[
                                      const SizedBox(height: DonySpacing.sm),
                                      PasteCodeButton(
                                        controller: _codeController,
                                      ),
                                      if (!widget.fromProfile)
                                        NoWhatsAppButton(
                                          onPressed: () =>
                                              context.go('/auth/method'),
                                        ),
                                    ],
                                  ],
                                ),
                              ),

                              const SizedBox(height: DonySpacing.xl),
                              GestureDetector(
                                onTap: secondsLeft <= 0 ? _resend : null,
                                child: Text(
                                  secondsLeft > 0
                                      ? context.l10n.authOtpResendIn(
                                          secondsLeft,
                                        )
                                      : context.l10n.authOtpResend,
                                  style: tt.bodyMedium?.copyWith(
                                    color: secondsLeft > 0
                                        ? cs.onSurfaceVariant
                                        : cs.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ── Pinned CTA ───────────────────────────────────
                    Container(
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).scaffoldBackgroundColor.withValues(alpha: 0.96),
                        border: Border(
                          top: BorderSide(
                            color: cs.outline.withValues(alpha: 0.64),
                          ),
                        ),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        h,
                        DonySpacing.base,
                        h,
                        bottom,
                      ),
                      child: DonyButton(
                        label: context.l10n.authOtpVerify,
                        onPressed: isLoading ? null : _verify,
                        isLoading: isLoading,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
