import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tout rempli, au kilo, 5 kg : chaque test dégrade un seul champ.
  const base = CreateBidSnapshot.complete();

  group('missingFieldsFor', () {
    test('écran poids : 0 kg sans article → weight', () {
      expect(
        missingFieldsFor(CreateBidStep.weight, base.copyWith(weightKg: 0)),
        [CreateBidField.weight],
      );
    });

    test('écran poids : grille seule sans article → gridItems', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(
            kgPricing: false,
            gridOnly: true,
            hasGridItems: false,
            weightKg: 0,
          ),
        ),
        [CreateBidField.gridItems],
      );
    });

    test('écran poids : 0 kg mais un article de grille → rien', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(weightKg: 0, hasGridItems: true),
        ),
        isEmpty,
      );
    });

    test('écran poids : 0 kg mais un article libre → rien', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(weightKg: 0, hasCustomItems: true),
        ),
        isEmpty,
      );
    });

    test('grille seule : un article libre suffit', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(
            kgPricing: false,
            gridOnly: true,
            hasGridItems: false,
            hasCustomItems: true,
          ),
        ),
        isEmpty,
      );
    });

    test('ni tarif au kilo ni grille, 0 kg sans article → gridItems', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(kgPricing: false, gridOnly: false, weightKg: 0),
        ),
        [CreateBidField.gridItems],
      );
    });

    test('ni tarif au kilo ni grille : un article hors grille suffit', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(
            kgPricing: false,
            gridOnly: false,
            weightKg: 0,
            hasCustomItems: true,
          ),
        ),
        isEmpty,
      );
    });

    test('négociation sans prix → proposalPrice', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(negotiation: true, proposalPrice: null),
        ),
        [CreateBidField.proposalPrice],
      );
    });

    test('négociation avec prix à 0 → proposalPrice', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(negotiation: true, proposalPrice: 0),
        ),
        [CreateBidField.proposalPrice],
      );
    });

    test('négociation avec prix → rien', () {
      expect(
        missingFieldsFor(
          CreateBidStep.weight,
          base.copyWith(negotiation: true, proposalPrice: 30),
        ),
        isEmpty,
      );
    });

    test('écran colis : ni photo ni contenu → photo puis content', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(readyPhotos: 0, contents: {}),
        ),
        [CreateBidField.photo, CreateBidField.content],
      );
    });

    test('écran colis : photo en cours d\'envoi → photoUploading', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(readyPhotos: 0, uploadingPhotos: 1),
        ),
        [CreateBidField.photoUploading],
      );
    });

    test('écran colis : un article de grille ne dispense pas du contenu', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(contents: {}, hasGridItems: true),
        ),
        [CreateBidField.content],
      );
    });

    test(
      'rien de coché mais des articles hors grille (négociation) → content',
      () {
        expect(
          missingFieldsFor(
            CreateBidStep.parcel,
            base.copyWith(
              contents: {},
              negotiation: true,
              hasCustomItems: true,
            ),
          ),
          [CreateBidField.content],
        );
      },
    );

    test('« Autre » seul et vide → otherContent', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(contents: {}, otherSelected: true, otherText: ' '),
        ),
        [CreateBidField.otherContent],
      );
    });

    test('R11 : « Autre » nomme un contenu refusé → otherContent, même avec '
        'un contenu coché', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(
            otherSelected: true,
            otherText: 'Alcool',
            otherRefused: true,
          ),
        ),
        [CreateBidField.otherContent],
      );
    });

    test('R11 : refus ignoré quand « Autre » n\'est pas coché', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(otherText: 'Alcool', otherRefused: true),
        ),
        isEmpty,
      );
    });

    test('« Autre » vide avec Vêtements coché → otherContent', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(otherSelected: true, otherText: ''),
        ),
        [CreateBidField.otherContent],
      );
    });

    test('suggestion de grille en attente → gridSuggestion', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(pendingGridSuggestion: true),
        ),
        [CreateBidField.gridSuggestion],
      );
    });

    test(
      'destinataire vide, valeur vide, case non cochée → 4 champs dans l\'ordre',
      () {
        expect(
          missingFieldsFor(
            CreateBidStep.recipient,
            base.copyWith(
              recipientName: '',
              recipientPhone: '',
              parcelValue: null,
              customsAccepted: false,
            ),
          ),
          [
            CreateBidField.recipientName,
            CreateBidField.recipientPhone,
            CreateBidField.parcelValue,
            CreateBidField.customs,
          ],
        );
      },
    );

    test('valeur du colis à 0 → parcelValue', () {
      expect(
        missingFieldsFor(
          CreateBidStep.recipient,
          base.copyWith(parcelValue: 0),
        ),
        [CreateBidField.parcelValue],
      );
    });

    test('téléphone saisi mais invalide → recipientPhoneInvalid', () {
      expect(
        missingFieldsFor(
          CreateBidStep.recipient,
          base.copyWith(recipientPhoneValid: false),
        ),
        [CreateBidField.recipientPhoneInvalid],
      );
    });

    test(
      'compte Yadony coché sans compte choisi → recipientAccount, nom et téléphone ignorés',
      () {
        expect(
          missingFieldsFor(
            CreateBidStep.recipient,
            base.copyWith(
              recipientIsYadonyUser: true,
              recipientUsername: null,
              recipientName: '',
            ),
          ),
          [CreateBidField.recipientAccount],
        );
      },
    );

    test('compte Yadony choisi → rien sur le destinataire', () {
      expect(
        missingFieldsFor(
          CreateBidStep.recipient,
          base.copyWith(
            recipientIsYadonyUser: true,
            recipientUsername: 'awa',
            recipientName: '',
            recipientPhone: '',
          ),
        ),
        isEmpty,
      );
    });

    test('récapitulatif : jamais rien', () {
      expect(
        missingFieldsFor(
          CreateBidStep.summary,
          const CreateBidSnapshot.empty(),
        ),
        isEmpty,
      );
    });

    test('écran complet → rien, sur chaque écran', () {
      for (final step in CreateBidStep.values) {
        expect(missingFieldsFor(step, base), isEmpty, reason: step.name);
      }
    });
  });

  group('CreateBidSnapshot.copyWith', () {
    test('null explicite efface un champ nullable', () {
      final s = const CreateBidSnapshot.complete().copyWith(
        proposalPrice: 12,
        recipientUsername: 'awa',
        parcelValue: 40,
      );
      expect(s.proposalPrice, 12);
      final cleared = s.copyWith(
        proposalPrice: null,
        recipientUsername: null,
        parcelValue: null,
      );
      expect(cleared.proposalPrice, isNull);
      expect(cleared.recipientUsername, isNull);
      expect(cleared.parcelValue, isNull);
    });

    test('champ omis garde la valeur', () {
      final s = const CreateBidSnapshot.complete().copyWith(parcelValue: 40);
      expect(s.copyWith(weightKg: 2).parcelValue, 40);
    });
  });

  test('numéros d\'étape affichés (index + 1)', () {
    expect(CreateBidStep.weight.index + 1, 1);
    expect(CreateBidStep.summary.index + 1, 4);
  });
}
