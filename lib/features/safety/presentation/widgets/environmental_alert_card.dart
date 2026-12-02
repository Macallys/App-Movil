import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../plant_setup/domain/entities/area_setup.dart';
import '../../../plant_setup/presentation/providers/plant_setup_providers.dart';
import '../../domain/entities/area_operational_status.dart';
import '../../domain/entities/environmental_alert.dart';
import '../../domain/entities/latest_readings.dart';
import '../providers/safety_providers.dart';
import '../safety_labels.dart';
import 'safety_section.dart';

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
      if (previous == null || identical(previous, next)) return;
      ref.invalidate(latestReadingsLookupProvider(alert.areaId));
      ref.invalidate(areaSetupLookupProvider(alert.areaId));
    });
    AreaOperationalStatus? area;
    if (dashboard is SafetyDashboardData) {
      for (final item in dashboard.areas) {
        if (item.areaId == alert.areaId) {
          area = item;
          break;
        }
      }
    }
    final settings = setup.asData?.value;
    final latest = readings.asData?.value;
    final co2 = latest?.carbonDioxide?.ppm ?? area?.co2Ppm;
    final noise = latest?.noise?.db ?? area?.noiseDb;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: alert.isOpen ? AppColors.red : AppColors.lightBlue,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: alert.isOpen ? AppColors.red : AppColors.slate,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area?.name ??
                            settings?.name ??
                            tx(context, 'Área sin nombre', 'Unnamed area'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.isOpen
                            ? tx(context, 'Alerta abierta', 'Open alert')
                            : tx(context, 'Alerta retirada', 'Cleared alert'),
                        style: TextStyle(
                          color: alert.isOpen ? AppColors.red : AppColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${tx(context, 'Inicio', 'Started')}: ${formatStatusDate(alert.raisedAt)}',
            ),
            if (alert.withdrawnAt != null)
              Text(
                '${tx(context, 'Retiro', 'Cleared')}: ${formatStatusDate(alert.withdrawnAt!)}',
              ),
            SafetySection(
              title: tx(context, 'Lecturas', 'Readings'),
              icon: Icons.monitor_heart_outlined,
              children: [
                SafetyValue(
                  label: 'CO₂',
                  value: measureLabel(co2, 'ppm', language),
                  detail: latest?.carbonDioxide == null
                      ? null
                      : formatStatusDate(latest!.carbonDioxide!.recordedAt),
                ),
                SafetyValue(
                  label: tx(context, 'Ruido', 'Noise'),
                  value: measureLabel(noise, 'dB', language),
                  detail: latest?.noise == null
                      ? null
                      : formatStatusDate(latest!.noise!.recordedAt),
                ),
                SafetyValue(
                  label: tx(context, 'Presencia', 'Presence'),
                  value: presenceLabel(
                    latest?.presence?.state ?? area?.presenceState,
                    language,
                  ),
                ),
              ],
            ),
            SafetySection(
              title: tx(context, 'Umbrales', 'Thresholds'),
              icon: Icons.tune,
              children: [
                if (setup.isLoading) const LinearProgressIndicator(),
                if (setup.hasError || !setup.isLoading && settings == null)
                  Text(
                    tx(
                      context,
                      'No se pudieron consultar los umbrales.',
                      'The thresholds could not be loaded.',
                    ),
                  ),
                if (settings != null) ...[
                  SafetyValue(
                    label: tx(context, 'Límite de CO₂', 'CO₂ limit'),
                    value: measureLabel(settings.co2LimitPpm, 'ppm', language),
                    detail: _comparison(context, co2, settings.co2LimitPpm),
                  ),
                  SafetyValue(
                    label: tx(context, 'Límite de ruido', 'Noise limit'),
                    value: measureLabel(settings.noiseLimitDb, 'dB', language),
                    detail: _comparison(context, noise, settings.noiseLimitDb),
                  ),
                ],
              ],
            ),
            SafetySection(
              title: tx(context, 'Sensores', 'Sensors'),
              icon: Icons.sensors,
              children: [
                if (settings == null)
                  Text(
                    tx(
                      context,
                      'Información de sensores no disponible.',
                      'Sensor information is unavailable.',
                    ),
                  ),
                if (settings != null &&
                    settings.devices
                        .where((d) => d.kind == DeviceKind.sensor)
                        .isEmpty)
                  Text(
                    tx(
                      context,
                      'Sin sensores asociados.',
                      'No associated sensors.',
                    ),
                  ),
                if (settings != null)
                  for (final device in settings.devices.where(
                    (d) => d.kind == DeviceKind.sensor,
                  ))
                    SafetyValue(
                      label: tx(context, 'Sensor', 'Sensor'),
                      value: device.deviceId,
                      detail: _sensorReadings(
                        context,
                        device.deviceId,
                        latest,
                        language,
                      ),
                    ),
              ],
            ),
            SafetySection(
              title: tx(context, 'Actuadores', 'Actuators'),
              icon: Icons.settings_remote_outlined,
              children: [
                if (area == null)
                  Text(
                    tx(
                      context,
                      'El estado de los actuadores no está disponible.',
                      'Actuator status is unavailable.',
                    ),
                  ),
                if (area != null && area.actuators.isEmpty)
                  Text(tx(context, 'Sin actuadores', 'No actuators')),
                if (area != null)
                  for (final actuator in area.actuators)
                    SafetyValue(
                      label: actuatorTypeLabel(actuator.type, language),
                      value: runStateLabel(actuator.runState, language),
                      detail:
                          '${tx(context, 'Modo', 'Mode')}: ${modeLabel(actuator.mode, language)}',
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _comparison(BuildContext context, num? reading, num? limit) {
    if (limit == null) {
      return tx(context, 'Umbral no configurado', 'Threshold not configured');
    }
    if (reading == null) {
      return tx(context, 'Sin lectura disponible', 'No reading available');
    }
    return reading >= limit
        ? tx(context, 'Alcanza o supera el umbral', 'At or above threshold')
        : tx(context, 'Dentro del umbral', 'Within threshold');
  }

  String _sensorReadings(
    BuildContext context,
    String id,
    LatestReadings? latest,
    AppLanguage language,
  ) {
    final values = <String>[
      if (latest?.carbonDioxide?.deviceId == id)
        'CO₂: ${measureLabel(latest!.carbonDioxide!.ppm, 'ppm', language)}',
      if (latest?.noise?.deviceId == id)
        '${tx(context, 'Ruido', 'Noise')}: ${measureLabel(latest!.noise!.db, 'dB', language)}',
      if (latest?.presence?.deviceId == id)
        '${tx(context, 'Presencia', 'Presence')}: ${presenceLabel(latest!.presence!.state, language)}',
    ];
    return values.isEmpty
        ? tx(context, 'Sin lectura reciente', 'No recent reading')
        : values.join('\n');
  }
}
