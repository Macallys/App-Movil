import '../../../../core/l10n/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/shared/widgets/form_layout.dart';
import '../../../../core/shared/widgets/safeplant_button_progress.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/validation/field_rules.dart';
import '../../../../app/router/route_names.dart';
import '../providers/plant_setup_providers.dart';

class CreateAreaPage extends ConsumerStatefulWidget {
  const CreateAreaPage({super.key});

  @override
  ConsumerState<CreateAreaPage> createState() => _CreateAreaPageState();
}

class _CreateAreaPageState extends ConsumerState<CreateAreaPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) {
      revealFirstFormError(_formKey);
      return;
    }
    if (ref.read(industrialAreaControllerProvider) is CreateAreaLoading) {
      return;
    }
    await ref
        .read(industrialAreaControllerProvider.notifier)
        .submit(
          name: _nameController.text.trim(),
          location: _locationController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(industrialAreaControllerProvider);
    final loading = state is CreateAreaLoading;
    final created = state is CreateAreaCreated ? state.area : null;
    final message = switch (state) {
      CreateAreaDuplicateName() => 'Ya existe un área con ese nombre.',
      CreateAreaUnauthorized() => 'Acceso no permitido',
      CreateAreaNetworkError() => 'No se pudo conectar con el servidor.',
      CreateAreaFailure() => 'No se pudo completar la solicitud.',
      _ => null,
    };

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: formScrollPadding(context),
      child: created == null
          ? Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr(context, 'Nueva área'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Nombre del área'),
                      helperText: tr(context, 'Hasta 120 caracteres'),
                    ),
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    enabled: !loading,
                    validator: (value) =>
                        translatedError(context, FieldRules.areaName(value)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _locationController,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Ubicación'),
                      helperText: tr(context, 'Hasta 200 caracteres'),
                    ),
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.sentences,
                    enabled: !loading,
                    validator: (value) => translatedError(
                      context,
                      FieldRules.areaLocation(value),
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      tr(context, message),
                      style: const TextStyle(color: AppColors.red),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: loading ? null : _submit,
                    child: loading
                        ? const SafePlantButtonProgress()
                        : Text(tr(context, 'Crear área')),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr(context, 'Área creada'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(created.name),
                const SizedBox(height: AppSpacing.sm),
                Text(created.location),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () {
                    context.push(RouteNames.areaSetup(created.id));
                  },
                  child: Text(tr(context, 'Ver ficha')),
                ),
              ],
            ),
    );
  }
}
