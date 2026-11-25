import 'package:mi_semana/features/work/domain/entities/negocio.dart';

class NegocioModel extends Negocio {
  const NegocioModel({
    super.id,
    required super.nombre,
    super.color = 1,
    super.icono = 1,
  });

  factory NegocioModel.fromMap(Map<String, dynamic> map) {
    return NegocioModel(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      color: (map['color'] as int?) ?? 1,
      icono: (map['icono'] as int?) ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nombre': nombre,
      'color': color,
      'icono': icono,
    };
  }

  factory NegocioModel.fromEntity(Negocio entity) {
    return NegocioModel(
      id: entity.id,
      nombre: entity.nombre,
      color: entity.color,
      icono: entity.icono,
    );
  }

  Negocio toEntity() {
    return Negocio(
      id: id,
      nombre: nombre,
      color: color,
      icono: icono,
    );
  }
}

