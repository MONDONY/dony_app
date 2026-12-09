import 'dart:io';
import 'dart:ui' as ui;

import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PlacementStatus { idle, sending, sent, failed }

class PosterPlacementState extends Equatable {
  const PosterPlacementState({
    this.focalY = 0.5,
    this.imageSize,
    this.status = PlacementStatus.idle,
  });

  /// Partie visible dans le bandeau : 0 = haut de la photo, 1 = bas.
  final double focalY;

  /// Taille réelle de la photo ; nulle tant qu'elle n'est pas lue.
  final Size? imageSize;
  final PlacementStatus status;

  PosterPlacementState copyWith({
    double? focalY,
    Size? imageSize,
    PlacementStatus? status,
  }) => PosterPlacementState(
    focalY: focalY ?? this.focalY,
    imageSize: imageSize ?? this.imageSize,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [focalY, imageSize, status];
}

/// Lecture de la taille d'une photo locale (remplacée en test).
typedef ImageSizeReader = Future<Size> Function(String path);

Future<Size> readImageFileSize(String path) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final size = Size(
    frame.image.width.toDouble(),
    frame.image.height.toDouble(),
  );
  frame.image.dispose();
  codec.dispose();
  return size;
}

/// « Placer l'affiche » : le pro fait glisser le cadre du bandeau sur sa
/// photo, gardée entière, puis l'envoie à la vérification.
class PosterPlacementCubit extends Cubit<PosterPlacementState> {
  PosterPlacementCubit({
    required MyVitrineCubit vitrine,
    required this.filePath,
    ImageSizeReader readSize = readImageFileSize,
  }) : _vitrine = vitrine,
       _readSize = readSize,
       super(const PosterPlacementState());

  final MyVitrineCubit _vitrine;
  final ImageSizeReader _readSize;
  final String filePath;

  Future<void> init() async {
    try {
      final size = await _readSize(filePath);
      if (!isClosed) emit(state.copyWith(imageSize: size));
    } catch (_) {
      // Taille illisible : le cadre reste au milieu, l'envoi reste possible.
    }
  }

  /// [deltaPx] : déplacement du doigt ; [travelPx] : course possible du cadre.
  void drag({required double deltaPx, required double travelPx}) {
    if (travelPx <= 0) return;
    emit(
      state.copyWith(
        focalY: (state.focalY + deltaPx / travelPx).clamp(0.0, 1.0),
      ),
    );
  }

  Future<void> send() async {
    if (state.status == PlacementStatus.sending) return;
    emit(state.copyWith(status: PlacementStatus.sending));
    final ok = await _vitrine.submitPoster(filePath, state.focalY);
    if (!isClosed) {
      emit(
        state.copyWith(
          status: ok ? PlacementStatus.sent : PlacementStatus.failed,
        ),
      );
    }
  }
}
