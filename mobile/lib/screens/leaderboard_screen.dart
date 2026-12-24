import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Classement général, actualisé AUTOMATIQUEMENT (stream Firestore) dès
/// qu'une partie est enregistrée par le serveur.
class LeaderboardScreen extends StatefulWidget {
  final String uid;
  const LeaderboardScreen({super.key, required this.uid});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late final Stream<List<AppUser>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<UserService>().leaderboardStream();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Classement')),
      body: StreamBuilder<List<AppUser>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Erreur : ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final players = snapshot.data!;
          if (players.isEmpty) return const Center(child: Text('Aucun joueur pour le moment.'));

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              _Podium(players: players.take(3).toList(), myUid: widget.uid),
              const SizedBox(height: 20),
              for (final player in players)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PlayerRow(
                    rank: UserService.rankOf(player.uid, players),
                    player: player,
                    isMe: player.uid == widget.uid,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  final List<AppUser> players;
  final String myUid;
  const _Podium({required this.players, required this.myUid});

  static const _medals = [Color(0xFFFFC107), Color(0xFFB0BEC5), Color(0xFFCD7F32)];

  @override
  Widget build(BuildContext context) {
    // Ordre d'affichage : 2e, 1er, 3e
    final order = [1, 0, 2].where((i) => i < players.length).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final i in order)
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: i == 0 ? 34 : 28,
                  backgroundColor: _medals[i],
                  child: Text(
                    players[i].initials,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  players[i].uid == myUid ? 'Toi' : players[i].firstName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text('${players[i].totalPoints} pts', style: const TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 6),
                Container(
                  height: [90.0, 64.0, 48.0][i],
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: _medals[i].withValues(alpha: 0.85),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final int rank;
  final AppUser player;
  final bool isMe;
  const _PlayerRow({required this.rank, required this.player, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: isMe ? AppColors.primary.withValues(alpha: 0.1) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text('#$rank', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: isMe ? AppColors.primary : Colors.grey.shade300,
            child: Text(player.initials,
                style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isMe ? '${player.fullName} (toi)' : player.fullName,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${player.gamesWon} victoires • ${player.badges.length} badges',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          Text('${player.totalPoints} pts',
              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        ],
      ),
    );
  }
}
