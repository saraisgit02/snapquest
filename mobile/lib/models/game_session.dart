import 'game.dart';

/// Partie démarrée (réponse de POST /api/games/{id}/start).
class GameSession {
  final String sessionId;
  final Target target;
  final int points;
  final int maxAttempts;
  final bool timed;
  final int? timeLimit;

  const GameSession({
    required this.sessionId,
    required this.target,
    required this.points,
    required this.maxAttempts,
    required this.timed,
    this.timeLimit,
  });

  factory GameSession.fromJson(Map<String, dynamic> json) => GameSession(
        sessionId: json['session_id'] as String,
        target: Target.fromJson(json['target'] as Map<String, dynamic>),
        points: json['points'] as int,
        maxAttempts: json['max_attempts'] as int,
        timed: json['timed'] as bool,
        timeLimit: json['time_limit'] as int?,
      );
}

/// Une prédiction du modèle d'IA : "Rose" à 82 %.
class Prediction {
  final String label;
  final String name;
  final double confidence;

  const Prediction({required this.label, required this.name, required this.confidence});

  factory Prediction.fromJson(Map<String, dynamic> json) => Prediction(
        label: json['label'] as String,
        name: json['name'] as String,
        confidence: (json['confidence'] as num).toDouble(),
      );
}

/// Résultat d'une tentative (réponse de POST /api/sessions/{id}/answer).
class AnswerResult {
  final bool correct;
  final bool timeOver;
  final bool gameOver;
  final int attempts;
  final int attemptsLeft;
  final String message;
  final List<Prediction> predictions;

  const AnswerResult({
    required this.correct,
    required this.timeOver,
    required this.gameOver,
    required this.attempts,
    required this.attemptsLeft,
    required this.message,
    required this.predictions,
  });

  factory AnswerResult.fromJson(Map<String, dynamic> json) => AnswerResult(
        correct: json['correct'] as bool,
        timeOver: (json['time_over'] ?? false) as bool,
        gameOver: json['game_over'] as bool,
        attempts: json['attempts'] as int,
        attemptsLeft: json['attempts_left'] as int,
        message: json['message'] as String,
        predictions: (json['predictions'] as List)
            .map((p) => Prediction.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

/// Résultat final enregistré (réponse de POST /api/sessions/{id}/finish).
class GameResult {
  final bool won;
  final int score;
  final int attempts;
  final double duration;
  final int totalPoints;
  final List<BadgeInfo> newBadges;

  const GameResult({
    required this.won,
    required this.score,
    required this.attempts,
    required this.duration,
    required this.totalPoints,
    required this.newBadges,
  });

  factory GameResult.fromJson(Map<String, dynamic> json) => GameResult(
        won: json['won'] as bool,
        score: json['score'] as int,
        attempts: json['attempts'] as int,
        duration: (json['duration'] as num).toDouble(),
        totalPoints: json['total_points'] as int,
        newBadges: (json['new_badges'] as List)
            .map((b) => BadgeInfo.fromJson(b as Map<String, dynamic>))
            .toList(),
      );
}
