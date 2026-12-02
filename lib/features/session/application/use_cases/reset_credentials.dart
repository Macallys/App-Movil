import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/repositories/session_repository.dart';

class ResetCredentials {
  const ResetCredentials(this._repository);

  final SessionRepository _repository;

  Future<Result<Unit>> call({required String token, required String password}) {
    final code = token.trim();
    if (code.isEmpty || password.isEmpty) {
      return Future.value(const FailureResult(ValidationFailure()));
    }
    return _repository.resetCredentials(token: code, password: password);
  }
}
