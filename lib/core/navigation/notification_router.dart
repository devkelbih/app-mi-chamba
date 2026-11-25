import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mi_semana/features/work/presentation/screens/calendar_screen.dart';

import 'navigator_key.dart';

class NotificationRouter {
  /// Abre el registro del día de hoy desde una notificación diaria.
  static void openTodayFromNotification() {
    final today = DateTime.now();
    openDayFromNotification(today);
  }

  /// Abre el registro de un día específico (por ejemplo, el día de ayer).
  static void openDayFromNotification(DateTime day) {
    final dayOnly = DateTime(day.year, day.month, day.day);

    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => CalendarScreen(openDay: dayOnly)),
      (route) => false,
    );
  }

  /// Enruta según el payload de la notificación recibida.
  static void openFromResponse(NotificationResponse response) {
    final payload = response.payload ?? '';

    if (payload.startsWith('missed_yesterday')) {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      openDayFromNotification(yesterday);
      return;
    }

    if (payload.startsWith('weekly_summary')) {
      // Abre el calendario enfocado en la semana que acaba de culminar
      final today = DateTime.now();
      openDayFromNotification(today);
      return;
    }

    // Por defecto abre el día de hoy
    openTodayFromNotification();
  }
}
