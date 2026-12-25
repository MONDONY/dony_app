import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/models/recipient.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/recipients/presentation/widgets/designate_yadony_user_sheet.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_picker_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Déduit le pays destination du préfixe E.164.
String countryFromPhone(String phoneE164) {
  if (phoneE164.startsWith('+221')) {
    return 'SN';
  }
  if (phoneE164.startsWith('+225')) {
    return 'CI';
  }
  if (phoneE164.startsWith('+223')) {
    return 'ML';
  }
  if (phoneE164.startsWith('+237')) {
    return 'CM';
  }
  return 'SN';
}

/// Poignée donnée au formulaire hôte pour déclencher la sauvegarde
/// du destinataire saisi manuellement après une soumission réussie.
class RecipientSectionController {
  VoidCallback? _saveHook;
  void maybeSaveManualEntry() => _saveHook?.call();

  /// Identifiant Yadony choisi comme destinataire (sans `@`), `null` quand le
  /// destinataire est saisi ou choisi dans le carnet. Quand il est posé, le
  /// formulaire envoie `recipientUsername` à la place du nom et du numéro.
  final ValueNotifier<String?> designatedUsername = ValueNotifier<String?>(
    null,
  );

  String? get username => designatedUsername.value;

  /// À appeler par le formulaire hôte quand il est détruit.
  void dispose() => designatedUsername.dispose();
}

/// Disposition de [RecipientSection].
enum RecipientSectionLayout {
  /// Boutons « Choisir un destinataire » et « Un utilisateur Yadony » en tête,
  /// puis les champs : formulaires historiques.
  classic,

  /// Écran 3 du parcours « Faire une demande » : grande case « Le
  /// destinataire a un compte Yadony » en carte, puis soit le compte choisi,
  /// soit les champs (groupés par l'hôte dans `children`) et le lien
  /// « Choisir dans mes destinataires » dessous.
  wizard,

  /// Étape « Qui récupère le colis ? » de « Réserver » : une rangée de puces
  /// (proches récents du carnet, « Mon carnet », « Compte Yadony »), puis soit
  /// le compte choisi, soit les champs de l'hôte.
  chips,
}

/// Bloc « Destinataire » partagé par les formulaires d'envoi :
/// bouton « Choisir un destinataire » (état initial) → carte sélectionnée
/// (état 2) → saisie manuelle avec toggle « Enregistrer » (état 3).
class RecipientSection extends StatefulWidget {
  const RecipientSection({
    super.key,
    required this.controller,
    required this.nameCtrl,
    required this.phoneCtrl,
    this.cityCtrl,
    this.fallbackCity,
    this.fallbackCountry,
    required this.children,
    this.allowYadonyUser = false,
    this.layout = RecipientSectionLayout.classic,
    this.yadonyAccount,
    this.wrapYadonyCard,
    @visibleForTesting this.createBloc,
    @visibleForTesting this.openDesignateSheet,
  }) : assert(
         layout != RecipientSectionLayout.wizard || yadonyAccount != null,
         'RecipientSectionLayout.wizard requires yadonyAccount',
       );

  final RecipientSectionController controller;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController? cityCtrl;
  final String? fallbackCity;
  final String? fallbackCountry;
  final List<Widget> children;

  /// Propose « Un utilisateur Yadony » (colis seulement : l'invitation d'une
  /// demande d'envoi passe par le carnet). Le choix n'est offert que si le
  /// back connecté sait désigner un destinataire de colis.
  final bool allowYadonyUser;

  /// Disposition : `classic` par défaut, l'ancien rendu.
  final RecipientSectionLayout layout;

  /// Case « Le destinataire a un compte Yadony » (disposition `wizard`) :
  /// cochée, la recherche de compte s'ouvre ; décochée, le compte choisi est
  /// effacé. L'hôte la possède pour savoir quoi exiger avant « Suivant ».
  final ValueNotifier<bool>? yadonyAccount;

  /// Habille la carte de la case Yadony (cadre orange du champ manquant).
  final Widget Function(Widget card)? wrapYadonyCard;

  /// Override de test pour l'instanciation du bloc — par défaut `getIt`.
  @visibleForTesting
  final RecipientBloc Function()? createBloc;

  /// Override de test de l'ouverture de la feuille de désignation.
  @visibleForTesting
  final Future<DesignatedUser?> Function(BuildContext)? openDesignateSheet;

