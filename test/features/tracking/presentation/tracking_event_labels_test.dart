import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/presentation/tracking_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  TrackingEventModel event(
    String type, {
    double? gpsLat,
    String? gpsLabel,
    ScanMethod? scanMethod,
    String? photoUrl,
    String? step,
    String? serverStepLabel,
    String? storeName,
  }) => TrackingEventModel(
    id: 'ev-1',
    bidId: 'bid-1',
    eventType: type,
    scannedAt: DateTime(2026, 10, 6, 14, 5),
    createdAt: DateTime(2026, 10, 6, 14, 5),
    gpsLat: gpsLat,
    gpsLon: gpsLat == null ? null : 2.3522,
    gpsLabel: gpsLabel,
    scanMethod: scanMethod,
    photoUrl: photoUrl,
    step: step,
    serverStepLabel: serverStepLabel,
    storeName: storeName,
  );

  group('TrackingEventL10n.stepLabel', () {
    test('DEPART — fr', () {
      expect(event('DEPART').stepLabel(fr), 'Colis récupéré');
    });
    test('DEPART — en', () {
      expect(event('DEPART').stepLabel(en), 'Parcel collected');
    });
    test('TRANSIT — fr', () {
      expect(event('TRANSIT').stepLabel(fr), 'En transit');
    });
    test('TRANSIT — en', () {
      expect(event('TRANSIT').stepLabel(en), 'In transit');
    });
    test('ARRIVEE — fr', () {
      expect(event('ARRIVEE').stepLabel(fr), 'Arrivée confirmée');
    });
    test('ARRIVEE — en', () {
      expect(event('ARRIVEE').stepLabel(en), 'Arrival confirmed');
    });
    test('code inconnu — rendu tel quel', () {
      expect(event('CUSTOM_EVENT').stepLabel(fr), 'CUSTOM_EVENT');
    });

    // T6 : le back traduit l'étape (`stepLabel`) ; l'app ne la reconstruit
    // jamais quand elle est là.
    test('label_prefers_stepLabel_then_falls_back', () {
      expect(
        event(
          'TRANSIT',
          step: 'STORE_ARRIVAL',
          serverStepLabel: 'Arrivé au magasin · Magasin de Dakar',
        ).stepLabel(fr),
        'Arrivé au magasin · Magasin de Dakar',
      );
      // Libellé vide : repli sur l'étape connue de l'app.
      expect(
        event(
          'TRANSIT',
          step: 'STORE_ARRIVAL',
          serverStepLabel: ' ',
        ).stepLabel(fr),
        'Arrivé au magasin',
      );
      expect(
        event('TRANSIT', step: 'STORE_ARRIVAL').stepLabel(en),
        'Arrived at the store',
      );
      // Ancien back : rien de neuf, libellé d'avant.
      expect(event('DEPART').stepLabel(fr), 'Colis récupéré');
      // Étape inconnue sans libellé : l'ancien nom (`eventType`) sert.
      expect(event('TRANSIT', step: 'FUTURE_STEP').stepLabel(fr), 'En transit');
    });

    // Revue finale : le back envoie `stepLabel` à tous, drapeau éteint
    // compris. Seules les étapes de magasin le prennent ; les autres gardent
    // les libellés de l'app d'avant les magasins.
    test('ordinary_step_ignores_server_label_fr_en', () {
      for (final (type, frLabel, enLabel) in [
        ('DEPART', 'Colis récupéré', 'Parcel collected'),
        ('TRANSIT', 'En transit', 'In transit'),
        ('ARRIVEE', 'Arrivée confirmée', 'Arrival confirmed'),
      ]) {
        final e = event(type, step: type, serverStepLabel: 'En route');
        expect(e.stepLabel(fr), frLabel);
        expect(e.stepLabel(en), enLabel);
      }
      // Étape inconnue d'un back plus récent : l'ancien nom, pas le libellé.
      expect(
        event(
          'TRANSIT',
          step: 'FUTURE_STEP',
          serverStepLabel: 'Livré',
        ).stepLabel(fr),
        'En transit',
      );
    });

    test('store_step_uses_server_label', () {
      expect(
        event(
          'DEPART',
          storeName: 'Magasin de Paris',
          serverStepLabel: 'Au magasin · Magasin de Paris',
        ).stepLabel(en),
        'Au magasin · Magasin de Paris',
      );
      // Magasin sans libellé du back : libellé de l'app d'avant.
      expect(
        event('DEPART', storeName: 'Magasin de Paris').stepLabel(fr),
        'Colis récupéré',
      );
    });

    test('trackingStepLabel connaît STORE_ARRIVAL', () {
      expect(trackingStepLabel(fr, 'STORE_ARRIVAL'), 'Arrivé au magasin');
      expect(trackingStepLabel(en, 'STORE_ARRIVAL'), 'Arrived at the store');
    });
  });

  group('TrackingEventL10n.locationLabel', () {
    test('gpsLabel présent — rendu tel quel', () {
      expect(
        event('TRANSIT', gpsLat: 48.8566, gpsLabel: 'Paris').locationLabel(fr),
        'Paris',
      );
    });

    test('gpsLabel vide, coordonnées présentes — repli GPS (fr)', () {
      expect(
        event('TRANSIT', gpsLat: 48.8566).locationLabel(fr),
        'Lieu GPS enregistré',
      );
    });

    test('gpsLabel vide, coordonnées présentes — repli GPS (en)', () {
      expect(
        event('TRANSIT', gpsLat: 48.8566).locationLabel(en),
        'GPS location recorded',
      );
    });

    test('ni gpsLabel ni coordonnées — null', () {
      expect(event('TRANSIT').locationLabel(fr), isNull);
    });
  });

  group('TrackingEventL10n.methodLabel', () {
    test('QR', () {
      expect(
        event('DEPART', scanMethod: ScanMethod.qr).methodLabel(fr),
        'Validé par scan du QR',
      );
      expect(
        event('DEPART', scanMethod: ScanMethod.qr).methodLabel(en),
        'Validated by scanning the QR code',
      );
    });

    test('numéro avec photo', () {
      expect(
        event(
          'TRANSIT',
          scanMethod: ScanMethod.manual,
          photoUrl: 'https://cdn/p.jpg',
        ).methodLabel(fr),
        "Validé avec le numéro, photo à l'appui",
      );
    });

    test('numéro sans photo', () {
      expect(
        event('TRANSIT', scanMethod: ScanMethod.manual).methodLabel(fr),
        'Validé avec le numéro',
      );
    });

    test('provenance inconnue : rien', () {
      expect(event('TRANSIT').methodLabel(fr), isNull);
    });
  });
}
