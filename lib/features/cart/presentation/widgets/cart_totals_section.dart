import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/luxe_tokens.dart';
import '../../../../core/utils/app_currency.dart';
import '../../../../core/utils/format_catalog_price.dart';
import '../../../../core/widgets/luxe/luxe_feedback.dart';
import '../../../payment/application/payment_checkout_provider.dart';
import '../../../rewards/application/rewards_provider.dart';
import '../../../rewards/domain/models/rewards.dart';
import '../../../rewards/domain/reward_points_preview.dart';
import '../../../rewards/presentation/rewards_format.dart';
import '../../../wallet/application/wallet_provider.dart';
import '../../application/cart_provider.dart';
import '../../application/fees_providers.dart';
import '../../domain/models/cart_order_estimate.dart';
import '../../domain/models/fee_rule.dart';
import 'cart_section_card.dart';

/// Order summary card — merchandise from cart summary, fees from `GET /fees`.
class CartTotalsSection extends ConsumerWidget {
  const CartTotalsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(exchangeRateProvider);
    final totals = ref.watch(cartTotalsProvider);
    final summary = ref.watch(cartSummaryProvider);
    final items = ref.watch(cartProvider.select((s) => s.items));
    final availableItems = items.where((i) => i.isAvailable).toList();
    final merchandiseUsd = ref.watch(cartAvailableMerchandiseUsdProvider);
    final feesAsync = ref.watch(activeFeesProvider);
    final fees = feesAsync.value ?? FeeRulesCatalog.empty;
    final wantVerification = ref.watch(
      paymentCheckoutProvider.select((s) => s.wantGemworldVerification),
    );
    final useWallet = ref.watch(
      paymentCheckoutProvider.select((s) => s.useWallet),
    );
    final usePoints = ref.watch(
      paymentCheckoutProvider.select((s) => s.usePoints),
    );
    final walletBalance = ref.watch(walletProvider).value?.balance ?? 0;
    final rewards = ref.watch(rewardsProvider).value;

    final lines = availableItems
        .map(
          (item) => CartLineForFees(
            productType: item.productType,
            amountUsd: item.displayPriceUsd,
          ),
        )
        .toList();

    final estimate = CartOrderEstimate.compute(
      merchandiseUsd: merchandiseUsd,
      exchangeRate: totals.exchangeRate,
      wantVerification: wantVerification && fees.offersGemworldVerification,
      fees: fees,
      lines: lines,
      apiTotalInr: summary.totalInr,
      apiTotalUsd: summary.totalUsd,
    );

    final split = CheckoutSplitPreview.compute(
      totalInr: estimate.totalInr,
      itemsInr: estimate.merchandiseInr,
      rewards: rewards,
      usePoints: usePoints && (rewards?.canSpend ?? false),
      walletBalance: walletBalance,
      useWallet: useWallet,
    );

    final unavailableCount = items.length - availableItems.length;
    final availableSubtotalUsd = availableItems.fold<double>(
      0,
      (sum, e) => sum + e.displayPriceUsd,
    );
    // Prefer API subtotal when it already matches available merchandise.
    final showItemsSubtotal =
        totals.subtotalUsd > merchandiseUsd &&
        totals.totalDiscountUsd > 0 &&
        unavailableCount == 0;

    final p = LuxePalette.of(context);
    String verificationLabel() {
      final rules = fees.ofType(FeeType.gemworldVerification);
      if (rules.isEmpty || rules.first.name.trim().isEmpty) {
        return context.tr(AccountCommerceL10n.verificationFee);
      }
      return rules.first.name;
    }

