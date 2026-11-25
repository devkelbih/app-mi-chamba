import 'package:mi_semana/features/work/domain/entities/estado_dia_calendario.dart';
import 'package:mi_semana/features/work/domain/entities/negocio.dart';
import 'package:mi_semana/features/work/domain/entities/semana_pagada.dart';

import '../entities/trabajo_catalogo.dart';
import '../entities/trabajo_dia.dart';

/// El repositorio define las operaciones que la capa de dominio necesita.
/// Aquí declaramos qué cosas se pueden hacer con los "Trabajos" (tipos de labor)
/// y con los "Trabajos por Día" (lo que realmente se registra en el calendario).
abstract class TrabajoRepositorio {
  // ------------------------------
  // CRUD de NEGOCIOS (empresas/empleadores)
  // ------------------------------

  /// Obtener todos los negocios registrados
  Future<List<Negocio>> obtenerNegocios();

  /// Agregar un nuevo negocio
  Future<Negocio> agregarNegocio(Negocio negocio);

  /// Actualizar un negocio existente
  Future<Negocio> actualizarNegocio(Negocio negocio);

  /// Eliminar un negocio por ID
  Future<int> eliminarNegocio(int id);

  // ------------------------------
  // CRUD de TRABAJOS base (tipos de labor)
  // ------------------------------

  /// Obtener todos los tipos de trabajo/labor registrados
  Future<List<Trabajo>> obtenerTrabajos();

  /// Agregar un nuevo tipo de trabajo.
  Future<Trabajo> agregarTrabajo(Trabajo trabajo);

  /// Actualizar un tipo de trabajo existente.
  Future<Trabajo> actualizarTrabajo(Trabajo trabajo);

  /// Eliminar un tipo de trabajo por su ID.
  Future<int> eliminarTrabajo(int id);

  // ------------------------------
  // CRUD de TRABAJOS por DÍA (registros diarios)
  // ------------------------------

  /// Registrar un nuevo trabajo en un día específico.
  Future<TrabajoDia> agregarTrabajoDia(TrabajoDia trabajoDia);

  /// Actualizar un trabajo ya registrado en un día.
  Future<TrabajoDia> actualizarTrabajoDia(TrabajoDia trabajoDia);

  /// Obtener los trabajos registrados en una fecha específica.
  Future<TrabajoDia?> obtenerTrabajoDiaPorFecha(DateTime fecha);

  /// Eliminar un tipo de trabajo por día usando su ID.
  Future<void> eliminarTrabajoDia(int id);

  /// Actualiza el estado de pago de una labor/actividad individual
  Future<void> actualizarEstadoPagoDetalle(int detalleId, bool estaPagado);

  // ------------------------------
  // CRUD de TRABAJOS por SEMANAS
  // ------------------------------

  /// Trae todos los registros existentes en la db
  Future<List<EstadoDiaCalendario>> obtenerEstadoDiasPorMes(DateTime mes);

  /// Obtener los trabajos registrados entre dos fechas.
  Future<List<TrabajoDia>> obtenerTrabajosDiaPorRango(
    DateTime inicio,
    DateTime fin,
  );

  /// Actualiza el estado de pago de todos los días y labores en un rango
  Future<void> actualizarEstadoPagoPorRango(
    DateTime inicio,
    DateTime fin,
    bool estaPagado,
  );

  /// Actualiza el estado de pago de las labores de un negocio específico en un rango
  Future<void> actualizarEstadoPagoPorRangoYNegocio({
    required DateTime inicio,
    required DateTime fin,
    required int? negocioId,
    required bool estaPagado,
  });

  /// Registra que una semana fue pagada
  Future<void> guardarSemanaPagada(SemanaPagada semana);

  /// Elimina el registro de semana pagada (rollback / desmarcar)
  Future<void> eliminarSemanaPagada(DateTime inicioSemana);

  Future<bool> estaSemanaBloqueada(DateTime fecha);
}
