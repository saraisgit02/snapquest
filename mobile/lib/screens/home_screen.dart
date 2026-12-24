import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Interface principale : message de bienvenue, total de points et classement.
class HomeScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback onPlay;

  const HomeScreen({super.key, required this.user, required this.onPlay});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Créé une seule fois : le classement est écouté en continu.
  late final Stream<List<AppUser>> _leaderboard;

  @override
  void initState() {
    super.initState();
    _leaderboard = context.read<UserService>().leaderboardStream();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ---- Bienvenue
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary,
                child: Text(user.initials,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bienvenue 👋', style: TextStyle(color: AppColors.textMuted)),
                    Text(
                      user.fullName,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ---- Carte points + rang (mise à jour en temps réel)
          StreamBuilder<List<AppUser>>(
            stream: _leaderboard,
            builder: (context, snapshot) {
              final players = snapshot.data ?? const <AppUser>[];
              final rank = snapshot.hasData ? UserService.rankOf(user.uid, players) : null;
              return _PointsCard(points: user.totalPoints, rank: rank, players: players.length);
            },
          ),
          const SizedBox(height: 16),

          // ---- Statistiques rapides
          Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.sports_esports,
                  value: '${user.gamesPlayed}',
                  label: 'Parties',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.check_circle,
                  value: '${user.winRate}%',
                  label: 'Réussite',
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.local_fire_department,
                  value: '${user.currentStreak}',
                  label: 'Série',
                  color: Colors.deepOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ---- Appel à l'action
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prêt pour une nouvelle chasse ?',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                  'Trouve des plantes, des objets ou des panneaux autour de toi, '
                  'prends-les en photo et laisse l\'IA valider !',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: widget.onPlay,
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Jouer maintenant'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (user.badges.isNotEmpty)
            AppCard(
              child: Row(
                children: [
                  const Icon(Icons.military_tech, color: AppColors.accent, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${user.badges.length} badge${user.badges.length > 1 ? 's' : ''} débloqué'
                      '${user.badges.length > 1 ? 's' : ''} — voir ton profil',
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PointsCard extends StatelessWidget {
  final int points;
  final int? rank;
  final int players;

  const _PointsCard({required this.points, required this.rank, required this.players});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total de points', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$points',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 6, bottom: 4),
                      child: Text('pts', style: TextStyle(color: Colors.white70)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(Icons.emoji_events, color: AppColors.accent),
                Text(
                  rank == null ? '...' : '#$rank',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                ),
                Text(
                  'sur $players',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
