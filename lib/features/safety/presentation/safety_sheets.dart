import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/haptics/app_haptics.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_navigation.dart';
import '../../../core/router/route_names.dart';
import '../../seller/presentation/atelier/atelier_components.dart';
import '../../seller/presentation/atelier/atelier_feedback.dart';
import '../../seller/presentation/atelier/atelier_motion.dart';
import '../../seller/presentation/atelier/atelier_studio.dart';
import '../../seller/presentation/atelier/atelier_theme.dart';
import '../application/safety_controller.dart';
import '../domain/safety_report.dart';

String _reasonLabel(BuildContext context, ReportReason r) =>
    context.tr(switch (r) {
      ReportReason.spam => SafetyL10n.reasonSpam,
      ReportReason.harassment => SafetyL10n.reasonHarassment,
      ReportReason.scam => SafetyL10n.reasonScam,
      ReportReason.counterfeit => SafetyL10n.reasonCounterfeit,
      ReportReason.inappropriate => SafetyL10n.reasonInappropriate,
      ReportReason.aiHarmful => SafetyL10n.reasonAiHarmful,
      ReportReason.aiWrong => SafetyL10n.reasonAiWrong,
      ReportReason.other => SafetyL10n.reasonOther,
    });

String _displayName(BuildContext context, String name) =>
    name.trim().isEmpty ? context.tr(SafetyL10n.someone) : name.trim();

/// Signed-out users are asked to sign in first. Returns false if they don't.
Future<bool> _ensureSignedIn(BuildContext context, WidgetRef ref) async {
  if (ref.read(authProvider).isAuthenticated) return true;
  final go = await showAtelierConfirm(
    context: context,
    title: context.tr(SafetyL10n.signInToReport),
    message: context.tr(SafetyL10n.signInToReportBody),
    confirmLabel: context.tr(SafetyL10n.signIn),
    cancelLabel: context.tr(CoreL10n.cancel),
    icon: PhosphorIconsLight.flag,
  );
  if (go && context.mounted) context.openRoute(AppRouteNames.login);
  return false;
}

/// Reason picker + optional details, then `POST /reports`.
///
/// With [hideAfter] the content disappears for the reporter once sent
/// (reviews, live comments). Returns true when the report was sent.
Future<bool> showReportSheet({
  required BuildContext context,
  required WidgetRef ref,
  required SafetyReport Function(ReportReason reason, String details) build,
  required ReportTarget target,
  String? title,
  bool hideAfter = false,
}) async {
  if (!await _ensureSignedIn(context, ref)) return false;
  if (!context.mounted) return false;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final palette = context.atelier;
  final sent = await showAtelierSheet<bool>(
    context: context,
    title: title ?? context.tr(SafetyL10n.report),
    subtitle: context.tr(
      target.isAi ? SafetyL10n.reportAiSubtitle : SafetyL10n.reportSubtitle,
    ),
    builder: (_) => _ReportForm(build: build, target: target, hide: hideAfter),
  );
  if (sent != true) return false;
  final text = context.mounted
      ? context.tr(
          hideAfter ? SafetyL10n.reportSentHidden : SafetyL10n.reportSent,
        )
      : 'Report sent.';
  if (messenger != null) {
    showAtelierToastOn(
      messenger,
      palette,
      text,
      tone: AtelierTone.emerald,
      icon: PhosphorIconsLight.check,
    );
  }
  return true;
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({
    required this.build,
    required this.target,
    required this.hide,
  });

  final SafetyReport Function(ReportReason reason, String details) build;
  final ReportTarget target;
  final bool hide;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  final _details = TextEditingController();
  ReportReason? _reason;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null) {
      setState(() => _error = context.tr(SafetyL10n.chooseReason));
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await ref
        .read(safetyProvider.notifier)
        .report(widget.build(reason, _details.text), hide: widget.hide);
    if (!mounted) return;
    if (result case ResultFailure(:final failure)) {
      setState(() {
        _sending = false;
        // 400 (own content) and 429 (too many reports) carry the server's
        // own wording; anything else gets the generic retry line.
        _error = failure is ValidationFailure && failure.message.isNotEmpty
            ? failure.message
            : context.tr(SafetyL10n.reportFailed);
      });
      return;
    }
    AppHaptics.success();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final reasons = ReportReason.forTarget(widget.target);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < reasons.length; i++)
          Reveal(
            index: i,
            offset: 6,
            child: Pressable(
              onTap: _sending
                  ? null
                  : () => setState(() {
                      _reason = reasons[i];
                      _error = null;
                    }),
              semanticLabel: _reasonLabel(context, reasons[i]),
              child: Container(
                margin: const EdgeInsets.only(bottom: 5),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: _reason == reasons[i]
                      ? p.goldSoft
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AtelierRadius.md),
                  border: Border.all(
                    color: _reason == reasons[i] ? p.gold : p.hairline,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _reason == reasons[i]
                          ? PhosphorIconsFill.radioButton
                          : PhosphorIconsLight.circle,
                      size: 18,
                      color: _reason == reasons[i] ? p.gold : p.muted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _reasonLabel(context, reasons[i]),
                        style: AtelierType.label(p.ink, size: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        AtelierTextField(
          controller: _details,
          label: context.tr(SafetyL10n.detailsHint),
          maxLines: 4,
          minLines: 2,
          enabled: !_sending,
          textCapitalization: TextCapitalization.sentences,
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: AtelierType.caption(p.ruby, size: 12.5)),
        ],
        const SizedBox(height: 12),
        AtelierButton(
          label: context.tr(SafetyL10n.sendReport),
          icon: PhosphorIconsLight.flag,
          variant: AtelierButtonVariant.danger,
          loading: _sending,
          expand: true,
          onPressed: _sending ? null : _send,
        ),
      ],
    );
  }
}

