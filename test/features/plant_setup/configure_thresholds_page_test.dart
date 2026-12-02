import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/core/error/failure.dart';
import 'package:safeplant_mobile/core/error/result.dart';
import 'package:safeplant_mobile/features/plant_setup/application/use_cases/configure_thresholds.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/area_setup.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/area_thresholds.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/device.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/issued_device.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/device_revocation.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/device_association.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/industrial_area.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/area_summary.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/repositories/plant_setup_repository.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/pages/configure_thresholds_page.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/providers/plant_setup_providers.dart';

void main() {
  testWidgets('both limits are required', (tester) async {
    final useCase = _Counting(const FailureResult(UnknownFailure()));
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.tap(find.text('Guardar configuración'));
    await tester.pump();

    expect(find.text('El valor es obligatorio'), findsNWidgets(2));
    expect(useCase.calls, 0);
  });

  testWidgets('decimal noise is rejected before submit', (tester) async {
    final useCase = _Counting(
      const Success(
        AreaThresholds(areaId: 'area-1', co2LimitPpm: 800, noiseLimitDb: 85),
      ),
    );
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '800');
    await tester.enterText(find.byType(TextFormField).at(1), '85.5');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(useCase.calls, 0);
    expect(
      find.text('Ingresa un número entero, sin decimales.'),
      findsOneWidget,
    );
  });

  testWidgets('negative, zero and out of range limits stay on the form', (
    tester,
  ) async {
    final useCase = _Counting(
      const Success(
        AreaThresholds(areaId: 'area-1', co2LimitPpm: 1, noiseLimitDb: 1),
      ),
    );
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(
        areaId: 'area-1',
        co2LimitPpm: 1320,
        noiseLimitDb: 70,
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '-12');
    await tester.enterText(find.byType(TextFormField).at(1), '0');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(useCase.calls, 0);
    expect(find.text('No se aceptan valores negativos.'), findsOneWidget);
    expect(find.text('El mínimo permitido es 1 dB.'), findsOneWidget);
    expect(_text(tester, 0), '-12');
    expect(_text(tester, 1), '0');
  });

  testWidgets('pasted text and a huge number do not call the endpoint', (
    tester,
  ) async {
    final useCase = _Counting(const FailureResult(UnknownFailure()));
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '800 ppm');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '999999999999999999999',
    );
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(useCase.calls, 0);
    expect(
      find.text('Ingresa un número entero, sin decimales.'),
      findsOneWidget,
    );
    expect(find.text('El máximo permitido es 140 dB.'), findsOneWidget);
  });

  testWidgets('the minimum and maximum whole limits are submitted', (
    tester,
  ) async {
    final useCase = _Counting(
      const Success(
        AreaThresholds(areaId: 'area-1', co2LimitPpm: 50000, noiseLimitDb: 140),
      ),
    );
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(
        areaId: 'area-1',
        co2LimitPpm: 1,
        noiseLimitDb: 1,
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '50000');
    await tester.enterText(find.byType(TextFormField).at(1), '140');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(useCase.calls, 1);
    expect(useCase.co2LimitPpm, 50000);
    expect(useCase.noiseLimitDb, 140);
    expect(find.text('Configuración guardada'), findsOneWidget);
  });

  testWidgets('integer values are submitted', (tester) async {
    final useCase = _Counting(
      const Success(
        AreaThresholds(areaId: 'area-1', co2LimitPpm: 800, noiseLimitDb: 85),
      ),
    );
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '800');
    await tester.enterText(find.byType(TextFormField).at(1), '85');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(useCase.calls, 1);
    expect(useCase.areaId, 'area-1');
    expect(useCase.co2LimitPpm, 800);
    expect(useCase.noiseLimitDb, 85);
    expect(find.text('Configuración guardada'), findsOneWidget);
    expect(find.text('Ruido: 85 dB'), findsOneWidget);
  });

  testWidgets('saved limits can be changed again', (tester) async {
    final useCase = _Counting(
      const Success(
        AreaThresholds(areaId: 'area-1', co2LimitPpm: 800, noiseLimitDb: 85),
      ),
    );
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '800');
    await tester.enterText(find.byType(TextFormField).at(1), '85');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurar otra vez'));
    await tester.pumpAndSettle();

    expect(find.text('Guardar configuración'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '900');
    await tester.enterText(find.byType(TextFormField).at(1), '90');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(useCase.calls, 2);
    expect(useCase.co2LimitPpm, 900);
    expect(useCase.noiseLimitDb, 90);
  });

  testWidgets('opening the page again shows the form after a previous save', (
    tester,
  ) async {
    final useCase = _Counting(
      const Success(
        AreaThresholds(areaId: 'area-1', co2LimitPpm: 800, noiseLimitDb: 85),
      ),
    );
    Widget tree(Widget page) {
      return ProviderScope(
        overrides: [
          configureThresholdsUseCaseProvider.overrideWithValue(useCase),
        ],
        child: MaterialApp(home: Scaffold(body: page)),
      );
    }

    await tester.pumpWidget(
      tree(const ConfigureThresholdsPage(areaId: 'area-1')),
    );
    await tester.enterText(find.byType(TextFormField).at(0), '800');
    await tester.enterText(find.byType(TextFormField).at(1), '85');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Configuración guardada'), findsOneWidget);

    await tester.pumpWidget(
      tree(
        const ConfigureThresholdsPage(
          key: ValueKey('again'),
          areaId: 'area-1',
          co2LimitPpm: 800,
          noiseLimitDb: 85,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Configuración guardada'), findsNothing);
    expect(find.text('Guardar configuración'), findsOneWidget);
    expect(_text(tester, 0), '800');
    expect(_text(tester, 1), '85');
  });

  testWidgets('current limits are prefilled', (tester) async {
    await _pump(
      tester,
      _Counting(const FailureResult(UnknownFailure())),
      const ConfigureThresholdsPage(
        areaId: 'area-1',
        co2LimitPpm: 800,
        noiseLimitDb: 85,
      ),
    );

    expect(_text(tester, 0), '800');
    expect(_text(tester, 1), '85');
  });

  testWidgets('null limits leave the fields empty', (tester) async {
    await _pump(
      tester,
      _Counting(const FailureResult(UnknownFailure())),
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    expect(_text(tester, 0), isEmpty);
    expect(_text(tester, 1), isEmpty);
  });

  testWidgets('loading blocks a second save', (tester) async {
    final useCase = _Pending(Completer<Result<AreaThresholds>>());
    await _pump(
      tester,
      useCase,
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '800');
    await tester.enterText(find.byType(TextFormField).at(1), '70');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(useCase.calls, 1);
  });

  testWidgets('a validation failure shows the message', (tester) async {
    await _pump(
      tester,
      _Counting(const FailureResult(ValidationFailure())),
      const ConfigureThresholdsPage(areaId: 'area-1'),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '800');
    await tester.enterText(find.byType(TextFormField).at(1), '70');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();

    expect(find.text('Los valores ingresados no son válidos.'), findsOneWidget);
    expect(_text(tester, 0), '800');
    expect(_text(tester, 1), '70');
  });
}

String _text(WidgetTester tester, int index) {
  return tester
      .widget<TextField>(find.byType(TextField).at(index))
      .controller!
      .text;
}

Future<void> _pump(
  WidgetTester tester,
  ConfigureThresholds useCase,
  Widget page,
) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        configureThresholdsUseCaseProvider.overrideWithValue(useCase),
      ],
      child: MaterialApp(home: Scaffold(body: page)),
    ),
  );
}

