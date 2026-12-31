/// Par où le serveur a envoyé le code de connexion : le pays du numéro décide.
enum PhoneCodeChannel {
  sms,
  whatsapp;

  /// Champ `channel` de `POST /auth/sms-otp/send`. Absent (serveur d'avant
  /// WhatsApp) ou inconnu : [sms], les textes d'origine.
  static PhoneCodeChannel fromJson(Object? value) =>
      value == 'WHATSAPP' ? whatsapp : sms;
}
