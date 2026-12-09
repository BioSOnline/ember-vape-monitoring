import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ember/core/constants/app_constants.dart';
import 'package:ember/core/utils/logger.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _lastAlertKey = 'last_craving_alert_ms';
  static const Duration _alertCooldown = Duration(minutes: 60);

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      final result = await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      if (result == true) {
        _initialized = true;
        await _createNotificationChannel();
        Logger.info('Notification service initialized');
      } else {
        Logger.warning('Notification plugin unavailable on this platform');
      }
    } catch (e) {
      Logger.warning('Notification initialization skipped: $e');
    }
  }

  Future<void> _createNotificationChannel() async {
    const androidChannel = AndroidNotificationChannel(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      description: AppConstants.notificationChannelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  void _onNotificationTapped(NotificationResponse response) {
    Logger.info('Notification tapped: ${response.payload}');
  }

  Future<void> requestPermissions() async {
    if (!_initialized) {
      await initialize();
    }
    try {
      // Android 13+ needs an explicit runtime permission grant.
      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      await _notifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    } catch (e) {
      Logger.warning('Notification permission request skipped: $e');
    }
  }

  Future<bool> showCravingAlert({
    required int predictedMinutes,
    String? customMessage,
    bool bypassCooldown = false,
  }) async {
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) {
      Logger.warning('Notification service not initialized');
      return false;
    }

    if (!bypassCooldown) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final lastMs = prefs.getInt(_lastAlertKey);
        if (lastMs != null) {
          final elapsed = DateTime.now().millisecondsSinceEpoch - lastMs;
          if (elapsed < _alertCooldown.inMilliseconds) {
            return false;
          }
        }
      } catch (_) {}
    }

    final message = customMessage ??
        'Based on your patterns, you may experience a craving in $predictedMinutes minutes. '
        'Consider using a coping strategy now.';

    const androidDetails = AndroidNotificationDetails(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      channelDescription: AppConstants.notificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    try {
      await _notifications.show(
        0,
        'Craving Alert',
        message,
        details,
        payload: 'craving_alert',
      );
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_lastAlertKey, DateTime.now().millisecondsSinceEpoch);
      } catch (_) {}
      Logger.info('Craving alert sent');
      return true;
    } catch (e) {
      Logger.warning('Failed to send craving alert: $e');
      return false;
    }
  }

  Future<void> showGoalAchieved({required String message}) async {
    if (!_initialized) return;

    const androidDetails = AndroidNotificationDetails(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _notifications.show(1, 'Goal Achieved!', message, details);
    } catch (e) {
      Logger.warning('Failed to show goal notification: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _notifications.cancelAll();
  }
}
