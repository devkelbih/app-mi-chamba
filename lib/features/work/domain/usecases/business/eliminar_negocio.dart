import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';

class EliminarNegocio {
  final TrabajoRepositorio repository;

  EliminarNegocio(this.repository);

  Future<int> call(int id) async {
    return await repository.eliminarNegocio(id);
  }
}

