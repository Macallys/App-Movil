import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_language.dart';
import '../../features/safety/presentation/providers/safety_providers.dart';
import '../router/route_names.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  SafetyDashboardController? _dashboard;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final controller = ref.read(safetyDashboardControllerProvider.notifier);
      _dashboard = controller;
      controller.startPolling();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dashboard?.stopPolling();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _dashboard;
    if (controller == null) {
      return;
    }
    switch (state) {
      case AppLifecycleState.resumed:
        controller.startPolling();
        controller.load(refresh: true);
      case AppLifecycleState.inactive ||
          AppLifecycleState.paused ||
          AppLifecycleState.hidden ||
          AppLifecycleState.detached:
        controller.stopPolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final selectedIndex = location.startsWith(RouteNames.profile)
        ? 2
        : location.startsWith(RouteNames.plantSetup)
        ? 1
        : 0;
    final english = ref.watch(appLanguageProvider) == AppLanguage.english;
    String label(String spanish, String englishText) {
      return english ? englishText : spanish;
    }

    return AppLanguageScope(
      language: ref.watch(appLanguageProvider),
      child: Scaffold(
        appBar: AppBar(title: const Text('SafePlant')),
        body: SafeArea(child: widget.child),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.health_and_safety_outlined),
              selectedIcon: const Icon(Icons.health_and_safety),
              label: label('Seguridad', 'Safety'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.factory_outlined),
              selectedIcon: const Icon(Icons.factory),
              label: label('Configuración', 'Setup'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: label('Perfil', 'Profile'),
            ),
          ],
          onDestinationSelected: (index) {
            final route = switch (index) {
              1 => RouteNames.plantSetup,
              2 => RouteNames.profile,
              _ => RouteNames.safety,
            };
            context.go(route);
          },
        ),
      ),
    );
  }
}
