import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:safeplant_mobile/core/error/failure.dart';
import 'package:safeplant_mobile/core/error/result.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/area_summary.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/repositories/plant_setup_repository.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/providers/plant_setup_providers.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/widgets/delete_area_button.dart';

void main() {
  testWidgets('cancel preserves area and never calls deletion', (tester) async {
    final repository = _Repository(const Success(Unit()));
    await _pump(tester, repository);
    await tester.tap(find.text('Eliminar área'));
    await tester.pumpAndSettle();
    expect(find.textContaining('¿Eliminar Horno?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
  });

  testWidgets('confirmed deletion leaves detail and reloads areas', (
    tester,
  ) async {
    final repository = _Repository(const Success(Unit()));
    await _pump(tester, repository);
    await tester.tap(find.text('Eliminar área'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(repository.calls, 1);
    expect(repository.deletedId, 'area-test');
    expect(find.text('Lista de áreas actualizada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed deletion preserves detail and allows retry', (
    tester,
  ) async {
    final repository = _Repository(const FailureResult(NetworkFailure()));
    await _pump(tester, repository);
    await tester.tap(find.text('Eliminar área'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(repository.calls, 1);
    expect(find.textContaining('No se pudo eliminar el área.'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNotNull,
    );
  });
}

Future<void> _pump(WidgetTester tester, _Repository repository) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: [plantSetupRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/detail',
            routes: [
              GoRoute(
                path: '/detail',
                builder: (_, _) => const Scaffold(
                  body: DeleteAreaButton(areaId: 'area-test', name: 'Horno'),
                ),
              ),
              GoRoute(
                path: '/app/setup',
                builder: (_, _) =>
                    const Scaffold(body: Text('Lista de áreas actualizada')),
              ),
            ],
          ),
        ),
      ),
    );

class _Repository implements PlantSetupRepository {
  _Repository(this.result);
  final Result<Unit> result;
  int calls = 0;
  String? deletedId;
  @override
  Future<Result<Unit>> deleteArea({required String areaId}) async {
    calls++;
    deletedId = areaId;
    return result;
  }

  @override
  Future<Result<List<AreaSummary>>> listAreas() async => const Success([]);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected repository call');
}
