import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'services/api_service.dart';
import 'services/app_settings.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/user_service.dart';
import 'theme.dart';

Future<void> main() async {
  // Comme dans le TP4 : on initialise les plugins avant runApp().
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.init();

  final settings = AppSettings();
  await settings.load();

  runApp(
    // Provider rend les services accessibles depuis n'importe quel écran
    // avec context.read<NomDuService>().
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => UserService()),
        Provider(create: (_) => ApiService(settings)),
      ],
      child: const SnapQuestApp(),
    ),
  );
}

class SnapQuestApp extends StatelessWidget {
  const SnapQuestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SnapQuest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const AuthGate(),
    );
  }
}
