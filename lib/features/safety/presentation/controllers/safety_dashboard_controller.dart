part of '../providers/safety_providers.dart';

sealed class SafetyDashboardState {
  const SafetyDashboardState();
}

final class SafetyDashboardInitial extends SafetyDashboardState {
  const SafetyDashboardInitial();
}

final class SafetyDashboardLoading extends SafetyDashboardState {
  const SafetyDashboardLoading();
}

final class SafetyDashboardEmpty extends SafetyDashboardState {
  const SafetyDashboardEmpty({this.checkedAt});
  final DateTime? checkedAt;
}

final class SafetyDashboardUnauthorized extends SafetyDashboardState {
  const SafetyDashboardUnauthorized();
}

final class SafetyDashboardNetworkError extends SafetyDashboardState {
  const SafetyDashboardNetworkError();
}

final class SafetyDashboardFailure extends SafetyDashboardState {
  const SafetyDashboardFailure();
}

final class SafetyDashboardData extends SafetyDashboardState {
  const SafetyDashboardData({
    required this.areas,
    this.refreshError = false,
    this.checkedAt,
  });

  final List<AreaOperationalStatus> areas;
  final bool refreshError;

  /// Time of the API response, not the timestamp of a sensor measurement.
  final DateTime? checkedAt;
}

class SafetyDashboardController extends Notifier<SafetyDashboardState> {
  Timer? _timer;
  var _inFlight = false;

  @override
  SafetyDashboardState build() {
    ref.onDispose(stopPolling);
    return const SafetyDashboardInitial();
  }

  void startPolling() {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(activeAlertsPollingInterval, (_) {
      load(refresh: true);
    });
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> load({bool refresh = false}) async {
    if (_inFlight) {
      return;
    }
    _inFlight = true;
    try {
      final preserved = state is SafetyDashboardData
          ? state as SafetyDashboardData
          : null;
      if (!refresh || preserved == null) {
        state = const SafetyDashboardLoading();
      }
      final result = await ref.read(getOperationalStatusUseCaseProvider).call();
      if (!ref.mounted) {
        return;
      }
      final latest = state;
      final kept = latest is SafetyDashboardData ? latest : preserved;
      state = switch (result) {
        Success(:final value) when value.isEmpty => SafetyDashboardEmpty(
          checkedAt: DateTime.now(),
        ),
        Success(:final value) => SafetyDashboardData(
          areas: value,
          checkedAt: DateTime.now(),
        ),
        FailureResult() when refresh && kept != null => SafetyDashboardData(
          areas: kept.areas,
          refreshError: true,
          checkedAt: kept.checkedAt,
        ),
        FailureResult(:final failure) => switch (failure) {
          UnauthorizedFailure() => const SafetyDashboardUnauthorized(),
          NetworkFailure() => const SafetyDashboardNetworkError(),
          _ => const SafetyDashboardFailure(),
        },
      };
    } finally {
      _inFlight = false;
    }
  }
}
