import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../data/safety_repository.dart';
import '../domain/safety_report.dart';

/// People the user blocked and content they reported (hidden for them).
class SafetyState {
  const SafetyState({this.blocked = const {}, this.hidden = const {}});

  /// Keyed by [BlockedUser.id].
  final Map<String, BlockedUser> blocked;

  /// Content keys ([SafetyController.contentKey]) hidden after a report.
  final Set<String> hidden;

  bool isBlocked(String? userId) =>
      userId != null && userId.isNotEmpty && blocked.containsKey(userId);

  bool isHidden(ReportTarget target, String id) =>
      hidden.contains(SafetyController.contentKey(target, id));
}

/// Per-account safety state. The server's `/blocks` list is the source of
/// truth (it enforces blocks on every device); the device copy is an
/// offline cache, replaced by the server list on every sign-in.
class SafetyController extends Notifier<SafetyState> {
  static const _prefix = 'gw.safety.';

  String? _userId;

  static String contentKey(ReportTarget target, String id) =>
      '${target.apiValue}:$id';

  @override
  SafetyState build() {
    _userId = ref.watch(authProvider.select((s) => s.user?.id));
    final uid = _userId;
    if (uid == null || uid.isEmpty) return const SafetyState();
    unawaited(_load(uid));
    return const SafetyState();
  }

  SafetyRepository get _repo => ref.read(safetyRepositoryProvider);

  Future<void> _load(String uid) async {
    final local = await _read(uid);
    if (!ref.mounted || _userId != uid) return;
    state = local;
    final server = await _repo.listBlocks();
    if (server == null || !ref.mounted || _userId != uid) return;
    // The server list replaces the device copy (an unblock on another
    // device must take effect here too).
    final merged = {
      for (final u in server)
        u.id: u.name.isEmpty && state.blocked[u.id] != null
            ? state.blocked[u.id]!
            : u,
    };
    state = SafetyState(blocked: merged, hidden: state.hidden);
    await _write();
  }

  /// Blocks on the server first; the device copy changes only on success,
  /// so it never claims a block the server does not enforce.
  Future<Result<void, Failure>> block(String userId, String name) async {
    if (userId.isEmpty) {
      return Result.failure(const UnknownFailure('Missing user id'));
    }
    final result = await _repo.block(userId);
    if (result is Success && ref.mounted) {
      state = SafetyState(
        blocked: {
          ...state.blocked,
          userId: BlockedUser(
            id: userId,
            name: name,
            blockedAt: DateTime.now(),
          ),
        },
        hidden: state.hidden,
      );
      await _write();
    }
    return result;
  }

  Future<Result<void, Failure>> unblock(String userId) async {
    final result = await _repo.unblock(userId);
    if (result is Success && ref.mounted) {
      final next = Map<String, BlockedUser>.of(state.blocked)..remove(userId);
      state = SafetyState(blocked: next, hidden: state.hidden);
      await _write();
    }
    return result;
  }

  /// Sends [report]; on success, hides the content when [hide] is set.
  Future<Result<void, Failure>> report(
    SafetyReport report, {
    bool hide = false,
  }) async {
    final result = await _repo.submitReport(report);
    if (result is Success && hide) {
      state = SafetyState(
        blocked: state.blocked,
        hidden: {...state.hidden, contentKey(report.target, report.targetId)},
      );
      await _write();
    }
    return result;
  }

  Future<SafetyState> _read(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$uid');
      if (raw == null) return const SafetyState();
      final json = jsonDecode(raw);
      if (json is! Map) return const SafetyState();
      final blocked = <String, BlockedUser>{
        for (final b in (json['blocked'] as List? ?? const []))
          if (BlockedUser.fromJson(b) case final u?) u.id: u,
      };
      final hidden = {
        for (final h in (json['hidden'] as List? ?? const [])) h.toString(),
      };
      return SafetyState(blocked: blocked, hidden: hidden);
    } catch (_) {
      return const SafetyState();
    }
  }

  Future<void> _write() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_prefix$uid',
        jsonEncode({
          'blocked': [for (final u in state.blocked.values) u.toJson()],
          'hidden': state.hidden.toList(),
        }),
      );
    } catch (_) {}
  }
}

final safetyProvider = NotifierProvider<SafetyController, SafetyState>(
  SafetyController.new,
);

/// Ids of blocked users (cheap to watch in lists).
final blockedUserIdsProvider = Provider<Set<String>>(
  (ref) => ref.watch(safetyProvider.select((s) => s.blocked.keys.toSet())),
);
