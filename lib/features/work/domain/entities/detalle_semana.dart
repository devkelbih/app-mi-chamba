class DetalleSemana {
  final int weekNumber; // solo informativo
  final bool estaPagada;
  final double total;
  final double totalCobrado;
  final double totalPendiente;
  final List<DetalleDia> dias;
  final List<ResumenNegocioSemanal> negocios;

  const DetalleSemana({
    required this.weekNumber,
    required this.estaPagada,
    this.total = 0.0,
    this.totalCobrado = 0.0,
    this.totalPendiente = 0.0,
    required this.dias,
    this.negocios = const [],
  });

  /// Indica si hay múltiples negocios en la semana o al menos uno con negocio asignado
  bool get tieneMultiplesNegocios =>
      negocios.length > 1 ||
      (negocios.length == 1 && negocios.first.negocioId != null);
}

class ResumenNegocioSemanal {
  final int? negocioId;
  final String nombre;
  final int colorId;
  final int iconoId;
  final double total;
  final double totalCobrado;
  final double totalPendiente;
  final bool estaPagado;
  final int totalActividades;

  const ResumenNegocioSemanal({
    this.negocioId,
    required this.nombre,
    this.colorId = 1,
    this.iconoId = 1,
    this.total = 0.0,
    this.totalCobrado = 0.0,
    this.totalPendiente = 0.0,
    this.estaPagado = false,
    this.totalActividades = 0,
  });
}

class DetalleDia {
  final DateTime fecha;
  final double total;
  final double totalCobrado;
  final double totalPendiente;
  final String? comentario;
  final List<DetalleActividad> actividades;

  const DetalleDia({
    required this.fecha,
    required this.total,
    this.totalCobrado = 0.0,
    this.totalPendiente = 0.0,
    this.comentario,
    required this.actividades,
  });
}

class DetalleActividad {
  final int? id; // id del registro detalle
  final int trabajoId;
  final String nombre;
  final int cantidad;
  final double pagoUnitario;
  final double subtotal;
  final bool estaPagado;
  final String? comentario;
  final int colorId;
  final int iconoId;
  final int? negocioId;
  final String? negocioNombre;
  final int? negocioColorId;
  final int? negocioIconoId;

  const DetalleActividad({
    this.id,
    this.trabajoId = 0,
    required this.nombre,
    required this.cantidad,
    this.pagoUnitario = 0.0,
    required this.subtotal,
    this.estaPagado = false,
    this.comentario,
    required this.colorId,
    required this.iconoId,
    this.negocioId,
    this.negocioNombre,
    this.negocioColorId,
    this.negocioIconoId,
  });
}
