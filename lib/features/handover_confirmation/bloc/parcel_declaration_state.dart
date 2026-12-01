import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:equatable/equatable.dart';

enum ParcelDeclarationStatus { idle, submitting, success, failure }

/// Déclaration faite depuis la fiche du colis ou la conversation.
class ParcelDeclarationState extends Equatable {
  const ParcelDeclarationState({
    this.status = ParcelDeclarationStatus.idle,
    this.lastAction,
    this.photoPath,
    this.error,
  });

  final ParcelDeclarationStatus status;
  final DeclareAction? lastAction;

  /// Photo de la livraison prise, pas encore envoyée.
  final String? photoPath;
  final AppException? error;

  bool get submitting => status == ParcelDeclarationStatus.submitting;

  ParcelDeclarationState copyWith({
    ParcelDeclarationStatus? status,
    DeclareAction? lastAction,
    String? Function()? photoPath,
    AppException? Function()? error,
  }) => ParcelDeclarationState(
    status: status ?? this.status,
    lastAction: lastAction ?? this.lastAction,
    photoPath: photoPath != null ? photoPath() : this.photoPath,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [status, lastAction, photoPath, error];
}
