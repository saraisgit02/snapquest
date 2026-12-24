import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/common.dart';
import 'auth/login_screen.dart';
import 'main_shell.dart';

/// Point d'entrée : écoute l'état de connexion Firebase.
///  - utilisateur déjà connecté  -> directement l'application (pas de re-saisie)
///  - sinon                      -> écran de connexion
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: context.read<AuthService>().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: AppLogo()));
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return MainShell(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}
