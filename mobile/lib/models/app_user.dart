import 'package:cloud_firestore/cloud_firestore.dart';

/// Statistiques d'un joueur pour un jeu donné.
class GameStats {
  final int played;
  final int won;
  final int points;

  const GameStats({this.played = 0, this.won = 0, this.points = 0});

  factory GameStats.fromMap(Map<String, dynamic> map) => GameStats(
        played: _toInt(map['played']),
        won: _toInt(map['won']),
        points: _toInt(map['points']),
      );
}

/// Profil d'un joueur, lu dans Firestore (collection "users").
class AppUser {
  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final int totalPoints;
  final int gamesPlayed;
  final int gamesWon;
  final int currentStreak;
  final int bestStreak;
  final List<String> badges;
  final Map<String, GameStats> stats;

  const AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.totalPoints = 0,
    this.gamesPlayed = 0,
    this.gamesWon = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.badges = const [],
    this.stats = const {},
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    final result = '$f$l'.toUpperCase();
    return result.isEmpty ? '?' : result;
  }

  /// Taux de réussite en pourcentage.
  int get winRate => gamesPlayed == 0 ? 0 : (gamesWon * 100 / gamesPlayed).round();

  GameStats statsFor(String gameId) => stats[gameId] ?? const GameStats();

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawStats = (data['stats'] as Map<String, dynamic>?) ?? {};
    return AppUser(
      uid: doc.id,
      firstName: (data['firstName'] ?? '') as String,
      lastName: (data['lastName'] ?? '') as String,
      email: (data['email'] ?? '') as String,
      totalPoints: _toInt(data['totalPoints']),
      gamesPlayed: _toInt(data['gamesPlayed']),
      gamesWon: _toInt(data['gamesWon']),
      currentStreak: _toInt(data['currentStreak']),
      bestStreak: _toInt(data['bestStreak']),
      badges: List<String>.from((data['badges'] ?? const []) as List),
      stats: rawStats.map(
        (key, value) => MapEntry(key, GameStats.fromMap(Map<String, dynamic>.from(value as Map))),
      ),
    );
  }
}

/// Firestore peut renvoyer un int ou un double : on convertit proprement.
int _toInt(dynamic value) => (value as num?)?.toInt() ?? 0;
