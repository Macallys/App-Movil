import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/session_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    final signedIn = state is SessionAuthenticated;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      key: const Key('profileHome'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Perfil', style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Cuenta con la que estás usando SafePlant.',
          style: textTheme.bodyLarge?.copyWith(color: AppColors.slate),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rol', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(signedIn ? 'Supervisor' : 'Sin sesión'),
                const SizedBox(height: AppSpacing.md),
                Text('Canal', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                const Text('Móvil'),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Desde esta cuenta puedes consultar la planta y volver a guardar los umbrales de un área cuando lo necesites.',
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: signedIn
              ? () {
                  ref.read(sessionControllerProvider.notifier).signOut();
                }
              : null,
          child: const Text('Cerrar sesión'),
        ),
      ],
    );
  }
}
