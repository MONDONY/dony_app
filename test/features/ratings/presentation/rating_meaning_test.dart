import 'dart:convert';
import 'dart:io';

import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/rating_meaning.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  group('ratingMeaning', () {
    for (final role in RaterRole.values) {
      for (var stars = 1; stars <= 5; stars++) {
        test('${role.name} $stars étoile(s) : titre et corps non vides', () {
          for (final l in [fr, en]) {
            final m = ratingMeaning(l, role, stars);
            expect(m.title.trim(), isNotEmpty);
            expect(m.body.trim(), isNotEmpty);
            expect(m.title, isNot(contains('—')));
            expect(m.body, isNot(contains('—')));
          }
        });
      }
    }

    test('titres FR et EN, identiques pour les deux rôles', () {
      const frTitles = [
        'très mauvais',
        'décevant',
        'correct',
        'bien',
        'parfait',
      ];
      const enTitles = ['very bad', 'disappointing', 'okay', 'good', 'perfect'];
      for (final role in RaterRole.values) {
        for (var i = 0; i < 5; i++) {
          expect(ratingMeaning(fr, role, i + 1).title, frTitles[i]);
          expect(ratingMeaning(en, role, i + 1).title, enTitles[i]);
        }
      }
    });

    test('le voyageur qui note l\'expéditeur : textes de la planche', () {
      expect(
        ratingMeaning(fr, RaterRole.traveler, 1).body,
        'Grave problème : colis non conforme, absent au rendez-vous ou '
        'comportement inacceptable.',
      );
      expect(
        ratingMeaning(fr, RaterRole.traveler, 5).body,
        'Ponctuel, colis conforme à ce qui était annoncé. Je recommande.',
      );
    });

    test('l\'expéditeur qui note le voyageur : textes de la planche', () {
      expect(
        ratingMeaning(fr, RaterRole.sender, 1).body,
        'Grave problème : colis perdu, abîmé ou jamais livré, ou '
        'comportement inacceptable.',
      );
      expect(
        ratingMeaning(fr, RaterRole.sender, 5).body,
        'Livré à l\'heure, en bon état, toujours joignable. Je recommande.',
      );
    });

    test('les deux rôles ont des corps différents à chaque étoile', () {
      for (var stars = 1; stars <= 5; stars++) {
        expect(
          ratingMeaning(fr, RaterRole.traveler, stars).body,
          isNot(ratingMeaning(fr, RaterRole.sender, stars).body),
        );
        expect(
          ratingMeaning(en, RaterRole.traveler, stars).body,
          isNot(ratingMeaning(en, RaterRole.sender, stars).body),
        );
      }
    });

    test('valeur hors de 1..5 : titre et corps vides', () {
      final m = ratingMeaning(fr, RaterRole.sender, 0);
      expect(m.title, '');
      expect(m.body, '');
      expect(ratingMeaning(fr, RaterRole.sender, 6).body, '');
    });
  });

  group('textes de la file d\'avis', () {
    for (final lang in ['fr', 'en']) {
      test('aucun tiret cadratin dans les clés rating* ($lang)', () {
        final arb =
            jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
                as Map<String, dynamic>;
        final offenders = <String>[];
        arb.forEach((key, value) {
          if (key.startsWith('@') || value is! String) return;
          if (RegExp('^rating(Meaning|Tag|Queue|PendingSheet)').hasMatch(key) &&
              value.contains('—')) {
            offenders.add(key);
          }
        });
        expect(offenders, isEmpty);
      });
    }

    test('textes de la file : minuscules comme le lot 2a', () {
      expect(fr.ratingQueueTitle, 'vos avis à donner');
      expect(fr.ratingQueueProgress(2, 3), '2 sur 3');
      expect(
        fr.ratingQueueQuestion('Awa'),
        'comment ça s\'est passé avec Awa ?',
      );
      expect(fr.ratingQueueNext('Awa'), 'suivant : Awa');
      expect(fr.ratingQueueSend, 'envoyer');
      expect(fr.ratingQueueLater, 'plus tard');
      expect(fr.ratingQueueReport, 'signaler');
      expect(fr.ratingQueueEmpty, 'rien à noter pour l\'instant');
      expect(fr.ratingPendingSheetCta, 'donner mes avis');
      expect(fr.ratingPendingSheetTitle(1), '1 avis à donner');
      expect(fr.ratingPendingSheetTitle(3), '3 avis à donner');
      expect(fr.ratingQueueDoneTitle(1), contains('votre avis est envoyé'));
      expect(fr.ratingQueueDoneTitle(2), contains('vos 2 avis sont envoyés'));
      expect(en.ratingQueueDoneTitle(2), contains('2 reviews'));
      expect(en.ratingPendingSheetTitle(1), '1 review to give');
      for (final l in [fr, en]) {
        for (final text in [
          l.ratingQueueHiddenNote,
          l.ratingQueueGoodTags,
          l.ratingQueueBadTags,
          l.ratingQueueComment,
          l.ratingPendingSheetBody,
          l.ratingPendingSheetDaysLeft(1),
          l.ratingPendingSheetDaysLeft(5),
        ]) {
          expect(text.trim(), isNotEmpty);
        }
      }
    });
  });
}
