import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/dio_provider.dart';
import '../../help_center/data/repositories/help_center_repository_impl.dart';
import '../../help_center/domain/models/help_question.dart';
import '../../help_center/domain/repositories/help_center_repository.dart';
import '../domain/safety_report.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>(
  (ref) => SafetyRepository(
    ref.watch(dioProvider),
    ref.watch(helpCenterRepositoryProvider),
  ),
);

/// Reports and blocks.
///
/// `POST /reports` and `/blocks` are the target contract (see
/// docs/release/BACKEND_CHANGES.md). Until they exist (404), a report is
/// filed as a help-center question so it still reaches the GemWorld team,
/// and blocks live on the device only.
class SafetyRepository {
  SafetyRepository(this._dio, this._help);

  final Dio _dio;
  final HelpCenterRepository _help;

  Future<Result<void, Failure>> submitReport(SafetyReport report) async {
    try {
      await _dio.post<Object?>(ApiEndpoints.reports, data: report.toJson());
      return Result.success(null);
    } on DioException catch (e) {
      final failure = ApiError.fromDio(e);
      if (failure is! NotFoundFailure) return Result.failure(failure);
    } catch (e) {
      return Result.failure(UnknownFailure(e.toString()));
    }
    final ticket = await _help.createQuestion(
      issueType: HelpIssueType.others,
      subject: '[Report] ${report.target.apiValue} · ${report.reason.apiValue}',
      body: report.toTicketBody(),
    );
    return switch (ticket) {
      Success() => Result.success(null),
      ResultFailure(:final failure) => Result.failure(failure),
    };
  }

  /// Server block list, or `null` when the endpoint is not live yet.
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

  /// Best effort: the device list is the source of truth until the server
  /// enforces blocks.
  Future<void> block(String userId) async {
    if (userId.startsWith('name:')) return;
    try {
      await _dio.post<Object?>(ApiEndpoints.blocks, data: {'userId': userId});
    } catch (_) {}
  }

  Future<void> unblock(String userId) async {
    if (userId.startsWith('name:')) return;
    try {
      await _dio.delete<Object?>(ApiEndpoints.blockByUser(userId));
    } catch (_) {}
  }
}
