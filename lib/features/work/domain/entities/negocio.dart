class Negocio {
  final int? id;
  final String nombre;
  final int color;
  final int icono;

  const Negocio({
    this.id,
    required this.nombre,
    this.color = 1,
    this.icono = 1,
  });

  Negocio copyWith({
    int? id,
    String? nombre,
    int? color,
    int? icono,
  }) {
    return Negocio(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      color: color ?? this.color,
      icono: icono ?? this.icono,
    );
  }
}

