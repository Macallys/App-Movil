import '../../../../core/l10n/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/area_setup.dart';
import '../providers/plant_setup_providers.dart';
import '../widgets/delete_area_button.dart';

class AreaSetupPage extends ConsumerStatefulWidget {
  const AreaSetupPage({required this.areaId, super.key});

  final String areaId;

  @override
  ConsumerState<AreaSetupPage> createState() => _AreaSetupPageState();
}

class _AreaSetupPageState extends ConsumerState<AreaSetupPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(areaSetupControllerProvider.notifier).load(widget.areaId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(areaSetupControllerProvider);
    return switch (state) {
      AreaSetupInitial() ||
      AreaSetupLoading() => const Center(child: CircularProgressIndicator()),
      AreaSetupData(:final setup) => _AreaSetupBody(setup: setup),
      AreaSetupNotFound() => const _AreaSetupMessage(
        'El área ya no se encuentra disponible.',
      ),
      AreaSetupNetworkError() => _AreaSetupMessage(
        'No se pudo conectar con el servidor.',
        onRetry: () {
          ref.read(areaSetupControllerProvider.notifier).load(widget.areaId);
        },
      ),
      AreaSetupFailure() => _AreaSetupMessage(
        'No se pudo completar la solicitud.',
        onRetry: () {
          ref.read(areaSetupControllerProvider.notifier).load(widget.areaId);
        },
      ),
    };
  }
}

class _AreaSetupBody extends StatelessWidget {
  const _AreaSetupBody({required this.setup});

  final AreaSetup setup;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(setup.name, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(setup.location, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: () {
              context.push(
                RouteNames.editArea(
                  setup.id,
                  name: setup.name,
                  location: setup.location,
                ),
              );
            },
            child: Text(tr(context, 'Editar nombre y ubicación')),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(tr(context, 'Límite de CO₂'), style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            setup.co2LimitPpm == null
                ? tr(context, 'No configurado')
                : 'CO₂: ${setup.co2LimitPpm} ppm',
          ),
          if (setup.co2LimitPpm != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              tr(context, 'Rango permitido: 1 a 50000 ppm'),
              style: textTheme.bodyMedium?.copyWith(color: AppColors.slate),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(tr(context, 'Límite de ruido'), style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            setup.noiseLimitDb == null
                ? tr(context, 'No configurado')
                : '${tx(context, 'Ruido', 'Noise')}: ${setup.noiseLimitDb} dB',
          ),
          if (setup.noiseLimitDb != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              tr(context, 'Rango permitido: 1 a 140 dB'),
              style: textTheme.bodyMedium?.copyWith(color: AppColors.slate),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () {
              context.push(
                RouteNames.configureThresholds(
                  setup.id,
                  co2LimitPpm: setup.co2LimitPpm,
                  noiseLimitDb: setup.noiseLimitDb,
                ),
              );
            },
            child: Text(tr(context, 'Configurar umbrales')),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () {
              context.push(RouteNames.registerDevice(setup.id));
            },
            child: Text(tr(context, 'Agregar dispositivo')),
          ),
          const SizedBox(height: AppSpacing.lg),
          DeleteAreaButton(areaId: setup.id, name: setup.name),
          const SizedBox(height: AppSpacing.lg),
          Text(tr(context, 'Dispositivos'), style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (setup.devices.isEmpty)
            Text(tr(context, 'No hay dispositivos asociados.'))
          else
            ...setup.devices.map(
              (device) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  '${device.deviceId} · ${tr(context, _kindLabel(device.kind))}',
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _kindLabel(DeviceKind kind) {
    return switch (kind) {
      DeviceKind.sensor => 'Sensor',
      DeviceKind.actuator => 'Actuador',
    };
  }
}

class _AreaSetupMessage extends StatelessWidget {
  const _AreaSetupMessage(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr(context, message), textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: onRetry,
                child: Text(tr(context, 'Reintentar')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
