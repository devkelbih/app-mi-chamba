/// Representa los detalles de un día trabajado
class TrabajoDiaDetalle {
  final int? id;
  final int trabajoId;
  final int cantidad;
  final double pago;
  final bool estaPagado;
  final String? comentario;

  const TrabajoDiaDetalle({
    this.id,
    required this.trabajoId,
    this.cantidad = 1,
    required this.pago,
    this.estaPagado = false,
    this.comentario,
  });

  TrabajoDiaDetalle copyWith({
    int? id,
    int? trabajoId,
    int? cantidad,
    double? pago,
    bool? estaPagado,
    String? comentario,
    bool clearComentario = false,
  }) {
    return TrabajoDiaDetalle(
      id: id ?? this.id,
      trabajoId: trabajoId ?? this.trabajoId,
      cantidad: cantidad ?? this.cantidad,
      pago: pago ?? this.pago,
      estaPagado: estaPagado ?? this.estaPagado,
      comentario: clearComentario ? null : (comentario ?? this.comentario),
    );
  }
}
