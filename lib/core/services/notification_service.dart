import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

import '../navigation/notification_router.dart';

/// Callback ejecutado por Android cuando la notificación se toca
/// en un contexto background.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  /// Intencionalmente vacío.
}

/// Servicio centralizado para manejar notificaciones locales.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// CANAL 1: Recordatorio Diario
  static const int _dailyNotificationId = 0;
  static const String _dailyChannelId = 'daily_reminder_channel';
  static const String _dailyChannelName = 'Recordatorios Diarios';
  static const String _dailyChannelDescription =
      'Notificaciones para recordatorios de jornada';

  /// CANAL 2: Resumen Semanal (Domingos)
  static const int _weeklyNotificationId = 1;
  static const String _weeklyChannelId = 'weekly_summary_channel';
  static const String _weeklyChannelName = 'Resumen Semanal';
  static const String _weeklyChannelDescription =
      'Notificaciones dominicales con balance de la semana trabajada';

  /// CANAL 3: Inactividad / Olvido de Ayer
  static const int _missedYesterdayNotificationId = 2;
  static const int _missedYesterdayBaseId = 200;
  static const int _missedYesterdayWindowDays = 7;
  static const String _missedYesterdayChannelId = 'missed_yesterday_channel';
  static const String _missedYesterdayChannelName = 'Avisos de Inactividad';
  static const String _missedYesterdayChannelDescription =
      'Recordatorios cuando falta registrar el día anterior';

  static NotificationResponse? initialNotificationResponse;

  Future<void> initialize() async {
    try {
      tz.TZDateTime.now(tz.local);
    } catch (_) {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Lima'));
    }

    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_notification',
    );

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _createNotificationChannels();

    final launchDetails = await _notifications.getNotificationAppLaunchDetails();

    if (launchDetails?.didNotificationLaunchApp ?? false) {
      initialNotificationResponse = launchDetails?.notificationResponse;
    }

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
  }

  @pragma('vm:entry-point')
  static void _onNotificationTap(NotificationResponse response) {
    NotificationRouter.openFromResponse(response);
  }

  Future<void> _createNotificationChannels() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _dailyChannelId,
        _dailyChannelName,
        description: _dailyChannelDescription,
        importance: Importance.high,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _weeklyChannelId,
        _weeklyChannelName,
        description: _weeklyChannelDescription,
        importance: Importance.high,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _missedYesterdayChannelId,
        _missedYesterdayChannelName,
        description: _missedYesterdayChannelDescription,
        importance: Importance.high,
      ),
    );
  }

  Future<bool> requestPermissions() async {
    try {
      final status = await Permission.notification.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> get arePermissionsGranted async {
    final status = await Permission.notification.status;
    return status.isGranted;
  }

  // =========================================================================
  // RECORDATORIO DIARIO
  // =========================================================================

  Future<void> scheduleDailyNotification({
    required int hour,
    required int minute,
  }) async {
    try {
      await cancelDailyNotification();

      const title = '👷‍♂️ ¿Registraste tu chamba de hoy?';
      const body = '🗓️ No olvides anotar las actividades de tu jornada para tener tus cuentas claras.';

      const androidDetails = AndroidNotificationDetails(
        _dailyChannelId,
        _dailyChannelName,
        channelDescription: _dailyChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat_notification',
      );

      const details = NotificationDetails(android: androidDetails);

      await _notifications.zonedSchedule(
        _dailyNotificationId,
        title,
        body,
        _nextInstanceOfTime(hour, minute),
        details,
        payload: 'daily_reminder',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  Future<void> cancelDailyNotification() async {
    try {
      await _notifications.cancel(_dailyNotificationId);
    } catch (_) {}
  }

  // =========================================================================
  // RESUMEN SEMANAL (DOMINGOS MATUTINOS)
  // =========================================================================

  Future<void> scheduleWeeklyNotification({
    required int hour,
    required int minute,
  }) async {
    try {
      await cancelWeeklyNotification();

      const title = '💰 Resumen de tu semana culminada';
      const body = 'Revisa tus labores trabajadas, verifica tus cobros y liquida tu semana.';

      const androidDetails = AndroidNotificationDetails(
        _weeklyChannelId,
        _weeklyChannelName,
        channelDescription: _weeklyChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat_notification',
      );

      const details = NotificationDetails(android: androidDetails);

      await _notifications.zonedSchedule(
        _weeklyNotificationId,
        title,
        body,
        _nextInstanceOfDayAndTime(DateTime.sunday, hour, minute),
        details,
        payload: 'weekly_summary',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    } catch (_) {}
  }

  Future<void> cancelWeeklyNotification() async {
    try {
      await _notifications.cancel(_weeklyNotificationId);
    } catch (_) {}
  }

  // =========================================================================
  // AVISO SI OLVIDASTE AYER
  // =========================================================================

  Future<void> scheduleMissedYesterdayNotification({
    required int hour,
    required int minute,
  }) async {
    try {
      await cancelMissedYesterdayNotification();

      const title = '⚠️ ¿Trabajaste el día de ayer?';
      const body = 'No registraste labores ayer. Toca aquí para anotarlas antes de que lo olvides.';

      const androidDetails = AndroidNotificationDetails(
        _missedYesterdayChannelId,
        _missedYesterdayChannelName,
        channelDescription: _missedYesterdayChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat_notification',
      );

      const details = NotificationDetails(android: androidDetails);

      await _notifications.zonedSchedule(
        _missedYesterdayNotificationId,
        title,
        body,
        _nextInstanceOfTime(hour, minute),
        details,
        payload: 'missed_yesterday',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  /// Programa una ventana rodante de 7 días.
  /// Si el día anterior a la fecha objetivo ya tiene registros, esa notificación se omite.
  /// Si el día anterior no tiene registro (o aún no ocurre), queda armada para sonar
  /// a la hora indicada.
  Future<void> scheduleMissedYesterdayWindow({
    required int hour,
    required int minute,
    required Future<bool> Function(DateTime date) verificarDiaTieneRegistro,
  }) async {
    try {
      await cancelMissedYesterdayNotification();

      const title = '⚠️ ¿Trabajaste el día de ayer?';
      const body =
          'No registraste labores ayer. Toca aquí para anotarlas antes de que lo olvides.';

      const androidDetails = AndroidNotificationDetails(
        _missedYesterdayChannelId,
        _missedYesterdayChannelName,
        channelDescription: _missedYesterdayChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat_notification',
      );

      const details = NotificationDetails(android: androidDetails);
      final now = tz.TZDateTime.now(tz.local);

      for (int i = 0; i <= _missedYesterdayWindowDays; i++) {
        final scheduledDate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + i,
          hour,
          minute,
        );

        if (scheduledDate.isBefore(now)) continue;

        final diaAEvaluar = DateTime(
          scheduledDate.year,
          scheduledDate.month,
          scheduledDate.day,
        ).subtract(const Duration(days: 1));

        final tieneRegistro = await verificarDiaTieneRegistro(diaAEvaluar);

        if (tieneRegistro) continue;

        await _notifications.zonedSchedule(
          _missedYesterdayBaseId + i,
          title,
          body,
          scheduledDate,
          details,
          payload: 'missed_yesterday',
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {}
  }

  Future<void> cancelMissedYesterdayNotification() async {
    try {
      await _notifications.cancel(_missedYesterdayNotificationId);
      for (int i = 0; i <= _missedYesterdayWindowDays; i++) {
        await _notifications.cancel(_missedYesterdayBaseId + i);
      }
    } catch (_) {}
  }

  // =========================================================================
  // HELPERS DE TIEMPO
  // =========================================================================

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);

    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  tz.TZDateTime _nextInstanceOfDayAndTime(int dayOfWeek, int hour, int minute) {
    tz.TZDateTime scheduledDate = _nextInstanceOfTime(hour, minute);
    while (scheduledDate.weekday != dayOfWeek) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  Future<void> cancelAllNotifications() async {
    try {
      await _notifications.cancelAll();
    } catch (_) {}
  }
}
