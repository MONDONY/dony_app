import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_photo.dart';
import 'package:flutter_test/flutter_test.dart';

ConversationModel _model(Map<String, dynamic> extra) =>
    ConversationModel.fromJson({
      'id': 'c1',
      'bidId': 'b1',
      'firestoreConversationId': 'fs1',
      'otherParticipant': {'id': 'u2', 'name': 'Awa'},
      ...extra,
    });

void main() {
  test('ancien back : ni vocaux à part, ni nature du colis', () {
    final c = _model({'mediaAllowed': true});
    expect(c.voiceAllowed, isNull);
    expect(c.parcelKind, isNull);
    expect(c.isShoppingDeal, isFalse);
  });

  test('achat en ligne : la conversation s ouvre avec sa demande', () {
    final c = _model({
      'mediaAllowed': true,
      'voiceAllowed': false,
      'parcelKind': 'SHOPPING',
    });
    expect(c.voiceAllowed, isFalse);
    expect(c.isShoppingDeal, isTrue);
    // Une copie (sourdine, lecture) garde les deux.
    final copy = c.copyWith(hasUnread: true);
    expect(copy.voiceAllowed, isFalse);
    expect(copy.isShoppingDeal, isTrue);
  });

  test('jamais pour un colis ordinaire, le destinataire, une question ou un '
      'fil sans colis', () {
    for (final extra in [
      {'parcelKind': 'STANDARD'},
      {'parcelKind': 'SHOPPING', 'kind': 'RECIPIENT_TRAVELER'},
      {'parcelKind': 'SHOPPING', 'kind': 'INQUIRY'},
      {'parcelKind': 'SHOPPING', 'bidId': null},
      {'parcelKind': ''},
    ]) {
      expect(_model(extra).isShoppingDeal, isFalse, reason: '$extra');
    }
  });

  test('vocaux : ceux du back ; sans lui, comme les photos ; jamais sans '
      'photos', () {
    bool can({required bool media, bool? voice}) => ChatLoaded(
      const [],
      mediaAllowed: media,
      voiceAllowed: voice,
    ).canSendVoice;
    expect(can(media: true), isTrue);
    expect(can(media: true, voice: false), isFalse);
    expect(can(media: true, voice: true), isTrue);
    expect(can(media: false, voice: true), isFalse);
    expect(can(media: false), isFalse);
  });

  test('micro : grisé quand seules les photos sont permises, sinon comme '
      'elles', () {
    ChatAttachState mic(ChatAttachState attach, {required bool voice}) =>
        chatMicStateFor(attach, voiceAllowed: voice);
    expect(mic(ChatAttachState.enabled, voice: false), ChatAttachState.locked);
    expect(mic(ChatAttachState.enabled, voice: true), ChatAttachState.enabled);
    expect(mic(ChatAttachState.locked, voice: false), ChatAttachState.locked);
    expect(mic(ChatAttachState.hidden, voice: false), ChatAttachState.hidden);
  });
}
