import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/core/error/result.dart';
import 'package:safeplant_mobile/core/error/failure.dart';
import 'package:safeplant_mobile/core/network/api_client.dart';
import 'package:safeplant_mobile/features/safety/data/datasources/safety_remote_data_source.dart';
import 'package:safeplant_mobile/features/safety/data/repositories/safety_repository_impl.dart';
import 'package:safeplant_mobile/features/safety/data/mappers/area_operational_status_mapper.dart';
import 'package:safeplant_mobile/features/safety/data/mappers/latest_readings_mapper.dart';
import 'package:safeplant_mobile/features/safety/data/mappers/environmental_alert_mapper.dart';
import 'package:safeplant_mobile/features/safety/data/mappers/exposure_mapper.dart';
import 'package:safeplant_mobile/features/safety/data/mappers/actuator_action_mapper.dart';
import 'package:safeplant_mobile/features/safety/domain/entities/actuator_state.dart';

void main() {
  test(
    'area reset uses the existing auto endpoint once per actuator',
    () async {
      final calls = <String>[];
      final repository = _repository((request, handler) {
        expect(request.method, 'POST');
        expect(request.path, '/api/v1/areas/area-1/actuators/auto');
        calls.add((request.data as Map)['actuatorType'] as String);
        handler.resolve(
          Response(requestOptions: request, statusCode: 204, data: ''),
        );
      });
      expect(
        await repository.restoreAutomatic(areaId: 'area-1'),
        isA<Success<Unit>>(),
      );
      expect(calls, ['Extractor', 'Siren', 'Barrier']);
    },
  );
  test('individual reset never sends other actuator commands', () async {
    var count = 0;
    final repository = _repository((request, handler) {
      count++;
      expect(request.data, {'actuatorType': 'Siren'});
      handler.resolve(
        Response(requestOptions: request, statusCode: 204, data: ''),
      );
    });
    expect(
      await repository.restoreAutomatic(
        areaId: 'area-1',
        type: ActuatorType.siren,
      ),
      isA<Success<Unit>>(),
    );
    expect(count, 1);
  });
  test(
    'a failed reset does not claim the whole area returned to auto',
    () async {
      final repository = _repository((request, handler) {
        handler.reject(
          DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: request,
              statusCode: 503,
              data: '{"code":"edge_unreachable"}',
            ),
          ),
        );
      });
      final result = await repository.restoreAutomatic(areaId: 'area-1');
      expect(result, isA<FailureResult<Unit>>());
      expect(
        (result as FailureResult<Unit>).failure,
        isA<EdgeUnavailableFailure>(),
      );
    },
  );
}

SafetyRepositoryImpl _repository(
  void Function(RequestOptions, RequestInterceptorHandler) onRequest,
) {
  final dio = Dio()
    ..interceptors.add(InterceptorsWrapper(onRequest: onRequest));
  return SafetyRepositoryImpl(
    remote: SafetyRemoteDataSource(ApiClient(dio: dio)),
    statusMapper: const AreaOperationalStatusMapper(),
    readingsMapper: const LatestReadingsMapper(),
    alertMapper: const EnvironmentalAlertMapper(),
    exposureMapper: const ExposureMapper(),
    actionMapper: const ActuatorActionMapper(),
  );
}