class _Counting extends ConfigureThresholds {
  _Counting(this.result) : super(_IdleRepository());

  final Result<AreaThresholds> result;
  var calls = 0;
  String? areaId;
  num? co2LimitPpm;
  num? noiseLimitDb;

  @override
  Future<Result<AreaThresholds>> call({
    required String areaId,
    required num co2LimitPpm,
    required num noiseLimitDb,
  }) async {
    calls += 1;
    this.areaId = areaId;
    this.co2LimitPpm = co2LimitPpm;
    this.noiseLimitDb = noiseLimitDb;
    return result;
  }
}

class _Pending extends ConfigureThresholds {
  _Pending(this.completer) : super(_IdleRepository());

  final Completer<Result<AreaThresholds>> completer;
  var calls = 0;

  @override
  Future<Result<AreaThresholds>> call({
    required String areaId,
    required num co2LimitPpm,
    required num noiseLimitDb,
  }) {
    calls += 1;
    return completer.future;
  }
}

class _IdleRepository implements PlantSetupRepository {
  @override
  Future<Result<Unit>> deleteArea({required String areaId}) async => throw UnimplementedError();

  @override
  Future<Result<List<AreaSummary>>> listAreas() {
    throw UnimplementedError();
  }

  @override
  Future<Result<AreaThresholds>> configureEnvironmentalThresholds({
    required String areaId,
    required num co2LimitPpm,
    required num noiseLimitDb,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<IndustrialArea>> createArea({
    required String name,
    required String location,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<IndustrialArea>> updateArea({
    required String areaId,
    required String name,
    required String location,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<AreaSetup>> getAreaSetup({required String areaId}) {
    throw UnimplementedError();
  }

  @override
  Future<Result<IssuedDevice>> issueDevice({
    required String deviceId,
    required String areaId,
    required DeviceKind kind,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<DeviceAssociation>> associateDeviceToArea({
    required String areaId,
    required String deviceId,
    required DeviceKind kind,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<Device>>> listDevices() {
    throw UnimplementedError();
  }

  @override
  Future<Result<DeviceRevocation>> revokeDevice({required String deviceId}) {
    throw UnimplementedError();
  }
}
