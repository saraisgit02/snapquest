import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../services/app_settings.dart';
import '../services/notification_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Réglages : adresse du serveur Backend (test de connexion) et rappels.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _url =
      TextEditingController(text: context.read<AppSettings>().serverUrl);
  bool _testing = false;
  String? _status;
  bool _ok = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    setState(() {
      _testing = true;
      _status = null;
    });
    await context.read<AppSettings>().setServerUrl(_url.text);
    if (!mounted) return;
    _url.text = context.read<AppSettings>().serverUrl;
    try {
      final health = await context.read<ApiService>().health();
      _ok = true;
      _status = 'Connecté ✔  •  IA ${health['ai_ready'] == true ? 'prête' : 'en cours de chargement'}'
          '  •  Firebase ${health['firebase'] == true ? 'activé' : 'désactivé (mode test)'}';
    } catch (e) {
      _ok = false;
      _status = e.toString();
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Serveur Backend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
            'Émulateur Android : http://10.0.2.2:8000\n'
            'Vrai téléphone : http://<IP du PC>:8000 (même Wi-Fi)',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Adresse du serveur',
              prefixIcon: Icon(Icons.dns_outlined),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _testing ? null : _saveAndTest,
            icon: _testing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.wifi_tethering),
            label: const Text('Enregistrer et tester'),
          ),
          if (_status != null) ...[
            const SizedBox(height: 12),
            AppCard(
              color: (_ok ? AppColors.success : AppColors.error).withValues(alpha: 0.08),
              child: Text(_status!, style: TextStyle(color: _ok ? AppColors.success : AppColors.error)),
            ),
          ],
          const SizedBox(height: 28),
          const Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Rappel quotidien'),
            subtitle: const Text('Une notification par jour pour revenir jouer'),
            value: settings.dailyReminder,
            onChanged: (value) async {
              await settings.setDailyReminder(value);
              await NotificationService.setDailyReminder(value);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Tester une notification'),
            onTap: () => NotificationService.show('SnapQuest 📸', 'Les notifications fonctionnent !'),
          ),
        ],
      ),
    );
  }
}
