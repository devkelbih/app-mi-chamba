import 'package:mi_semana/features/work/domain/entities/trabajo_dia_detalle.dart';

///Representa "el día que trabajaste" (jornada laboral)
class TrabajoDia {
  final int? id;
  final DateTime fecha;
  final bool estaPagado;
  final String? comentario;
  final List<TrabajoDiaDetalle> detalles;

  const TrabajoDia({
    this.id,
    required this.fecha,
    this.estaPagado = false,
    this.comentario,
    this.detalles = const [],
  });

  TrabajoDia copyWith({
    int? id,
    DateTime? fecha,
    bool? estaPagado,
    String? comentario,
    bool clearComentario = false,
    List<TrabajoDiaDetalle>? detalles,
  }) {
    return TrabajoDia(
      id: id ?? this.id,
      fecha: fecha ?? this.fecha,
      estaPagado: estaPagado ?? this.estaPagado,
      comentario: clearComentario ? null : (comentario ?? this.comentario),
      detalles: detalles ?? this.detalles,
    );
  }
}
