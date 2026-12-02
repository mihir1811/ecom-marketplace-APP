import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../../core/error/result.dart';
import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/workspace_mode.dart';
import '../../../../core/widgets/navigation/top_bar/top_bar_create_action.dart';
import '../../application/help_center_provider.dart';
import '../../domain/models/help_question.dart';
import '../../../seller/presentation/atelier/atelier_components.dart';
import '../../../seller/presentation/atelier/atelier_feedback.dart';
import '../../../seller/presentation/atelier/atelier_motion.dart';
import '../../../seller/presentation/atelier/atelier_studio.dart';
import '../../../seller/presentation/atelier/atelier_theme.dart';

/// Help center shared by the buyer and seller shells: pick a topic (or
/// start blank) to ask support, then follow every question from "awaiting
/// review" to the team's reply. Wording follows the side the user is on.
class HelpCenterScreen extends ConsumerStatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  // Draft lives here so closing the composer never loses what was typed.
  HelpIssueType? _issueType;
  final _subjectCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  HelpQuestionStatus? _filter;
  final Set<String> _expanded = {};
  final Set<String> _closing = {};

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() =>
      ref.read(helpQuestionListProvider.notifier).refresh();

  Future<void> _compose([HelpIssueType? type]) async {
    if (type != null) setState(() => _issueType = type);
    final submitted = await showAtelierSheet<bool>(
      context: context,
      title: context.tr(RemainingL10n.newQuestion),
      builder: (_) => _QuestionComposer(
        initialType: _issueType,
        subjectCtrl: _subjectCtrl,
        messageCtrl: _messageCtrl,
        onTypeChanged: (t) => _issueType = t,
      ),
    );
    if (!mounted) return;
    if (submitted == true) {
      setState(() {
        _issueType = null;
        _subjectCtrl.clear();
        _messageCtrl.clear();
        _filter = null;
      });
      showAtelierToast(
        context,
        context.tr(RemainingL10n.questionSubmitted),
        tone: AtelierTone.emerald,
      );
    } else {
      setState(() {});
    }
  }

  Future<void> _closeQuestion(HelpQuestion question) async {
    final confirmed = await showAtelierConfirm(
      context: context,
      title: context.tr(RemainingL10n.closeQuestion),
      message: context.tr(RemainingL10n.thisWillMarkTheTicketAsClosed),
      confirmLabel: context.tr(RemainingL10n.close),
      cancelLabel: context.tr(RemainingL10n.cancel),
      icon: PhosphorIconsLight.lockSimple,
    );
    if (!confirmed || !mounted) return;

    setState(() => _closing.add(question.id));
    final result = await ref
        .read(helpCenterMutationProvider.notifier)
        .close(id: question.id);
    if (!mounted) return;
    setState(() => _closing.remove(question.id));

    switch (result) {
      case Success():
        AppHaptics.success();
        showAtelierToast(context, context.tr(RemainingL10n.questionClosed));
      case ResultFailure(failure: final failure):
        AppHaptics.error();
        showAtelierToast(context, failure.message, tone: AtelierTone.ruby);
    }
  }

  void _toggle(String id) {
    AppHaptics.selection();
    setState(
      () => _expanded.contains(id) ? _expanded.remove(id) : _expanded.add(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final listState = ref.watch(helpQuestionListProvider);
    final items = listState.items;
    int count(HelpQuestionStatus s) => items.where((q) => q.status == s).length;
    final openCount = count(HelpQuestionStatus.open);
    final answeredCount = count(HelpQuestionStatus.answered);
    final closedCount = count(HelpQuestionStatus.closed);
    final visible = _filter == null
        ? items
        : items.where((q) => q.status == _filter).toList();
    final hasDraft =
        _subjectCtrl.text.trim().isNotEmpty ||
        _messageCtrl.text.trim().isNotEmpty;

    final seller = currentWorkspace(context) == AppWorkspace.seller;

    final page = AtelierPage(
      onRefresh: _refresh,
      maxWidth: 1080,
      onNearEnd: listState.errorMessage == null
          ? () => ref.read(helpQuestionListProvider.notifier).loadMore()
          : null,
      children: [
        Reveal(
          index: 1,
          child: _TopicDropdown(seller: seller, onPick: _compose),
        ),
        const SizedBox(height: AtelierSpace.s32),
        Reveal(
          index: 2,
          child: AtelierSectionHeader(
            title: context.tr(RemainingL10n.yourQuestions),
          ),
        ),
        const SizedBox(height: AtelierSpace.s16),
        if (items.isNotEmpty) ...[
          Reveal(
            index: 3,
            child: AtelierSegmented<HelpQuestionStatus?>(
              selected: _filter,
              onChanged: (v) => setState(() => _filter = v),
              dense: true,
              segments: [
                AtelierSegment(
                  value: null,
                  label: context.tr(RemainingL10n.all),
                  count: items.length,
                ),
                AtelierSegment(
                  value: HelpQuestionStatus.open,
                  label: HelpQuestionStatus.open.label,
                  icon: PhosphorIconsLight.clock,
                  count: openCount,
                ),
                AtelierSegment(
                  value: HelpQuestionStatus.answered,
                  label: HelpQuestionStatus.answered.label,
                  icon: PhosphorIconsLight.envelopeSimpleOpen,
                  count: answeredCount,
                ),
                AtelierSegment(
                  value: HelpQuestionStatus.closed,
                  label: HelpQuestionStatus.closed.label,
                  icon: PhosphorIconsLight.lockSimple,
                  count: closedCount,
                ),
              ],
            ),
          ),
          const SizedBox(height: AtelierSpace.s16),
        ],
        ..._tickets(listState, visible),
      ],
    );

    return TopBarCreateAction(
      create: TopBarCreate(
        label: hasDraft ? 'Draft' : 'Ask',
        tooltip: hasDraft
            ? 'Continue your draft'
            : context.tr(RemainingL10n.newQuestion),
        icon: hasDraft
            ? PhosphorIconsLight.notePencil
            : PhosphorIconsLight.plus,
        onPressed: _compose,
      ),
      child: ColoredBox(color: p.canvas, child: page),
    );
  }

  List<Widget> _tickets(HelpQuestionListState s, List<HelpQuestion> visible) {
    if (s.isLoading && s.items.isEmpty) {
      return const [AtelierSkeletonList(count: 3, height: 112)];
    }
    if (s.errorMessage != null && s.items.isEmpty) {
      return [
        AtelierErrorState(
          compact: true,
          title: 'Couldn’t load your questions',
          message: s.errorMessage!,
          onRetry: _refresh,
        ),
      ];
    }
    if (s.items.isEmpty) {
      return [
        AtelierCard(
          child: AtelierEmptyState(
            compact: true,
            icon: PhosphorIconsLight.chats,
            title: 'No questions yet',
            message: context.tr(RemainingL10n.noQuestionsYetSubmitOneAboveAnd),
            actionLabel: context.tr(RemainingL10n.newQuestion),
            onAction: _compose,
          ),
        ),
      ];
    }
    return [
      if (visible.isEmpty)
        AtelierEmptyState(
          compact: true,
          icon: PhosphorIconsLight.funnelX,
          title: 'Nothing here',
          message:
              'No ${_filter?.label.toLowerCase() ?? ''} questions right now.',
          actionLabel: 'Show all',
          onAction: () => setState(() => _filter = null),
        ),
      for (var i = 0; i < visible.length; i++)
        Padding(
          key: ValueKey(visible[i].id),
          padding: const EdgeInsets.only(bottom: AtelierSpace.s12),
          child: Reveal(
            index: i,
            child: _TicketCard(
              ticket: visible[i],
              expanded: _expanded.contains(visible[i].id),
              closing: _closing.contains(visible[i].id),
              onToggle: () => _toggle(visible[i].id),
              onClose: visible[i].canClose
                  ? () => _closeQuestion(visible[i])
                  : null,
            ),
          ),
        ),
      if (s.errorMessage != null) ...[
        const SizedBox(height: AtelierSpace.s4),
        AtelierNotice(
          text: s.errorMessage!,
          tone: AtelierTone.ruby,
          icon: PhosphorIconsLight.cloudSlash,
          actionLabel: context.tr(RemainingL10n.retry),
          onAction: () =>
              ref.read(helpQuestionListProvider.notifier).loadMore(),
        ),
      ],
      if (s.hasMore)
        Padding(
          padding: const EdgeInsets.only(top: AtelierSpace.s8),
          child: Center(
            child: AnimatedSwitcher(
              duration: AtelierMotion.base,
              child: s.isLoadingMore
                  ? Padding(
                      key: const ValueKey('loading'),
                      padding: const EdgeInsets.all(AtelierSpace.s12),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.atelier.gold,
                        ),
                      ),
                    )
                  : AtelierButton(
                      key: const ValueKey('more'),
                      label: context.tr(RemainingL10n.loadMore),
                      icon: PhosphorIconsLight.caretDown,
                      variant: AtelierButtonVariant.secondary,
                      compact: true,
                      onPressed: () => ref
                          .read(helpQuestionListProvider.notifier)
                          .loadMore(),
                    ),
            ),
          ),
        ),
    ];
  }
}

