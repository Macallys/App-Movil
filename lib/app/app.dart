import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/l10n/app_language.dart';
import '../core/theme/app_theme.dart';
import '../features/session/presentation/providers/session_providers.dart';
import 'router/app_router.dart';

class SafePlantApp extends ConsumerStatefulWidget {
  const SafePlantApp({super.key});

  @override
  ConsumerState<SafePlantApp> createState() => _SafePlantAppState();
}

class _SafePlantAppState extends ConsumerState<SafePlantApp> {
  final ThemeData _theme = AppTheme.light();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(sessionControllerProvider.notifier).restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);
    return AppLanguageScope(
      language: language,
      child: MaterialApp.router(
        title: 'SafePlant',
        theme: _theme,
        locale: Locale(language == AppLanguage.english ? 'en' : 'es'),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: ref.watch(appRouterProvider),
      ),
    );
  }
}
