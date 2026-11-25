import 'package:mi_semana/features/work/domain/entities/semana_pagada.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';

class MarcarNegocioSemanaComoPagado {
  final TrabajoRepositorio repositorio;

  MarcarNegocioSemanaComoPagado(this.repositorio);

  Future<void> call({
    required DateTime startOfWeek,
    required DateTime endOfWeek,
    required int? negocioId,
    required bool estaPagada,
  }) async {
    await repositorio.actualizarEstadoPagoPorRangoYNegocio(
      inicio: startOfWeek,
      fin: endOfWeek,
      negocioId: negocioId,
      estaPagado: estaPagada,
    );

    // Verificar si tras este cambio todas las labores de la semana quedaron pagadas
    final dias = await repositorio.obtenerTrabajosDiaPorRango(startOfWeek, endOfWeek);
    final todasLaboresPagadas = dias.isNotEmpty &&
        dias.every((d) => d.detalles.isNotEmpty && d.detalles.every((det) => det.estaPagado));

    if (todasLaboresPagadas) {
      final semana = SemanaPagada(
        inicioSemana: startOfWeek,
        finSemana: endOfWeek,
        fechaPago: DateTime.now(),
      );
      if (semana.esRangoValido) {
        await repositorio.guardarSemanaPagada(semana);
      }
    } else {
      await repositorio.eliminarSemanaPagada(startOfWeek);
    }
  }
}

