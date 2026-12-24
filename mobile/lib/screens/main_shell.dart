import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../services/app_settings.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/permission_service.dart';
import '../services/user_service.dart';
import '../widgets/common.dart';
import 'games_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';

/// Structure principale après connexion : barre de navigation à 5 onglets.
class MainShell extends StatefulWidget {
  final String uid;
  const MainShell({super.key, required this.uid});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  late final Stream<AppUser?> _userStream;

  @override
  void initState() {
    super.initState();
    _userStream = context.read<UserService>().userStream(widget.uid);
    _setupNotifications();
  }

  Future<void> _setupNotifications() async {
    final reminder = context.read<AppSettings>().dailyReminder;
    await PermissionService.requestNotifications();
    await NotificationService.setDailyReminder(reminder);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _userStream,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(size: 72),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(snapshot.hasError ? 'Erreur : ${snapshot.error}' : 'Chargement du profil...'),
                  TextButton(
                    onPressed: () => context.read<AuthService>().signOut(),
                    child: const Text('Se déconnecter'),
                  ),
                ],
              ),
            ),
          );
        }

        final pages = [
          HomeScreen(user: user, onPlay: () => setState(() => _index = 1)),
          const GamesScreen(),
          LeaderboardScreen(uid: user.uid),
          HistoryScreen(uid: user.uid),
          ProfileScreen(user: user),
        ];

        return Scaffold(
          body: IndexedStack(index: _index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Accueil'),
              NavigationDestination(
                  icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: 'Jeux'),
              NavigationDestination(
                  icon: Icon(Icons.leaderboard_outlined), selectedIcon: Icon(Icons.leaderboard), label: 'Podium'),
              NavigationDestination(icon: Icon(Icons.history), label: 'Historique'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
            ],
          ),
        );
      },
    );
  }
}
