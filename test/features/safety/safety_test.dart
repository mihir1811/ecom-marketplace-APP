import 'package:flutter_test/flutter_test.dart';
import 'package:gemworld/core/l10n/app_localizations.dart';
import 'package:gemworld/features/safety/application/safety_controller.dart';
import 'package:gemworld/features/safety/domain/safety_report.dart';

void main() {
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
    expect(report.toTicketBody(), contains('Reason: SCAM'));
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
    expect(SafetyController.nameKey(' Guest '), 'name:guest');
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
