import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

// Notifications locales affichées dans la barre du téléphone.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initialization;

  Future<void> _initialize() async {
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // Initialise le plugin et demande l'autorisation (Android 13 et plus).
  Future<void> prepare() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await (_initialization ??= _initialize());
    } catch (error) {
      _initialization = null;
      debugPrint('Notification error: $error');
    }
  }

  // Identifiant stable calculé à partir du rendez-vous.
  int _reminderId(String appointmentId) {
    var hash = 0;
    for (final unit in appointmentId.codeUnits) {
      hash = (hash * 31 + unit) & 0x0FFFFFFF;
    }
    return 10 + hash * 2;
  }

  // Deux rappels : la veille à 18h et 2 heures avant le rendez-vous.
  Future<void> scheduleReminders({
    required String appointmentId,
    required DateTime appointment,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    await prepare();

    final times = [
      DateTime(appointment.year, appointment.month, appointment.day - 1, 18),
      appointment.subtract(const Duration(hours: 2)),
    ];

    for (var i = 0; i < times.length; i++) {
      if (!times[i].isAfter(DateTime.now())) continue;

      try {
        await _plugin.zonedSchedule(
          _reminderId(appointmentId) + i,
          title,
          body,
          tz.TZDateTime.from(times[i], tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'appointment_reminders',
              'Rappels de rendez-vous',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (error) {
        debugPrint('Reminder error: $error');
      }
    }
  }

  Future<void> cancelReminders(String appointmentId) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    await prepare();

    for (var i = 0; i < 2; i++) {
      await _plugin.cancel(_reminderId(appointmentId) + i);
    }
  }

  Future<void> showTurnApproaching({
    required String title,
    required String body,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    await prepare();

    try {
      await _plugin.show(
        1,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'turn_alerts',
            'Alertes de tour',
            channelDescription: 'Prévient quand votre tour approche',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    } catch (error) {
      debugPrint('Notification error: $error');
    }
  }
}
