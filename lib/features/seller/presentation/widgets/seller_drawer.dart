import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../../core/auth/auth_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/router/workspace_mode.dart';
import '../../../../core/widgets/navigation/app_nav_drawer.dart';

/// Side drawer for seller workspace screens: every seller tool, grouped by
/// intent, with the current page highlighted.
///
/// Mirrors [BuyerDrawer]: same header, same Buyer | Seller switch, same
/// "Messages & support" and "Account" groups, same footer.
class SellerDrawer extends ConsumerWidget {
  const SellerDrawer({super.key, required this.selectedRoute});

  final String selectedRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(
      authProvider.select((s) => s.isVerificationPending),
    );
    final user = ref.watch(authProvider.select((s) => s.user));
    final company = user?.sellerAccount?.companyName?.trim();
    final displayName = (company != null && company.isNotEmpty)
        ? company
        : (user?.fullName.trim().isNotEmpty == true
              ? user!.fullName
              : context.tr(NavL10n.seller));

    AppNavItem item(String route, String labelKey, IconData icon) =>
        AppNavItem(route: route, label: context.tr(labelKey), icon: icon);

    final groups = [
      AppNavGroup(
        title: context.tr(NavL10n.groupWorkspace),
        items: [
          if (!pending) ...[
            item(
              AppRouteNames.sellerDashboard,
              RemainingL10n.dashboard,
              PhosphorIconsLight.layout,
            ),
            item(
              AppRouteNames.sellerProducts,
              RemainingL10n.products,
              PhosphorIconsLight.diamond,
            ),
            item(
              AppRouteNames.sellerOrders,
              RemainingL10n.orders,
              PhosphorIconsLight.receipt,
            ),
            item(
              AppRouteNames.sellerWallet,
              RemainingL10n.wallet,
              PhosphorIconsLight.wallet,
            ),
          ],
          item(
            AppRouteNames.sellerInquiries,
            RemainingL10n.inquiries,
            PhosphorIconsLight.chats,
          ),
        ],
      ),
      AppNavGroup(
        title: context.tr(NavL10n.groupGrow),
        items: [
          if (!pending) ...[
            item(
              AppRouteNames.sellerOffers,
              RemainingL10n.offers,
              PhosphorIconsLight.tag,
            ),
            item(
              AppRouteNames.sellerInterestedBuyers,
              InterestedBuyersL10n.menu,
              PhosphorIconsLight.shoppingCartSimple,
            ),
            item(
              AppRouteNames.sellerAuctions,
              RemainingL10n.auctions,
              PhosphorIconsLight.gavel,
            ),
            item(
              AppRouteNames.sellerAnalytics,
              RemainingL10n.analytics,
              PhosphorIconsLight.chartLineUp,
            ),
            item(
              AppRouteNames.sellerPromotions,
              RemainingL10n.promotions,
              PhosphorIconsLight.gift,
            ),
            item(
              AppRouteNames.sellerSpotlight,
              SpotlightL10n.advertising,
              PhosphorIconsLight.megaphoneSimple,
            ),
          ],
          item(
            AppRouteNames.sellerReferences,
            RemainingL10n.references,
            PhosphorIconsLight.usersThree,
          ),
        ],
      ),
      AppNavGroup(
        title: context.tr(NavL10n.groupConversations),
        items: [
          if (!pending)
            item(
              AppRouteNames.sellerChat,
              CoreL10n.messages,
              PhosphorIconsLight.chatCircle,
            ),
          item(
            AppRouteNames.sellerHelpCenter,
            RemainingL10n.helpCenter,
            PhosphorIconsLight.headset,
          ),
        ],
      ),
      AppNavGroup(
        title: context.tr(NavL10n.groupAccount),
        items: [
          item(
            AppRouteNames.sellerProfile,
            RemainingL10n.profile,
            PhosphorIconsLight.user,
          ),
          if (!pending)
            item(
              AppRouteNames.sellerApiKeys,
              RemainingL10n.apiKeys,
              PhosphorIconsLight.key,
            ),
          item(
            AppRouteNames.sellerSettings,
            CoreL10n.settings,
            PhosphorIconsLight.gear,
          ),
        ],
      ),
    ];

    return AppNavDrawer(
      workspace: AppWorkspace.seller,
      selectedRoute: selectedRoute,
      groups: groups,
      displayName: displayName,
      showPendingNotice: pending,
    );
  }
}
