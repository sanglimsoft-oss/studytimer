import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// A notification to show at a future moment.
final class Alert {
  const Alert(this.at, this.title, this.body);

  final DateTime at;
  final String title;
  final String body;
}

/// Local notifications, replaceable in tests.
abstract interface class Alerts {
  Future<bool> requestPermission();

  /// Cancels what is pending and schedules [alerts] instead.
  Future<void> replace(List<Alert> alerts);
}

final class LocalAlerts implements Alerts {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  Future<void> _init() => _ready ??= _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> replace(List<Alert> alerts) async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
    var id = 0;
    for (final alert in alerts) {
      if (!alert.at.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: id++,
        title: alert.title,
        body: alert.body,
        scheduledDate: tz.TZDateTime.from(alert.at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'timer',
            'Timer',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        // Exact alarms need a permission this app does not ask for.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
