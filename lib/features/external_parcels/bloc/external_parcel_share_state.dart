part of 'external_parcel_share_cubit.dart';

enum ExternalParcelShareStatus {
  loading,
  loaded,

  /// 410 : colis clos depuis trop longtemps, contacts effacés. Rien à envoyer.
  gone,
  failure,
}

/// Geste de partage choisi, pour la mesure (`external_parcel_shared`).
enum ExternalParcelShareChannel {
  /// Conversation WhatsApp avec le numéro du colis.
  whatsapp('whatsapp'),

  /// WhatsApp sans conversation (numéro non international) : choix du contact.
  whatsappShare('whatsapp_share'),
  sms('sms'),
  copy('copy');

  const ExternalParcelShareChannel(this.analyticsName);

  final String analyticsName;
}

class ExternalParcelShareState extends Equatable {
  const ExternalParcelShareState({
    this.status = ExternalParcelShareStatus.loading,
    this.share,
    this.error,
  });

  final ExternalParcelShareStatus status;
  final ExternalParcelShare? share;
  final Object? error;

  @override
  List<Object?> get props => [status, share, error];
}
