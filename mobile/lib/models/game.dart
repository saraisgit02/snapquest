import 'package:flutter/material.dart';

import '../theme.dart';

/// Une cible à trouver (ex. "Rose", "Chaise", "Panneau Stop").
class Target {
  final String id;
  final String name;
  final String? imageUrl; // chemin relatif sur le serveur, ex. /static/targets/rose.jpg

  const Target({required this.id, required this.name, this.imageUrl});

  factory Target.fromJson(Map<String, dynamic> json) => Target(
        id: json['id'] as String,
        name: json['name'] as String,
        imageUrl: json['image_url'] as String?,
      );
}

/// Un jeu proposé par le serveur (GET /api/games).
class Game {
  final String id;
  final String name;
  final String description;
  final String icon;
  final Color color;
  final int points;
  final int maxAttempts;
  final int timeLimit;
  final List<Target> targets;

  const Game({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.points,
    required this.maxAttempts,
    required this.timeLimit,
    required this.targets,
  });

  IconData get iconData => iconFromName(icon);

  factory Game.fromJson(Map<String, dynamic> json) => Game(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        icon: json['icon'] as String,
        color: AppColors.fromHex(json['color'] as String),
        points: json['points'] as int,
        maxAttempts: json['max_attempts'] as int,
        timeLimit: json['time_limit'] as int,
        targets: (json['targets'] as List)
            .map((t) => Target.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
}

/// Un badge (récompense) du catalogue (GET /api/badges).
class BadgeInfo {
  final String id;
  final String name;
  final String description;
  final String icon;

  const BadgeInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
  });

  IconData get iconData => iconFromName(icon);

  factory BadgeInfo.fromJson(Map<String, dynamic> json) => BadgeInfo(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        icon: json['icon'] as String,
      );
}
