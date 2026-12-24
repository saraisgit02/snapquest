import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notifications locales :
///  - résultat d'une partie (points gagnés),
///  - nouveau badge débloqué,
///  - rappel quotidien pour revenir jouer.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static int _nextId = 1;
  static const int _reminderId = 999;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'snapquest_channel',
      'SnapQuest',
      channelDescription: 'Résultats des parties, badges et rappels',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> init() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
  }

  static Future<void> show(String title, String body) async {
    try {
      await _plugin.show(_nextId++, title, body, _details);
    } catch (_) {
      // permission refusée : on ignore, le jeu continue
    }
  }

  /// Rappel une fois par jour (Android) : "Viens chasser de nouvelles cibles !".
  static Future<void> setDailyReminder(bool enabled) async {
    try {
      await _plugin.cancel(_reminderId);
      if (!enabled) return;
      await _plugin.periodicallyShow(
        _reminderId,
        'SnapQuest 📸',
        'De nouvelles cibles t\'attendent ! Viens gagner des points.',
        RepeatInterval.daily,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // non bloquant
    }
  }
}
