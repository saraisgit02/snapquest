import 'package:cloud_firestore/cloud_firestore.dart';

/// Une partie terminée (collection users/{uid}/history dans Firestore).
class HistoryEntry {
  final String id;
  final String gameId;
  final String gameName;
  final String targetName;
  final int attempts;
  final int score;
  final bool won;
  final bool timed;
  final double duration;
  final DateTime? date;

  const HistoryEntry({
    required this.id,
    required this.gameId,
    required this.gameName,
    required this.targetName,
    required this.attempts,
    required this.score,
    required this.won,
    required this.timed,
    required this.duration,
    this.date,
  });

  factory HistoryEntry.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return HistoryEntry(
      id: doc.id,
      gameId: (data['gameId'] ?? '') as String,
      gameName: (data['gameName'] ?? '') as String,
      targetName: (data['targetName'] ?? '') as String,
      attempts: _toInt(data['attempts']),
      score: _toInt(data['score']),
      won: (data['won'] ?? false) as bool,
      timed: (data['timed'] ?? false) as bool,
      duration: ((data['duration'] ?? 0) as num).toDouble(),
      date: (data['date'] as Timestamp?)?.toDate(),
    );
  }
}

/// Firestore peut renvoyer un int ou un double : on convertit proprement.
int _toInt(dynamic value) => (value as num?)?.toInt() ?? 0;
