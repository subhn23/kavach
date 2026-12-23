import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../features/reminders/reminder_planner.dart';

/// Local (on-device) expiry reminders. Nothing is sent to any server.
///
/// Android and macOS can schedule for a future time. Linux and Windows cannot
/// through this plugin, so reminders there are only shown while the app runs
/// (see [supportsScheduling]); the app re-plans on every start.
class LocalNotifier implements ReminderNotifier {
  LocalNotifier([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static bool get supportsScheduling =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        macOS: DarwinInitializationSettings(),
        iOS: DarwinInitializationSettings(),
      ),
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    _ready = true;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'expiry',
      'Password expiry',
      channelDescription: 'Reminds you before a password expires',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.secret,
    ),
    macOS: DarwinNotificationDetails(),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<void> schedule(Reminder r) async {
    if (!supportsScheduling) return;
    await _init();
    await _plugin.zonedSchedule(
      id: r.id,
      title: r.title,
      body: r.body,
      scheduledDate: tz.TZDateTime.from(r.fireAt, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (!supportsScheduling) return;
    await _init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    if (!supportsScheduling) return;
    await _init();
    await _plugin.cancelAll();
  }
}