IconData _issueIcon(HelpIssueType type) => switch (type) {
  HelpIssueType.accountIssues => PhosphorIconsLight.userGear,
  HelpIssueType.billingPayments => PhosphorIconsLight.money,
  HelpIssueType.technicalIssues => PhosphorIconsLight.wrench,
  HelpIssueType.featureRequests => PhosphorIconsLight.lightbulb,
  HelpIssueType.generalInquiry => PhosphorIconsLight.question,
  HelpIssueType.others => PhosphorIconsLight.dotsThree,
};

String _issueHint(HelpIssueType type, {required bool seller}) => switch (type) {
  HelpIssueType.accountIssues => 'Sign-in, verification, profile',
  HelpIssueType.billingPayments =>
    seller ? 'Payouts, invoices, charges' : 'Payments, refunds, charges',
  HelpIssueType.technicalIssues => 'Errors, bugs, odd behaviour',
  HelpIssueType.featureRequests =>
    seller ? 'Ideas to improve your studio' : 'Ideas to improve GemWorld',
  HelpIssueType.generalInquiry =>
    seller ? 'Anything about selling here' : 'Anything about buying here',
  HelpIssueType.others => 'Something else entirely',
};

(AtelierTone, IconData) _statusLook(HelpQuestionStatus s) => switch (s) {
  HelpQuestionStatus.open => (AtelierTone.amber, PhosphorIconsLight.clock),
  HelpQuestionStatus.answered => (
    AtelierTone.emerald,
    PhosphorIconsLight.envelopeSimpleOpen,
  ),
  HelpQuestionStatus.closed => (
    AtelierTone.neutral,
    PhosphorIconsLight.lockSimple,
  ),
};

