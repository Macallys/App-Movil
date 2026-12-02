import '../../../../core/l10n/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/shared/widgets/form_layout.dart';
import '../../../../core/shared/widgets/safeplant_button_progress.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/validation/field_rules.dart';
import '../../domain/entities/area_thresholds.dart';
import '../providers/plant_setup_providers.dart';

class ConfigureThresholdsPage extends ConsumerStatefulWidget {
  const ConfigureThresholdsPage({
    required this.areaId,
    this.co2LimitPpm,
    this.noiseLimitDb,
    super.key,
  });

  final String areaId;
  final num? co2LimitPpm;
  final num? noiseLimitDb;

  @override
  ConsumerState<ConfigureThresholdsPage> createState() =>
      _ConfigureThresholdsPageState();
}

class _ConfigureThresholdsPageState
    extends ConsumerState<ConfigureThresholdsPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _co2Controller;
  late final TextEditingController _noiseController;
  var _showErrors = false;

  @override
  void initState() {
    super.initState();
    _co2Controller = TextEditingController(text: _initial(widget.co2LimitPpm));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(configureThresholdsControllerProvider.notifier).reset();
    });
    _noiseController = TextEditingController(
      text: _initial(widget.noiseLimitDb),
    );
  }

  @override
  void dispose() {
    _co2Controller.dispose();
    _noiseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() == true;
    if (!valid) {
      setState(() => _showErrors = true);
      revealFirstFormError(_formKey);
      return;
    }
    if (ref.read(configureThresholdsControllerProvider)
        is ConfigureThresholdsLoading) {
      return;
    }
    final co2 = FieldRules.parseCo2(_co2Controller.text);
    final noise = FieldRules.parseNoise(_noiseController.text);
    if (co2 == null || noise == null) {
      setState(() => _showErrors = true);
      return;
    }
    await ref
        .read(configureThresholdsControllerProvider.notifier)
        .submit(areaId: widget.areaId, co2LimitPpm: co2, noiseLimitDb: noise);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(configureThresholdsControllerProvider, (previous, next) {
      if (next is ConfigureThresholdsSaved) {
        ref
            .read(areaSetupControllerProvider.notifier)
            .applyThresholds(next.thresholds);
      }
    });
    final state = ref.watch(configureThresholdsControllerProvider);
    final loading = state is ConfigureThresholdsLoading;
    final saved = state is ConfigureThresholdsSaved ? state.thresholds : null;
    final message = switch (state) {
      ConfigureThresholdsValidationError() =>
        'Los valores ingresados no son válidos.',
      ConfigureThresholdsNotFound() => 'El área ya no se encuentra disponible.',
      ConfigureThresholdsNetworkError() =>
        'No se pudo conectar con el servidor.',
      ConfigureThresholdsFailure() => 'No se pudo completar la solicitud.',
      _ => null,
    };

    if (saved != null) {
      return _SavedThresholds(
        thresholds: saved,
        onEditAgain: () {
          _co2Controller.text = _initial(saved.co2LimitPpm);
          _noiseController.text = _initial(saved.noiseLimitDb);
          ref.read(configureThresholdsControllerProvider.notifier).reset();
        },
      );
    }

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: formScrollPadding(context),
      child: Form(
        key: _formKey,
        autovalidateMode: _showErrors
            ? AutovalidateMode.always
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'Configurar umbrales'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tr(
                context,
                'Estos límites deciden cuándo hay exceso de gas o de ruido.',
              ),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.slate),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _co2Controller,
              decoration: InputDecoration(
                labelText: tr(context, 'Límite de CO₂'),
                suffixText: 'ppm',
                helperText: tr(
                  context,
                  'Entero de 1 a 50000 ppm. El cero no es válido.',
                ),
                helperMaxLines: 2,
              ),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              enabled: !loading,
              validator: (value) =>
                  translatedError(context, FieldRules.co2Limit(value)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _noiseController,
              decoration: InputDecoration(
                labelText: tr(context, 'Límite de ruido'),
                suffixText: 'dB',
                helperText: tr(
                  context,
                  'Entero de 1 a 140 dB. El cero no es válido.',
                ),
                helperMaxLines: 2,
              ),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              enabled: !loading,
              onFieldSubmitted: loading ? null : (_) => _submit(),
              validator: (value) =>
                  translatedError(context, FieldRules.noiseLimit(value)),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              _FormBanner(message: message),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: loading ? null : _submit,
              child: loading
                  ? const SafePlantButtonProgress()
                  : Text(tr(context, 'Guardar configuración')),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormBanner extends StatelessWidget {
  const _FormBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, color: AppColors.red),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            tr(context, message),
            style: const TextStyle(color: AppColors.red),
          ),
        ),
      ],
    );
  }
}

class _SavedThresholds extends StatelessWidget {
  const _SavedThresholds({required this.thresholds, required this.onEditAgain});

  final AreaThresholds thresholds;
  final VoidCallback onEditAgain;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          tr(context, 'Configuración guardada'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('CO₂: ${thresholds.co2LimitPpm} ppm'),
        const SizedBox(height: AppSpacing.sm),
        Text('${tr(context, 'Ruido')}: ${thresholds.noiseLimitDb} dB'),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: onEditAgain,
          child: Text(tr(context, 'Configurar otra vez')),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: () => context.pop(),
          child: Text(tr(context, 'Volver a la ficha')),
        ),
      ],
    );
  }
}

String _initial(num? value) {
  if (value == null) {
    return '';
  }
  if (value != value.roundToDouble()) {
    return value.toString();
  }
  return value.round().toString();
}
