import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gemworld/core/auth/account_deletion_errors.dart';
import 'package:gemworld/core/auth/auth_token_store.dart';
import 'package:gemworld/core/network/auth_interceptor.dart';

class _FakeStore implements AuthTokenStore {
  String? token = 'header.eyJleHAiOjk5OTk5OTk5OTl9.sig';
  int clears = 0;

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<void> clear() async {
    clears++;
    token = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Always answers [status] with a NestJS-style `message` body.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.message);

  final int status;
  final String message;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode({'statusCode': status, 'message': message}),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<({int clears, int signOuts, RequestOptions? sent})> _post(
  String path,
  int status,
  String message, {
  Options? options,
}) async {
  final store = _FakeStore();
  var signOuts = 0;
  final adapter = _Adapter(status, message);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(
      AuthInterceptor(tokenStore: store, onUnauthorized: () => signOuts++),
    );
  try {
    await dio.post<Object>(path, data: const {}, options: options);
  } on DioException catch (_) {}
  return (clears: store.clears, signOuts: signOuts, sent: adapter.last);
}

void main() {
  group('AuthInterceptor + account deletion', () {
    test('wrong password on request keeps the session', () async {
      final r = await _post(
        '/account-deletion/request',
        401,
        AccountDeletionErrors.invalidPassword,
      );
      expect(r.clears, 0);
      expect(r.signOuts, 0);
    });

    test('dead token on request still signs out', () async {
      final r = await _post('/account-deletion/request', 401, 'Unauthorized');
      expect(r.clears, 1);
      expect(r.signOuts, 1);
    });

    test('recover 401 is public, never signs out, sends no Bearer', () async {
      final r = await _post(
        '/account-deletion/recover',
        401,
        'Invalid email or password.',
        options: Options(extra: {'skipAuth': true}),
      );
      expect(r.clears, 0);
      expect(r.signOuts, 0);
      expect(r.sent?.headers['Authorization'], isNull);
    });
  });

  group('AccountDeletionErrors', () {
    test('matches server messages', () {
      expect(
        AccountDeletionErrors.isScheduledForDeletion(
          'Your account is scheduled for deletion. Recover it within 7 days '
          'from the recover account page.',
        ),
        isTrue,
      );
      expect(
        AccountDeletionErrors.isAlreadyDeleted(
          'Account not found or already deleted.',
        ),
        isTrue,
      );
      expect(
        AccountDeletionErrors.isRecoveryWindowEnded(
          'The recovery window has ended and this account can no longer be '
          'restored.',
        ),
        isTrue,
      );
      expect(AccountDeletionErrors.isScheduledForDeletion(null), isFalse);
    });

    test('recover location pre-fills only real emails', () {
      expect(
        recoverAccountLocation(' a@b.co '),
        '/recover-account?email=a%40b.co',
      );
      expect(recoverAccountLocation('john_doe'), '/recover-account');
    });
  });
}
