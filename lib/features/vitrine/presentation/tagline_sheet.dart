import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/data/tagline_rules.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Feuille « Phrase d'accroche » : 40 caractères, ni numéro ni lien.
///
/// Le contrôleur de texte et l'état « en cours » vivent dans le `State` du
/// formulaire : la réponse du serveur peut arriver après la fermeture de la
/// feuille (glissement, retour), et rien ne doit alors écrire dans un objet
/// disposé ni fermer l'écran du dessous (règle Sentry FLUTTER-1C).
Future<void> showTaglineSheet(
  BuildContext context, {
  required MyVitrineCubit cubit,
  String? initial,
}) {
  final l = context.l10n;
  Future<void> Function()? submit;
  // Seul le formulaire y écrit, une fois, à son montage : rien ne l'écrit
  // après la fermeture, `whenComplete` peut donc le libérer.
  final busySource = ValueNotifier<ValueListenable<bool>?>(null);
  return DonyBottomSheet.show<void>(
    context,
    title: l.vitrineTaglineTitle,
    analyticsName: 'vitrine/tagline',
    stickyBottom: ValueListenableBuilder<ValueListenable<bool>?>(
      valueListenable: busySource,
      builder: (_, busy, _) {
        Widget button({required bool loading}) => DonyButton(
          key: const Key('vitrine-tagline-save'),
          label: l.vitrineTaglineSave,
          isLoading: loading,
          onPressed: loading ? null : () => submit?.call(),
        );
        if (busy == null) return button(loading: false);
        return ValueListenableBuilder<bool>(
          valueListenable: busy,
          builder: (_, loading, _) => button(loading: loading),
        );
      },
    ),
    child: _TaglineForm(
      cubit: cubit,
      initial: initial,
      onReady: (fn, busy) {
        submit = fn;
        busySource.value = busy;
      },
    ),
  ).whenComplete(busySource.dispose);
}

class _TaglineForm extends StatefulWidget {
  const _TaglineForm({
    required this.cubit,
    required this.initial,
    required this.onReady,
  });

  final MyVitrineCubit cubit;
  final String? initial;
  final void Function(
    Future<void> Function() submit,
    ValueListenable<bool> busy,
  )
  onReady;

  @override
  State<_TaglineForm> createState() => _TaglineFormState();
}

class _TaglineFormState extends State<_TaglineForm> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial ?? '',
  );
  final _error = ValueNotifier<String?>(null);
  final _busy = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    widget.onReady(_submit, _busy);
    _controller.addListener(() => _error.value = null);
  }

  @override
  void dispose() {
    _controller.dispose();
    _error.dispose();
    _busy.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.l10n;
    _busy.value = true;
    final result = await widget.cubit.saveTagline(_controller.text);
    if (!mounted) return;
    _busy.value = false;
    switch (result) {
      case TaglineSave.saved:
        // Ne fermer que la feuille, et seulement si elle est encore au
        // premier plan : refermée entre-temps, l'écran du dessous reste.
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).pop();
        }
      case TaglineSave.tooLong:
        _error.value = l.vitrineTaglineTooLong;
      case TaglineSave.contact:
        _error.value = l.vitrineTaglineContact;
      case TaglineSave.failed:
        _error.value = l.vitrineTaglineFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.vitrineTaglineHelp,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        ValueListenableBuilder<String?>(
          valueListenable: _error,
          builder: (_, error, _) => DonyReplayMask(
            child: TextField(
              key: const Key('vitrine-tagline-field'),
              controller: _controller,
              maxLength: TaglineRules.maxLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.vitrineTaglineLabel,
                errorText: error,
                errorMaxLines: 3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
