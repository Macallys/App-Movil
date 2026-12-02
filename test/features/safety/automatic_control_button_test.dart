import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/core/error/failure.dart';
import 'package:safeplant_mobile/core/error/result.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/actuator_state.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/area_operational_status.dart';
import 'package:safeplant_mobile/features/safety/domain/repositories/safety_repository.dart';
import 'package:safeplant_mobile/features/safety/presentation/providers/safety_providers.dart';
import 'package:safeplant_mobile/features/safety/presentation/widgets/automatic_control_button.dart';

void main() {
  testWidgets('cancel does not release manual control', (tester) async {
    final repository = _Repository(const Success(Unit()));
    await _pump(tester, repository);
    await tester.tap(find.text('Volver toda el área a automático'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
  });
  testWidgets('confirmed area release sends All and shows acceptance', (
    tester,
  ) async {
    final repository = _Repository(const Success(Unit()));
    await _pump(tester, repository);
    await tester.tap(find.text('Volver toda el área a automático'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(repository.calls, 1);
    expect(repository.type, isNull);
    expect(repository.areaId, 'area-1');
    expect(find.textContaining('aceptó el modo automático'), findsOneWidget);
  });
  testWidgets('old Plant.Host is reported without claiming success', (
    tester,
  ) async {
    await _pump(
      tester,
      _Repository(const FailureResult(EdgeUpdateRequiredFailure())),
    );
    await tester.tap(find.text('Volver toda el área a automático'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Actualiza Plant.Host'), findsOneWidget);
    expect(find.textContaining('aceptó el modo automático'), findsNothing);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNotNull,
    );
  });
}

Future<void> _pump(WidgetTester tester, _Repository repository) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: [safetyRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          home: Scaffold(
            body: AutomaticControlButton(
              areaId: 'area-1',
              areaName: 'Planta A',
            ),
          ),
        ),
      ),
    );

class _Repository implements SafetyRepository {
  _Repository(this.result);
  final Result<Unit> result;
  @override
  Future<Result<List<AreaOperationalStatus>>> getOperationalStatus() async =>
      const Success([]);
  int calls = 0;
  ActuatorType? type;
  String? areaId;
  @override
  Future<Result<Unit>> restoreAutomatic({
    required String areaId,
    ActuatorType? type,
  }) async {
    calls++;
    this.type = type;
    this.areaId = areaId;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected access');
}
