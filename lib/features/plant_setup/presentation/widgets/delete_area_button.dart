import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../safety/presentation/providers/safety_providers.dart';
import '../providers/plant_setup_providers.dart';

class DeleteAreaButton extends ConsumerStatefulWidget {
  const DeleteAreaButton({required this.areaId, required this.name, super.key});

  final String areaId;
  final String name;

  @override
  ConsumerState<DeleteAreaButton> createState() => _DeleteAreaButtonState();
}

class _DeleteAreaButtonState extends ConsumerState<DeleteAreaButton> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tx(context, 'Eliminar área', 'Delete area')),
        content: Text(
          tx(
            context,
            '¿Eliminar ${widget.name}? Dejará de aparecer en la planta y sus dispositivos dejarán de enviar lecturas a esta área. El historial se conserva.',
            'Delete ${widget.name}? It will disappear from the plant and its devices will stop sending readings to this area. History is preserved.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tx(context, 'Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tx(context, 'Eliminar', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(plantSetupRepositoryProvider)
        .deleteArea(areaId: widget.areaId);
    if (!mounted) return;
    if (result is Success<Unit> ||
        result is FailureResult<Unit> && result.failure is NotFoundFailure) {
      ref.invalidate(areaSetupLookupProvider(widget.areaId));
      ref.invalidate(areaSetupControllerProvider);
      ref.invalidate(activeAlertsControllerProvider);
      ref.read(plantAreasControllerProvider.notifier).load();
      ref.read(safetyDashboardControllerProvider.notifier).load(refresh: true);
      context.go(RouteNames.plantSetup);
      return;
    }
    setState(() {
      _busy = false;
      _error = tx(
        context,
        'No se pudo eliminar el área. Revisa tu conexión e inténtalo de nuevo.',
        'The area could not be deleted. Check your connection and try again.',
      );
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        onPressed: _busy ? null : _delete,
        icon: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.delete_outline),
        label: Text(tx(context, 'Eliminar área', 'Delete area')),
      ),
    ],
  );
}
