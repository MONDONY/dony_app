import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/favorites/bloc/favorite_ids_cubit.dart';
import 'package:dony/features/tour/bloc/tour_cubit.dart';
import 'package:dony/features/tour/presentation/tour_anchors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Bouton cœur en haut à gauche de l'overlay accueil (à gauche de la barre de
/// recherche). Même style que [_NotificationBell] : cercle 48×48, fond
/// [ColorScheme.surface], shadow `Colors.black @10% blur 12 offset(0,3)`.
/// Icône signet, remplie [DonyColors.primary] si des favoris existent.
/// Pastille de comptage rouge conservée (convention de badge).
/// Navigue vers `/favoris` au tap via GoRouter.
class HomeFavoritesButton extends StatelessWidget {
  const HomeFavoritesButton({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavoriteIdsCubit, FavoriteIdsState>(
      buildWhen: (prev, next) => prev.count != next.count,
      builder: (context, state) {
        final cs = Theme.of(context).colorScheme;
        final count = state.count;
        return TourAnchor(
          step: TourStep.favorites,
          child: GestureDetector(
            key: const Key('favorites-button'),
            // Les favoris sont accessibles à un visiteur : c'est le seul
            // contenu qu'une session invitée peut conserver (backend et
            // routeur les autorisent déjà — `GuestAccessGuard.isPublicGuestPath`).
            onTap: () => context.push('/favoris'),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    count > 0 ? Icons.bookmark : Icons.bookmark_border,
                    size: 22,
                    color: count > 0 ? DonyColors.primary : cs.onSurfaceVariant,
                  ),
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      key: const Key('favorites-badge'),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: DonyColors.favorite,
                        borderRadius: BorderRadius.circular(DonyRadius.full),
                      ),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DonyColors.white,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
