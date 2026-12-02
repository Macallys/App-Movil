import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/features/session/data/datasources/session_local_data_source.dart';
import 'package:safeplant_mobile/features/session/data/mappers/session_mapper.dart';
import 'package:safeplant_mobile/features/session/domain/entities/session.dart';

import '../../support/memory_token_storage.dart';

void main() {
  late MemoryTokenStorage storage;
  late SessionLocalDataSource source;
  setUp(() {
    storage = MemoryTokenStorage();
    source = SessionLocalDataSource(
      storage: storage,
      mapper: const SessionMapper(),
    );
  });

  Session session({String? email}) => Session(
    accessToken: 'local-test-session',
    role: UserRole.supervisor,
    expiresAt: DateTime.utc(2099),
    email: email,
  );

  test(
    'signed-in email survives session restoration and is removed on sign out',
    () async {
      await source.save(session(email: 'reviewer@example.test'));
      expect((await source.read())?.email, 'reviewer@example.test');
      await source.delete();
      expect(await source.read(), isNull);
      expect(await storage.readEmail(), isNull);
    },
  );

  test(
    'legacy session without email does not inherit the previous account',
    () async {
      await source.save(session(email: 'previous@example.test'));
      await source.save(session());
      expect((await source.read())?.email, isEmpty);
    },
  );
}
