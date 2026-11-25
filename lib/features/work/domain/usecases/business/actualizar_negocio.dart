import 'package:mi_semana/features/work/domain/entities/negocio.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';

class ActualizarNegocio {
  final TrabajoRepositorio repository;

  ActualizarNegocio(this.repository);

  Future<Negocio> call(Negocio negocio) async {
    final nombre = negocio.nombre.trim();
    if (nombre.isEmpty) {
      throw Exception('El nombre del negocio no puede estar vacío');
    }
    return await repository.actualizarNegocio(negocio.copyWith(nombre: nombre));
  }
}

