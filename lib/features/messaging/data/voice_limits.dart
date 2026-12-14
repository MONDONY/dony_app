/// Un message vocal dure de 1 à 60 secondes (YADO-2249). Miroir du back
/// (`ConversationVoiceService.MIN_DURATION_MS` / `MAX_DURATION_MS`), qui refuse
/// toute durée déclarée hors de ces bornes (422 `invalid-voice-duration`).
const kVoiceMinDuration = Duration(seconds: 1);
const kVoiceMaxDuration = Duration(seconds: 60);
