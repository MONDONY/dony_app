import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/presentation/widgets/auth_flow_chrome.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key, this.fromProfile = false});

  final bool fromProfile;

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isValid = false;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    final valid = _emailRegex.hasMatch(_emailController.text.trim());
    if (valid != _isValid) {
      setState(() {
        _isValid = valid;
      });
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_onEmailChanged);
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_isValid) {
      return;
    }
    context.read<AuthBloc>().add(
      AuthEmailOtpSendRequested(_emailController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (previous, current) {
          if (current is AuthEmailOtpSent) {
            return previous is! AuthEmailOtpSent;
          }
          return current is AuthError;
        },
        listener: (context, state) {
          // Voir PhoneAuthScreen : jamais un deuxième écran du code.
          if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
          if (state is AuthEmailOtpSent) {
            context.push(
              '/auth/email-otp',
              extra: {'email': state.email, 'fromProfile': widget.fromProfile},
            );
          } else if (state is AuthError) {
            ErrorPresenter.show(context, state.error);
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(h, DonySpacing.md, h, 0),
                        child: AuthFlowHeader(
                          current: 1,
                          total: 3,
                          label: context.l10n.authEmailStepLabel,
                          showBack: !widget.fromProfile,
                        ),
                      ),

                      // ── Scrollable content ──────────────────────────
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
                                  iconAsset: 'mail',
                                  title: context.l10n.authEmailTitle,
                                  body: context.l10n.authEmailBody,
                                  footnote: context.l10n.authEmailFootnote,
                                ),
                                const SizedBox(height: DonySpacing.xxl),
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: _isValid ? cs.primary : cs.outline,
                                      width: _isValid ? 1.5 : 1.0,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      DonyRadius.md,
                                    ),
                                    color: cs.surface,
                                  ),
                                  child: DonyReplayMask(
                                    child: TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      autocorrect: false,
                                      scrollPadding: const EdgeInsets.only(
                                        bottom: 120,
                                      ),
                                      style: tt.bodyLarge?.copyWith(
                                        color: cs.onSurface,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: context.l10n.authEmailHint,
                                        hintStyle: tt.bodyLarge?.copyWith(
                                          color: cs.onSurfaceVariant,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        errorBorder: InputBorder.none,
                                        focusedErrorBorder: InputBorder.none,
                                        prefixIcon: Padding(
                                          padding: const EdgeInsets.all(
                                            DonySpacing.md,
                                          ),
                                          child: DonyIcon(
                                            'mail',
                                            color: _isValid
                                                ? cs.primary
                                                : cs.onSurfaceVariant,
                                            size: 20,
                                          ),
                                        ),
                                        suffixIcon: _isValid
                                            ? Padding(
                                                padding: const EdgeInsets.all(
                                                  DonySpacing.md,
                                                ),
                                                child: DonyIcon(
                                                  'circle-check',
                                                  color: cs.primary,
                                                  size: 20,
                                                ),
                                              )
                                            : null,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: DonySpacing.base,
                                              vertical: DonySpacing.md,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: DonySpacing.sm),
                                Row(
                                  children: [
                                    DonyIcon(
                                      'info',
                                      size: 20,
                                      color: cs.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: DonySpacing.xs),
                                    Expanded(
                                      child: Text(
                                        context.l10n.authEmailSpamHint,
                                        style: tt.bodySmall?.copyWith(
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // ── Pinned bottom CTA ───────────────────────────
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DonyButton(
                              label: context.l10n.authEmailSendCode,
                              onPressed: (_isValid && !isLoading)
                                  ? _submit
                                  : null,
                              isLoading: isLoading,
                            ),
                            const SizedBox(height: DonySpacing.sm),
                            TextButton(
                              onPressed: () => context.pop(),
                              style: TextButton.styleFrom(
                                foregroundColor: cs.onSurfaceVariant,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: DonySpacing.base,
                                  vertical: DonySpacing.sm,
                                ),
                              ),
                              child: Text(
                                context.l10n.authEmailPreferSms,
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  decoration: TextDecoration.underline,
                                  decorationColor: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
