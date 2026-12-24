import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Réglages de l'application, sauvegardés sur le téléphone (shared_preferences).
class AppSettings extends ChangeNotifier {
  /// 10.0.2.2 = l'ordinateur hôte vu depuis l'émulateur Android.
  /// Sur un vrai téléphone, mettre l'adresse IP du PC (ex. http://192.168.1.20:8000).
  static const defaultServerUrl = 'http://10.0.2.2:8000';

  late SharedPreferences _prefs;

  String serverUrl = defaultServerUrl;
  bool dailyReminder = true;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    serverUrl = _prefs.getString('serverUrl') ?? defaultServerUrl;
    dailyReminder = _prefs.getBool('dailyReminder') ?? true;
  }

  Future<void> setServerUrl(String url) async {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (!clean.startsWith('http')) clean = 'http://$clean';
    serverUrl = clean;
    await _prefs.setString('serverUrl', clean);
    notifyListeners();
  }

  Future<void> setDailyReminder(bool value) async {
    dailyReminder = value;
    await _prefs.setBool('dailyReminder', value);
    notifyListeners();
  }
}
