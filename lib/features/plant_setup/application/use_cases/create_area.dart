import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/field_rules.dart';
import '../../domain/entities/industrial_area.dart';
import '../../domain/repositories/plant_setup_repository.dart';

class CreateArea {
  const CreateArea(this._repository);

  final PlantSetupRepository _repository;

  Future<Result<IndustrialArea>> call({
    required String name,
    required String location,
  }) {
    final areaName = FieldRules.normalizeAreaText(
      name,
      FieldRules.areaNameMaxLength,
    );
    final areaLocation = FieldRules.normalizeAreaText(
      location,
      FieldRules.areaLocationMaxLength,
    );
    if (areaName == null || areaLocation == null) {
      return Future.value(const FailureResult(ValidationFailure()));
    }
    return _repository.createArea(name: areaName, location: areaLocation);
  }
}
