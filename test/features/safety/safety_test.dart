import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gemworld/core/error/failure.dart';
import 'package:gemworld/core/error/result.dart';
import 'package:gemworld/core/l10n/app_localizations.dart';
import 'package:gemworld/features/safety/application/safety_controller.dart';
import 'package:gemworld/features/safety/data/safety_repository.dart';
import 'package:gemworld/features/safety/domain/safety_report.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, [this.body = const {}]);

  final int status;
  final Map<String, Object?> body;
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add('${options.method} ${options.path}');
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(SafetyRepository, _Adapter) _repo(int status, [Map<String, Object?>? body]) {
  final adapter = _Adapter(status, body ?? const {});
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  return (SafetyRepository(dio), adapter);
}

const _report = SafetyReport(
  target: ReportTarget.chatMessage,
  targetId: 'm1',
  reason: ReportReason.scam,
);

void main() {
  group('SafetyRepository (live /reports, /blocks)', () {
    test('201 and 200 both succeed', () async {
      for (final status in [200, 201]) {
        final (repo, _) = _repo(status, {'data': {'id': 'r1'}});
        expect(await repo.submitReport(_report), isA<Success<void, Failure>>());
      }
    });

    test('a 400 surfaces the server message, no help-center ticket', () async {
      final (repo, adapter) = _repo(400, {
        'statusCode': 400,
        'message': ["You can't report your own content"],
        'error': 'Bad Request',
      });
      final result = await repo.submitReport(_report);
      expect(result, isA<ResultFailure<void, Failure>>());
      final failure = (result as ResultFailure<void, Failure>).failure;
      expect(failure, isA<ValidationFailure>());
      expect(adapter.paths, ['POST /reports']);
    });

    test('a 404 is a failure, not a fallback', () async {
      final (repo, adapter) = _repo(404, {'statusCode': 404, 'message': 'x'});
      expect(
        await repo.submitReport(_report),
        isA<ResultFailure<void, Failure>>(),
      );
      expect(adapter.paths, hasLength(1));
    });

    test('block and unblock report server failures', () async {
      final (repo, adapter) = _repo(500, {'statusCode': 500, 'message': 'x'});
      expect(await repo.block('u2'), isA<ResultFailure<void, Failure>>());
      expect(await repo.unblock('u2'), isA<ResultFailure<void, Failure>>());
      expect(adapter.paths, ['POST /blocks', 'DELETE /blocks/u2']);
    });

    test('block succeeds on 201', () async {
      final (repo, _) = _repo(201, {
        'data': {'userId': 'u2'},
      });
      expect(await repo.block('u2'), isA<Success<void, Failure>>());
    });
  });

  test('report JSON carries the contract fields', () {
    const report = SafetyReport(
      target: ReportTarget.chatMessage,
      targetId: 'm1',
      reason: ReportReason.scam,
      details: '  asked to pay outside  ',
      reportedUserId: 'u2',
      contentSnapshot: 'pay me on UPI',
      context: {'chatThread': 'diamond~p1~u2'},
    );
    expect(report.toJson(), {
      'targetType': 'CHAT_MESSAGE',
      'targetId': 'm1',
      'reason': 'SCAM',
      'details': 'asked to pay outside',
      'reportedUserId': 'u2',
      'contentSnapshot': 'pay me on UPI',
      'context': {'chatThread': 'diamond~p1~u2'},
      'platform': 'android-app',
    });
  });

  test('AI reports offer AI reasons only', () {
    expect(
      ReportReason.forTarget(ReportTarget.aiResponse),
      contains(ReportReason.aiHarmful),
    );
    expect(
      ReportReason.forTarget(ReportTarget.review),
      isNot(contains(ReportReason.aiWrong)),
    );
  });

  test('blocked user JSON round-trips and reads server shapes', () {
    final u = BlockedUser(id: 'u1', name: 'Asha', blockedAt: DateTime(2026));
    expect(BlockedUser.fromJson(u.toJson())?.name, 'Asha');
    expect(
      BlockedUser.fromJson({
        'blockedUserId': 'u9',
        'blockedUser': {'fullName': 'Ravi'},
      })?.name,
      'Ravi',
    );
    expect(BlockedUser.fromJson({'name': 'x'}), isNull);
  });

  test('state lookups', () {
    const s = SafetyState(
      blocked: {'u1': BlockedUser(id: 'u1', name: 'A')},
      hidden: {'REVIEW:r1'},
    );
    expect(s.isBlocked('u1'), isTrue);
    expect(s.isBlocked(''), isFalse);
    expect(s.isHidden(ReportTarget.review, 'r1'), isTrue);
  });

  test('every safety string exists in English, Hindi and Gujarati', () {
    for (final e in safetyMessages.entries) {
      expect(e.value.english.trim(), isNotEmpty, reason: e.key);
      expect(e.value.hindi.trim(), isNotEmpty, reason: e.key);
      expect(e.value.gujarati.trim(), isNotEmpty, reason: e.key);
    }
    expect(AppLocalizations.messages.keys, containsAll(safetyMessages.keys));
  });
}
