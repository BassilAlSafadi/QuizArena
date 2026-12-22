import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static const _dailyId = 1;
  static const _streakId = 2;
  static const _challengeId = 3;
  static const _resultId = 4;

  /// Payloads: they decide which screen a tap opens.
  static const dailyPayload = 'daily';
  static const streakPayload = 'streak';
  static const receivedPayload = 'challenge_received';
  static const resultPayload = 'challenge_result';

  final _plugin = FlutterLocalNotificationsPlugin();

  /// Payload of the last tapped notification, until a screen has handled it.
  final ValueNotifier<String?> tapped = ValueNotifier(null);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'quiz_arena_main',
      'Quiz Arena',
      channelDescription: 'Daily challenge, streak and friend challenges',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> init({bool dailyReminder = true}) async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) =>
          tapped.value = response.payload,
    );
    // The app may have been started by tapping a notification.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      tapped.value = launch!.notificationResponse?.payload;
    }
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    // Re-run on every launch (fixes clock changes).
    await setDailyReminder(dailyReminder);
  }

  Future<void> setDailyReminder(bool enabled) =>
      enabled ? scheduleDailyReminder() : _plugin.cancel(id: _dailyId);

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
      payload: dailyPayload,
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
      payload: streakPayload,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> showChallengeReceived(String from) => _plugin.show(
        id: _challengeId,
        title: '$from challenged you!',
        body: 'Tap to play the same questions.',
        notificationDetails: _details,
        payload: receivedPayload,
      );

  Future<void> showChallengeResult(String friend) => _plugin.show(
        id: _resultId,
        title: 'Challenge result ready',
        body: '$friend finished your challenge. Tap to see who won.',
        notificationDetails: _details,
        payload: resultPayload,
      );
}
