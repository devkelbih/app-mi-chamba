import 'package:mi_semana/core/services/notification_service.dart';
import 'package:mi_semana/features/work/domain/usecases/verificar_registro_ayer.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/calendar_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/catalog_work_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/weekly_summary_viewmodel.dart';

// -----------------------------------------------------------------------------
// APP INITIALIZER
// -----------------------------------------------------------------------------
// Esta clase coordina la inicialización de la app.
// Centraliza la carga de datos críticos y sincroniza las alertas locales.
// -----------------------------------------------------------------------------
class AppInitializer {
  final CatalogWorkViewmodel catalogVM;
  final CalendarViewModel calendarVM;
  final WeeklySummaryViewmodel summaryVM;
  final VerificarRegistroAyer? verificarRegistroAyer;

  AppInitializer({
    required this.catalogVM,
    required this.calendarVM,
    required this.summaryVM,
    this.verificarRegistroAyer,
  });

  Future<void> initialize() async {
    final now = DateTime.now();
    final inicioMes = DateTime(now.year, now.month, 1);

    // 1. Cargar catálogo de trabajos
    await catalogVM.cargarTrabajos();

    // 2. Cargar calendario, resumen y sincronizar alertas en paralelo
    await Future.wait([
      calendarVM.cargarMes(inicioMes),
      summaryVM.cargarResumen(inicioMes, now),
      _sincronizarAlertaOlvidoAyer(),
    ]);
  }

  /// Sincroniza la ventana rodante de alertas de olvido matutinas
  Future<void> _sincronizarAlertaOlvidoAyer() async {
    if (verificarRegistroAyer == null) return;

    try {
      await verificarRegistroAyer!.sincronizarAlertasOlvido(
        notificationService: NotificationService(),
      );
    } catch (_) {}
  }
}