/// "What do you need help with?" as a dropdown: tap to list the topics,
/// pick one to start a question about it.
class _TopicDropdown extends StatefulWidget {
  const _TopicDropdown({required this.seller, required this.onPick});

  final bool seller;
  final ValueChanged<HelpIssueType> onPick;

  @override
  State<_TopicDropdown> createState() => _TopicDropdownState();
}

class _TopicDropdownState extends State<_TopicDropdown> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    return AtelierCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AtelierRadius.lg),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(
                children: [
                  Icon(PhosphorIconsLight.headset, size: 20, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'What do you need help with?',
                      style: AtelierType.title(p.ink, size: 14.5),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: AtelierMotion.base,
                    child: Icon(PhosphorIconsLight.caretDown, color: p.muted),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AtelierMotion.base,
            curve: AtelierMotion.emphasized,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 1, color: p.hairline),
                      for (final type in HelpIssueType.values)
                        InkWell(
                          onTap: () {
                            setState(() => _open = false);
                            widget.onPick(type);
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                            child: Row(
                              children: [
                                AtelierIconBadge(
                                  icon: _issueIcon(type),
                                  size: 32,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        type.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AtelierType.label(
                                          p.ink,
                                          size: 13.5,
                                        ),
                                      ),
                                      Text(
                                        _issueHint(type, seller: widget.seller),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AtelierType.caption(
                                          p.muted,
                                          size: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  PhosphorIconsLight.caretRight,
                                  size: 18,
                                  color: p.gold,
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.ticket,
    required this.expanded,
    required this.closing,
    required this.onToggle,
    this.onClose,
  });

  final HelpQuestion ticket;
  final bool expanded;
  final bool closing;
  final VoidCallback onToggle;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final (tone, statusIcon) = _statusLook(ticket.status);
    final isOpen = ticket.status == HelpQuestionStatus.open;
    final replied = ticket.hasAdminReply;
    final answer = ticket.answer?.trim() ?? '';

    return AtelierCard(
      padding: EdgeInsets.zero,
      borderColor: expanded ? p.gold.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onTap: onToggle,
            scale: 0.99,
            semanticLabel:
                '${ticket.subject}, ${ticket.status.label}. '
                '${expanded ? 'Collapse' : 'Expand'}',
            borderRadius: BorderRadius.circular(AtelierRadius.lg),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtelierIconBadge(
                    icon: _issueIcon(ticket.issueType),
                    tone: tone == AtelierTone.neutral ? AtelierTone.gold : tone,
                    size: 40,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.subject,
                          maxLines: expanded ? 4 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: AtelierType.title(p.ink, size: 15),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${ticket.issueType.label}  ·  ${ticket.createdAtLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AtelierType.caption(p.muted, size: 11.5),
                        ),
                        AnimatedSize(
                          duration: AtelierMotion.base,
                          curve: AtelierMotion.emphasized,
                          alignment: Alignment.topLeft,
                          child: expanded
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    ticket.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AtelierType.body(
                                      p.inkSoft,
                                      size: 13,
                                    ),
                                  ),
                                ),
                        ),
                        if (!expanded && replied) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                PhosphorIconsLight.headset,
                                size: 14,
                                color: p.emerald,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Support replied — tap to read',
                                  style: AtelierType.label(p.emerald, size: 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AtelierPill(
                        label: ticket.status.label,
                        tone: tone,
                        icon: statusIcon,
                        dense: true,
                      ),
                      const SizedBox(height: 8),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: AtelierMotion.base,
                        curve: AtelierMotion.emphasized,
                        child: Icon(
                          PhosphorIconsLight.caretDown,
                          size: 20,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AtelierMotion.slow,
            curve: AtelierMotion.emphasized,
            alignment: Alignment.topCenter,
            child: !expanded
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AtelierHairline(),
                        const SizedBox(height: 12),
                        Text(
                          'YOUR QUESTION',
                          style: AtelierType.overline(p.muted),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          ticket.body,
                          style: AtelierType.body(p.inkSoft, size: 13.5),
                        ),
                        const SizedBox(height: 12),
                        if (replied)
                          Reveal(
                            child: _ReplyPanel(
                              answer: answer,
                              meta: [
                                context.tr(RemainingL10n.adminReply),
                                if (ticket.answeredAtLabel != null)
                                  ticket.answeredAtLabel!,
                                if (ticket.answeredBy?.name != null)
                                  ticket.answeredBy!.name,
                              ].join(' · '),
                            ),
                          )
                        else if (isOpen)
                          Row(
                            children: [
                              const AtelierPulseDot(tone: AtelierTone.amber),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr(RemainingL10n.awaitingAdminReview),
                                  style: AtelierType.caption(
                                    p.inkSoft,
                                    size: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (onClose != null) ...[
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AtelierButton(
                              label: context.tr(
                                RemainingL10n.closeQuestionAction,
                              ),
                              icon: PhosphorIconsLight.lockSimple,
                              variant: AtelierButtonVariant.secondary,
                              compact: true,
                              loading: closing,
                              onPressed: onClose,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReplyPanel extends StatelessWidget {
  const _ReplyPanel({required this.answer, required this.meta});

  final String answer;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.emerald.withValues(alpha: p.isDark ? 0.1 : 0.05),
        borderRadius: BorderRadius.circular(AtelierRadius.md),
        border: Border.all(color: p.emerald.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AtelierIconBadge(
                icon: PhosphorIconsLight.headset,
                tone: AtelierTone.emerald,
                size: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  meta,
                  style: AtelierType.label(p.emerald, size: 12),
                ),
              ),
            ],
          ),
          if (answer.isNotEmpty) ...[
            const SizedBox(height: 8),
            SelectableText(answer, style: AtelierType.body(p.ink, size: 14)),
          ],
        ],
      ),
    );
  }
}

/// New-question form shown in a sheet. Writes straight into the screen's
/// controllers so a dismissed sheet keeps its draft.
class _QuestionComposer extends ConsumerStatefulWidget {
  const _QuestionComposer({
    required this.initialType,
    required this.subjectCtrl,
    required this.messageCtrl,
    required this.onTypeChanged,
  });

  final HelpIssueType? initialType;
  final TextEditingController subjectCtrl;
  final TextEditingController messageCtrl;
  final ValueChanged<HelpIssueType?> onTypeChanged;

  @override
  ConsumerState<_QuestionComposer> createState() => _QuestionComposerState();
}

class _QuestionComposerState extends ConsumerState<_QuestionComposer> {
  static const _maxLength = 5000;

  late HelpIssueType? _type = widget.initialType;
  bool _submitting = false;
  bool _tried = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    widget.messageCtrl.addListener(_onText);
    widget.subjectCtrl.addListener(_onText);
  }

  @override
  void dispose() {
    widget.messageCtrl.removeListener(_onText);
    widget.subjectCtrl.removeListener(_onText);
    super.dispose();
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  bool get _valid =>
      _type != null &&
      widget.subjectCtrl.text.trim().isNotEmpty &&
      widget.messageCtrl.text.trim().isNotEmpty;

  Future<void> _submit() async {
    final subject = widget.subjectCtrl.text.trim();
    final message = widget.messageCtrl.text.trim();
    if (!_valid) {
      AppHaptics.warning();
      setState(() => _tried = true);
      return;
    }

    setState(() {
      _submitting = true;
      _failure = null;
    });
    final result = await ref
        .read(helpCenterMutationProvider.notifier)
        .create(issueType: _type!, subject: subject, body: message);
    if (!mounted) return;

    switch (result) {
      case Success():
        AppHaptics.success();
        Navigator.of(context).pop(true);
      case ResultFailure(failure: final failure):
        AppHaptics.error();
        setState(() {
          _submitting = false;
          _failure = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final length = widget.messageCtrl.text.length;
    final typeError = _tried && _type == null
        ? context.tr(RemainingL10n.selectIssueType)
        : null;
    final subjectError = _tried && widget.subjectCtrl.text.trim().isEmpty
        ? '${context.tr(RemainingL10n.subject)} is required'
        : null;
    final messageError = _tried && widget.messageCtrl.text.trim().isEmpty
        ? '${context.tr(RemainingL10n.message)} is required'
        : null;

    return PopScope(
      canPop: !_submitting,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Reveal(
            child: Text(
              context.tr(RemainingL10n.issueType).toUpperCase(),
              style: AtelierType.overline(typeError != null ? p.ruby : p.muted),
            ),
          ),
          const SizedBox(height: 8),
          Reveal(
            index: 1,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final type in HelpIssueType.values)
                  AtelierChoiceChip(
                    label: type.label,
                    icon: _issueIcon(type),
                    selected: _type == type,
                    onTap: _submitting
                        ? () {}
                        : () {
                            setState(() => _type = type);
                            widget.onTypeChanged(type);
                          },
                  ),
              ],
            ),
          ),
          AtelierFieldError(error: typeError),
          const SizedBox(height: 14),
          Reveal(
            index: 2,
            child: AtelierTextField(
              controller: widget.subjectCtrl,
              label: context.tr(RemainingL10n.subject),
              hint: 'A short summary, e.g. “Payout not received”',
              error: subjectError,
              enabled: !_submitting,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
            ),
          ),
          const SizedBox(height: 12),
          Reveal(
            index: 3,
            child: AtelierTextField(
              controller: widget.messageCtrl,
              label: context.tr(RemainingL10n.message),
              hint:
                  'What happened, what you expected, and any order or '
                  'stock numbers involved.',
              error: messageError,
              enabled: !_submitting,
              minLines: 6,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$length / $_maxLength',
              style: AtelierType.figure(
                length > _maxLength * 0.9 ? p.amber : p.muted,
                size: 11,
                weight: FontWeight.w500,
              ),
            ),
          ),
          AnimatedSize(
            duration: AtelierMotion.base,
            curve: AtelierMotion.emphasized,
            child: _failure == null && !(_tried && !_valid)
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: AtelierNotice(
                      text: _failure ?? context.tr(RemainingL10n.fillAllFields),
                      tone: _failure != null
                          ? AtelierTone.ruby
                          : AtelierTone.amber,
                      icon: _failure != null
                          ? PhosphorIconsLight.cloudSlash
                          : PhosphorIconsLight.info,
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 4,
            child: AtelierButton(
              label: context.tr(RemainingL10n.submitQuestion),
              icon: PhosphorIconsLight.paperPlaneRight,
              variant: AtelierButtonVariant.gold,
              loading: _submitting,
              expand: true,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