/// Confirms and blocks [userId]. Returns true when blocked.
Future<bool> confirmBlockUser({
  required BuildContext context,
  required WidgetRef ref,
  required String userId,
  required String name,
}) async {
  if (userId.isEmpty) return false;
  final shown = _displayName(context, name);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final palette = context.atelier;
  final ok = await showAtelierConfirm(
    context: context,
    title: context.tr(SafetyL10n.blockTitle, {'name': shown}),
    message: context.tr(SafetyL10n.blockBody),
    confirmLabel: context.tr(SafetyL10n.blockConfirm),
    cancelLabel: context.tr(CoreL10n.cancel),
    destructive: true,
    icon: PhosphorIconsLight.prohibit,
  );
  if (!ok || !context.mounted) return false;
  AppHaptics.heavy();
  final failedText = context.tr(SafetyL10n.blockFailed, {'name': shown});
  final doneText = context.tr(SafetyL10n.blocked, {'name': shown});
  final result = await ref
      .read(safetyProvider.notifier)
      .block(userId, name.trim());
  final blocked = result is Success;
  if (messenger != null) {
    showAtelierToastOn(
      messenger,
      palette,
      blocked ? doneText : failedText,
      tone: AtelierTone.ruby,
      icon: blocked ? PhosphorIconsLight.prohibit : PhosphorIconsLight.warning,
    );
  }
  return blocked;
}

