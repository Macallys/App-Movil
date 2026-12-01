import '../../../../core/error/result.dart';
import '../../domain/entities/area_summary.dart';
import '../../domain/repositories/plant_setup_repository.dart';

class ListAreas {
  const ListAreas(this._repository);

  final PlantSetupRepository _repository;

  Future<Result<List<AreaSummary>>> call() {
    return _repository.listAreas();
  }
}
