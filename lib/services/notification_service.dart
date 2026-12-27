import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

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
