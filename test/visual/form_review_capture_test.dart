import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/core/error/result.dart';
import 'package:safeplant_mobile/core/theme/app_colors.dart';
import 'package:safeplant_mobile/core/theme/app_theme.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/pages/configure_thresholds_page.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/pages/create_area_page.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/pages/register_device_page.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/area_setup.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/providers/plant_setup_providers.dart';
import 'package:safeplant_mobile/features/safety/application/use_cases/get_latest_readings.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/actuator_action.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/actuator_state.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/area_operational_status.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/environmental_alert.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/exposure.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/latest_readings.dart';
import 'package:safeplant_mobile/features/safety/domain/repositories/safety_repository.dart';
import 'package:safeplant_mobile/features/safety/presentation/pages/safety_area_detail_page.dart';
import 'package:safeplant_mobile/features/safety/presentation/pages/safety_home_page.dart';
import 'package:safeplant_mobile/features/safety/presentation/widgets/environmental_alert_card.dart';
import 'package:safeplant_mobile/features/safety/presentation/providers/safety_providers.dart';
import 'package:safeplant_mobile/features/session/presentation/pages/sign_in_page.dart';
import 'package:safeplant_mobile/features/session/presentation/pages/profile_page.dart';
import 'package:safeplant_mobile/features/session/domain/entities/session.dart';
import 'package:safeplant_mobile/features/session/presentation/providers/session_providers.dart';

import '../support/memory_token_storage.dart';

void main() {
  testWidgets('writes review screenshots', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(_loadReadableFont);

    await _shot(
      tester,
      'inicio-sesion',
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
        ],
        child: const SignInPage(),
      ),
    );

    await _shot(
      tester,
      'umbrales',
      const ProviderScope(
        child: ConfigureThresholdsPage(
          areaId: 'area-1',
          co2LimitPpm: 1320,
          noiseLimitDb: 70,
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), '-12');
    await tester.enterText(find.byType(TextFormField).at(1), '0');
    await tester.tap(find.text('Guardar configuración'));
    await tester.pumpAndSettle();
    expect(find.text('No se aceptan valores negativos.'), findsOneWidget);
    expect(find.text('El mínimo permitido es 1 dB.'), findsOneWidget);
    await _capture(tester, 'umbrales-error');

    await _shot(
      tester,
      'nueva-area',
      const ProviderScope(child: CreateAreaPage()),
    );
    await _shot(
      tester,
      'registrar-dispositivo',
      const ProviderScope(child: RegisterDevicePage(areaId: 'area-1')),
    );

    final readings = LatestReadings(
      areaId: 'area-1',
      carbonDioxide: CarbonDioxideReading(
        deviceId: 'co2-01',
        ppm: 400,
        recordedAt: DateTime.utc(2026, 12, 1, 5, 15),
      ),
      noise: NoiseReading(
        deviceId: 'nodo-1',
        db: 44,
        recordedAt: DateTime.utc(2026, 12, 1, 5, 15),
      ),
      presence: PresenceReading(
        deviceId: 'nodo-1',
        state: PresenceState.cleared,
        recordedAt: DateTime.utc(2026, 12, 1, 5, 15),
      ),
    );
    await _shot(
      tester,
      'detalle-area',
      ProviderScope(
        overrides: [
          getLatestReadingsUseCaseProvider.overrideWithValue(
            GetLatestReadings(_Readings(_ok(readings))),
          ),
        ],
        child: SafetyAreaDetailPage(status: _status()),
      ),
    );
    await _shot(
      tester,
      'dashboard-v025',
      ProviderScope(
        overrides: [
          safetyDashboardControllerProvider.overrideWith(_ReviewDashboard.new),
        ],
        child: const SafetyHomePage(),
      ),
    );
    await _shot(
      tester,
      'alerta-v025',
      ProviderScope(
        overrides: [
          safetyDashboardControllerProvider.overrideWith(_ReviewDashboard.new),
          areaSetupLookupProvider.overrideWith(
            (ref, id) async => AreaSetup(
              id: id,
              name: 'Planta A',
              location: 'Montaje de revisión',
              co2LimitPpm: 300,
              noiseLimitDb: 40,
              devices: const [
                AreaDevice(
                  id: 'fixture',
                  deviceId: 'nodo-1',
                  kind: DeviceKind.sensor,
                ),
              ],
            ),
          ),
          latestReadingsLookupProvider.overrideWith(
            (ref, id) async => readings,
          ),
        ],
        child: SingleChildScrollView(
          child: EnvironmentalAlertCard(
            alert: EnvironmentalAlert(
              id: 'preview',
              areaId: 'area-1',
              raisedAt: DateTime.utc(2026, 12, 2, 15),
            ),
          ),
        ),
      ),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -650),
    );
    await tester.pumpAndSettle();
    await _capture(tester, 'alerta-sensores-actuadores-v025');
    await _shot(
      tester,
      'perfil-v025',
      ProviderScope(
        overrides: [sessionControllerProvider.overrideWith(_ReviewSession.new)],
        child: const ProfilePage(),
      ),
    );
  }, skip: Platform.environment['SAFEPLANT_SHOTS'] != '1');
}

