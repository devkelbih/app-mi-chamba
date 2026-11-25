import 'package:mi_semana/features/work/domain/entities/trabajo_catalogo.dart';

class TrabajoCatalogoModel extends Trabajo {
  TrabajoCatalogoModel({
    super.id,
    required super.nombre,
    required super.pagoPredeterminado,
    required super.color,
    required super.icono,
    super.negocioId,
    super.negocioNombre,
    super.negocioColorId,
    super.negocioIconoId,
  });

  factory TrabajoCatalogoModel.fromMap(Map<String, dynamic> map) {
    return TrabajoCatalogoModel(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      pagoPredeterminado: (map['pago_predeterminado'] as num).toDouble(),
      color: map['color'] as int,
      icono: map['icono'] as int,
      negocioId: map['negocio_id'] as int?,
      negocioNombre: map['negocio_nombre'] as String?,
      negocioColorId: map['negocio_color'] as int?,
      negocioIconoId: map['negocio_icono'] as int?,
    );
  }

  factory TrabajoCatalogoModel.fromEntity(Trabajo entity) {
    return TrabajoCatalogoModel(
      id: entity.id,
      nombre: entity.nombre,
      pagoPredeterminado: entity.pagoPredeterminado,
      color: entity.color,
      icono: entity.icono,
      negocioId: entity.negocioId,
      negocioNombre: entity.negocioNombre,
      negocioColorId: entity.negocioColorId,
      negocioIconoId: entity.negocioIconoId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nombre': nombre,
      'pago_predeterminado': pagoPredeterminado,
      'color': color,
      'icono': icono,
      'negocio_id': negocioId,
    };
  }
}
