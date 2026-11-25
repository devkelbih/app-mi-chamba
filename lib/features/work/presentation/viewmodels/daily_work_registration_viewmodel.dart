import 'package:mi_semana/core/services/exception_handler_of_db.dart';
import 'package:mi_semana/core/services/notification_service.dart';
import 'package:mi_semana/core/state/action_state_manager.dart';
import 'package:mi_semana/core/state/base_vm_state_manager.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_dia.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_dia_detalle.dart';
import 'package:mi_semana/features/work/domain/usecases/daily_work/actualizar_trabajo_dia.dart';
import 'package:mi_semana/features/work/domain/usecases/daily_work/eliminar_trabajo_dia.dart';
import 'package:mi_semana/features/work/domain/usecases/daily_work/guardar_trabajo_dia.dart';
import 'package:mi_semana/features/work/domain/usecases/daily_work/obtener_trabajo_dia_por_fecha.dart';
import 'package:mi_semana/features/work/domain/usecases/verificar_registro_ayer.dart';

/// ViewModel encargado de la gestión del registro diario de trabajos.
///
/// Responsabilidades:
/// - Cargar el trabajo de un día específico
/// - Gestionar detalles (agregar, editar, eliminar, alternar pago)
/// - Detectar cambios significativos
/// - Guardar, actualizar y eliminar registros
class DailyWorkRegistrationViewmodel extends BaseVmStateManager
    with ExceptionHandlerOfDb, ActionStateManager {
  // ===============================================================
  // CASOS DE USO
  // ===============================================================

  final GuardarTrabajoDia guardarTrabajoDiaUseCase;
  final ActualizarTrabajoDia actualizarTrabajoDiaUseCase;
  final ObtenerTrabajoDiaPorFecha obtenerTrabajoDiaPorFechaUseCase;
  final EliminarTrabajoDia eliminarTrabajoDiaUseCase;
  final VerificarRegistroAyer? verificarRegistroAyer;
  final NotificationService? notificationService;

  DailyWorkRegistrationViewmodel({
    required this.guardarTrabajoDiaUseCase,
    required this.actualizarTrabajoDiaUseCase,
    required this.obtenerTrabajoDiaPorFechaUseCase,
    required this.eliminarTrabajoDiaUseCase,
    this.verificarRegistroAyer,
    this.notificationService,
  });

  // ===============================================================
  // ESTADO INTERNO
  // ===============================================================

  /// Registro actual en edición.
  TrabajoDia? _trabajoDiaActual;

  /// Copia del registro original para detectar cambios.
  TrabajoDia? _trabajoDiaOriginal;

  /// Retorna el registro actual.
  TrabajoDia? get trabajoDiaActual => _trabajoDiaActual;

  /// Retorna los detalles del día actual.
  List<TrabajoDiaDetalle> get detalles =>
      _trabajoDiaActual?.detalles ?? const [];

  /// Indica si existe un registro cargado.
  bool get tieneRegistro => _trabajoDiaActual != null;

  /// Indica si existen cambios relevantes respecto al estado original.
  bool get hayCambios => _hayCambiosSignificativos();

  /// Define si el estado actual permite ejecutar la acción de guardar.
  bool get puedeGuardar =>
      _trabajoDiaActual != null &&
      detalles.isNotEmpty &&
      _hayCambiosSignificativos();

  // ===============================================================
  // CARGA DE DATOS
  // ===============================================================

  Future<void> cargarTrabajoDelDia(DateTime fecha) async {
    final day = _soloDia(fecha);
    isLoading = true;

    try {
      final resultado = await obtenerTrabajoDiaPorFechaUseCase(day);
      _trabajoDiaActual = resultado;
      _trabajoDiaOriginal = resultado;
    } catch (e) {
      handleException(e, operation: "cargar trabajo del día");
    } finally {
      isLoading = false;
      safeNotify();
    }
  }

  Future<void> inicializarParaFecha(DateTime fecha) async {
    resetState();
    await cargarTrabajoDelDia(fecha);
  }

  // ===============================================================
  // MANIPULACIÓN DE DETALLES
  // ===============================================================

  void agregarDetalle(TrabajoDiaDetalle detalle, DateTime fechaSeleccionada) {
    final nuevosDetalles = [...detalles, detalle];

    _trabajoDiaActual =
        (_trabajoDiaActual ?? TrabajoDia(fecha: _soloDia(fechaSeleccionada)))
            .copyWith(detalles: nuevosDetalles);

    safeNotify();
  }

  void actualizarDetalle(int trabajoId, TrabajoDiaDetalle nuevo) {
    if (_trabajoDiaActual == null) return;

    final nuevosDetalles = detalles
        .map((d) => d.trabajoId == trabajoId ? nuevo : d)
        .toList();

    _trabajoDiaActual = _trabajoDiaActual!.copyWith(detalles: nuevosDetalles);
    safeNotify();
  }

  void alternarEstadoPago(int trabajoId) {
    if (_trabajoDiaActual == null) return;

    final nuevosDetalles = detalles.map((d) {
      if (d.trabajoId == trabajoId) {
        return d.copyWith(estaPagado: !d.estaPagado);
      }
      return d;
    }).toList();

    _trabajoDiaActual = _trabajoDiaActual!.copyWith(detalles: nuevosDetalles);
    safeNotify();
  }

  /// Retorna el comentario general del día actual.
  String? get comentarioDia => _trabajoDiaActual?.comentario;

  /// Actualiza el comentario general del día (se normaliza vacío -> null).
  void actualizarComentarioDia(String? comentario, DateTime fechaSeleccionada) {
    final limpio = _normalizarComentario(comentario);
    final actual =
        _trabajoDiaActual ?? TrabajoDia(fecha: _soloDia(fechaSeleccionada));

    _trabajoDiaActual = limpio == null
        ? actual.copyWith(clearComentario: true)
        : actual.copyWith(comentario: limpio);
    safeNotify();
  }

  /// Actualiza el comentario de una labor individual del día.
  void actualizarComentarioDetalle(int trabajoId, String? comentario) {
    if (_trabajoDiaActual == null) return;
    final limpio = _normalizarComentario(comentario);

    final nuevosDetalles = detalles.map((d) {
      if (d.trabajoId == trabajoId) {
        return limpio == null
            ? d.copyWith(clearComentario: true)
            : d.copyWith(comentario: limpio);
      }
      return d;
    }).toList();

    _trabajoDiaActual = _trabajoDiaActual!.copyWith(detalles: nuevosDetalles);
    safeNotify();
  }

  String? _normalizarComentario(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void eliminarDetalle(int trabajoId) {
    if (_trabajoDiaActual == null) return;

    final nuevosDetalles = detalles
        .where((d) => d.trabajoId != trabajoId)
        .toList();

    _trabajoDiaActual = _trabajoDiaActual!.copyWith(detalles: nuevosDetalles);
    safeNotify();
  }

  // ===============================================================
  // GUARDAR / ACTUALIZAR
  // ===============================================================

  Future<bool> guardarTrabajoDia() async {
    final actual = _trabajoDiaActual;
    if (actual == null) return false;

    if (!_hayCambiosSignificativos()) {
      emitMessage("No hay cambios para guardar", success: false);
      return false;
    }

    setSaving(true);
    await Future.delayed(const Duration(milliseconds: 500));

    try {
      final esNuevo = actual.id == null;

      final guardado = esNuevo
          ? await guardarTrabajoDiaUseCase(actual)
          : await actualizarTrabajoDiaUseCase(actual);

      _trabajoDiaActual = guardado;
      _trabajoDiaOriginal = guardado;

      emitMessage("Registro diario guardado correctamente", success: true);

      verificarRegistroAyer?.sincronizarAlertasOlvido(
        notificationService: notificationService ?? NotificationService(),
      );

      safeNotify();
      return true;
    } catch (e) {
      handleException(e, operation: "guardar trabajo del día");
      return false;
    } finally {
      setSaving(false);
    }
  }

  // ===============================================================
  // ELIMINAR
  // ===============================================================

  Future<bool> eliminarTodosLosTrabajos() async {
    final id = _trabajoDiaActual?.id;
    if (id == null) return false;

    setDeleting(true);
    await Future.delayed(const Duration(seconds: 1));

    try {
      await eliminarTrabajoDiaUseCase(id);

      _trabajoDiaActual = null;
      _trabajoDiaOriginal = null;

      emitMessage(
        "Todos los trabajos del día fueron eliminados",
        success: true,
      );

      verificarRegistroAyer?.sincronizarAlertasOlvido(
        notificationService: notificationService ?? NotificationService(),
      );

      safeNotify();
      return true;
    } catch (e) {
      handleException(e, operation: "eliminar trabajos del día");
      return false;
    } finally {
      setDeleting(false);
    }
  }

  // ===============================================================
  // DETECCIÓN DE CAMBIOS
  // ===============================================================

  bool _hayCambiosSignificativos() {
    final actual = _trabajoDiaActual;
    final original = _trabajoDiaOriginal;

    if (original == null && actual != null) {
      return actual.detalles.isNotEmpty;
    }

    if (actual == null || original == null) return false;

    if ((actual.comentario ?? '') != (original.comentario ?? '')) {
      return true;
    }

    if (actual.detalles.length != original.detalles.length) {
      return true;
    }

    final originalMap = {for (final d in original.detalles) d.trabajoId: d};

    for (final d in actual.detalles) {
      final old = originalMap[d.trabajoId];
      if (old == null) return true;

      if (old.cantidad != d.cantidad ||
          old.pago != d.pago ||
          old.estaPagado != d.estaPagado ||
          (old.comentario ?? '') != (d.comentario ?? '')) {
        return true;
      }
    }

    return false;
  }

  // ===============================================================
  // RESET
  // ===============================================================

  @override
  void resetState() {
    super.resetState();
    _trabajoDiaActual = null;
    _trabajoDiaOriginal = null;
  }

  DateTime _soloDia(DateTime d) => DateTime(d.year, d.month, d.day);
}
