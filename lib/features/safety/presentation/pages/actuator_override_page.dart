import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/actuator_state.dart';
import '../providers/safety_providers.dart';
import '../safety_labels.dart';
import '../widgets/automatic_control_button.dart';

class ActuatorOverrideTarget {
  const ActuatorOverrideTarget({
    required this.areaId,
    required this.areaName,
    required this.actuator,
  });

  final String areaId;
  final String areaName;
  final ActuatorState actuator;
}

class ActuatorOverridePage extends ConsumerWidget {
  const ActuatorOverridePage({required this.target, super.key});

  final ActuatorOverrideTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(actuatorOverrideControllerProvider);
    ref.listen(actuatorOverrideControllerProvider, (previous, next) {
      if (next is! ActuatorOverrideSuccess || !Navigator.of(context).canPop()) {
        return;
      }
      Navigator.of(context).pop(next.actuator);
    });
    // Command acceptance is not telemetry confirming the physical state.
    final shown = target.actuator;
    final submitting = state is ActuatorOverrideSubmitting;
    final language = AppLanguageScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          tx(context, 'Control manual', 'Manual control'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          tx(
            context,
            'La orden queda registrada. El equipo se mueve cuando responde.',
            'The command is recorded. The device moves when it responds.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${tx(context, 'Área', 'Area')}: ${target.areaName}'),
                const SizedBox(height: AppSpacing.sm),
                Text(actuatorTypeLabel(shown.type, language)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${tx(context, 'Estado actual', 'Current state')}: ${runStateLabel(shown.runState, language)}',
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${tx(context, 'Modo', 'Mode')}: ${modeLabel(shown.mode, language)}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _Feedback(state: state),
        if (shown.mode == ActuatorMode.overridden) ...[
          const SizedBox(height: AppSpacing.md),
          AutomaticControlButton(
            areaId: target.areaId,
            areaName: target.areaName,
            type: shown.type,
            onAccepted: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop(target.actuator);
              }
            },
          ),
        ],
        for (final command in _commands(shown.type, language)) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: submitting || command.state == shown.runState
                  ? null
                  : () => _confirm(context, ref, command),
              icon: Icon(command.icon),
              label: Text(command.label),
            ),
          ),
        ],
        if (submitting) ...[
          const SizedBox(height: AppSpacing.lg),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref,
    _Command command,
  ) async {
    final controller = ref.read(actuatorOverrideControllerProvider.notifier);
    controller.beginConfirmation();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            tx(context, 'Confirmar control manual', 'Confirm manual control'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tx(
                  context,
                  'Se enviará el comando ${command.label} ${_actuatorPhrase(target.actuator.type)} del área ${target.areaName}.',
                  'The ${command.label} command will be sent to the ${actuatorTypeLabel(target.actuator.type, AppLanguage.english)} in area ${target.areaName}.',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                tx(
                  context,
                  'Esto solo registra la orden. El movimiento se confirma cuando el equipo responde.',
                  'This only records the command. Movement is confirmed when the device responds.',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(tx(context, 'Cancelar', 'Cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: AppColors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(tx(context, 'Confirmar', 'Confirm')),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      controller.cancelConfirmation();
      return;
    }
    await controller.submit(
      areaId: target.areaId,
      type: target.actuator.type,
      targetState: command.state,
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.state});

  final ActuatorOverrideState state;

  @override
  Widget build(BuildContext context) {
    final message = switch (state) {
      ActuatorOverrideEdgeUnavailable() => tx(
        context,
        'No se pudo entregar el comando al equipo. '
            'Revisa que el dispositivo tenga conexión e inténtalo de nuevo.',
        'The command could not reach the device. '
            'Check that it is connected and try again.',
      ),
      ActuatorOverrideNetworkError() => tx(
        context,
        'No se pudo conectar con el servidor.',
        'Could not connect to the server.',
      ),
      ActuatorOverrideValidationError() => tx(
        context,
        'Ese comando no es válido para este actuador.',
        'That command is not valid for this actuator.',
      ),
      ActuatorOverrideFailure() => tx(
        context,
        'No se pudo completar la solicitud.',
        'The request could not be completed.',
      ),
      ActuatorOverrideSuccess() => tx(
        context,
        'El servidor aceptó el comando. El movimiento se confirma cuando el dispositivo responde.',
        'The server accepted the command. Movement is confirmed when the device responds.',
      ),
      _ => null,
    };
    if (message == null) {
      return const SizedBox.shrink();
    }
    final failed =
        state is ActuatorOverrideEdgeUnavailable ||
        state is ActuatorOverrideNetworkError ||
        state is ActuatorOverrideValidationError ||
        state is ActuatorOverrideFailure;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        tr(context, message),
        style: TextStyle(color: failed ? AppColors.red : AppColors.green),
      ),
    );
  }
}

class _Command {
  const _Command(this.state, this.label, this.icon);

  final ActuatorRunState state;
  final String label;
  final IconData icon;
}

List<_Command> _commands(ActuatorType type, AppLanguage language) {
  final english = language == AppLanguage.english;
  return switch (type) {
    ActuatorType.extractor => [
      _Command(
        ActuatorRunState.on,
        english ? 'Turn on' : 'Encender',
        Icons.power,
      ),
      _Command(
        ActuatorRunState.off,
        english ? 'Turn off' : 'Apagar',
        Icons.power_off,
      ),
    ],
    ActuatorType.siren => [
      _Command(
        ActuatorRunState.on,
        english ? 'Activate' : 'Activar',
        Icons.campaign_outlined,
      ),
      _Command(
        ActuatorRunState.off,
        english ? 'Deactivate' : 'Desactivar',
        Icons.notifications_off_outlined,
      ),
    ],
    ActuatorType.barrier => [
      _Command(
        ActuatorRunState.deployed,
        english ? 'Deploy' : 'Desplegar',
        Icons.open_in_full,
      ),
      _Command(
        ActuatorRunState.retracted,
        english ? 'Retract' : 'Replegar',
        Icons.close_fullscreen,
      ),
    ],
  };
}

String _actuatorPhrase(ActuatorType type) {
  return switch (type) {
    ActuatorType.extractor => 'al extractor',
    ActuatorType.siren => 'a la sirena',
    ActuatorType.barrier => 'a la barrera',
  };
}
