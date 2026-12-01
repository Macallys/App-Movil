part of '../providers/plant_setup_providers.dart';

sealed class PlantAreasState {
  const PlantAreasState();
}

final class PlantAreasInitial extends PlantAreasState {
  const PlantAreasInitial();
}

final class PlantAreasLoading extends PlantAreasState {
  const PlantAreasLoading();
}

final class PlantAreasEmpty extends PlantAreasState {
  const PlantAreasEmpty();
}

final class PlantAreasNetworkError extends PlantAreasState {
  const PlantAreasNetworkError();
}

final class PlantAreasFailure extends PlantAreasState {
  const PlantAreasFailure();
}

final class PlantAreasData extends PlantAreasState {
  const PlantAreasData({required this.areas});

  final List<AreaSummary> areas;
}

class PlantAreasController extends Notifier<PlantAreasState> {
  @override
  PlantAreasState build() {
    return const PlantAreasInitial();
  }

  Future<void> load() async {
    if (state is PlantAreasLoading) {
      return;
    }
    state = const PlantAreasLoading();
    final result = await ref.read(listAreasUseCaseProvider).call();
    state = switch (result) {
      Success(:final value) when value.isEmpty => const PlantAreasEmpty(),
      Success(:final value) => PlantAreasData(areas: value),
      FailureResult(:final failure) => switch (failure) {
        NetworkFailure() => const PlantAreasNetworkError(),
        _ => const PlantAreasFailure(),
      },
    };
  }
}
