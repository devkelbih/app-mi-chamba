import 'package:mi_semana/features/work/domain/entities/detalle_semana.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_catalogo.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_dia.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';

/// ===============================================================
/// Caso de uso:
/// Construye el detalle completo de una semana de trabajo.
///
/// Responsabilidad:
/// - Obtener datos crudos desde el repositorio
/// - Cruzar entidades (días ↔ trabajos)
/// - Calcular subtotales, montos cobrados y pendientes
/// - Retornar un modelo listo para consumo por la UI
/// ===============================================================
class ObtenerDetalleSemanal {
  final TrabajoRepositorio repository;

  ObtenerDetalleSemanal(this.repository);

  Future<DetalleSemana> call({
    required DateTime inicio,
    required DateTime fin,
    required int weekNumber,
  }) async {
    final dias = await repository.obtenerTrabajosDiaPorRango(inicio, fin);
    final trabajos = await repository.obtenerTrabajos();

    return _construirDetalleSemana(
      weekNumber: weekNumber,
      dias: dias,
      trabajos: trabajos,
    );
  }

  DetalleSemana _construirDetalleSemana({
    required int weekNumber,
    required List<TrabajoDia> dias,
    required List<Trabajo> trabajos,
  }) {
    final trabajosMap = {for (final trabajo in trabajos) trabajo.id!: trabajo};

    double totalSemana = 0.0;
    double totalCobradoSemana = 0.0;
    double totalPendienteSemana = 0.0;

    final detalleDias = dias.map((dia) {
      double totalDia = 0.0;
      double totalCobradoDia = 0.0;
      double totalPendienteDia = 0.0;

      final actividades = dia.detalles.map((detalle) {
        final trabajo = trabajosMap[detalle.trabajoId];
        final nombre = trabajo?.nombre ?? 'Labor eliminada';
        final color = trabajo?.color ?? 0;
        final icono = trabajo?.icono ?? 0;

        final subtotal = detalle.cantidad * detalle.pago;
        totalDia += subtotal;

        if (detalle.estaPagado) {
          totalCobradoDia += subtotal;
        } else {
          totalPendienteDia += subtotal;
        }

        final negocioId = trabajo?.negocioId;
        final negocioNombre = trabajo?.negocioNombre;
        final negocioColorId = trabajo?.negocioColorId;
        final negocioIconoId = trabajo?.negocioIconoId;

        return DetalleActividad(
          id: detalle.id,
          trabajoId: detalle.trabajoId,
          nombre: nombre,
          cantidad: detalle.cantidad,
          pagoUnitario: detalle.pago,
          subtotal: subtotal,
          estaPagado: detalle.estaPagado,
          comentario: detalle.comentario,
          colorId: color,
          iconoId: icono,
          negocioId: negocioId,
          negocioNombre: negocioNombre,
          negocioColorId: negocioColorId,
          negocioIconoId: negocioIconoId,
        );
      }).toList();

      totalSemana += totalDia;
      totalCobradoSemana += totalCobradoDia;
      totalPendienteSemana += totalPendienteDia;

      return DetalleDia(
        fecha: dia.fecha,
        total: totalDia,
        totalCobrado: totalCobradoDia,
        totalPendiente: totalPendienteDia,
        comentario: dia.comentario,
        actividades: actividades,
      );
    }).toList();

    // Agrupar actividades por negocio para el resumen de la semana
    final Map<int?, List<DetalleActividad>> mapaNegocios = {};
    for (final dia in detalleDias) {
      for (final act in dia.actividades) {
        mapaNegocios.putIfAbsent(act.negocioId, () => []).add(act);
      }
    }

    final resumenNegocios = mapaNegocios.entries.map((entry) {
      final negId = entry.key;
      final acts = entry.value;

      double negTotal = 0.0;
      double negCobrado = 0.0;
      double negPendiente = 0.0;

      for (final a in acts) {
        negTotal += a.subtotal;
        if (a.estaPagado) {
          negCobrado += a.subtotal;
        } else {
          negPendiente += a.subtotal;
        }
      }

      final primerAct = acts.first;
      final nombre = primerAct.negocioNombre ?? 'Otros / Sin asignar';
      // Usar color/icono del negocio si existe, sino fallback al del trabajo
      final colorId = primerAct.negocioColorId ?? primerAct.colorId;
      final iconoId = primerAct.negocioIconoId ?? primerAct.iconoId;

      return ResumenNegocioSemanal(
        negocioId: negId,
        nombre: nombre,
        colorId: colorId,
        iconoId: iconoId,
        total: negTotal,
        totalCobrado: negCobrado,
        totalPendiente: negPendiente,
        estaPagado: acts.isNotEmpty && negPendiente == 0.0,
        totalActividades: acts.length,
      );
    }).toList();

    resumenNegocios.sort((a, b) {
      if (a.negocioId == null && b.negocioId != null) return 1;
      if (a.negocioId != null && b.negocioId == null) return -1;
      return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
    });

    final estaPagada = dias.isNotEmpty && totalPendienteSemana == 0.0;

    return DetalleSemana(
      weekNumber: weekNumber,
      estaPagada: estaPagada,
      total: totalSemana,
      totalCobrado: totalCobradoSemana,
      totalPendiente: totalPendienteSemana,
      dias: detalleDias,
      negocios: resumenNegocios,
    );
  }
}
