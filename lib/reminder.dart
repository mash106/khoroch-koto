import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// When the reminder should appear over the next [days] days.
/// Today is left out if it is already done or the time has passed.
List<DateTime> reminderTimes({
  required DateTime now,
  required int minutes,
  required bool doneToday,
  int days = 14,
}) {
  return [
    for (var i = 0; i < days; i++)
      if (!(i == 0 && doneToday))
        DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60),
  ].where((time) => time.isAfter(now)).toList();
}

/// The daily "did you write today's spending?" notification.
///
/// A phone can't check your entries while the app is closed. So we plan 14
/// single reminders ahead, and plan them again after every change. Adding an
/// entry today removes today's reminder.
class Reminder {
  static const _noSpending = 'no_spending';

  final _plugin = FlutterLocalNotificationsPlugin();
  void Function(String day, bool noSpending)? _onOpen;
  Future<void> _queue = Future.value();
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// [onOpen] runs when the user taps the reminder or its button.
  Future<void> start(void Function(String day, bool noSpending) onOpen) async {
    _onOpen = onOpen;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_leaf'),
        ),
        onDidReceiveNotificationResponse: _opened,
      );
      _ready = true;
    } catch (e) {
      // The app must still open if the reminder can't start.
      debugPrint('Reminder could not start: $e');
    }
  }

  /// Handles a tap that opened the app from closed.
  Future<void> checkLaunch() async {
    if (!_ready) return;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (launch != null && launch.didNotificationLaunchApp && response != null) {
      _opened(response);
    }
  }

  void _opened(NotificationResponse response) =>
      _onOpen?.call(response.payload ?? '', response.actionId == _noSpending);

  Future<bool> isAllowed() async =>
      _ready && (await _android?.areNotificationsEnabled() ?? false);

  Future<bool> askPermission() async {
    if (!_ready) return false;
    await _android?.requestNotificationsPermission();
    return isAllowed();
  }

  /// Plans run one after another, so an old plan can't undo a newer one.
  Future<void> plan({
    required bool on,
    required int minutes,
    required bool doneToday,
  }) {
    return _queue = _queue.then((_) async {
      if (!_ready) return;
      try {
        await _plugin.cancelAll();
        if (!on) return;
        final times = reminderTimes(
          now: DateTime.now(),
          minutes: minutes,
          doneToday: doneToday,
        );
        for (final (id, time) in times.indexed) {
          await _schedule(id, time);
        }
      } catch (e) {
        debugPrint('Reminder could not be planned: $e');
      }
    });
  }

  Future<void> _schedule(int id, DateTime time) => _plugin.zonedSchedule(
        id: id,
        title: 'Spent anything today?',
        body: 'Write it down before you forget.',
        // UTC is the same moment in time, so no time zone setup is needed.
        scheduledDate: tz.TZDateTime.from(time, tz.UTC),
        payload: time.toIso8601String().substring(0, 10),
        // Inexact needs no extra permission. It can be some minutes late.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Daily reminder',
            channelDescription: 'Reminds you if nothing was written today',
            actions: [
              AndroidNotificationAction(
                _noSpending,
                'No spending today',
                showsUserInterface: true,
              ),
            ],
          ),
        ),
      );
}
