import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_disclaimer_check.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_parcel_value_field.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_recipient_section.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 3 du parcours « Faire une demande » : le destinataire, la valeur
/// estimée du colis et l'encart douane.
///
/// Destinataire : [BidRecipientSection] (case « Le destinataire a un compte
/// Yadony » en carte, puis le compte choisi, ou le nom et le téléphone
/// groupés dans une carte et le lien vers le carnet). Valeur :
/// [BidParcelValueField] compact, sur une ligne. Douane :
/// [BidDisclaimerCheck], qui passe à la version « grande valeur » au-delà
/// de 500 € ([highValue], calculé par l'écran). Ces trois champs sont
/// partagés avec la proposition d'une commande en ligne.
///
/// L'écran ne possède aucun état métier : contrôleurs et notifiers viennent de
/// `CreateBidScreen`, qui en tire le destinataire, `parcelValue` et
/// `customsRiskAcknowledged`, et passe la liste [highlighted] des champs à
/// entourer d'orange. Seul le premier champ signalé (dans l'ordre
/// d'affichage) défile, prend le focus et fait vibrer.
class RecipientStep extends StatefulWidget {
  const RecipientStep({
    super.key,
    required this.recipient,
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.valueCtrl,
    required this.currency,
    required this.highValue,
    required this.customsAccepted,
    required this.yadonyAccount,
    required this.highlighted,
    required this.attempt,
    this.fallbackCity,
    this.fallbackCountry,
    this.onPhoneFocusLost,
    this.onValueFocusLost,
    this.showValue = true,
    @visibleForTesting this.createRecipientBloc,
    @visibleForTesting this.openDesignateSheet,
  });

  final RecipientSectionController recipient;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;

  /// Valeur estimée, dans la devise du trajet ([currency]).
  final TextEditingController valueCtrl;
  final SupportedCurrency currency;

  /// Valeur au-delà de 500 € (équivalent) : encart « grande valeur ».
  /// Franchir le seuil dans un sens ou l'autre décoche [customsAccepted].
  final bool highValue;

  /// Case de l'encart douane.
  final ValueNotifier<bool> customsAccepted;

  /// Case « Le destinataire a un compte Yadony ».
  final ValueNotifier<bool> yadonyAccount;

  /// Champs manquants à entourer d'orange (vide avant le premier « Suivant »).
  final Set<CreateBidField> highlighted;

  /// Compteur d'essais de « Suivant », transmis aux cadres orange.
  final int attempt;

  /// Ville et pays d'arrivée du trajet : complètent le destinataire enregistré
  /// dans le carnet.
  final String? fallbackCity;
  final String? fallbackCountry;

  /// Le téléphone perd le focus : l'écran le réécrit au format international.
  final VoidCallback? onPhoneFocusLost;

  /// La valeur perd le focus.
  final VoidCallback? onValueFocusLost;

  /// Champ de la valeur affiché. Faux pour un achat en ligne : la valeur de
  /// la commande se saisit à l'écran 2, l'encart douane reste ici.
  final bool showValue;

  @visibleForTesting
  final RecipientBloc Function()? createRecipientBloc;

  @visibleForTesting
  final Future<DesignatedUser?> Function(BuildContext)? openDesignateSheet;

  @override
  State<RecipientStep> createState() => _RecipientStepState();
}

class _RecipientStepState extends State<RecipientStep> {
  // Focus de la valeur : bookkeeping local de saisie, aucun état métier. Le
  // nom et le téléphone ont le leur dans [BidRecipientSection].
  final _valueFocus = FocusNode();

  @override
  void didUpdateWidget(RecipientStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Une signature donnée pour un texte ne vaut pas pour l'autre. L'écran
    // décoche déjà en écoutant la valeur : ici, rien ne change dans ce cas.
    // Après l'image et non pendant le build : un écouteur hors de ce
    // sous-arbre (barre du bas) se marquerait à reconstruire en plein build.
    if (widget.highValue == oldWidget.highValue) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.customsAccepted.value) {
        widget.customsAccepted.value = false;
      }
    });
  }

  @override
  void dispose() {
    _valueFocus.dispose();
    super.dispose();
  }

  /// Nom et téléphone affichés : ni compte coché, ni compte choisi.
  bool get _manualFieldsShown =>
      !widget.yadonyAccount.value && widget.recipient.username == null;

  /// Premier champ signalé dans l'ordre d'affichage : lui seul défile, prend
  /// le focus et fait vibrer. Téléphone vide et téléphone invalide partagent
  /// le même cadre.
  CreateBidField? _firstMissing() {
    final h = widget.highlighted;
    if (h.contains(CreateBidField.recipientAccount)) {
      return CreateBidField.recipientAccount;
    }
    if (_manualFieldsShown) {
      if (h.contains(CreateBidField.recipientName)) {
        return CreateBidField.recipientName;
      }
      if (h.contains(CreateBidField.recipientPhone) ||
          h.contains(CreateBidField.recipientPhoneInvalid)) {
        return CreateBidField.recipientPhone;
      }
    }
    if (widget.showValue && h.contains(CreateBidField.parcelValue)) {
      return CreateBidField.parcelValue;
    }
    if (h.contains(CreateBidField.customs)) return CreateBidField.customs;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = widget.highlighted;

    return ListenableBuilder(
      // Le premier champ signalé dépend des champs affichés.
      listenable: Listenable.merge([
        widget.yadonyAccount,
        widget.recipient.designatedUsername,
      ]),
      builder: (context, _) {
        final first = _firstMissing();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.bidWizardRecipientTitle,
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.15,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.base),
            BidRecipientSection(
              recipient: widget.recipient,
              nameCtrl: widget.nameCtrl,
              phoneCtrl: widget.phoneCtrl,
              yadonyAccount: widget.yadonyAccount,
              highlighted: h,
              attempt: widget.attempt,
              scrollTarget: first,
              fallbackCity: widget.fallbackCity,
              fallbackCountry: widget.fallbackCountry,
              onPhoneFocusLost: widget.onPhoneFocusLost,
              // Relais des overrides de test de cet écran (null en prod).
              // ignore: invalid_use_of_visible_for_testing_member
              createRecipientBloc: widget.createRecipientBloc,
              // ignore: invalid_use_of_visible_for_testing_member
              openDesignateSheet: widget.openDesignateSheet,
            ),
            if (widget.showValue) ...[
              const SizedBox(height: DonySpacing.md),
              BidParcelValueField(
                active: h.contains(CreateBidField.parcelValue),
                attempt: widget.attempt,
                scrollTarget: first == CreateBidField.parcelValue,
                focusNode: _valueFocus,
                controller: widget.valueCtrl,
                currency: widget.currency,
                highValue: widget.highValue,
                onFocusLost: widget.onValueFocusLost,
              ),
            ],
            const SizedBox(height: DonySpacing.md),
            BidDisclaimerCheck(
              active: h.contains(CreateBidField.customs),
              attempt: widget.attempt,
              scrollTarget: first == CreateBidField.customs,
              accepted: widget.customsAccepted,
              highValue: widget.highValue,
              currency: widget.currency,
            ),
          ],
        );
      },
    );
  }
}
