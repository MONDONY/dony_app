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

    test('écran colis : article de grille tient lieu de contenu', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(contents: {}, hasGridItems: true),
        ),
        isEmpty,
      );
    });

    test(
      'rien de coché mais des articles hors grille (négociation) → rien',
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
          isEmpty,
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

    test('« Autre » vide mais Vêtements coché → rien', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          base.copyWith(otherSelected: true, otherText: ''),
        ),
        isEmpty,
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

  group('achat en ligne', () {
    // Achat en ligne complet : boutique, date, valeur, contenu et capture du
    // panier jointe. Aucune photo du colis.
    final shopping = const CreateBidSnapshot.complete().copyWith(
      isShopping: true,
      readyPhotos: 0,
      merchantName: 'Zara',
      deliveryDate: DateTime(2026, 12, 15),
      cartCapturePath: '/tmp/panier.png',
      cartCaptureReady: true,
    );

    test('complet : rien ne manque, sans photo du colis', () {
      expect(missingFieldsFor(CreateBidStep.parcel, shopping), isEmpty);
    });

    test(
      'la photo du colis n\'est jamais demandée, même en cours d\'envoi',
      () {
        expect(
          missingFieldsFor(
            CreateBidStep.parcel,
            shopping.copyWith(readyPhotos: 0, uploadingPhotos: 1),
          ),
          isEmpty,
        );
      },
    );

    test('vide : boutique, contenu, valeur, date et panier, dans l\'ordre '
        'de l\'écran', () {
      final empty = shopping.copyWith(
        merchantName: '   ',
        deliveryDate: null,
        parcelValue: null,
        contents: const {},
        cartCapturePath: null,
        cartCaptureReady: false,
      );
      expect(missingFieldsFor(CreateBidStep.parcel, empty), [
        CreateBidField.merchant,
        CreateBidField.content,
        CreateBidField.parcelValue,
        CreateBidField.deliveryDate,
        CreateBidField.cartProof,
      ]);
    });

    test('valeur à 0 : parcelValue à l\'écran 2', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          shopping.copyWith(parcelValue: 0),
        ),
        [CreateBidField.parcelValue],
      );
    });

    test('cartProof present with nothing', () {
      // Ni article ni capture : le lien du panier n'existe plus (D2).
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          shopping.copyWith(
            cartCapturePath: null,
            cartCaptureReady: false,
            itemCount: 0,
          ),
        ),
        [CreateBidField.cartProof],
      );
    });

    test('cartProof absent with one item', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          shopping.copyWith(
            cartCapturePath: null,
            cartCaptureReady: false,
            itemCount: 1,
          ),
        ),
        isEmpty,
      );
    });

    test('un article et une capture qui ne part pas : rien ne manque', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          shopping.copyWith(cartCaptureReady: false, itemCount: 2),
        ),
        isEmpty,
      );
    });

    test(
      'capture en cours d\'envoi sans article : cartProof reste signalé',
      () {
        expect(
          missingFieldsFor(
            CreateBidStep.parcel,
            shopping.copyWith(cartCaptureReady: false),
          ),
          [CreateBidField.cartProof],
        );
      },
    );

    test('capture seule, sans article : elle suffit', () {
      expect(
        missingFieldsFor(CreateBidStep.parcel, shopping.copyWith(itemCount: 0)),
        isEmpty,
      );
    });

    test('itemImagesUploading blocks the screen while an upload runs', () {
      final uploading = shopping.copyWith(
        cartCapturePath: null,
        cartCaptureReady: false,
        itemCount: 3,
        itemImagesUploading: true,
      );
      expect(missingFieldsFor(CreateBidStep.parcel, uploading), [
        CreateBidField.itemImagesUploading,
      ]);
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          uploading.copyWith(itemImagesUploading: false),
        ),
        isEmpty,
      );
    });

    test(
      'capture exigée après un refus du back (ancien contrat) : les '
      'articles ne suffisent plus, seule la capture prête lève cartProof',
      () {
        final required = shopping.copyWith(
          cartCapturePath: null,
          cartCaptureReady: false,
          itemCount: 2,
          captureRequired: true,
        );
        expect(missingFieldsFor(CreateBidStep.parcel, required), [
          CreateBidField.cartProof,
        ]);
        expect(
          missingFieldsFor(
            CreateBidStep.parcel,
            required.copyWith(cartCapturePath: '/tmp/panier.png'),
          ),
          [CreateBidField.cartProof],
          reason: 'capture encore en cours d envoi',
        );
        expect(
          missingFieldsFor(
            CreateBidStep.parcel,
            required.copyWith(
              cartCapturePath: '/tmp/panier.png',
              cartCaptureReady: true,
            ),
          ),
          isEmpty,
        );
      },
    );

    test('itemImagesUploading juste après cartProof', () {
      expect(
        CreateBidField.values.indexOf(CreateBidField.itemImagesUploading),
        CreateBidField.values.indexOf(CreateBidField.cartProof) + 1,
      );
    });

    test('colis ordinaire : les envois d images d articles sont ignorés', () {
      expect(
        missingFieldsFor(
          CreateBidStep.parcel,
          const CreateBidSnapshot.complete().copyWith(
            itemImagesUploading: true,
          ),
        ),
        isEmpty,
      );
    });

    test('écran 3 : la valeur n\'y est plus demandée', () {
      expect(
        missingFieldsFor(
          CreateBidStep.recipient,
          shopping.copyWith(parcelValue: null),
        ),
        isEmpty,
      );
    });

    test('colis ordinaire : les champs d\'achat sont ignorés', () {
      final ordinary = const CreateBidSnapshot.complete().copyWith(
        merchantName: '',
        deliveryDate: null,
        cartCapturePath: null,
      );
      expect(missingFieldsFor(CreateBidStep.parcel, ordinary), isEmpty);
      expect(
        missingFieldsFor(
          CreateBidStep.recipient,
          ordinary.copyWith(parcelValue: null),
        ),
        [CreateBidField.parcelValue],
      );
    });

    test('copyWith : null explicite efface la date et la capture', () {
      final cleared = shopping.copyWith(
        deliveryDate: null,
        cartCapturePath: null,
      );
      expect(cleared.deliveryDate, isNull);
      expect(cleared.cartCapturePath, isNull);
      expect(
        shopping.copyWith(weightKg: 2).deliveryDate,
        DateTime(2026, 12, 15),
      );
    });
  });
}
