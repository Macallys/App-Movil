import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/app/app.dart';
import 'package:safeplant_mobile/core/error/result.dart';
import 'package:safeplant_mobile/core/l10n/app_language.dart';
import 'package:safeplant_mobile/core/validation/field_rules.dart';
import 'package:safeplant_mobile/features/plant_setup/domain/entities/area_setup.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/pages/configure_thresholds_page.dart';
import 'package:safeplant_mobile/features/plant_setup/presentation/providers/plant_setup_providers.dart';
import 'package:safeplant_mobile/features/safety/application/use_cases/get_operational_status.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/actuator_state.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/area_operational_status.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/environmental_alert.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/latest_readings.dart';
import 'package:safeplant_mobile/features/safety/domain/repositories/safety_repository.dart';
import 'package:safeplant_mobile/features/safety/presentation/pages/actuator_override_page.dart';
import 'package:safeplant_mobile/features/safety/presentation/providers/safety_providers.dart';
import 'package:safeplant_mobile/features/safety/presentation/widgets/environmental_alert_card.dart';
import 'package:safeplant_mobile/features/session/application/use_cases/restore_session.dart';
import 'package:safeplant_mobile/features/session/domain/entities/session.dart';
import 'package:safeplant_mobile/features/session/presentation/providers/session_providers.dart';

import '../../support/scripted_session.dart';

final _time = DateTime.utc(2026, 12, 2);
final _siren = ActuatorState(
  type: ActuatorType.siren,
  runState: ActuatorRunState.on,
  mode: ActuatorMode.overridden,
  lastChangedAt: _time,
);

AreaOperationalStatus _area({bool alert = true}) => AreaOperationalStatus(
  areaId: 'review-area',
  name: 'Zona de revisión',
  highlighted: false,
  co2Ppm: 950,
  noiseDb: 82,
  presenceState: PresenceState.detected,
  severity: ExposureSeverity.high,
  alertActive: alert,
  actuators: [_siren],
);