  @override
  State<RecipientSection> createState() => _RecipientSectionState();
}

class _RecipientSectionState extends State<RecipientSection> {
  late final RecipientBloc _bloc;
  Recipient? _selected;
  bool _save = true;
  bool _suppressListener = false;

  static final _e164 = kRecipientPhoneE164;

  @override
  void initState() {
    super.initState();
    _bloc = (widget.createBloc ?? () => getIt<RecipientBloc>())()
      ..add(const RecipientLoaded());
    widget.controller._saveHook = _maybeSave;
    widget.nameCtrl.addListener(_onFieldChanged);
    widget.phoneCtrl.addListener(_onFieldChanged);
    widget.cityCtrl?.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    // Pendant une transition (AnimatedSwitcher), la section suivante a pu
    // poser son hook avant que celle-ci parte : ne retirer que le sien.
    if (widget.controller._saveHook == _maybeSave) {
      widget.controller._saveHook = null;
    }
    widget.nameCtrl.removeListener(_onFieldChanged);
    widget.phoneCtrl.removeListener(_onFieldChanged);
    widget.cityCtrl?.removeListener(_onFieldChanged);
    _bloc.close();
    super.dispose();
  }

  /// Toute modification manuelle d'un champ nom/téléphone invalide la
  /// sélection (retour à l'état 3). Éditer la ville seule n'invalide pas.
  void _onFieldChanged() {
    if (_suppressListener) {
      return;
    }
    if (_selected != null &&
        (widget.nameCtrl.text.trim() != _selected!.fullName ||
            widget.phoneCtrl.text.trim() != _selected!.phoneE164)) {
      setState(() => _selected = null);
    } else {
      setState(() {}); // met à jour la visibilité du toggle
    }
  }

  bool get _yadonyUserOffered =>
      widget.allowYadonyUser &&
      getIt.isRegistered<RecipientInvitationRepository>() &&
      getIt<RecipientInvitationRepository>().parcelDesignationOffered;

  Future<DesignatedUser?> _openDesignate() async {
    final user =
        await (widget.openDesignateSheet ?? DesignateYadonyUserSheet.show)(
          context,
        );
    if (!mounted) return null;
    // La feuille a pu apprendre que le back ne désigne pas : le choix est
    // relu, qu'un compte ait été choisi ou non.
    setState(() {});
    if (user == null) return null;
    // Le nom et le numéro saisis n'ont plus cours : le colis part avec
    // l'identifiant seul.
    _suppressListener = true;
    widget.nameCtrl.clear();
    widget.phoneCtrl.clear();
    _suppressListener = false;
    widget.controller.designatedUsername.value = user.username;
    setState(() => _selected = null);
    return user;
  }

  /// Case Yadony touchée (disposition `wizard`). Cochée : la recherche
  /// s'ouvre, et la case se décoche si elle se ferme sans choix. Décochée :
  /// le compte choisi est effacé, les champs nom et téléphone reviennent.
  Future<void> _toggleYadonyAccount() async {
    final account = widget.yadonyAccount!;
    if (account.value || widget.controller.username != null) {
      account.value = false;
      _clearDesignated();
      return;
    }
    account.value = true;
    await _chooseYadonyAccount();
  }

  Future<void> _chooseYadonyAccount() async {
    final user = await _openDesignate();
    if (!mounted || user != null) return;
    if (widget.controller.username == null) {
      widget.yadonyAccount!.value = false;
    }
  }

  void _clearDesignated() {
    widget.controller.designatedUsername.value = null;
    setState(() {});
  }

  Future<void> _openPicker() async {
    final recipient = await RecipientPickerSheet.show(
      context,
      currentPhone: widget.phoneCtrl.text.trim(),
    );
    if (!mounted) {
      return;
    }
    // Toujours recharger, même si la sheet a été fermée sans confirmer :
    // l'utilisateur a pu y créer un destinataire puis l'avoir refermée sans
    // le sélectionner — la liste locale doit refléter ce nouvel enregistrement
    // (sinon le toggle « Enregistrer » resterait visible pour un numéro déjà
    // dans le carnet → doublon à la soumission).
    _bloc.add(const RecipientLoaded());
    if (recipient == null) {
      return;
    }
    _fill(recipient);
  }

