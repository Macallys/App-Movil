import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/core/network/api_client.dart';
import 'package:safeplant_mobile/core/network/api_exception.dart';

void main() {
  for (final code in [
    'edge_unreachable',
    'invalid_action',
    'role_not_allowed',
  ]) {
    test(
      'status endpoint preserves JSON error code $code from plain text',
      () async {
        final client = _client('{"code":"$code","correlationId":"test"}', 503);
        await expectLater(
          client.postStatus('/override'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.code, 'code', code)
                .having((e) => e.statusCode, 'status', 503),
          ),
        );
      },
    );
  }
  for (final body in [
    '<html>Gateway unavailable</html>',
    '',
    '[]',
    '{broken',
  ]) {
    test('non-JSON gateway error remains an API error: $body', () async {
      await expectLater(
        _client(body, 502).postStatus('/override'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', isNull)
              .having((e) => e.statusCode, 'status', 502),
        ),
      );
    });
  }
  test('empty 204 response still succeeds', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(requestOptions: options, statusCode: 204, data: ''),
            );
          },
        ),
      );
    expect(await ApiClient(dio: dio).postStatus('/override'), 204);
  });
}

ApiClient _client(String body, int status) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.responseType, ResponseType.plain);
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response(
                requestOptions: options,
                statusCode: status,
                data: body,
              ),
            ),
          );
        },
      ),
    );
  return ApiClient(dio: dio);
}
