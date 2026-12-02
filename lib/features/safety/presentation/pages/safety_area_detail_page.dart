import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/actuator_state.dart';
import '../../domain/entities/area_operational_status.dart';
import '../../domain/entities/latest_readings.dart';
import '../active_alerts_polling.dart';
import '../providers/safety_providers.dart';
import '../safety_labels.dart';
import '../widgets/severity_label.dart';
import 'actuator_override_page.dart';
import '../widgets/automatic_control_button.dart';

class SafetyAreaDetailPage extends ConsumerStatefulWidget {
  const SafetyAreaDetailPage({required this.status, super.key});

  final AreaOperationalStatus? status;

  @override
  ConsumerState<SafetyAreaDetailPage> createState() =>
      _SafetyAreaDetailPageState();
}

class _SafetyAreaDetailPageState extends ConsumerState<SafetyAreaDetailPage>
    with WidgetsBindingObserver {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final areaId = widget.status?.areaId;
    if (areaId == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(latestReadingsControllerProvider.notifier).load(areaId);
    });
    _startPolling();
  }

  void _startPolling() {
    final areaId = widget.status?.areaId;
    if (areaId == null || _poll != null) return;
    _poll = Timer.periodic(activeAlertsPollingInterval, (_) {
      if (!mounted) {
        return;
      }
      ref
          .read(latestReadingsControllerProvider.notifier)
          .load(areaId, refresh: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      final areaId = widget.status?.areaId;
      if (areaId != null) {
        ref
            .read(latestReadingsControllerProvider.notifier)
            .load(areaId, refresh: true);
      }
    } else {
      _poll?.cancel();
      _poll = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.status;
    if (area == null) {
      return Center(
        child: Text(tr(context, 'No hay información operativa disponible.')),
      );
    }
    final readings = ref.watch(latestReadingsControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final language = AppLanguageScope.of(context);
    final live = _liveArea(area.areaId);
    final shown = live ?? area;
    final actuators = shown.actuators;
    return RefreshIndicator(
      onRefresh: () {
        return ref
            .read(latestReadingsControllerProvider.notifier)
            .load(area.areaId, refresh: true);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(shown.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tx(context, 'Área consultada', 'Selected area'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.slate),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tx(
                context,
                'Las lecturas se actualizan solas cada 15 segundos.',
                'Readings update on their own every 15 seconds.',
              ),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.slate),
            ),
            if (shown.highlighted) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                tx(context, 'Destacada', 'Highlighted'),
                style: TextStyle(color: scheme.primary),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text('CO₂: ${measureLabel(shown.co2Ppm, 'ppm', language)}'),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${tx(context, 'Ruido', 'Noise')}: ${measureLabel(shown.noiseDb, 'dB', language)}',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${tx(context, 'Presencia', 'Presence')}: ${presenceLabel(shown.presenceState, language)}',
            ),
            const SizedBox(height: AppSpacing.sm),
            SeverityLabel(severity: shown.severity),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  shown.alertActive
                      ? Icons.campaign_outlined
                      : Icons.check_circle_outline,
                  color: shown.alertActive ? AppColors.red : AppColors.green,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    shown.alertActive
                        ? tx(context, 'Alerta activa', 'Active alert')
                        : tx(context, 'Sin alerta activa', 'No active alert'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  context.push(
                    Uri(
                      path: RouteNames.activeAlerts,
                      queryParameters: {'areaId': shown.areaId},
                    ).toString(),
                  );
                },
                child: Text(
                  tx(context, 'Alertas de esta área', 'Alerts for this area'),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: () {
                context.push(RouteNames.areaSetup(shown.areaId));
              },
              child: Text(tx(context, 'Configurar umbrales', 'Set thresholds')),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              tr(context, 'Últimas lecturas'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            _LatestReadingsBody(
              state: readings,
              onRetry: () {
                ref
                    .read(latestReadingsControllerProvider.notifier)
                    .load(area.areaId, refresh: true);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              tx(context, 'Riesgo reciente', 'Recent risk'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tx(
                context,
                'Periodos en los que esta área superó un umbral.',
                'Periods when this area went over a threshold.',
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  context.push(RouteNames.shortExposureHistory(shown.areaId));
                },
                child: Text(
                  tx(context, 'Ver periodos de riesgo', 'View risk periods'),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              tx(context, 'Actuadores', 'Actuators'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tx(
                context,
                'Estado de cada equipo y orden manual.',
                'Status of each device and a manual command.',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (actuators.any((a) => a.mode == ActuatorMode.overridden)) ...[
              AutomaticControlButton(
                areaId: shown.areaId,
                areaName: shown.name,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (actuators.isEmpty)
              Text(tx(context, 'Sin actuadores', 'No actuators'))
            else
              for (final actuator in actuators) ...[
                _ActuatorCard(
                  actuator: actuator,
                  onControl: () => _openOverride(shown, actuator),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              tx(context, 'Actividad de actuadores', 'Actuator activity'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  context.push(RouteNames.actuatorActions(shown.areaId));
                },
                child: Text(tx(context, 'Ver actividad', 'View activity')),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => context.pop(),
              child: Text(tx(context, 'Volver', 'Back')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openOverride(
    AreaOperationalStatus area,
    ActuatorState actuator,
  ) async {
    final updated = await context.push<ActuatorState>(
      RouteNames.actuatorOverride(area.areaId),
      extra: ActuatorOverrideTarget(
        areaId: area.areaId,
        areaName: area.name,
        actuator: actuator,
      ),
    );
    if (!mounted || updated == null) {
      return;
    }
    // Re-read observed state instead of presenting the requested state as fact.
    ref.read(safetyDashboardControllerProvider.notifier).load(refresh: true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tx(
            context,
            'El servidor aceptó el comando. El movimiento se confirma cuando el dispositivo responde.',
            'The server accepted the command. Movement is confirmed when the device responds.',
          ),
        ),
      ),
    );
  }

  AreaOperationalStatus? _liveArea(String areaId) {
    final dashboard = ref.watch(safetyDashboardControllerProvider);
    if (dashboard is! SafetyDashboardData) {
      return null;
    }
    for (final area in dashboard.areas) {
      if (area.areaId == areaId) {
        return area;
      }
    }
    return null;
  }
}

class _ActuatorCard extends StatelessWidget {
  const _ActuatorCard({required this.actuator, required this.onControl});

  final ActuatorState actuator;
  final VoidCallback onControl;

  @override
  Widget build(BuildContext context) {
    final language = AppLanguageScope.of(context);
    final icon = switch (actuator.type) {
      ActuatorType.extractor => Icons.air,
      ActuatorType.siren => Icons.campaign_outlined,
      ActuatorType.barrier => Icons.sensor_door_outlined,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.navy),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    actuatorSummary(actuator, language),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${tx(context, 'Cambio', 'Changed')}: ${formatStatusDate(actuator.lastChangedAt)}',
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: onControl,
                icon: const Icon(Icons.tune),
                label: Text(tx(context, 'Control manual', 'Manual control')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestReadingsBody extends StatelessWidget {
  const _LatestReadingsBody({required this.state, required this.onRetry});

  final LatestReadingsState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      LatestReadingsInitial() || LatestReadingsLoading() => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(child: CircularProgressIndicator()),
      ),
      LatestReadingsNoTelemetry() => Text(
        tr(context, 'No hay telemetría reciente disponible para esta área.'),
      ),
      LatestReadingsNotFound() => Text(
        tr(context, 'El área ya no se encuentra disponible.'),
      ),
      LatestReadingsNetworkError() => _ReadingsProblem(
        message: 'No se pudo obtener las lecturas recientes.',
        onRetry: onRetry,
      ),
      LatestReadingsFailure() => _ReadingsProblem(
        message: 'No se pudo completar la solicitud.',
        onRetry: onRetry,
      ),
      LatestReadingsData(:final readings) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CarbonDioxideCard(reading: readings.carbonDioxide),
          const SizedBox(height: AppSpacing.md),
          _NoiseCard(reading: readings.noise),
          const SizedBox(height: AppSpacing.md),
          _PresenceCard(reading: readings.presence),
        ],
      ),
    };
  }
}

class _CarbonDioxideCard extends StatelessWidget {
  const _CarbonDioxideCard({required this.reading});

  final CarbonDioxideReading? reading;

  @override
  Widget build(BuildContext context) {
    final value = reading;
    return _ReadingCard(
      title: 'CO₂',
      icon: Icons.cloud_outlined,
      value: value == null ? null : measureLabel(value.ppm, 'ppm'),
      deviceId: value?.deviceId,
      recordedAt: value?.recordedAt,
    );
  }
}

class _NoiseCard extends StatelessWidget {
  const _NoiseCard({required this.reading});

  final NoiseReading? reading;

  @override
  Widget build(BuildContext context) {
    final value = reading;
    return _ReadingCard(
      title: 'Ruido',
      icon: Icons.graphic_eq,
      value: value == null ? null : measureLabel(value.db, 'dB'),
      deviceId: value?.deviceId,
      recordedAt: value?.recordedAt,
    );
  }
}

class _PresenceCard extends StatelessWidget {
  const _PresenceCard({required this.reading});

  final PresenceReading? reading;

  @override
  Widget build(BuildContext context) {
    final value = reading;
    return _ReadingCard(
      title: 'Presencia',
      icon: Icons.person_outline,
      value: value == null
          ? null
          : presenceLabel(value.state, AppLanguageScope.of(context)),
      deviceId: value?.deviceId,
      recordedAt: value?.recordedAt,
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({
    required this.title,
    required this.icon,
    required this.value,
    required this.deviceId,
    required this.recordedAt,
  });

  final String title;
  final IconData icon;
  final String? value;
  final String? deviceId;
  final DateTime? recordedAt;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.navy),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  tr(context, title),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(value ?? tr(context, 'Sin lectura reciente')),
            if (deviceId != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('${tx(context, 'Dispositivo', 'Device')}: $deviceId'),
            ],
            if (recordedAt != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(formatStatusDate(recordedAt!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReadingsProblem extends StatelessWidget {
  const _ReadingsProblem({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: AppColors.red),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(tr(context, message))),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(onPressed: onRetry, child: Text(tr(context, 'Reintentar'))),
      ],
    );
  }
}

void openSafetyArea(BuildContext context, AreaOperationalStatus status) {
  context.push(RouteNames.safetyArea(status.areaId), extra: status);
}
