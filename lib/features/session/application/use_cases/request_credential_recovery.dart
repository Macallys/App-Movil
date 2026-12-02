import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/field_rules.dart';
import '../../domain/repositories/session_repository.dart';

class RequestCredentialRecovery {
  const RequestCredentialRecovery(this._repository);

  final SessionRepository _repository;

  Future<Result<Unit>> call({required String email}) {
    if (FieldRules.email(email) != null) {
      return Future.value(const FailureResult(ValidationFailure()));
    }
    return _repository.requestCredentialRecovery(
      email: FieldRules.normalizeEmail(email),
    );
  }
}
