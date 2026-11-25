import 'package:mi_semana/features/work/domain/entities/negocio.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';

class ObtenerNegocios {
  final TrabajoRepositorio repository;

  ObtenerNegocios(this.repository);

  Future<List<Negocio>> call() async {
    return await repository.obtenerNegocios();
  }
}