Future<void> unblockUser({
  required BuildContext context,
  required WidgetRef ref,
  required String userId,
  required String name,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final palette = context.atelier;
  final shown = _displayName(context, name);
  final text = context.tr(SafetyL10n.unblocked, {'name': shown});
  final failedText = context.tr(SafetyL10n.unblockFailed, {'name': shown});
  final result = await ref.read(safetyProvider.notifier).unblock(userId);
  final ok = result is Success;
  if (messenger != null) {
    showAtelierToastOn(
      messenger,
      palette,
      ok ? text : failedText,
      tone: ok ? AtelierTone.emerald : AtelierTone.ruby,
      icon: ok ? PhosphorIconsLight.check : PhosphorIconsLight.warning,
    );
  }
}

enum _PersonAction { report, block, unblock }

/// "Report / Block" choices for a person (chat header, live comment).
Future<void> showPersonSafetyOptions({
  required BuildContext context,
  required WidgetRef ref,
  required String userId,
  required String name,
  required SafetyReport Function(ReportReason reason, String details) report,
  ReportTarget target = ReportTarget.user,
  String? reportLabel,
  bool hideAfterReport = false,
}) async {
  final shown = _displayName(context, name);
  final blocked = ref.read(safetyProvider).isBlocked(userId);
  final action = await showAtelierOptions<_PersonAction>(
    context: context,
    title: shown,
    options: [
      AtelierOption(
        value: _PersonAction.report,
        label:
            reportLabel ?? context.tr(SafetyL10n.reportUser, {'name': shown}),
        icon: PhosphorIconsLight.flag,
        destructive: true,
      ),
      if (userId.isNotEmpty)
        blocked
            ? AtelierOption(
                value: _PersonAction.unblock,
                label: context.tr(SafetyL10n.unblock),
                icon: PhosphorIconsLight.lockSimpleOpen,
              )
            : AtelierOption(
                value: _PersonAction.block,
                label: context.tr(SafetyL10n.block, {'name': shown}),
                icon: PhosphorIconsLight.prohibit,
                destructive: true,
              ),
    ],
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case _PersonAction.report:
      await showReportSheet(
        context: context,
        ref: ref,
        build: report,
        target: target,
        title: reportLabel,
        hideAfter: hideAfterReport,
      );
    case _PersonAction.block:
      await confirmBlockUser(
        context: context,
        ref: ref,
        userId: userId,
        name: name,
      );
    case _PersonAction.unblock:
      await unblockUser(context: context, ref: ref, userId: userId, name: name);
  }
}

/// Settings sheet listing blocked people with Unblock.
Future<void> showBlockedUsersSheet(BuildContext context) {
  return showAtelierSheet<void>(
    context: context,
    title: context.tr(SafetyL10n.blockedUsers),
    subtitle: context.tr(SafetyL10n.blockedUsersCaption),
    builder: (_) => const _BlockedUsersList(),
  );
}

class _BlockedUsersList extends ConsumerWidget {
  const _BlockedUsersList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.atelier;
    final users = ref
        .watch(safetyProvider.select((s) => s.blocked))
        .values
        .toList();
    if (users.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          context.tr(SafetyL10n.blockedUsersEmpty),
          textAlign: TextAlign.center,
          style: AtelierType.body(p.muted),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final u in users)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                AtelierMonogram(name: _displayName(context, u.name), size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _displayName(context, u.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AtelierType.label(p.ink, size: 14),
                  ),
                ),
                AtelierButton(
                  label: context.tr(SafetyL10n.unblock),
                  variant: AtelierButtonVariant.secondary,
                  compact: true,
                  onPressed: () => unblockUser(
                    context: context,
                    ref: ref,
                    userId: u.id,
                    name: u.name,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Replaces a chat composer while the other person is blocked.
class ChatBlockedBanner extends ConsumerWidget {
  const ChatBlockedBanner({
    required this.userId,
    required this.name,
    super.key,
  });

  final String userId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.atelier;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AtelierRadius.lg),
          border: Border.all(color: p.hairline),
        ),
        child: Row(
          children: [
            Icon(PhosphorIconsLight.prohibit, size: 18, color: p.ruby),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr(SafetyL10n.blockedBanner, {
                  'name': _displayName(context, name),
                }),
                style: AtelierType.body(p.inkSoft, size: 13),
              ),
            ),
            AtelierButton(
              label: context.tr(SafetyL10n.unblock),
              variant: AtelierButtonVariant.secondary,
              compact: true,
              onPressed: () => unblockUser(
                context: context,
                ref: ref,
                userId: userId,
                name: name,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Overflow button for a chat header: report / block the other person.
class ChatSafetyMenuButton extends ConsumerWidget {
  const ChatSafetyMenuButton({
    required this.peerUserId,
    required this.peerName,
    required this.threadId,
    super.key,
  });

  final String peerUserId;
  final String peerName;
  final String threadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.atelier;
    return IconButton(
      tooltip: context.tr(SafetyL10n.moreOptions),
      icon: Icon(PhosphorIconsLight.dotsThreeVertical, color: p.inkSoft),
      onPressed: () => showPersonSafetyOptions(
        context: context,
        ref: ref,
        userId: peerUserId,
        name: peerName,
        report: (reason, details) => SafetyReport(
          target: ReportTarget.user,
          targetId: peerUserId,
          reportedUserId: peerUserId,
          reason: reason,
          details: details,
          context: {'chatThread': threadId, 'peerName': peerName},
        ),
      ),
    );
  }
}
