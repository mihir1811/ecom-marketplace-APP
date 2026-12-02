import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../../core/theme/luxe_tokens.dart';
import '../../../buyer/presentation/maison/maison_kit.dart';
import '../../../seller/presentation/atelier/atelier_motion.dart';
import '../../../seller/presentation/atelier/atelier_studio.dart';
import '../../../seller/presentation/atelier/atelier_theme.dart';
import '../../domain/models/rewards.dart';
import '../rewards_format.dart';

/// Everything about the buyer's points in one compact dark card: balance
/// and its rupee value, spend status, club progress and the current rates.
class RewardsBalanceCard extends StatelessWidget {
  const RewardsBalanceCard({required this.rewards, super.key});

  final RewardsSummary rewards;

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final soft = p.onOnyx.withValues(alpha: 0.6);
    final settings = rewards.settings;
    final club = rewards.club;

    // No pill while the balance is empty.
    final _StatusPill? status = !settings.enabled
        ? _StatusPill(
            label: 'Paused',
            color: p.amber,
            icon: PhosphorIconsLight.pauseCircle,
          )
        : rewards.canSpend
        ? _StatusPill(
            label: 'Ready to use',
            color: p.emerald,
            icon: PhosphorIconsLight.checkCircle,
          )
        : rewards.balance <= 0
        ? null
        : _StatusPill(
            label: '${rewardPointsLabel(rewards.pointsToUnlock)} to unlock',
            color: p.gold,
            icon: PhosphorIconsLight.lockSimple,
          );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AtelierRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [LuxeStage.vault, LuxeStage.vaultBottom],
        ),
        border: Border.all(color: p.gold.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Balance + status.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('REWARD POINTS', style: AtelierType.overline(soft)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          CountUpText(
                            rewardPointsCount(rewards.balance),
                            duration: const Duration(milliseconds: 1200),
                            style: AtelierType.display(
                              p.onOnyx,
                              size: 34,
                              weight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            rewards.balance == 1 ? 'pt' : 'pts',
                            style: AtelierType.label(p.gold, size: 13),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Worth ${maisonInr(rewards.balanceValueInr)} at checkout',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AtelierType.caption(soft, size: 12),
                    ),
                  ],
                ),
              ),
              if (status != null) ...[const SizedBox(width: 8), status],
            ],
          ),
          if (club.hasClubs) ...[
            const SizedBox(height: 8),
            _ClubLine(status: club, soft: soft),
          ],
          if (settings.enabled) ...[
            const SizedBox(height: 8),
            Container(height: 1, color: p.onOnyx.withValues(alpha: 0.1)),
            const SizedBox(height: 8),
            Text(
              'Earn 1 pt per '
              '${atelierMoney(settings.earnRupeesPerPoint, symbol: '₹')}'
              '  ·  1 pt = ${maisonInr(settings.pointValueInr)}',
              maxLines: 2,
              style: AtelierType.caption(soft, size: 12),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Silver club · 12 pts lifetime" over a ladder of every club, so the
/// buyer sees all levels and how far along each one they are.
class _ClubLine extends StatelessWidget {
  const _ClubLine({required this.status, required this.soft});

  final RewardClubStatus status;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final current = status.current;
    final next = status.next;
    final accent = Color(current?.color ?? next?.color ?? 0xFFA8A9AD);
    final toNext =
        status.pointsToNext ??
        (next == null ? 0 : next.minPoints - status.lifetimePoints);
    final trailing = next == null
        ? 'Top club'
        : '${rewardPointsLabel(toNext < 0 ? 0 : toNext)} to ${next.name}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIconsLight.medal,
              size: 15,
              color: current == null ? soft : accent,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                '${current == null ? 'No club yet' : '${current.name} club'}'
                ' · ${rewardPointsLabel(status.lifetimePoints)} lifetime',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AtelierType.label(p.onOnyx, size: 12.5),
              ),
            ),
            const SizedBox(width: 6),
            Text(trailing, style: AtelierType.caption(soft, size: 11.5)),
          ],
        ),
        const SizedBox(height: 8),
        _ClubLadder(status: status, soft: soft),
      ],
    );
  }
}

/// One segment per club, lowest first: each fills from the previous club's
/// threshold (or 0) up to its own, and is labelled with the club's name and
/// the lifetime points it needs.
class _ClubLadder extends StatelessWidget {
  const _ClubLadder({required this.status, required this.soft});

  final RewardClubStatus status;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    final p = context.atelier;
    final clubs = [...status.clubs]
      ..sort((a, b) => a.minPoints.compareTo(b.minPoints));
    final pts = status.lifetimePoints;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < clubs.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Builder(
              builder: (context) {
                final club = clubs[i];
                final from = i == 0 ? 0 : clubs[i - 1].minPoints;
                final span = club.minPoints - from;
                final fill = span <= 0
                    ? (pts >= club.minPoints ? 1.0 : 0.0)
                    : ((pts - from) / span).clamp(0.0, 1.0).toDouble();
                final reached = pts >= club.minPoints;
                final isCurrent = status.current?.id == club.id;
                final color = Color(club.color);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AtelierRadius.pill),
                      child: LinearProgressIndicator(
                        value: fill,
                        minHeight: 4,
                        backgroundColor: p.onOnyx.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: reached ? color : Colors.transparent,
                            border: Border.all(color: color, width: 1),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            club.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                AtelierType.label(
                                  reached ? p.onOnyx : soft,
                                  size: 11,
                                ).copyWith(
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : null,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      club.hasBonus
                          ? '${rewardPointsLabel(club.minPoints)} · ${_multiplier(club.earnMultiplier)}'
                          : rewardPointsLabel(club.minPoints),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AtelierType.caption(soft, size: 10),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  static String _multiplier(double m) =>
      '${m == m.roundToDouble() ? m.toInt() : m}×';
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AtelierRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AtelierType.label(color, size: 11),
            ),
          ),
        ],
      ),
    );
  }
}
