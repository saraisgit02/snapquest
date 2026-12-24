import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/history_entry.dart';

/// Lecture des données des joueurs dans Firestore.
///
/// On utilise des Stream (snapshots) : dès que le serveur enregistre une
/// partie, l'écran se met à jour AUTOMATIQUEMENT (points, rang, classement,
/// historique), sans recharger.
class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  /// Profil d'un joueur (null tant que le document n'existe pas).
  Stream<AppUser?> userStream(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);

  /// Classement général : joueurs triés par points décroissants.
  Stream<List<AppUser>> leaderboardStream({int limit = 100}) => _users
      .orderBy('totalPoints', descending: true)
      .limit(limit)
      .snapshots()
      .map((snap) => snap.docs.map(AppUser.fromDoc).toList());

  /// Historique des parties d'un joueur (la plus récente en premier).
  Stream<List<HistoryEntry>> historyStream(String uid) => _users
      .doc(uid)
      .collection('history')
      .orderBy('date', descending: true)
      .limit(100)
      .snapshots()
      .map((snap) => snap.docs.map(HistoryEntry.fromDoc).toList());

  /// Rang d'un joueur = 1 + nombre de joueurs ayant STRICTEMENT plus de points
  /// (deux joueurs à égalité ont le même rang).
  static int rankOf(String uid, List<AppUser> players) {
    final me = players.where((p) => p.uid == uid);
    if (me.isEmpty) return players.length + 1;
    final myPoints = me.first.totalPoints;
    return 1 + players.where((p) => p.totalPoints > myPoints).length;
  }
}
