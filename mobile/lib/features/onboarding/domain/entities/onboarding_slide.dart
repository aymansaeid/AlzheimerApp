import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class OnboardingSlide extends Equatable {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color accentColor;
  final List<String> highlights;

  const OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.highlights,
  });

  @override
  List<Object?> get props => [
        title,
        subtitle,
        description,
        icon,
        accentColor,
        highlights,
      ];
}
