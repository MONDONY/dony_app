import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Messages vocaux (YADO-2249) : lecture du document Firestore `VOICE`, écrit
/// par le back seulement.
void main() {
  Map<String, dynamic> doc({Map<String, dynamic> extra = const {}}) => {
    'senderId': 'uid1',
    'type': 'VOICE',
    'body': '🎤 Message vocal',
    'voiceKey': 'messaging/conv/m1_voice.m4a',
    'voiceDurationMs': 12000,
    'sentAt': '2026-12-14T10:00:00Z',
    ...extra,
  };

  test('un document VOICE devient un message vocal servi par le back', () {
    final m = MessageModel.fromFirestore('m1', doc());

    expect(m.type, MessageType.voice);
    expect(m.voiceKey, 'messaging/conv/m1_voice.m4a');
    expect(m.voiceDurationMs, 12000);
    expect(m.voiceExpired, isFalse);
    expect(m.isServerVoice, isTrue);
  });

  test('voiceExpired est lu quand le back a purgé le fichier', () {
    final m = MessageModel.fromFirestore(
      'm1',
      doc(extra: {'voiceExpired': true}),
    );

    expect(m.voiceExpired, isTrue);
    expect(m.isServerVoice, isTrue);
  });

  test(
    'sans clé ni durée valides, ce n’est pas un vocal servi par le back',
    () {
      final noKey = MessageModel.fromFirestore(
        'm1',
        doc(extra: {'voiceKey': ' '}),
      );
      expect(noKey.voiceKey, isNull);
      expect(noKey.isServerVoice, isFalse);

      final badDuration = MessageModel.fromFirestore(
        'm2',
        doc(extra: {'voiceDurationMs': 'long'}),
      );
      expect(badDuration.voiceDurationMs, isNull);
      // La clé suffit à servir le fichier ; la durée n'est qu'un affichage.
      expect(badDuration.isServerVoice, isTrue);
    },
  );

  test('le texte de repli du document n’est pas un message texte', () {
    final m = MessageModel.fromFirestore('m1', doc());

    expect(m.type, isNot(MessageType.text));
    expect(m.body, '🎤 Message vocal');
  });

  test('un vocal n’est jamais modifiable par son auteur', () {
    final m = MessageModel.fromFirestore('m1', doc());

    expect(m.isEditableBy('uid1', DateTime.utc(2026, 12, 14, 10, 1)), isFalse);
  });

  test('un type inconnu reste un message texte', () {
    final m = MessageModel.fromFirestore(
      'm1',
      doc(extra: {'type': 'AUDIO_FUTUR', 'body': 'x'}),
    );

    expect(m.type, MessageType.text);
    expect(m.isServerVoice, isFalse);
  });
}
