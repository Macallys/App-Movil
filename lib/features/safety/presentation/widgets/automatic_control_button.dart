import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/l10n/app_language.dart';
import '../../domain/entities/actuator_state.dart';
import '../providers/safety_providers.dart';
import '../safety_labels.dart';

class AutomaticControlButton extends ConsumerStatefulWidget {
  const AutomaticControlButton({
    required this.areaId,
    required this.areaName,
    this.type,
    this.onAccepted,
    super.key,
  });
  final String areaId;
  final String areaName;
  final ActuatorType? type;
  final VoidCallback? onAccepted;
  @override
  ConsumerState<AutomaticControlButton> createState() =>
      _AutomaticControlButtonState();
}

class _AutomaticControlButtonState
    extends ConsumerState<AutomaticControlButton> {
  bool _busy = false;
  String? _message;
  bool _failed = false;
  Future<void> _restore() async {
    final subject = widget.type == null
        ? tx(context, 'todos los actuadores', 'all actuators')
        : actuatorTypeLabel(widget.type!, AppLanguageScope.of(context));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(tx(context, 'Volver a automático', 'Return to automatic')),
        content: Text(
          tx(
            context,
            'Se liberará el control manual de $subject en ${widget.areaName}. Los sensores y umbrales volverán a decidir cuándo encender, apagar, abrir o cerrar.',
            'Manual control of $subject in ${widget.areaName} will be released. Sensors and thresholds will decide when to turn devices on or off, open or close.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tx(context, 'Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tx(context, 'Confirmar', 'Confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final result = await ref
        .read(safetyRepositoryProvider)
        .restoreAutomatic(areaId: widget.areaId, type: widget.type);
    if (!mounted) return;
    if (result is Success<Unit>) {
      ref.read(safetyDashboardControllerProvider.notifier).load(refresh: true);
      setState(() {
        _busy = false;
        _failed = false;
        _message = tx(
          context,
          'El sistema de planta aceptó el modo automático. Confirma la respuesta del dispositivo.',
          'The plant system accepted automatic mode. Check the device response.',
        );
      });
      widget.onAccepted?.call();
      return;
    }
    final failure = (result as FailureResult<Unit>).failure;
    setState(() {
      _busy = false;
      _failed = true;
      _message = failure is EdgeUpdateRequiredFailure
          ? tx(
              context,
              'Actualiza Plant.Host en la laptop del ESP32 para habilitar el retorno a automático.',
              'Update Plant.Host on the ESP32 laptop to enable return to automatic mode.',
            )
          : failure is EdgeUnavailableFailure || failure is NetworkFailure
          ? tx(
              context,
              'No se pudo liberar el control manual. Revisa Plant.Host, el túnel y MQTT e inténtalo de nuevo.',
              'Manual control could not be released. Check Plant.Host, the tunnel and MQTT, then retry.',
            )
          : tx(
              context,
              'No se pudo volver a automático. Revisa la sesión y el área e inténtalo de nuevo.',
              'Could not return to automatic mode. Check the session and area, then retry.',
            );
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton.icon(
        onPressed: _busy ? null : _restore,
        icon: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.autorenew),
        label: Text(
          widget.type == null
              ? tx(
                  context,
                  'Volver toda el área a automático',
                  'Return whole area to automatic',
                )
              : tx(context, 'Volver a automático', 'Return to automatic'),
        ),
      ),
      if (_message != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _message!,
            style: TextStyle(
              color: _failed ? Theme.of(context).colorScheme.error : null,
            ),
          ),
        ),
    ],
  );
}
