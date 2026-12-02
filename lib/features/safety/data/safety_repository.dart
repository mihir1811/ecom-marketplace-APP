import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/dio_provider.dart';
import '../domain/safety_report.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>(
  (ref) => SafetyRepository(ref.watch(dioProvider)),
);

/// Reports and blocks against the live `POST /reports` and `/blocks` API
/// (docs/release/BACKEND_CHANGES.md). The server enforces blocks, so its
/// list is the source of truth; the device keeps a copy as offline cache.
class SafetyRepository {
  SafetyRepository(this._dio);

  final Dio _dio;

  /// 201 (new) and 200 (already reported) both count as success.
  Future<Result<void, Failure>> submitReport(SafetyReport report) =>
      _call(() => _dio.post<Object?>(ApiEndpoints.reports, data: report.toJson()));

  /// Server block list, or `null` when it can't be fetched (offline).
  Future<List<BlockedUser>?> listBlocks() async {
    try {
      final res = await _dio.get<Object?>(ApiEndpoints.blocks);
      final root = res.data;
      final data = root is Map ? (root['data'] ?? root['items']) : root;
      final list = data is Map ? data['items'] : data;
      if (list is! List) return const [];
      return [for (final raw in list) ?BlockedUser.fromJson(raw)];
    } catch (_) {
      return null;
    }
  }

  /// Idempotent on the server: blocking twice still succeeds.
  Future<Result<void, Failure>> block(String userId) => _call(
    () => _dio.post<Object?>(ApiEndpoints.blocks, data: {'userId': userId}),
  );

  /// Idempotent on the server: unblocking someone not blocked succeeds.
  Future<Result<void, Failure>> unblock(String userId) =>
      _call(() => _dio.delete<Object?>(ApiEndpoints.blockByUser(userId)));

  Future<Result<void, Failure>> _call(Future<Object?> Function() send) async {
    try {
      await send();
      return Result.success(null);
    } on DioException catch (e) {
      return Result.failure(ApiError.fromDio(e));
    } catch (e) {
      return Result.failure(UnknownFailure(e.toString()));
    }
  }
}