void main() {
  for (final width in [320.0, 390.0, 720.0]) {
    testWidgets(
      'dashboard, navigation and profile fit width $width with larger text',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const email = 'supervisor.con.correo.largo@safeplant.example.com';
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              restoreSessionUseCaseProvider.overrideWithValue(
                ScriptedRestore(
                  SessionRestored(
                    Session(
                      accessToken: 'test-only',
                      role: UserRole.supervisor,
                      expiresAt: DateTime.utc(2099),
                      email: email,
                    ),
                  ),
                ),
              ),
              getOperationalStatusUseCaseProvider.overrideWithValue(_Status()),
            ],
            child: const SafePlantApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Áreas'), findsOneWidget);
        expect(find.text('Última consulta'), findsOneWidget);
        expect(find.text('Alertas activas'), findsWidgets);
        expect(find.text('Configuración'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();
        expect(find.text(email), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets('dashboard polls without gestures and stops outside Safety', (
    tester,
  ) async {
    final status = _Status();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          restoreSessionUseCaseProvider.overrideWithValue(
            ScriptedRestore(
              SessionRestored(
                Session(
                  accessToken: 'test-only-session',
                  role: UserRole.supervisor,
                  expiresAt: DateTime.utc(2099),
                  email: 'reviewer@example.test',
                ),
              ),
            ),
          ),
          getOperationalStatusUseCaseProvider.overrideWithValue(status),
        ],
        child: const SafePlantApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(status.calls, 1);
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(status.calls, 2);
    expect(find.text('Ninguna área con alerta'), findsOneWidget);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('reviewer@example.test'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(status.calls, 2);
    await tester.scrollUntilVisible(find.text('English'), 200);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mobile'), findsOneWidget);
    await tester.tap(find.text('Safety'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(status.calls, 3);
    expect(find.text('Operating status'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 30));
    expect(status.calls, 3);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(status.calls, 4);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    expect(status.calls, 4);
  });

  for (final language in AppLanguage.values) {
    testWidgets(
      'alerts include thresholds, sensors and area actuators in ${language.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              safetyDashboardControllerProvider.overrideWith(_Dashboard.new),
              areaSetupLookupProvider.overrideWith((ref, id) async => _setup),
              latestReadingsLookupProvider.overrideWith(
                (ref, id) async => _readings,
              ),
            ],
            child: AppLanguageScope(
              language: language,
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: EnvironmentalAlertCard(
                      alert: EnvironmentalAlert(
                        id: 'review-alert',
                        areaId: 'review-area',
                        raisedAt: _time,
                        withdrawnAt: null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final english = language == AppLanguage.english;
        expect(find.text('Zona de revisión'), findsOneWidget);
        for (final heading
            in english
                ? ['Readings', 'Thresholds', 'Sensors', 'Actuators']
                : ['Lecturas', 'Umbrales', 'Sensores', 'Actuadores']) {
          expect(find.text(heading), findsOneWidget);
        }
        expect(
          find.text(
            english ? 'At or above threshold' : 'Alcanza o supera el umbral',
          ),
          findsNWidgets(2),
        );
        expect(find.text('review-co2'), findsOneWidget);
        expect(find.textContaining('CO₂: 950 ppm'), findsOneWidget);
        expect(find.text(english ? 'Siren' : 'Sirena'), findsOneWidget);
        expect(find.text(english ? 'On' : 'Encendido'), findsOneWidget);
        expect(
          find.text(english ? 'Mode: Manual' : 'Modo: Manual'),
          findsOneWidget,
        );
        expect(find.textContaining('review-area'), findsNothing);
        expect(find.textContaining('—'), findsNothing);
        if (english) {
          expect(find.textContaining('Ruido:'), findsNothing);
          expect(find.textContaining('Área:'), findsNothing);
          expect(find.textContaining('Inicio:'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'alert keeps the available area name when operational status is missing',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            safetyDashboardControllerProvider.overrideWith(_NoDashboard.new),
            areaSetupLookupProvider.overrideWith((ref, id) async => _setup),
            latestReadingsLookupProvider.overrideWith(
              (ref, id) async => _readings,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: EnvironmentalAlertCard(
                  alert: EnvironmentalAlert(
                    id: 'review-alert',
                    areaId: 'review-area',
                    raisedAt: _time,
                    withdrawnAt: null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Zona de revisión'), findsOneWidget);
      expect(find.text('Área sin nombre'), findsNothing);
      expect(find.textContaining('950 ppm'), findsWidgets);
      expect(
        find.text('El estado de los actuadores no está disponible.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'English manual controls and confirmation keep the area and acknowledgement warning',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: AppLanguageScope(
            language: AppLanguage.english,
            child: MaterialApp(
              home: Scaffold(
                body: ActuatorOverridePage(
                  target: ActuatorOverrideTarget(
                    areaId: 'review-area',
                    areaName: 'Zona de revisión',
                    actuator: _siren,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final deactivate = find.widgetWithText(OutlinedButton, 'Deactivate');
      await tester.ensureVisible(deactivate);
      expect(tester.getSize(deactivate).height, greaterThanOrEqualTo(48));
      await tester.tap(deactivate);
      await tester.pumpAndSettle();
      expect(find.text('Confirm manual control'), findsOneWidget);
      expect(
        find.textContaining('Siren in area Zona de revisión'),
        findsOneWidget,
      );
      expect(
        find.text(
          'This only records the command. Movement is confirmed when the device responds.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets(
    'English threshold errors reject invalid input without a server',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: AppLanguageScope(
            language: AppLanguage.english,
            child: MaterialApp(
              home: Scaffold(
                body: ConfigureThresholdsPage(areaId: 'review-area'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        '999999999999999999999999',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '1.5');
      final save = find.text('Save settings');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('The maximum allowed is 50000 ppm.'), findsOneWidget);
      expect(
        find.text('Enter a whole number, without decimals.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'validation translates dynamic ranges without changing the rules',
    (tester) async {
      await tester.pumpWidget(
        AppLanguageScope(
          language: AppLanguage.english,
          child: MaterialApp(
            home: Builder(
              builder: (context) =>
                  Text(translatedError(context, FieldRules.noiseLimit('0'))!),
            ),
          ),
        ),
      );
      expect(find.text('The minimum allowed is 1 dB.'), findsOneWidget);
    },
  );
}

final _setup = AreaSetup(
  id: 'review-area',
  name: 'Zona de revisión',
  location: 'Local test fixture',
  co2LimitPpm: 800,
  noiseLimitDb: 70,
  devices: const [
    AreaDevice(
      id: 'review-sensor',
      deviceId: 'review-co2',
      kind: DeviceKind.sensor,
    ),
    AreaDevice(
      id: 'review-actuator',
      deviceId: 'review-output',
      kind: DeviceKind.actuator,
    ),
  ],
);
final _readings = LatestReadings(
  areaId: 'review-area',
  carbonDioxide: CarbonDioxideReading(
    deviceId: 'review-co2',
    ppm: 950,
    recordedAt: _time,
  ),
  noise: NoiseReading(deviceId: 'review-noise', db: 82, recordedAt: _time),
  presence: PresenceReading(
    deviceId: 'review-presence',
    state: PresenceState.detected,
    recordedAt: _time,
  ),
);

class _Dashboard extends SafetyDashboardController {
  @override
  SafetyDashboardState build() => SafetyDashboardData(areas: [_area()]);
}

class _NoDashboard extends SafetyDashboardController {
  @override
  SafetyDashboardState build() => const SafetyDashboardNetworkError();
}

class _Status extends GetOperationalStatus {
  _Status() : super(_NoNetwork());
  int calls = 0;
  @override
  Future<Result<List<AreaOperationalStatus>>> call() async {
    calls++;
    return Success([_area(alert: calls == 1)]);
  }
}

class _NoNetwork implements SafetyRepository {
  @override
  Future<Result<Unit>> restoreAutomatic({
    required String areaId,
    ActuatorType? type,
  }) async => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected repository access in a UI test');
}
