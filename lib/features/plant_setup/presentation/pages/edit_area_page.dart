import '../../../../core/l10n/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/shared/widgets/form_layout.dart';
import '../../../../core/shared/widgets/safeplant_button_progress.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/validation/field_rules.dart';
import '../providers/plant_setup_providers.dart';

class EditAreaPage extends ConsumerStatefulWidget {
  const EditAreaPage({
    required this.areaId,
    required this.initialName,
    required this.initialLocation,
    super.key,
  });

  final String areaId;
  final String initialName;
  final String initialLocation;

  @override
  ConsumerState<EditAreaPage> createState() => _EditAreaPageState();
}

class _EditAreaPageState extends ConsumerState<EditAreaPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _locationController = TextEditingController(text: widget.initialLocation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(updateAreaControllerProvider.notifier).reset();
    });
  }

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
    if (ref.read(updateAreaControllerProvider) is UpdateAreaLoading) {
      return;
    }
    await ref
        .read(updateAreaControllerProvider.notifier)
        .submit(
          areaId: widget.areaId,
          name: _nameController.text.trim(),
          location: _locationController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateAreaControllerProvider, (previous, next) {
      if (next is UpdateAreaSaved) {
        ref
            .read(areaSetupControllerProvider.notifier)
            .applyIdentity(name: next.area.name, location: next.area.location);
        context.pop();
      }
    });
    final state = ref.watch(updateAreaControllerProvider);
    final loading = state is UpdateAreaLoading;
    final message = switch (state) {
      UpdateAreaDuplicateName() => 'Ya existe un área con ese nombre.',
      UpdateAreaNotFound() => 'El área ya no se encuentra disponible.',
      UpdateAreaNetworkError() => 'No se pudo conectar con el servidor.',
      UpdateAreaFailure() => 'No se pudo completar la solicitud.',
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Editar área'))),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: formScrollPadding(context),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: tr(context, 'Nombre'),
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
                validator: (value) =>
                    translatedError(context, FieldRules.areaLocation(value)),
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
                    : Text(tr(context, 'Guardar cambios')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
