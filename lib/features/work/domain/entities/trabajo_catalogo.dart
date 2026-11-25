///Catálogo de tipos de trabajo (Cargar, Descargar, etc.)
class Trabajo {
  final int? id;
  final String nombre;
  final double pagoPredeterminado;
  final int color; // id del color
  final int icono; // id del icono
  final int? negocioId;
  final String? negocioNombre;
  final int? negocioColorId;
  final int? negocioIconoId;

  const Trabajo({
    this.id,
    required this.nombre,
    required this.pagoPredeterminado,
    required this.color,
    required this.icono,
    this.negocioId,
    this.negocioNombre,
    this.negocioColorId,
    this.negocioIconoId,
  });

  Trabajo copyWith({
    int? id,
    String? nombre,
    double? pagoPredeterminado,
    int? color,
    int? icono,
    int? negocioId,
    String? negocioNombre,
    int? negocioColorId,
    int? negocioIconoId,
    bool clearNegocio = false,
  }) {
    return Trabajo(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      pagoPredeterminado: pagoPredeterminado ?? this.pagoPredeterminado,
      color: color ?? this.color,
      icono: icono ?? this.icono,
      negocioId: clearNegocio ? null : (negocioId ?? this.negocioId),
      negocioNombre: clearNegocio ? null : (negocioNombre ?? this.negocioNombre),
      negocioColorId: clearNegocio ? null : (negocioColorId ?? this.negocioColorId),
      negocioIconoId: clearNegocio ? null : (negocioIconoId ?? this.negocioIconoId),
    );
  }
}
