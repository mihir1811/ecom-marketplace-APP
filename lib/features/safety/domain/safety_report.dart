import 'package:flutter/foundation.dart';

/// What a report is about. [apiValue] is the `targetType` sent to
/// `POST /reports`.
enum ReportTarget {
  user('USER'),
  chatMessage('CHAT_MESSAGE'),
  review('REVIEW'),
  liveComment('LIVE_COMMENT'),
  aiResponse('AI_RESPONSE');

  const ReportTarget(this.apiValue);
  final String apiValue;

  bool get isAi => this == ReportTarget.aiResponse;
}

/// Why it is reported. [apiValue] is the `reason` sent to `POST /reports`.
enum ReportReason {
  spam('SPAM'),
  harassment('HARASSMENT'),
  scam('SCAM'),
  counterfeit('COUNTERFEIT'),
  inappropriate('SEXUAL_OR_OFFENSIVE'),
  aiHarmful('AI_HARMFUL'),
  aiWrong('AI_INACCURATE'),
  other('OTHER');

  const ReportReason(this.apiValue);
  final String apiValue;

  /// Reasons offered for [target], most common first.
  static List<ReportReason> forTarget(ReportTarget target) => target.isAi
      ? const [aiHarmful, aiWrong, inappropriate, other]
      : const [spam, harassment, scam, counterfeit, inappropriate, other];
}

/// One report as sent to the backend.
class SafetyReport {
  const SafetyReport({
    required this.target,
    required this.targetId,
    required this.reason,
    this.details = '',
    this.reportedUserId,
    this.contentSnapshot,
    this.context = const {},
  });

  final ReportTarget target;

  /// Id of the reported thing (message, review, comment, AI turn, user).
  final String targetId;
  final ReportReason reason;

  /// Free text from the reporter.
  final String details;

  /// Author of the reported content, when known.
  final String? reportedUserId;

  /// The text as the reporter saw it (content can be edited or deleted
  /// before moderators look).
  final String? contentSnapshot;

  /// Extra ids that help moderators find it (thread, product, show, prompt).
  final Map<String, String> context;

  Map<String, dynamic> toJson() => {
    'targetType': target.apiValue,
    'targetId': targetId,
    'reason': reason.apiValue,
    if (details.trim().isNotEmpty) 'details': details.trim(),
    if (reportedUserId != null && reportedUserId!.isNotEmpty)
      'reportedUserId': reportedUserId,
    if (contentSnapshot != null && contentSnapshot!.isNotEmpty)
      'contentSnapshot': _clip(contentSnapshot!, 4000),
    if (context.isNotEmpty) 'context': context,
    'platform': defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios-app'
        : 'android-app',
  };

  /// Plain-text form for the help-center fallback.
  String toTicketBody() {
    final lines = <String>[
      'Content report from the app',
      'Type: ${target.apiValue}',
      'Target id: $targetId',
      'Reason: ${reason.apiValue}',
      if (reportedUserId != null && reportedUserId!.isNotEmpty)
        'Reported user id: $reportedUserId',
      for (final e in context.entries) '${e.key}: ${e.value}',
      if (details.trim().isNotEmpty) 'Details: ${details.trim()}',
      if (contentSnapshot != null && contentSnapshot!.isNotEmpty)
        'Content:\n${_clip(contentSnapshot!, 1500)}',
    ];
    return lines.join('\n');
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}

/// Someone the signed-in user has blocked.
class BlockedUser {
  const BlockedUser({required this.id, required this.name, this.blockedAt});

  /// Server user id, or `name:<display name>` for live-show authors whose
  /// id the API does not send yet.
  final String id;
  final String name;
  final DateTime? blockedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (blockedAt != null) 'at': blockedAt!.toIso8601String(),
  };

  static BlockedUser? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = (raw['id'] ?? raw['userId'] ?? raw['blockedUserId'])
        ?.toString()
        .trim();
    if (id == null || id.isEmpty) return null;
    final user = raw['user'] ?? raw['blockedUser'];
    final name =
        (raw['name'] ??
                (user is Map ? (user['fullName'] ?? user['userName']) : null) ??
                '')
            .toString()
            .trim();
    return BlockedUser(
      id: id,
      name: name,
      blockedAt: DateTime.tryParse('${raw['at'] ?? raw['createdAt'] ?? ''}'),
    );
  }
}
