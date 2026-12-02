import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/field_rules.dart';
import '../../domain/entities/area_thresholds.dart';
import '../../domain/repositories/plant_setup_repository.dart';

class ConfigureThresholds {
  const ConfigureThresholds(this._repository);

  final PlantSetupRepository _repository;

  Future<Result<AreaThresholds>> call({
    required String areaId,
    required num co2LimitPpm,
    required num noiseLimitDb,
  }) {
    final co2 = FieldRules.wholeInRange(
      co2LimitPpm,
      FieldRules.co2MinPpm,
      FieldRules.co2MaxPpm,
    );
    final noise = FieldRules.wholeInRange(
      noiseLimitDb,
      FieldRules.noiseMinDb,
      FieldRules.noiseMaxDb,
    );
    if (co2 == null || noise == null) {
      return Future.value(const FailureResult(ValidationFailure()));
    }
    return _repository.configureEnvironmentalThresholds(
      areaId: areaId,
      co2LimitPpm: co2,
      noiseLimitDb: noise,
    );
  }
}
