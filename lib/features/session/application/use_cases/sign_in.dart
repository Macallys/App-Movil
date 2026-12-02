import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/field_rules.dart';
import '../../domain/entities/session.dart';
import '../../domain/repositories/session_repository.dart';

class SignIn {
  const SignIn(this._repository);

  final SessionRepository _repository;

  Future<Result<Session>> call({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = FieldRules.normalizeEmail(email);
    if (FieldRules.email(email) != null || password.isEmpty) {
      return const FailureResult(ValidationFailure());
    }
    final result = await _repository.signIn(
      email: normalizedEmail,
      password: password,
    );
    if (result case Success(:final value)
        when value.role == UserRole.supervisor) {
      final session = Session(
        accessToken: value.accessToken,
        role: value.role,
        expiresAt: value.expiresAt,
        email: normalizedEmail,
      );
      try {
        await _repository.persistSession(session);
      } on Exception {
        await _repository.clearPersistedSession();
        return const FailureResult(UnknownFailure());
      }
      return Success(session);
    }
    return result;
  }
}
