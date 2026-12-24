import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../models/game.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

/// Profil : statistiques personnelles, badges, réglages, déconnexion.
class ProfileScreen extends StatefulWidget {
  final AppUser user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<List<BadgeInfo>> _badges;

  static const _games = [
    ('plants', 'Plantes', Icons.local_florist, Color(0xFF2E7D32)),
    ('objects', 'Objets', Icons.chair, Color(0xFF1565C0)),
    ('signs', 'Panneaux', Icons.traffic, Color(0xFFC62828)),
  ];

  @override
  void initState() {
    super.initState();
    _badges = context.read<ApiService>().getBadges();
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Déconnexion')),
        ],
      ),
    );
    if (ok == true && mounted) await context.read<AuthService>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          // ---- Identité
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary,
                  child: Text(user.initials,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      Text(user.email, style: const TextStyle(color: AppColors.textMuted)),
                      const SizedBox(height: 4),
                      Text('${user.totalPoints} points',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---- Statistiques personnelles
          const _SectionTitle('Statistiques'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              StatTile(icon: Icons.sports_esports, value: '${user.gamesPlayed}', label: 'Parties jouées'),
              StatTile(
                  icon: Icons.emoji_events, value: '${user.gamesWon}', label: 'Victoires', color: AppColors.accent),
              StatTile(
                  icon: Icons.percent, value: '${user.winRate}%', label: 'Taux de réussite', color: AppColors.success),
              StatTile(
                  icon: Icons.local_fire_department,
                  value: '${user.bestStreak}',
                  label: 'Meilleure série',
                  color: Colors.deepOrange),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                for (final (id, name, icon, color) in _games)
                  _GameStatRow(name: name, icon: icon, color: color, stats: user.statsFor(id)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---- Badges
          _SectionTitle('Badges (${user.badges.length})'),
          FutureBuilder<List<BadgeInfo>>(
            future: _badges,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Badges indisponibles (serveur injoignable).',
                    style: TextStyle(color: Colors.grey.shade600));
              }
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              return GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.85,
                children: [
                  for (final badge in snapshot.data!)
                    _BadgeTile(badge: badge, unlocked: user.badges.contains(badge.id)),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      );
}

class _GameStatRow extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final GameStats stats;

  const _GameStatRow({required this.name, required this.icon, required this.color, required this.stats});

  @override
  Widget build(BuildContext context) {
    final ratio = stats.played == 0 ? 0.0 : stats.won / stats.played;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('${stats.won}/${stats.played} • ${stats.points} pts',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.12),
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

class _BadgeTile extends StatelessWidget {
  final BadgeInfo badge;
  final bool unlocked;
  const _BadgeTile({required this.badge, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: badge.description,
      triggerMode: TooltipTriggerMode.tap,
      child: AppCard(
        padding: const EdgeInsets.all(8),
        color: unlocked ? Colors.white : Colors.grey.shade100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: unlocked ? AppColors.accent.withValues(alpha: 0.15) : Colors.grey.shade200,
              child: Icon(
                unlocked ? badge.iconData : Icons.lock_outline,
                color: unlocked ? AppColors.accent : Colors.grey,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: unlocked ? Colors.black87 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
