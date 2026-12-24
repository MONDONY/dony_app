/// Routes ouvertes depuis les écrans d'achat en ligne, sans importer les
/// écrans qui les déclarent.
library;

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter/foundation.dart';

/// Réception d'un achat en ligne par le voyageur (`extra` = la fiche du
/// colis), déclarée dans `router.dart` avant `/bids/:bidId`.
const kShoppingReceptionRoute = '/bids/:bidId/shopping/reception';

/// Chemin de la réception du colis [bidId].
String shoppingReceptionPath(String bidId) => '/bids/$bidId/shopping/reception';

/// Vitrine Shopping (liste des boutiques), ouverte par la tuile « Shopping »
/// du nouvel accueil quand la fonction est allumée.
const kShoppingHomeRoute = '/shopping';

/// Site du marchand dans l'app (`extra` = [ShoppingSiteArgs], jamais de
/// paramètre d'URL : l'adresse de la page ne passe jamais en query).
const kShoppingSiteRoute = '/shopping/site';

/// Rendu par le site du marchand quand la commande du colis vient d'y être
/// enregistrée : l'écran d'où il a été ouvert montre alors le suivi.
const kShoppingSiteOrdered = 'ordered';

/// Ce que l'écran du site marchand reçoit en `extra` de route.
///
/// [merchantCode] : code d'une boutique de la vitrine, `null` pour un « Autre
/// site ». [startUrl] : adresse `https` à ouvrir, déjà validée
/// (`parseShoppingSiteUrl` ou adresse de la boutique). [bidId] : colis
/// « achat en ligne » pour lequel on commande (« Commander chez »), `null`
/// depuis la vitrine.
@immutable
class ShoppingSiteArgs {
  const ShoppingSiteArgs({
    this.merchantCode,
    required this.startUrl,
    this.bidId,
  });

  final String? merchantCode;
  final Uri startUrl;
  final String? bidId;

  @override
  bool operator ==(Object other) =>
      other is ShoppingSiteArgs &&
      other.merchantCode == merchantCode &&
      other.startUrl == startUrl &&
      other.bidId == bidId;

  @override
  int get hashCode => Object.hash(merchantCode, startUrl, bidId);

  /// Jamais l'adresse : elle peut porter un jeton de session et finirait dans
  /// un journal.
  @override
  String toString() => 'ShoppingSiteArgs(${merchantCode ?? 'other'})';
}

/// Le site du marchand (`/shopping/site`) peut-il s'ouvrir avec [args] ?
///
/// Depuis la vitrine ou « Ma liste » (point d'entrée, sans colis) : le
/// Shopping doit être visible pour ce compte ([shoppingVisible] :
/// interrupteur du back ET drapeau PostHog `shopping-achat-en-ligne`).
///
/// Pour un colis déjà créé ([ShoppingSiteArgs.bidId], « Commander chez » de
/// la fiche) : l'interrupteur du back seul ([shoppingEnabled]), comme le
/// reste de la fiche. L'expéditeur termine sa commande même s'il est sorti
/// de la liste du drapeau, ou si PostHog ne répond pas.
bool shoppingSiteRouteOpen(ShoppingSiteArgs? args) =>
    args?.bidId != null ? shoppingEnabled() : shoppingVisible();

/// « Choisir un voyageur » : trajets en avion compatibles avec la
/// livraison du marchand, ouverts par « Trouver un voyageur » de « Ma
/// sélection » (`extra` = [ShoppingTripsArgs]). Sans `extra` (restauration,
/// lien), renvoi à la vitrine.
const kShoppingTripsRoute = '/shopping/voyageurs';

/// Ce que l'écran « Choisir un voyageur » reçoit en `extra` : le
/// brouillon d'une seule boutique posé par « Trouver un voyageur ».
@immutable
class ShoppingTripsArgs {
  const ShoppingTripsArgs({required this.draft, this.choice, this.destination});

  /// Nouvelle commande : le voyageur et la ville de l'accueil Shopping. Pas
  /// pour « Trouver un autre voyageur » d'un colis refusé, qui peut aller
  /// ailleurs et dont le voyageur choisi est peut-être celui qui a refusé.
  factory ShoppingTripsArgs.forNewOrder(ShoppingCartDraft draft) {
    final choice = ShoppingTripChoiceStore.value;
    return ShoppingTripsArgs(
      draft: draft,
      choice: choice,
      destination:
          choice?.destination ?? getItSafe<ShoppingDestinationMemory>()?.last,
    );
  }

  final ShoppingCartDraft draft;

  /// Voyageur déjà choisi sur l'accueil Shopping : revérifié à l'ouverture,
  /// la proposition s'ouvre alors avec lui. Nul (rien de choisi, ou « Trouver
  /// un autre voyageur » après un refus) : la liste des voyageurs.
  final ShoppingTripChoice? choice;

  /// Ville de livraison de l'accueil Shopping, aussi quand personne n'y part.
  /// Nulle : le pays du lecteur.
  final ShoppingDestination? destination;

  @override
  bool operator ==(Object other) =>
      other is ShoppingTripsArgs &&
      identical(other.draft, draft) &&
      other.choice == choice &&
      other.destination == destination;

  @override
  int get hashCode => Object.hash(identityHashCode(draft), choice, destination);

  /// Le code de la boutique et le nombre d'articles seulement
  /// ([ShoppingCartDraft.toString]) : jamais un nom ni une adresse.
  @override
  String toString() => 'ShoppingTripsArgs($draft)';
}

/// « Réserver » : proposition d'achat à un voyageur, SANS
/// paiement, ouverte par le tap sur un trajet de « Voyageurs pour votre
/// commande » (`extra` = [ShoppingProposalArgs]). Sans `extra`
/// (restauration, lien), renvoi à la vitrine.
const kShoppingProposalRoute = '/shopping/proposer';

/// « Faites livrer chez Moussa » : l'adresse du voyageur pour le colis
/// [bidId], avant tout accès au site du marchand. Pilotée par un achat déjà
/// créé, elle ne suit pas la visibilité du Shopping.
const kShoppingAddressRoute = '/shopping/adresse/:bidId';

String shoppingAddressLocation(String bidId) => '/shopping/adresse/$bidId';

/// Ce que « Réserver » rend à « Choisir un voyageur »
/// en se fermant (`pop`).
enum ShoppingProposalResult {
  /// La date de livraison ne tient plus (422 `shopping-delivery-too-early`
  /// ou `shopping-delivery-fixed`), ou un accord attend déjà le paiement
  /// sans fil retrouvé : la vue des voyageurs se relit.
  reloadTrips,
}

/// Ce que la proposition reçoit : le brouillon, le trajet choisi et la date
/// de livraison retenue chez le voyageur (celle de la vue, que le back
/// revérifie à la création).
@immutable
class ShoppingProposalArgs {
  const ShoppingProposalArgs({
    required this.draft,
    required this.trip,
    required this.deliveryDate,
    this.maxKg,
  });

  final ShoppingCartDraft draft;
  final AnnouncementModel trip;
  final DateTime deliveryDate;

  /// Poids maximum que ce voyageur accepte par commande, nul sans maximum.
  final double? maxKg;

  /// Code de la boutique et identifiant technique du trajet : jamais un nom,
  /// une adresse ni un téléphone.
  @override
  String toString() => 'ShoppingProposalArgs($draft, trip: ${trip.id})';
}
