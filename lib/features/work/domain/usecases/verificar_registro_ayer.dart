import 'package:mi_semana/core/services/notification_service.dart';
import 'package:mi_semana/core/utils/date_day_mapper.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VerificarRegistroAyer {
  final TrabajoRepositorio repository;

  VerificarRegistroAyer(this.repository);

  Future<bool> call() async {
    final hoy = DateDayMapper.toLocalDay(DateTime.now());
    final ayer = hoy.subtract(const Duration(days: 1));

    return await verificarDiaTieneRegistro(ayer);
  }

  Future<bool> verificarDiaTieneRegistro(DateTime dia) async {
    final normalizado = DateDayMapper.toLocalDay(dia);
    final trabajo = await repository.obtenerTrabajoDiaPorFecha(normalizado);

    return trabajo != null && trabajo.detalles.isNotEmpty;
  }

  Future<void> sincronizarAlertasOlvido({
    required NotificationService notificationService,
    int? overrideHour,
    int? overrideMinute,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notificationsEnabled =
          prefs.getBool('notifications_enabled') ?? false;
      final missedEnabled =
          prefs.getBool('missed_yesterday_reminders') ?? true;
      final hour =
          overrideHour ?? prefs.getInt('missed_yesterday_hour') ?? 9;
      final minute =
          overrideMinute ?? prefs.getInt('missed_yesterday_minute') ?? 0;

      if (!notificationsEnabled || !missedEnabled) {
        await notificationService.cancelMissedYesterdayNotification();
        return;
      }

      await notificationService.scheduleMissedYesterdayWindow(
        hour: hour,
        minute: minute,
        verificarDiaTieneRegistro: verificarDiaTieneRegistro,
      );
    } catch (_) {}
  }
}