    return CartSectionCard(
      title: context.tr(AccountCommerceL10n.orderSummary),
      icon: PhosphorIconsLight.receipt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (unavailableCount > 0) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: p.caution.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$unavailableCount unavailable item'
                '${unavailableCount == 1 ? '' : 's'} excluded from total',
                style: LuxeType.label(p.caution, size: 12),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (showItemsSubtotal) ...[
            _usdOnlyRow(
              context,
              context.tr(AccountCommerceL10n.itemsSubtotal),
              totals.subtotalUsd,
            ),
            if (totals.automaticDiscountUsd > 0)
              _usdOnlyRow(
                context,
                context.tr(AccountCommerceL10n.automaticDiscount),
                -totals.automaticDiscountUsd,
                positive: true,
              ),
            if (totals.promoDiscountUsd > 0)
              _usdOnlyRow(
                context,
                context.tr(AccountCommerceL10n.promoDiscount),
                -totals.promoDiscountUsd,
                positive: true,
              ),
            if (totals.totalDiscountUsd > 0 &&
                totals.promoDiscountUsd <= 0 &&
                totals.automaticDiscountUsd <= 0)
              _usdOnlyRow(
                context,
                'Discount',
                -totals.totalDiscountUsd,
                positive: true,
              ),
          ] else if (unavailableCount > 0 &&
              availableSubtotalUsd > merchandiseUsd) ...[
            _usdOnlyRow(
              context,
              context.tr(AccountCommerceL10n.itemsSubtotal),
              availableSubtotalUsd,
            ),
          ],
          _subtotalRow(context, estimate),
          if (wantVerification && estimate.verificationUsd > 0)
            _inrRow(
              context,
              verificationLabel(),
              estimate.verificationInr,
              fallbackUsd: estimate.verificationUsd,
              hasRate: estimate.hasLiveRate,
            ),
          if (estimate.hasLiveRate) ...[
            for (final fee in estimate.feeLines)
              _inrRow(context, _feeLabel(fee), fee.amountInr, hasRate: true),
          ] else if (feesAsync.isLoading) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LuxeSkeleton(width: 120, height: 12),
                  LuxeSkeleton(width: 64, height: 12),
                ],
              ),
            ),
          ] else if (merchandiseUsd > 0) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Fees appear once the live exchange rate loads.',
                style: LuxeType.label(p.inkFaint, size: 12),
              ),
            ),
          ],
          if (summary.appliedPromoCodes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final promo in summary.appliedPromoCodes)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: ShapeDecoration(
                      color: p.accentSoft,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      promo.code,
                      style: LuxeType.label(p.accent, size: 11.5),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, color: p.hairline),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(ExperienceL10n.cartTotal),
                style: LuxeType.display(24, p.ink),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      estimate.hasLiveRate
                          ? _inrLabel(estimate.totalInr)
                          : AppCurrency.usd(estimate.totalUsd),
                      style: LuxeType.figure(
                        p.ink,
                        size: 22,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (estimate.hasLiveRate) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${AppCurrency.usd(estimate.totalUsd)} · '
                        '${estimate.liveRateLabel}',
                        textAlign: TextAlign.end,
                        style: LuxeType.label(p.inkFaint, size: 11.5),
                      ),
                    ],
                    if (estimate.totalFromApi) ...[
                      const SizedBox(height: 2),
                      Text(
                        'From cart API',
                        style: LuxeType.label(p.inkFaint, size: 11),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (estimate.hasLiveRate &&
              (split.usesPoints || split.usesWallet)) ...[
            const SizedBox(height: 8),
            if (split.usesPoints)
              _inrRow(
                context,
                'Reward points (${rewardPointsLabel(split.points.points)})',
                -split.points.amountInr,
                hasRate: true,
                positive: true,
              ),
            if (split.usesWallet)
              _inrRow(
                context,
                'Wallet',
                -split.walletInr,
                hasRate: true,
                positive: true,
              ),
            _inrRow(
              context,
              split.razorpayInr <= 0.009
                  ? context.tr(AccountCommerceL10n.amountToPay)
                  : context.tr(AccountCommerceL10n.payRazorpay),
              split.razorpayInr,
              hasRate: true,
              strong: true,
            ),
          ],
          if (split.earnPoints > 0) ...[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(PhosphorIconsLight.coins, size: 15, color: p.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'You\'ll earn about '
                      '${rewardPointsLabel(split.earnPoints)} when this order '
                      'completes${_bonusLabel(split.earnBonus)}',
                      style: LuxeType.label(p.ink, size: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _feeLabel(CartFeeLine fee) {
    final rate = fee.rateLabel;
    if (rate == null || rate.isEmpty) return fee.label;
    if (fee.label.contains('%')) return fee.label;
    return '${fee.label} ($rate%)';
  }

  Widget _subtotalRow(BuildContext context, CartOrderEstimate estimate) {
    final p = LuxePalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Subtotal', style: LuxeType.body(p.inkMuted, size: 13.5)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                estimate.hasLiveRate
                    ? _inrLabel(estimate.merchandiseInr)
                    : AppCurrency.usd(estimate.merchandiseUsd),
                style: LuxeType.figure(p.ink, size: 14.5),
              ),
              if (estimate.hasLiveRate)
                Text(
                  AppCurrency.usd(estimate.merchandiseUsd),
                  style: LuxeType.label(p.inkFaint, size: 11.5),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inrRow(
    BuildContext context,
    String label,
    double inrValue, {
    required bool hasRate,
    double? fallbackUsd,
    bool positive = false,
    bool strong = false,
  }) {
    final p = LuxePalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: strong
                  ? LuxeType.label(p.ink, size: 13.5)
                  : LuxeType.body(p.inkMuted, size: 13.5),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            hasRate ? _inrLabel(inrValue) : AppCurrency.usd(fallbackUsd ?? 0),
            style: LuxeType.figure(positive ? p.positive : p.ink, size: 14.5),
          ),
        ],
      ),
    );
  }

  Widget _usdOnlyRow(
    BuildContext context,
    String label,
    double usdValue, {
    bool positive = false,
  }) {
    final p = LuxePalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label, style: LuxeType.body(p.inkMuted, size: 13.5)),
          ),
          Text(
            AppCurrency.usd(usdValue),
            style: LuxeType.figure(positive ? p.positive : p.ink, size: 14),
          ),
        ],
      ),
    );
  }

  String _inrLabel(double amount) =>
      '${AppCurrency.inrSymbol}${formatGroupedWhole(amount.roundToDouble())}';
}

/// ` (Gold 1.5×)` when a club boosts the estimate.
String _bonusLabel(RewardClub? club) => club == null
    ? ''
    : ' (${club.name} ${rewardMultiplierLabel(club.earnMultiplier)})';