  /// [recipient] remplit les champs, et remplace le compte Yadony choisi.
  void _fill(Recipient recipient) {
    _suppressListener = true;
    widget.controller.designatedUsername.value = null;
    widget.nameCtrl.text = recipient.fullName;
    widget.phoneCtrl.text = recipient.phoneE164;
    widget.cityCtrl?.text = recipient.city ?? '';
    _suppressListener = false;
    setState(() => _selected = recipient);
  }

  void _pickRecent(Recipient recipient) {
    _fill(recipient);
    _bloc.add(const RecipientPicked('recent'));
  }

  /// Numéro déjà dans le carnet, quelle que soit son écriture (espaces,
  /// `00`, format national) : la comparaison porte sur les chiffres.
  bool get _phoneIsKnown =>
      findRecipientByPhone(
        _bloc.state.recipients,
        widget.phoneCtrl.text,
        countryCode: widget.fallbackCountry,
      ) !=
      null;

  bool get _toggleVisible =>
      widget.controller.username == null &&
      _selected == null &&
      _e164.hasMatch(widget.phoneCtrl.text.trim()) &&
      !_phoneIsKnown;

  void _maybeSave() {
    // Le bloc naît avec ce widget : tant que le carnet n'est pas chargé, une
    // liste vide ne dit pas que le numéro est nouveau, et enregistrer
    // créerait un doublon (Sentry FLUTTER-7T). Mieux vaut ne rien
    // enregistrer que dupliquer.
    if (!_bloc.state.loaded || !_toggleVisible || !_save) {
      return;
    }
    final phone = widget.phoneCtrl.text.trim();
    final city = widget.cityCtrl?.text.trim();
    _bloc.add(
      RecipientCreated(
        fullName: widget.nameCtrl.text.trim(),
        phoneE164: phone,
        city: (city != null && city.isNotEmpty)
            ? city
            : (widget.fallbackCity ?? ''),
        country: widget.fallbackCountry ?? countryFromPhone(phone),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (widget.layout) {
    RecipientSectionLayout.wizard => _buildWizard(context),
    RecipientSectionLayout.chips => _buildChips(context),
    RecipientSectionLayout.classic => _buildClassic(context),
  };

  Widget _buildClassic(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocBuilder<RecipientBloc, RecipientState>(
        builder: (context, state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.controller.username != null)
                DesignatedUserCard(
                  key: const Key('recipient-section-designated'),
                  username: widget.controller.username!,
                  onChange: _clearDesignated,
                )
              else ...[
                if (_selected != null)
                  _SelectedCard(recipient: _selected!, onChange: _openPicker)
                else
                  _PickerButton(onTap: _openPicker),
                if (_yadonyUserOffered) ...[
                  const SizedBox(height: DonySpacing.sm),
                  _PickerButton(
                    key: const Key('recipient-section-yadony-user'),
                    label: context.l10n.designateYadonyUserChoice,
                    icon: 'user',
                    onTap: _openDesignate,
                  ),
                ],
                const SizedBox(height: DonySpacing.md),
                ...widget.children,
              ],
              if (_selected?.linkedOnYadony ?? false) ...[
                const SizedBox(height: DonySpacing.sm),
                const _LinkedOnYadonyNote(),
              ],
              if (_toggleVisible) ...[
                const SizedBox(height: DonySpacing.sm),
                _saveToggle(context),
              ],
            ],
          );
        },
      ),
    );
  }

  // Pas `.adaptive` : sa version iOS plantait au dessin pendant l'animation
  // d'entrée (Sentry FLUTTER-A1/A2). Même interrupteur que le reste de l'app.
  Widget _saveToggle(BuildContext context) => SwitchListTile(
    value: _save,
    onChanged: (v) => setState(() => _save = v),
    contentPadding: EdgeInsets.zero,
    title: Text(context.l10n.recipientSectionSaveToggleTitle),
    subtitle: Text(context.l10n.recipientSectionSaveToggleSubtitle),
  );

  /// Proches proposés d'un toucher : les derniers du carnet (servi du plus
  /// récent au plus ancien) qui vivent dans le pays d'arrivée.
  static const _maxRecent = 2;

  List<Recipient> get _recent {
    final country = widget.fallbackCountry?.toUpperCase();
    return [
      for (final r in _bloc.state.recipients)
        if (country == null || r.country.toUpperCase() == country) r,
    ].take(_maxRecent).toList();
  }

  /// Entrée du carnet que disent les champs. Relue des champs, pas de
  /// [_selected] : l'hôte peut remonter cette section avec une personne déjà
  /// choisie.
  Recipient? get _shown {
    final name = widget.nameCtrl.text.trim();
    final phone = normalizeRecipientPhone(widget.phoneCtrl.text);
    return _bloc.state.recipients
        .where((r) => r.phoneE164 == phone && r.fullName == name)
        .firstOrNull;
  }

  Widget _buildChips(BuildContext context) {
    final l = context.l10n;
    return BlocProvider.value(
      value: _bloc,
      child: BlocBuilder<RecipientBloc, RecipientState>(
        builder: (context, state) {
          final username = widget.controller.username;
          final shown = username == null ? _shown : null;
          final recent = _recent;
          final names = {for (final r in recent) firstNameOf(r.fullName)};
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                // Les puces passent sous la marge de l'écran en glissant.
                clipBehavior: Clip.none,
                child: Row(
                  spacing: DonySpacing.sm,
                  children: [
                    for (final r in recent)
                      DonyReplayMask(
                        child: DonyChip(
                          key: Key('recipient-chip-${r.id}'),
                          label: names.length == recent.length
                              ? firstNameOf(r.fullName)
                              : r.fullName,
                          selected: shown?.id == r.id,
                          singleLine: true,
                          onTap: () => _pickRecent(r),
                        ),
                      ),
                    DonyChip(
                      key: const Key('recipient-chip-book'),
                      label: l.recipientSectionBook,
                      selected: false,
                      singleLine: true,
                      leading: (color) =>
                          DonyIcon('contact', size: 16, color: color),
                      onTap: _openPicker,
                    ),
                    if (_yadonyUserOffered)
                      DonyChip(
                        key: const Key('recipient-chip-account'),
                        label: l.recipientSectionYadonyAccount,
                        selected: username != null,
                        singleLine: true,
                        leading: (color) =>
                            DonyIcon('at-sign', size: 16, color: color),
                        onTap: username == null
                            ? _openDesignate
                            : _clearDesignated,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: DonySpacing.sm),
              if (username != null)
                DonyReplayMask(
                  child: DesignatedUserCard(
                    key: const Key('recipient-section-designated'),
                    username: username,
                    onChange: _clearDesignated,
                  ),
                )
              else
                ...widget.children,
              if (shown?.linkedOnYadony ?? false) ...[
                const SizedBox(height: DonySpacing.sm),
                const _LinkedOnYadonyNote(),
              ],
              if (_toggleVisible) _saveToggle(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWizard(BuildContext context) {
    final account = widget.yadonyAccount!;
    return BlocProvider.value(
      value: _bloc,
      child: BlocBuilder<RecipientBloc, RecipientState>(
        builder: (context, state) => ListenableBuilder(
          listenable: Listenable.merge([
            account,
            widget.controller.designatedUsername,
          ]),
          builder: (context, _) {
            final username = widget.controller.username;
            final offered = _yadonyUserOffered;
            // Désignation non proposée (back ancien, ou refus appris par la
            // feuille) : la case n'existe pas, les champs reviennent. Une case
            // restée cochée est remise à faux après l'image.
            final checked = offered && (account.value || username != null);
            if (!offered && account.value) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !_yadonyUserOffered && account.value) {
                  account.value = false;
                }
              });
            }
            final card = _YadonyAccountCard(
              key: const Key('recipient-yadony-card'),
              checked: checked,
              onTap: _toggleYadonyAccount,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (offered) ...[
                  widget.wrapYadonyCard?.call(card) ?? card,
                  const SizedBox(height: DonySpacing.sm),
                ],
                if (username != null)
                  DesignatedUserCard(
                    key: const Key('recipient-section-designated'),
                    username: username,
                    onChange: _chooseYadonyAccount,
                  )
                else if (!checked) ...[
                  ...widget.children,
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('recipient-section-pick-saved'),
                      onPressed: _openPicker,
                      // Lien sous la carte : pas de marge de 48 px autour,
                      // l'écran 3 doit montrer l'encart douane sans défiler.
                      // 44 px de haut : cible tactile minimale.
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: DonySpacing.xs,
                        ),
                      ),
                      icon: DonyIcon(
                        'contact',
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      label: Text(
                        context.l10n.bidWizardPickSavedRecipient,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                if (username == null && (_selected?.linkedOnYadony ?? false))
                  const _LinkedOnYadonyNote(),
                if (_toggleVisible) _saveToggle(context),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Grande case « Le destinataire a un compte Yadony », toute la carte est
/// touchable. Blanche et bordée de gris décochée ; fond bleu clair et contour
/// bleu de 2 px cochée. Le contour est peint par-dessus : la carte ne bouge
/// pas en changeant d'état.
class _YadonyAccountCard extends StatelessWidget {
  const _YadonyAccountCard({
    super.key,
    required this.checked,
    required this.onTap,
  });

  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const radius = BorderRadius.all(Radius.circular(DonyRadius.card));
    return Semantics(
      checked: checked,
      button: true,
      child: AnimatedContainer(
        duration: DonyDuration.micro,
        decoration: BoxDecoration(
          color: checked ? cs.primaryContainer : cs.surface,
          borderRadius: radius,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: checked ? DonyColors.primary : DonyColors.neutral300,
            width: checked ? 2 : 1.5,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CheckSquare(checked: checked),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.bidWizardYadonyAccount,
                          style: tt.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: DonySpacing.xxs),
                        Text(
                          checked
                              ? l.bidWizardYadonyAccountOn
                              : l.bidWizardYadonyAccountOff,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Case de 24 px : bleue pleine avec une coche blanche, ou blanche bordée.
class _CheckSquare extends StatelessWidget {
  const _CheckSquare({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: DonyDuration.micro,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: checked ? DonyColors.primary : cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.xs + 2),
        border: Border.all(
          color: checked ? DonyColors.primary : DonyColors.neutral300,
          width: 1.5,
        ),
      ),
      child: checked
          ? const Center(
              child: DonyIcon('check', size: 16, color: DonyColors.neutral0),
            )
          : null,
    );
  }
}

/// Le destinataire choisi a accepté l'invitation de l'expéditeur : le colis
/// lui sera rattaché sans qu'il ait à confirmer.
class _LinkedOnYadonyNote extends StatelessWidget {
  const _LinkedOnYadonyNote();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      key: const Key('recipient-linked-on-yadony'),
      children: [
        DonyIcon('badge-check', size: 16, color: cs.primary),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            context.l10n.recipientSectionLinkedOnYadony,
            style: tt.bodySmall?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    super.key,
    required this.onTap,
    this.label,
    this.icon = 'contact',
  });
  final VoidCallback onTap;
  final String? label;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: cs.primary.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(DonyRadius.button),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.button),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.md,
          ),
          child: Row(
            children: [
              DonyIcon(icon, size: 18, color: cs.primary),
              const SizedBox(width: DonySpacing.sm),
              // Expanded plutôt que Text + Spacer : le Spacer (flex:1)
              // partageait la largeur restante à parts égales avec un
              // Flexible(flex:1), ce qui aurait fait passer le libellé à la
              // ligne même à 100 %. Expanded lui laisse toute la place
              // disponible ; le libellé reste sur une ligne (règle des
              // libellés de bouton), tronqué par une ellipse si besoin.
              Expanded(
                child: Text(
                  label ?? context.l10n.recipientSectionPickerButton,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              DonyIcon('chevron-right', size: 16, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Destinataire désigné par son identifiant Yadony : il n'a pas encore
/// confirmé que le colis est pour lui.
class DesignatedUserCard extends StatelessWidget {
  const DesignatedUserCard({
    super.key,
    required this.username,
    required this.onChange,
  });
  final String username;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(DonyRadius.md),
        border: Border.all(color: cs.primary, width: 1.5),
      ),
      child: Row(
        children: [
          DonyAvatar(name: username, size: DonyAvatarSize.sm),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '@$username',
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  context.l10n.designatedUserPending,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: Text(context.l10n.recipientSectionChangeButton),
          ),
        ],
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.recipient, required this.onChange});
  final Recipient recipient;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final title = recipient.relationship?.isNotEmpty == true
        ? recipient.relationship!
        : recipient.fullName;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(DonyRadius.md),
        border: Border.all(color: cs.primary, width: 1.5),
      ),
      child: Row(
        children: [
          DonyAvatar(name: recipient.fullName, size: DonyAvatarSize.sm),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  [
                    recipient.fullName,
                    recipient.phoneE164,
                    if (recipient.city != null) recipient.city!,
                  ].join(' · '),
                  // Pas de maxLines : à 200 %, ce résumé (nom · téléphone ·
                  // ville) ne doit pas amputer une information réelle
                  // (ville tronquée), le champ est déjà dans un Expanded.
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: Text(context.l10n.recipientSectionChangeButton),
          ),
        ],
      ),
    );
  }
}
