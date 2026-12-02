import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/session.dart';
import '../providers/session_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    final signedIn = state is SessionAuthenticated;
    final session = signedIn ? state.session : null;
    final textTheme = Theme.of(context).textTheme;
    final language = ref.watch(appLanguageProvider);

    return ListView(
      key: const Key('profileHome'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(tx(context, 'Perfil', 'Profile'), style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          tx(
            context,
            'Cuenta con la que estás usando SafePlant.',
            'Account you are using in SafePlant.',
          ),
          style: textTheme.bodyLarge?.copyWith(color: AppColors.slate),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx(context, 'Correo', 'Email'),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _email(context, session),
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(tx(context, 'Rol', 'Role'), style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  signedIn
                      ? tx(context, 'Supervisor', 'Supervisor')
                      : tx(context, 'Sin sesión', 'No session'),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  tx(context, 'Canal', 'Channel'),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(tx(context, 'Móvil', 'Mobile')),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: signedIn
              ? () {
                  ref.read(sessionControllerProvider.notifier).signOut();
                }
              : null,
          child: Text(tx(context, 'Cerrar sesión', 'Sign out')),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(tx(context, 'Idioma', 'Language'), style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          tx(
            context,
            'Puedes usar la aplicación en español o en inglés.',
            'You can use the app in Spanish or English.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SegmentedButton<AppLanguage>(
          segments: const [
            ButtonSegment<AppLanguage>(
              value: AppLanguage.spanish,
              label: Text('Español'),
            ),
            ButtonSegment<AppLanguage>(
              value: AppLanguage.english,
              label: Text('English'),
            ),
          ],
          selected: {language},
          onSelectionChanged: (selected) {
            ref.read(appLanguageProvider.notifier).select(selected.first);
          },
        ),
      ],
    );
  }

  String _email(BuildContext context, Session? session) {
    final email = session?.email;
    if (email != null && email.isNotEmpty) {
      return email;
    }
    if (session == null) {
      return tx(context, 'Sin sesión', 'No session');
    }
    return tx(
      context,
      'Vuelve a iniciar sesión para ver el correo.',
      'Sign in again to see the email.',
    );
  }
}
