import 'dart:async';

import 'package:dony/core/di/injection.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/home/presentation/home_hub_screen.dart';
import 'package:dony/features/home/presentation/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Premier onglet : l'accueil du groupe du test A/B de l'accueil.
///
/// `test` → [HomeHubScreen] (nouvel accueil) ; `control`, groupe inconnu ou
/// cubit absent (tests d'écran) → [HomeScreen], l'accueil actuel inchangé.
/// Le groupe est lu une fois par session à l'ouverture
/// (`HomeExperienceCubit.resolve`) : tant qu'il n'est pas connu, c'est
/// l'accueil actuel qui s'affiche.
class HomeEntryScreen extends StatefulWidget {
  const HomeEntryScreen({super.key});

  @override
  State<HomeEntryScreen> createState() => _HomeEntryScreenState();
}

class _HomeEntryScreenState extends State<HomeEntryScreen> {
  HomeExperienceCubit? get _experience =>
      getIt.isRegistered<HomeExperienceCubit>()
      ? getIt<HomeExperienceCubit>()
      : null;

  @override
  void initState() {
    super.initState();
    final experience = _experience;
    if (experience != null) unawaited(experience.resolve());
  }

  @override
  Widget build(BuildContext context) {
    final experience = _experience;
    if (experience == null) return const HomeScreen();
    return BlocBuilder<HomeExperienceCubit, HomeExperience>(
      bloc: experience,
      builder: (context, group) => group == HomeExperience.test
          ? const HomeHubScreen()
          : const HomeScreen(),
    );
  }
}
