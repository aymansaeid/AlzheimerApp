import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

enum OnboardingAccent { primary, error }

class OnboardingSlide extends Equatable {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final OnboardingAccent accent;
  final List<String> highlights;

  const OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accent,
    required this.highlights,
  });

  @override
  List<Object?> get props => [
    title,
    subtitle,
    description,
    icon,
    accent,
    highlights,
  ];
}
