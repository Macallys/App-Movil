import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/field_rules.dart';
import '../../domain/entities/area_setup.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/device_association.dart';
import '../../domain/entities/issued_device.dart';
import '../../domain/repositories/plant_setup_repository.dart';

enum RegisterDevicePhase { issuing, associating }

sealed class RegisterDeviceResult {
  const RegisterDeviceResult();
}

final class RegisterDeviceSuccess extends RegisterDeviceResult {
  const RegisterDeviceSuccess({
    required this.device,
    required this.association,
    required this.secret,
  });

  final Device device;
  final DeviceAssociation association;
  final String secret;
}

final class RegisterDeviceIssueFailed extends RegisterDeviceResult {
  const RegisterDeviceIssueFailed(this.failure);

  final Failure failure;
}

final class RegisterDeviceAssociationFailed extends RegisterDeviceResult {
  const RegisterDeviceAssociationFailed({
    required this.device,
    required this.secret,
    required this.failure,
  });

  final Device device;
  final String secret;
  final Failure failure;
}

class RegisterDevice {
  const RegisterDevice(this._repository);

  final PlantSetupRepository _repository;

  Future<RegisterDeviceResult> call({
    required String deviceId,
    required String areaId,
    required DeviceKind kind,
    void Function(RegisterDevicePhase phase)? onPhase,
  }) async {
    final parsedId = FieldRules.normalizeDeviceId(deviceId);
    if (parsedId == null) {
      return const RegisterDeviceIssueFailed(ValidationFailure());
    }
    onPhase?.call(RegisterDevicePhase.issuing);
    final issued = await _repository.issueDevice(
      deviceId: parsedId,
      areaId: areaId,
      kind: kind,
    );
    if (issued case FailureResult(:final failure)) {
      return RegisterDeviceIssueFailed(failure);
    }
    final credential = (issued as Success<IssuedDevice>).value;
    onPhase?.call(RegisterDevicePhase.associating);
    final associated = await associate(
      areaId: areaId,
      deviceId: parsedId,
      kind: kind,
    );
    return switch (associated) {
      Success(:final value) => RegisterDeviceSuccess(
        device: credential.device,
        association: value,
        secret: credential.secret,
      ),
      FailureResult(:final failure) => RegisterDeviceAssociationFailed(
        device: credential.device,
        secret: credential.secret,
        failure: failure,
      ),
    };
  }

  Future<Result<DeviceAssociation>> associate({
    required String areaId,
    required String deviceId,
    required DeviceKind kind,
  }) {
    final parsedId = FieldRules.normalizeDeviceId(deviceId);
    if (parsedId == null) {
      return Future.value(const FailureResult(ValidationFailure()));
    }
    return _repository.associateDeviceToArea(
      areaId: areaId,
      deviceId: parsedId,
      kind: kind,
    );
  }
}
