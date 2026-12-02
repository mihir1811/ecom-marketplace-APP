import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gemworld/core/error/result.dart';
import 'package:gemworld/features/gem_agent/data/gem_agent_config.dart';
import 'package:gemworld/features/gem_agent/data/openai_chat_client.dart';
import 'package:gemworld/features/gem_agent/domain/llm_client.dart';

/// Answers every request with [status] / [body] and counts calls.
class _Stub extends Interceptor {
  _Stub(this.status, this.body);
  final int status;
  final Object body;
  int calls = 0;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    calls++;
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
  }
}

const _config = GemAgentConfig(
  apiKey: '',
  model: 'm',
  baseUrl: 'https://api.gemworld.in/api/v1/ai/agent/v1',
  proxyAuth: true,
);

const _request = LlmRequest(systemPrompt: 's', messages: []);

Future<(LlmFailure, int)> _run(int status, Object body) async {
  final stub = _Stub(status, body);
  final dio = Dio(BaseOptions(baseUrl: _config.baseUrl))
    ..interceptors.add(stub);
  final client = OpenAiChatClient(
    _config,
    dio: dio,
    readSessionToken: () async => 'token',
  );
  final result = await client.complete(_request);
  return (
    (result as ResultFailure<LlmResponse, LlmFailure>).failure,
    stub.calls,
  );
}

void main() {
  test('daily quota 429 is not retried and names the limit', () async {
    final (failure, calls) = await _run(429, {
      'error': {
        'message': 'quota',
        'type': 'rate_limit_exceeded',
        'code': 'daily_quota',
      },
    });
    expect(calls, 1);
    expect(failure.message, "You've reached today's Gem Agent limit.");
  });

  test('other 429 is retried once', () async {
    final (_, calls) = await _run(429, {
      'error': {'type': 'rate_limit_exceeded'},
    });
    expect(calls, 2);
  });

  test('proxy 401 asks the user to sign in again', () async {
    final (failure, calls) = await _run(401, {
      'statusCode': 401,
      'message': 'Unauthorized',
    });
    expect(calls, 1);
    expect(failure.kind, LlmFailureKind.unauthorized);
    expect(failure.message, contains('sign in again'));
  });
}
