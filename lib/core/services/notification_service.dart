import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static const _dailyId = 1;
  static const _streakId = 2;
  static const _challengeId = 3;

  final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'quiz_arena_main',
      'Quiz Arena',
      channelDescription: 'Daily challenge, streak and friend challenges',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> init() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await scheduleDailyReminder(); // re-run on every launch (fixes clock changes)
  }

  /// Repeats every day at [hour]:[minute] local time.
  Future<void> scheduleDailyReminder({int hour = 18, int minute = 0}) async {
    final now = DateTime.now();
    var first = DateTime(now.year, now.month, now.day, hour, minute);
    if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: _dailyId,
      title: 'Your daily challenge is ready',
      body: 'Play today\'s challenge and keep your streak alive.',
      scheduledDate: tz.TZDateTime.from(first, tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Call after every finished game. Scheduling the same id replaces the old one.
  Future<void> onGameFinished(
      {Duration warnAfter = const Duration(hours: 20)}) async {
    final when = DateTime.now().add(warnAfter);
    await _plugin.zonedSchedule(
      id: _streakId,
      title: 'Your streak is about to end!',
      body: 'Play one quick game to keep it going.',
      scheduledDate: tz.TZDateTime.from(when, tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// For friend challenge / result-ready events once teammates wire them up.
  Future<void> showNow(String title, String body) => _plugin.show(
    id: _challengeId,
    title: title,
    body: body,
    notificationDetails: _details,
  );
}