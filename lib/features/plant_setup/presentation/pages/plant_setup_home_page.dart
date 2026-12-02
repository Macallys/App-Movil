import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/area_summary.dart';
import '../providers/plant_setup_providers.dart';

class PlantSetupHomePage extends ConsumerStatefulWidget {
  const PlantSetupHomePage({super.key});

  @override
  ConsumerState<PlantSetupHomePage> createState() => _PlantSetupHomePageState();
}

class _PlantSetupHomePageState extends ConsumerState<PlantSetupHomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(plantAreasControllerProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final areas = ref.watch(plantAreasControllerProvider);
    return ListView(
      key: const Key('plantSetupHome'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          tx(context, 'Configuración de la planta', 'Plant setup'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          tx(
            context,
            'Áreas y dispositivos de la planta.',
            'Areas and devices in the plant.',
          ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: () => context.push(RouteNames.createArea),
          icon: const Icon(Icons.add),
          label: Text(tr(context, 'Nueva área')),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () => context.push(RouteNames.deviceInventory),
          icon: const Icon(Icons.devices_outlined),
          label: Text(tr(context, 'Inventario de dispositivos')),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          tr(context, 'Áreas'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        _AreasSection(
          state: areas,
          onRetry: () {
            ref.read(plantAreasControllerProvider.notifier).load();
          },
        ),
      ],
    );
  }
}

class _AreasSection extends StatelessWidget {
  const _AreasSection({required this.state, required this.onRetry});

  final PlantAreasState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      PlantAreasInitial() || PlantAreasLoading() => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(child: CircularProgressIndicator()),
      ),
      PlantAreasEmpty() => Text(tr(context, 'No hay áreas.')),
      PlantAreasNetworkError() => _AreasMessage(
        'No se pudo conectar con el servidor.',
        onRetry: onRetry,
      ),
      PlantAreasFailure() => _AreasMessage(
        'No se pudo completar la solicitud.',
        onRetry: onRetry,
      ),
      PlantAreasData(:final areas) => Column(
        children: [
          for (final area in areas) ...[
            _AreaTile(area: area),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    };
  }
}

class _AreaTile extends StatelessWidget {
  const _AreaTile({required this.area});

  final AreaSummary area;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(area.name),
        subtitle: Text(tr(context, 'Ver umbrales y dispositivos')),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(RouteNames.areaSetup(area.id)),
      ),
    );
  }
}

class _AreasMessage extends StatelessWidget {
  const _AreasMessage(this.message, {required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(context, message),
          style: const TextStyle(color: AppColors.red),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(onPressed: onRetry, child: Text(tr(context, 'Reintentar'))),
      ],
    );
  }
}