class _ReviewDashboard extends SafetyDashboardController {
  @override
  SafetyDashboardState build() => SafetyDashboardData(
    areas: [_status()],
    checkedAt: DateTime.utc(2026, 12, 2, 15, 30),
  );
}

class _ReviewSession extends SessionController {
  @override
  SessionState build() => SessionAuthenticated(
    Session(
      accessToken: 'preview-only',
      role: UserRole.supervisor,
      expiresAt: DateTime.utc(2099),
      email: 'supervisor.con.correo.largo@safeplant.example.com',
    ),
  );
}

AreaOperationalStatus _status() {
  return AreaOperationalStatus(
    areaId: 'area-1',
    name: 'Planta A',
    co2Ppm: 400,
    noiseDb: 44,
    presenceState: PresenceState.cleared,
    severity: ExposureSeverity.none,
    alertActive: false,
    highlighted: false,
    actuators: [
      ActuatorState(
        type: ActuatorType.extractor,
        runState: ActuatorRunState.off,
        mode: ActuatorMode.auto,
        lastChangedAt: DateTime.utc(2026, 12, 1, 5, 15),
      ),
    ],
  );
}

Future<void> _loadReadableFont() async {
  final bytes = await File(r'C:\Windows\Fonts\segoeui.ttf').readAsBytes();
  final loader = FontLoader('Segoe UI')
    ..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
  await loader.load();
  // Material controls use the platform font independently of the text theme.
  for (final family in ['Roboto', 'Ahem']) {
    await (FontLoader(family)..addFont(
          Future.value(ByteData.sublistView(Uint8List.fromList(bytes))),
        ))
        .load();
  }
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<void> _shot(WidgetTester tester, String name, Widget page) async {
  final framed = page is SignInPage ? page : Scaffold(body: page);
  final base = AppTheme.light();
  await tester.pumpWidget(
    MaterialApp(
      key: ValueKey(name),
      theme: base.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: base.filledButtonTheme.style?.copyWith(
            textStyle: WidgetStatePropertyAll(
              base.filledButtonTheme.style?.textStyle
                  ?.resolve({})
                  ?.copyWith(fontFamily: 'Segoe UI'),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: base.outlinedButtonTheme.style?.copyWith(
            textStyle: WidgetStatePropertyAll(
              base.outlinedButtonTheme.style?.textStyle
                  ?.resolve({})
                  ?.copyWith(fontFamily: 'Segoe UI'),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: base.textButtonTheme.style?.copyWith(
            textStyle: WidgetStatePropertyAll(
              base.textButtonTheme.style?.textStyle
                  ?.resolve({})
                  ?.copyWith(fontFamily: 'Segoe UI'),
            ),
          ),
        ),
        textTheme: base.textTheme.apply(fontFamily: 'Segoe UI'),
        primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Segoe UI'),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          labelStyle: const TextStyle(
            color: AppColors.navy,
            fontFamily: 'Segoe UI',
          ),
          helperStyle: const TextStyle(
            color: AppColors.slate,
            fontFamily: 'Segoe UI',
          ),
          errorStyle: const TextStyle(
            color: AppColors.red,
            fontFamily: 'Segoe UI',
            fontSize: 14,
          ),
        ),
      ),
      home: RepaintBoundary(key: const Key('shot'), child: framed),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await _capture(tester, name);
}

Future<void> _capture(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('shot')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/ui-review/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Result<LatestReadings> _ok(LatestReadings readings) => Success(readings);

class _Readings implements SafetyRepository {
  @override
  Future<Result<Unit>> restoreAutomatic({
    required String areaId,
    ActuatorType? type,
  }) async => throw UnimplementedError();

  _Readings(this.result);

  final Result<LatestReadings> result;

  @override
  Future<Result<LatestReadings>> getLatestReadings({required String areaId}) {
    return Future.value(result);
  }

  @override
  Future<Result<List<ActuatorAction>>> getActuatorActions({
    required String areaId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<EnvironmentalAlert>>> getActiveAlerts() {
    throw UnimplementedError();
  }

  @override
  Future<Result<AreaOperationalStatus>> getAreaOperationalStatus({
    required String areaId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<AreaOperationalStatus>>> getOperationalStatus() {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<Exposure>>> getShortExposureHistory({
    required String areaId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Result<Unit>> overrideActuator({
    required String areaId,
    required ActuatorType type,
    required ActuatorRunState targetState,
  }) {
    throw UnimplementedError();
  }
}
