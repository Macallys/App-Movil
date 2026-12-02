import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/shared/widgets/safeplant_status_view.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/safety_providers.dart';
import '../safety_labels.dart';
import '../widgets/area_operational_status_card.dart';
import 'safety_area_detail_page.dart';

class SafetyHomePage extends ConsumerStatefulWidget {
  const SafetyHomePage({super.key});

  @override
  ConsumerState<SafetyHomePage> createState() => _SafetyHomePageState();
}

class _SafetyHomePageState extends ConsumerState<SafetyHomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final current = ref.read(safetyDashboardControllerProvider);
      if (current is SafetyDashboardData || current is SafetyDashboardEmpty) {
        return;
      }
      ref.read(safetyDashboardControllerProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(safetyDashboardControllerProvider);
    return KeyedSubtree(
      key: const Key('safetyHome'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: switch (state) {
              SafetyDashboardInitial() || SafetyDashboardLoading() =>
                const Center(child: CircularProgressIndicator()),
              SafetyDashboardEmpty() => RefreshIndicator(
                onRefresh: () {
                  return ref
                      .read(safetyDashboardControllerProvider.notifier)
                      .load(refresh: true);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    _DashboardHeading(alertCount: 0, areaCount: 0),
                    const SizedBox(height: AppSpacing.md),
                    const _ActiveAlertsEntry(alertCount: 0),
                    const SizedBox(height: AppSpacing.lg),
                    const SafePlantStatusView(
                      icon: Icons.inbox_outlined,
                      message: 'No hay información operativa disponible.',
                    ),
                  ],
                ),
              ),
              SafetyDashboardUnauthorized() => SafePlantStatusView(
                icon: Icons.lock_outline,
                message: 'La sesión no permite consultar el estado operativo.',
                actionLabel: 'Reintentar',
                onAction: _retry,
              ),
              SafetyDashboardNetworkError() => SafePlantStatusView(
                icon: Icons.wifi_off,
                message: 'No se pudo obtener el estado operativo.',
                actionLabel: 'Reintentar',
                onAction: _retry,
              ),
              SafetyDashboardFailure() => SafePlantStatusView(
                icon: Icons.error_outline,
                message: 'No se pudo completar la solicitud.',
                actionLabel: 'Reintentar',
                onAction: _retry,
              ),
              SafetyDashboardData(
                :final areas,
                :final refreshError,
                :final checkedAt,
              ) =>
                RefreshIndicator(
                  onRefresh: () {
                    return ref
                        .read(safetyDashboardControllerProvider.notifier)
                        .load(refresh: true);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DashboardHeading(
                          checkedAt: checkedAt,
                          areaCount: areas.length,
                          alertCount: areas
                              .where((area) => area.alertActive)
                              .length,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _ActiveAlertsEntry(
                          alertCount: areas
                              .where((area) => area.alertActive)
                              .length,
                        ),
                        if (refreshError) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            tr(
                              context,
                              'No se pudo obtener el estado operativo.',
                            ),
                            style: TextStyle(color: AppColors.red),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        for (final area in areas)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: AreaOperationalStatusCard(
                              key: ValueKey(area.areaId),
                              status: area,
                              onOpen: () => openSafetyArea(context, area),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            },
          ),
        ],
      ),
    );
  }

  Future<void> _retry() {
    return ref.read(safetyDashboardControllerProvider.notifier).load();
  }
}

class _ActiveAlertsEntry extends StatelessWidget {
  const _ActiveAlertsEntry({required this.alertCount});

  final int alertCount;

  @override
  Widget build(BuildContext context) {
    final summary = switch (alertCount) {
      0 => tx(context, 'Ninguna área con alerta', 'No area has an alert'),
      1 => tx(context, '1 área con alerta', '1 area has an alert'),
      _ => tx(
        context,
        '$alertCount áreas con alerta',
        '$alertCount areas have an alert',
      ),
    };
    final urgent = alertCount > 0;
    return Card(
      color: urgent ? const Color(0xFFFFF1F2) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(RouteNames.activeAlerts),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                urgent ? Icons.campaign : Icons.campaign_outlined,
                color: urgent ? AppColors.red : AppColors.navy,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx(context, 'Alertas activas', 'Active alerts'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(summary),
                    Text(
                      tx(
                        context,
                        'Ver lecturas, umbrales y sensores',
                        'See readings, thresholds and sensors',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHeading extends StatelessWidget {
  const _DashboardHeading({
    required this.areaCount,
    required this.alertCount,
    this.checkedAt,
  });

  final int areaCount;
  final int alertCount;
  final DateTime? checkedAt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tx(context, 'Estado operativo', 'Operating status'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          alertCount > 0
              ? tx(context, 'Hay alertas activas', 'There are active alerts')
              : tx(context, 'Sin alertas activas', 'No active alerts'),
        ),
        Text('${tx(context, 'Áreas', 'Areas')}: $areaCount'),
        if (checkedAt != null)
          Text(
            '${tx(context, 'Última consulta al servidor', 'Last server check')}: ${formatStatusDate(checkedAt!)}',
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          tx(
            context,
            'Se actualiza solo cada 15 segundos.',
            'Updates on its own every 15 seconds.',
          ),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.slate),
        ),
      ],
    );
  }
}
