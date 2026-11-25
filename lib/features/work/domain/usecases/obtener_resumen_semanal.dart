import 'package:mi_semana/core/utils/week_domain_helper.dart';
import 'package:mi_semana/features/work/domain/entities/resumen_semana.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_dia.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';

/// Caso de uso encargado de construir el resumen semanal de trabajos
/// dentro de un rango de fechas determinado (normalmente un mes).
class ObtenerResumenSemanal {
  final TrabajoRepositorio repositorio;

  ObtenerResumenSemanal(this.repositorio);

  Future<List<ResumenSemana>> call(DateTime inicioMes, DateTime finMes) async {
    final diasTrabajados = await repositorio.obtenerTrabajosDiaPorRango(
      inicioMes,
      finMes,
    );

    final catalogo = await repositorio.obtenerTrabajos();

    final Map<int, String> trabajoIdToInicial = {
      for (var t in catalogo)
        if (t.id != null) t.id!: t.nombre[0].toUpperCase(),
    };

    // Agrupa los días trabajados por su Lunes de inicio de semana.
    // Esto previene colisiones entre semanas de fin de año (diciembre/enero).
    final Map<DateTime, List<TrabajoDia>> semanasMap = {};

    for (var dia in diasTrabajados) {
      final monday = WeekDomainHelper.startOfWeek(dia.fecha);
      semanasMap.putIfAbsent(monday, () => []).add(dia);
    }

    final List<ResumenSemana> resumenSemanas = [];

    semanasMap.forEach((monday, diasSemana) {
      final weekNumber = WeekDomainHelper.weekNumber(monday);
      final endOfWeek = WeekDomainHelper.endOfWeek(monday);

      double totalSemana = 0.0;
      double totalCobrado = 0.0;
      double totalPendiente = 0.0;

      final Map<String, int> actividadesCount = {};

      for (var dia in diasSemana) {
        for (var detalle in dia.detalles) {
          final subtotal = detalle.pago * detalle.cantidad;
          totalSemana += subtotal;

          if (detalle.estaPagado) {
            totalCobrado += subtotal;
          } else {
            totalPendiente += subtotal;
          }

          final inicial = trabajoIdToInicial[detalle.trabajoId] ?? 'X';
          actividadesCount[inicial] =
              (actividadesCount[inicial] ?? 0) + detalle.cantidad;
        }
      }

      final resumenActividades = actividadesCount.entries
          .map((e) => '${e.value}${e.key}')
          .join(' + ');

      final estaPagada = diasSemana.isNotEmpty && totalPendiente == 0.0;

      resumenSemanas.add(
        ResumenSemana(
          weekNumber: weekNumber,
          startDate: monday,
          endDate: endOfWeek,
          estaPagada: estaPagada,
          resumenActividades: resumenActividades,
          total: totalSemana,
          totalCobrado: totalCobrado,
          totalPendiente: totalPendiente,
          dias: diasSemana,
        ),
      );
    });

    resumenSemanas.sort((a, b) => a.startDate.compareTo(b.startDate));

    return resumenSemanas;
  }
}
