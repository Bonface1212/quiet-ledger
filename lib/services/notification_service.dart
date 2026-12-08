import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    timezone_data.initializeTimeZones();
    timezone.setLocalLocation(timezone.getLocation('Africa/Nairobi'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  static int _notificationId(String id) =>
      int.parse(id) % 2147483647;

  static Future<void> showInstant({
    required String id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    await _plugin.show(
      _notificationId(id),
      'Quiet Ledger · $title',
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'quiet_ledger_activity',
          'Financial activity',
          channelDescription: 'Alerts when lending, borrowing, and repayments are recorded.',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
      ),
    );
  }

  static Future<void> scheduleReminder({
    required String id,
    required String title,
    required DateTime dueDate,
    String? note,
  }) async {
    if (!_initialized) return;
    final now = DateTime.now();
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final today = DateTime(now.year, now.month, now.day);
    if (dueDay.isBefore(today)) return;
    var scheduled = DateTime(dueDate.year, dueDate.month, dueDate.day, 9);
    if (!scheduled.isAfter(now)) {
      scheduled = now.add(const Duration(minutes: 2));
    }
    await _plugin.zonedSchedule(
      _notificationId(id),
      'Quiet Ledger · $title',
      (note == null || note.trim().isEmpty)
          ? 'You have a financial reminder due today.'
          : note,
      timezone.TZDateTime.from(scheduled, timezone.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'quiet_ledger_finance_reminders',
          'Financial reminders',
          channelDescription: 'Private reminders for bills and important money dates.',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelReminder(String id) async {
    if (!_initialized) return;
    await _plugin.cancel(_notificationId(id));
  }

  static Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }
}
