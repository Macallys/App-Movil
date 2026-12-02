part of '../providers/plant_setup_providers.dart';

sealed class ConfigureThresholdsState {
  const ConfigureThresholdsState();
}

final class ConfigureThresholdsInitial extends ConfigureThresholdsState {
  const ConfigureThresholdsInitial();
}

final class ConfigureThresholdsLoading extends ConfigureThresholdsState {
  const ConfigureThresholdsLoading();
}

final class ConfigureThresholdsSaved extends ConfigureThresholdsState {
  const ConfigureThresholdsSaved(this.thresholds);

  final AreaThresholds thresholds;
}

final class ConfigureThresholdsValidationError
    extends ConfigureThresholdsState {
  const ConfigureThresholdsValidationError();
}

final class ConfigureThresholdsNotFound extends ConfigureThresholdsState {
  const ConfigureThresholdsNotFound();
}

final class ConfigureThresholdsNetworkError extends ConfigureThresholdsState {
  const ConfigureThresholdsNetworkError();
}

final class ConfigureThresholdsFailure extends ConfigureThresholdsState {
  const ConfigureThresholdsFailure();
}

class ConfigureThresholdsController extends Notifier<ConfigureThresholdsState> {
  @override
  ConfigureThresholdsState build() {
    return const ConfigureThresholdsInitial();
  }

  void reset() {
    if (state is ConfigureThresholdsInitial) {
      return;
    }
    state = const ConfigureThresholdsInitial();
  }

  Future<void> submit({
    required String areaId,
    required num co2LimitPpm,
    required num noiseLimitDb,
  }) async {
    if (state is ConfigureThresholdsLoading) {
      return;
    }
    state = const ConfigureThresholdsLoading();
    final result = await ref
        .read(configureThresholdsUseCaseProvider)
        .call(
          areaId: areaId,
          co2LimitPpm: co2LimitPpm,
          noiseLimitDb: noiseLimitDb,
        );
    if (!ref.mounted) return;
    if (result is Success<AreaThresholds>) {
      ref.invalidate(areaSetupLookupProvider(areaId));
      ref.invalidate(latestReadingsLookupProvider(areaId));
      ref.invalidate(activeAlertsControllerProvider);
      // Trigger a new query immediately instead of waiting for the polling interval.
      ref.read(safetyDashboardControllerProvider.notifier).load(refresh: true);
    }
    state = switch (result) {
      Success(:final value) => ConfigureThresholdsSaved(value),
      FailureResult(:final failure) => switch (failure) {
        ValidationFailure() => const ConfigureThresholdsValidationError(),
        NotFoundFailure() => const ConfigureThresholdsNotFound(),
        NetworkFailure() => const ConfigureThresholdsNetworkError(),
        _ => const ConfigureThresholdsFailure(),
      },
    };
  }
}
