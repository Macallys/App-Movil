import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../plant_setup/domain/entities/area_setup.dart';
import '../../../plant_setup/presentation/providers/plant_setup_providers.dart';
import '../../domain/entities/area_operational_status.dart';
import '../../domain/entities/environmental_alert.dart';
import '../../domain/entities/latest_readings.dart';
import '../providers/safety_providers.dart';
import '../safety_labels.dart';

class EnvironmentalAlertCard extends ConsumerWidget {
  const EnvironmentalAlertCard({required this.alert, super.key});

  final EnvironmentalAlert alert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = AppLanguageScope.of(context);
    final dashboard = ref.watch(safetyDashboardControllerProvider);
    final setup = ref.watch(areaSetupLookupProvider(alert.areaId));
    final readings = ref.watch(latestReadingsLookupProvider(alert.areaId));
    ref.listen(safetyDashboardControllerProvider, (previous, next) {
      if (previous == null || previous == next) {
        return;
      }
      ref.invalidate(latestReadingsLookupProvider(alert.areaId));
      ref.invalidate(areaSetupLookupProvider(alert.areaId));
    });
    final area = switch (dashboard) {
      SafetyDashboardData(:final areas) => _match(areas),
      _ => null,
    };

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: alert.isOpen ? AppColors.red : AppColors.slate),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              area?.name ??
                  setup.asData?.value?.name ??
                  tx(context, 'Área sin nombre', 'Unnamed area'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('${tx(context, 'Área', 'Area')}: ${alert.areaId}'),
            const SizedBox(height: AppSpacing.sm),
            Text(
              alert.isOpen
                  ? tx(context, 'Alerta abierta', 'Open alert')
                  : tx(context, 'Alerta retirada', 'Cleared alert'),
              style: TextStyle(
                color: alert.isOpen ? AppColors.red : AppColors.slate,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${tx(context, 'Inicio', 'Started')}: ${formatStatusDate(alert.raisedAt)}',
            ),
            if (alert.withdrawnAt != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${tx(context, 'Retiro', 'Cleared')}: ${formatStatusDate(alert.withdrawnAt!)}',
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              tx(context, 'Lectura del área', 'Area reading'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (area == null && readings.asData?.value == null)
              Text(
                tx(
                  context,
                  'La lectura del área todavía no está disponible.',
                  'The area reading is not available yet.',
                ),
              )
            else ...[
              Text(
                'CO₂: ${measureLabel(readings.asData?.value?.carbonDioxide?.ppm ?? area?.co2Ppm, 'ppm', language)}',
              ),
              Text(
                '${tx(context, 'Ruido', 'Noise')}: ${measureLabel(readings.asData?.value?.noise?.db ?? area?.noiseDb, 'dB', language)}',
              ),
              Text(
                '${tx(context, 'Presencia', 'Presence')}: ${presenceLabel(readings.asData?.value?.presence?.state ?? area?.presenceState, language)}',
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              tx(context, 'Umbrales y sensores', 'Thresholds and sensors'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            _SetupBody(
              setup: setup,
              readings: readings,
              area: area,
              language: language,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              tx(context, 'Actuadores del área', 'Area actuators'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (area == null)
              Text(
                tx(
                  context,
                  'El estado de los actuadores no está disponible.',
                  'Actuator status is not available.',
                ),
              )
            else if (area.actuators.isEmpty)
              Text(tx(context, 'Sin actuadores', 'No actuators'))
            else
              for (final actuator in area.actuators)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(actuatorSummary(actuator, language)),
                ),
          ],
        ),
      ),
    );
  }

  AreaOperationalStatus? _match(List<AreaOperationalStatus> areas) {
    for (final area in areas) {
      if (area.areaId == alert.areaId) {
        return area;
      }
    }
    return null;
  }
}

class _SetupBody extends StatelessWidget {
  const _SetupBody({
    required this.setup,
    required this.readings,
    required this.area,
    required this.language,
  });

  final AsyncValue<AreaSetup?> setup;
  final AsyncValue<LatestReadings?> readings;
  final AreaOperationalStatus? area;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    return setup.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, stackTrace) => Text(
        tx(
          context,
          'No se pudieron consultar los umbrales.',
          'The thresholds could not be loaded.',
        ),
      ),
      data: (value) {
        if (value == null) {
          return Text(
            tx(
              context,
              'No se pudieron consultar los umbrales.',
              'The thresholds could not be loaded.',
            ),
          );
        }
        final latest = readings.asData?.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              readingAgainstLimit(
                name: 'CO₂',
                value: latest?.carbonDioxide?.ppm ?? area?.co2Ppm,
                unit: 'ppm',
                limit: value.co2LimitPpm,
                language: language,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              readingAgainstLimit(
                name: language == AppLanguage.english ? 'Noise' : 'Ruido',
                value: latest?.noise?.db ?? area?.noiseDb,
                unit: 'dB',
                limit: value.noiseLimitDb,
                language: language,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (value.devices.isEmpty)
              Text(
                tx(
                  context,
                  'Esta área no tiene dispositivos registrados.',
                  'This area has no registered devices.',
                ),
              )
            else
              for (final device in value.devices) ...[
                Text(_deviceLine(context, device, latest)),
                const SizedBox(height: AppSpacing.sm),
              ],
          ],
        );
      },
    );
  }

  String _deviceLine(
    BuildContext context,
    AreaDevice device,
    LatestReadings? latest,
  ) {
    final kind = device.kind == DeviceKind.sensor
        ? tx(context, 'Sensor', 'Sensor')
        : tx(context, 'Actuador', 'Actuator');
    if (device.kind == DeviceKind.actuator) {
      return '$kind ${device.deviceId}: ${tx(context, 'el API no informa el estado por identificador; consulta los estados por tipo más abajo', 'the API does not report status by device ID; see the states by type below')}';
    }
    final reading = _readingFor(device.deviceId, latest);
    final status =
        reading ?? tx(context, 'sin lectura reciente', 'no recent reading');
    return '$kind ${device.deviceId}: $status';
  }

  String? _readingFor(String deviceId, LatestReadings? latest) {
    if (latest == null) {
      return null;
    }
    final co2 = latest.carbonDioxide;
    if (co2 != null && co2.deviceId == deviceId) {
      final limit = setup.asData?.value?.co2LimitPpm;
      final mark = limit == null
          ? ''
          : co2.ppm >= limit
          ? (language == AppLanguage.english
                ? ', above threshold'
                : ', por encima del umbral')
          : (language == AppLanguage.english
                ? ', within threshold'
                : ', dentro del umbral');
      return '${measureLabel(co2.ppm, 'ppm')}$mark';
    }
    final noise = latest.noise;
    if (noise != null && noise.deviceId == deviceId) {
      final limit = setup.asData?.value?.noiseLimitDb;
      final mark = limit == null
          ? ''
          : noise.db >= limit
          ? (language == AppLanguage.english
                ? ', above threshold'
                : ', por encima del umbral')
          : (language == AppLanguage.english
                ? ', within threshold'
                : ', dentro del umbral');
      return '${measureLabel(noise.db, 'dB')}$mark';
    }
    final presence = latest.presence;
    if (presence != null && presence.deviceId == deviceId) {
      return presenceLabel(presence.state, language);
    }
    return null;
  }
}
