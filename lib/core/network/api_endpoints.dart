/// Path constants relative to [ApiConfig.baseUrl].
abstract final class ApiEndpoints {
  // Auth
  static const String authLogin = '/auth/login';
  static const String authRegister = '/auth/register';
  static const String authVerifyOtp = '/auth/verify-otp';
  static const String authResendOtp = '/auth/resend-otp';
  static const String authLogout = '/auth/logout';
  static const String authForgetPassword = '/auth/forget-password';
  static const String authResetPassword = '/auth/reset-password';

  // Account deletion (7-day recovery window)
  static const String accountDeletionRequest = '/account-deletion/request';
  static const String accountDeletionRecover = '/account-deletion/recover';

  /// List + autocomplete (`search` / `searchBy` query params).
  static const String diamondProjects = '/diamond-projects';
  static String diamondProjectById(String id) => '/diamond-projects/$id';
  static const String diamondProjectsAdmin = '/diamond-projects/admin/all';

  static const String diamond = '/diamond';
  static const String diamondSearch = '/diamond/search';
  static const String diamondFilters = '/diamond/filters';
  static String diamondById(String id) => '/diamond/$id';

  static const String meleeDiamond = '/melee-diamond';
  static String meleeDiamondById(String id) => '/melee-diamond/$id';

  /// List + autocomplete (`search` / `searchBy` query params).
  static const String gemStone = '/gem-stone';
  static const String gemStoneSearch = '/gem-stone/search';
  static const String gemStoneFilters = '/gem-stone/filters';
  static String gemStoneById(String id) => '/gem-stone/$id';

  // Jewellery marketplace (jewelry.gemworld.in). Catalogue and cart quote
  // are public; orders need the Bearer token.
  static const String marketplaceCategories = '/marketplace/categories';
  static const String marketplaceListings = '/marketplace/listings';
  static const String marketplaceFacets = '/marketplace/listings/facets';
  static String marketplaceListing(String slug) =>
      '/marketplace/listings/${Uri.encodeComponent(slug)}';
  static String marketplaceRelated(String slug) =>
      '/marketplace/listings/${Uri.encodeComponent(slug)}/related';

  /// Pieces at or above the Premium amount set in ohana-admin.
  static const String marketplacePremium = '/marketplace/premium';
  static const String marketplaceShops = '/marketplace/shops';
  static String marketplaceShop(String slug) =>
      '/marketplace/shops/${Uri.encodeComponent(slug)}';
  static const String marketplaceCartQuote = '/marketplace/cart/quote';
  static const String marketplaceCart = '/marketplace/cart';
  static const String marketplaceOrders = '/marketplace/orders';
  static String marketplaceOrder(String id) => '/marketplace/orders/$id';
  static String marketplaceOrderVerify(String id) =>
      '/marketplace/orders/$id/verify';
  static String marketplaceOrderPay(String id) => '/marketplace/orders/$id/pay';
  static String marketplaceOrderInvoice(String id) =>
      '/marketplace/orders/$id/invoice';

  /// Storefront country / state / city lists (absolute: a different host
  /// from the API). `?country=IN` states, `?country=IN&state=GJ` cities.
  static const String jewelryStorefrontLocations =
      'https://jewelry.gemworld.in/api/locations';
  static String marketplaceOrderItemCancel(String id, String itemId) =>
      '/marketplace/orders/$id/items/$itemId/cancel';

  /// Paid orders holding the signed-in jewellery shop's pieces.
  static const String marketplaceSellerOrders = '/marketplace/seller/orders';

  /// Jewellery reviews: buyers write and edit; lists are public; the shop
  /// sees all (hidden too) and replies.
  static const String marketplaceReviews = '/marketplace/reviews';
  static String marketplaceReview(String id) => '/marketplace/reviews/$id';
  static String marketplaceListingReviews(String slug) =>
      '/marketplace/listings/${Uri.encodeComponent(slug)}/reviews';
  static String marketplaceShopReviews(String slug) =>
      '/marketplace/shops/${Uri.encodeComponent(slug)}/reviews';
  static const String marketplaceSellerReviews = '/marketplace/seller/reviews';
  static String marketplaceSellerReviewReply(String id) =>
      '/marketplace/seller/reviews/$id/reply';
  static const String marketplaceSellerDashboard =
      '/marketplace/seller/dashboard';

  static const String watchAll = '/watch/all';
  static String watchById(String id) => '/watch/$id';

  static const String bullionAll = '/bullion/all';
  static String bullionById(String id) => '/bullion/$id';
  static const String bullionMetalTypes = '/bullion/metal-types';
  static const String bullionMetalShapes = '/bullion/metal-shapes';
  static const String bullionMetalFineness = '/bullion/metal-fineness';

  /// Rough diamond parcels (natural + lab). Browsing is public; cart,
  /// favorites, offers and chat use `productType: roughDiamond`.
  static const String roughDiamondSearch = '/rough-diamond/search';
  static const String roughDiamondFilters = '/rough-diamond/filters';
  static String roughDiamondById(String id) =>
      '/rough-diamond/${Uri.encodeComponent(id)}';

  // Cart
  static const String cart = '/cart';
  static const String cartAdd = '/cart/add';
  static const String cartSummary = '/cart/summary';
  static const String cartEvents = '/cart/events';
  static const String cartUpdate = '/cart/update';
  static const String cartRemove = '/cart/remove';
  static const String cartApplyPromo = '/cart/apply-promo';
  static const String cartPromoCode = '/cart/promo-code';

  // Delivery options (checkout prerequisite)
  static const String deliveryAddresses = '/delivery-options/addresses';
  static String deliveryAddressById(String id) =>
      '/delivery-options/addresses/$id';
  static const String deliveryCart = '/delivery-options/cart';
  static const String deliveryCartSelect = '/delivery-options/cart/select';

  // Payment
  static const String paymentExchangeRate = '/payment/exchange-rate';
  static const String paymentCreateOrder = '/payment/create-order';
  static const String paymentVerify = '/payment/verify';
  static const String paymentContactGemworld = '/payment/contact-gemworld';
  static const String paymentOrders = '/payment/orders';
  static String paymentOrderById(String orderId) => '/payment/orders/$orderId';

  // Wallet
  static const String wallet = '/wallet';
  static const String walletTransactions = '/wallet/transactions';
  static const String walletTopUp = '/wallet/top-up';
  static const String walletTopUpVerify = '/wallet/top-up/verify';

  // Reward points (buyer)
  static const String rewards = '/rewards';
  static const String rewardsTransactions = '/rewards/transactions';

  // Tracking (buyer shipments for a paid order)
  static String trackingOrders(String orderId) => '/tracking/orders/$orderId';
  static String trackingShipment(String id) => '/tracking/shipments/$id';
  static String trackingShipmentComments(String id) =>
      '/tracking/shipments/$id/comments';
  static const String trackingSellerShipments = '/tracking/seller/shipments';
  static String trackingSellerShipment(String id) =>
      '/tracking/seller/shipments/$id';

  // Seller orders (incoming orders the seller accepts or rejects)
  static const String sellerOrders = '/seller/orders';
  static String sellerOrderById(String id) => '/seller/orders/$id';
  static String sellerOrderAccept(String id) => '/seller/orders/$id/accept';
  static String sellerOrderReject(String id) => '/seller/orders/$id/reject';

  // App feedback (buyer + seller)
  static const String feedback = '/feedback';
  static const String feedbackMine = '/feedback/mine';

  // Seller reviews (buyer rates a seller after a paid order)
  static const String sellerReviews = '/seller-reviews';

  // Seller dashboard charts and totals (seller-scoped, server aggregated)
  static const String sellerStats = '/seller/stats';

  // Product inquiries (buyer + seller submit to admin)
  static const String diamondInquiry = '/diamond-inquiry';
  static const String diamondInquiryAll = '/diamond-inquiry/all';
  static String diamondInquiryById(String id) => '/diamond-inquiry/$id';

  static const String gemstoneInquiry = '/gemstone-inquiry';
  static const String gemstoneInquiryAll = '/gemstone-inquiry/all';
  static String gemstoneInquiryById(String id) => '/gemstone-inquiry/$id';

  static const String bullionInquiry = '/bullion-inquiry';
  static const String bullionInquiryAll = '/bullion-inquiry/all';
  static String bullionInquiryById(String id) => '/bullion-inquiry/$id';

  static const String watchInquiry = '/watch-inquiry';
  static const String watchInquiryAll = '/watch-inquiry/all';
  static String watchInquiryById(String id) => '/watch-inquiry/$id';

  static const String jewelleryInquiry = '/jewellery-inquiry';
  static const String jewelleryInquiryAll = '/jewellery-inquiry/all';
  static String jewelleryInquiryById(String id) => '/jewellery-inquiry/$id';

  // Help center (buyer + seller)
  static const String helpCenterQuestions = '/help-center/questions';
  static const String helpCenterQuestionsMine = '/help-center/questions/mine';
  static String helpCenterQuestionById(String id) =>
      '/help-center/questions/$id';
  static String helpCenterQuestionClose(String id) =>
      '/help-center/questions/$id/close';

  // Chat (buyer + seller) — send is Socket.IO, not REST POST
  static const String chat = '/chat';
  static const String chatProductContext = '/chat/product-context';
  static const String chatRead = '/chat/read';
  static const String chatUploadImage = '/chat/upload-image';
  static String chatMessageById(String messageId) => '/chat/$messageId';

  // Gem AI chat (inventory search + persisted turns)
  static const String aiChat = '/ai-chat';
  static const String aiChatUploadImage = '/ai-chat/upload-image';
  static const String aiChatSessions = '/ai-chat/sessions';
  static String aiChatSessionById(String sessionId) =>
      '/ai-chat/sessions/$sessionId';

  // Refunds (buyer + seller)
  static const String refunds = '/refunds';
  static const String refundsMine = '/refunds/mine';
  static const String refundsSeller = '/refunds/seller';
  static String refundById(String id) => '/refunds/$id';
  static String refundAccept(String id) => '/refunds/$id/accept';
  static String refundReject(String id) => '/refunds/$id/reject';
  static String refundCancel(String id) => '/refunds/$id/cancel';

  // Reference / referrals
  static const String referenceMe = '/reference/me';
  static const String referenceInbound = '/reference/inbound';
  static const String referenceOutbound = '/reference/outbound';
  static const String referencePurchases = '/reference/purchases';
  static const String referenceRequest = '/reference/request';
  static String referenceAccept(String id) => '/reference/$id/accept';
  static String referenceReject(String id) => '/reference/$id/reject';

  // Checkout fee rules
  static const String fees = '/fees';

  // Product share
  static const String productShare = '/product-share';
  static String productShareEmail(String id) => '/product-share/$id/email';
  static String productShareByToken(String token) => '/product-share/$token';

  // API share (seller inventory API keys)
  static const String apiShare = '/api-share';
  static const String apiShareGenerate = '/api-share/generate';
  static const String apiShareData = '/api-share/data';
  static String apiShareById(String id) => '/api-share/$id';

  // Product offer
  static const String productOffer = '/product-offer';
  static const String productOfferMineAll = '/product-offer/mine';
  static String productOfferMine(String productType, String productId) =>
      '/product-offer/mine/$productType/$productId';
  static const String productOfferSeller = '/product-offer/seller';
  static String productOfferRespond(String id) => '/product-offer/$id/respond';

  // Interested buyers: sellers reach buyers with their item in the cart for
  // an hour or more; buyers opt out with the preference.
  static const String interestedBuyers = '/interested-buyers';
  static String interestedBuyerMessage(String cartId) =>
      '/interested-buyers/${Uri.encodeComponent(cartId)}/message';
  static String interestedBuyerOffer(String cartId) =>
      '/interested-buyers/${Uri.encodeComponent(cartId)}/offer';
  static const String interestedBuyersPreference =
      '/interested-buyers/preference';

  // Favorites (wishlist)
  static const String favorites = '/favorites';
  static const String favoritesAll = '/favorites/all';
  static const String favoritesRemove = '/favorites/remove';
  static String favoriteByProductId(String productId) =>
      '/favorites/$productId';

  // Recently viewed
  static const String recentlyViewed = '/recently-viewed';
  static const String recentlyViewedIds = '/recently-viewed/ids';
  static const String recentlyViewedClear = '/recently-viewed/clear';

  // User bank account
  static const String userBankAccount = '/user-bank-account';
  static const String userBankAccountStatus = '/user-bank-account/status';

  // Promotions
  static const String promotionsDiscounts = '/promotions/discounts';
  static String promotionsDiscountById(String id) =>
      '/promotions/discounts/$id';
  static const String promotionsPromoCodes = '/promotions/promo-codes';
  static String promotionsPromoCodeById(String id) =>
      '/promotions/promo-codes/$id';
  static String promotionsPublic(String sellerId) =>
      '/promotions/public/$sellerId';

  // Spotlight (paid placements). The API never says "ads": ad blockers drop
  // requests with that word in the URL, so keep it out of every path.
  static const String spotlight = '/spotlight';
  static const String spotlightEvents = '/spotlight/events';
  static const String spotlightSeller = '/spotlight/seller';
  static const String spotlightSellerOverview = '/spotlight/seller/overview';
  static const String spotlightSellerAvailability =
      '/spotlight/seller/availability';
  static const String spotlightSellerProducts = '/spotlight/seller/products';
  static const String spotlightSellerCreatives = '/spotlight/seller/creatives';
  static String spotlightSellerById(String id) =>
      '/spotlight/seller/${Uri.encodeComponent(id)}';
  static String spotlightSellerCancel(String id) =>
      '/spotlight/seller/${Uri.encodeComponent(id)}/cancel';

  // Push inbox + device registration
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static const String notificationsDevices = '/notifications/devices';
  static const String notificationsDevicesUnregister =
      '/notifications/devices/unregister';
  static String notificationRead(String id) => '/notifications/$id/read';
  static String notificationById(String id) => '/notifications/$id';

  // User profile (read-only)
  static const String userProfile = '/user/profile';

  // Jewellery category admin
  static String jewelleryCategoryById(String id) => '/jewellery-categories/$id';
  static String jewelleryCategorySubcategories(String categoryId) =>
      '/jewellery-categories/$categoryId/subcategories';
  static String jewellerySubcategoryById(String id) =>
      '/jewellery-categories/subcategories/$id';

  // Auctions
  static const String auctionSettings = '/auction/settings';
  static const String auctionLive = '/auction/live';
  static const String auctionCreate = '/auction/create';
  static const String auctionBulkCreate = '/auction/bulk-create';
  static const String auctionBid = '/auction/bid';
  static const String auctionMyPenalty = '/auction/my-penalty';
  static const String auctionMyWins = '/auction/my-wins';
  static const String auctionMyActivity = '/auction/my-activity';
  static const String auctionSeller = '/auction/seller';
  static const String auctionSelectWinner = '/auction/select-winner';
  static String auctionById(String id) => '/auction/$id';
  static String auctionEnd(String id) => '/auction/end/$id';
  static String auctionAccept(String id) => '/auction/$id/accept';
  static String auctionReject(String id) => '/auction/$id/reject';
  static String auctionDeclineWin(String id) => '/auction/$id/decline-win';
  static String auctionBids(String id) => '/auction/$id/bids';
  static String auctionCancelBid(String bidId) => '/auction/bid/$bidId';

  // Live shows (buyer side)
  static const String liveShows = '/live/shows';
  static String liveShowById(String id) => '/live/shows/$id';
  static String liveShowViewerToken(String id) =>
      '/live/shows/$id/viewer-token';
  static String liveShowAuction(String id) => '/live/shows/$id/auction';
  static String liveShowAuctionMe(String id) => '/live/shows/$id/auction/me';
  static String liveShowChat(String id) => '/live/shows/$id/chat';
  static String liveShowLikes(String id) => '/live/shows/$id/likes';
  static String liveLotBids(String lotId) => '/live/auction/lots/$lotId/bids';
  static String liveShowJoin(String id) => '/live/shows/$id/join';
  static String liveJoinReport(String joinId) => '/live/joins/$joinId/report';
  static String liveJoinLeave(String joinId) => '/live/joins/$joinId/leave';

  // Trust & safety (Play UGC / AI-content policies). Reports fall back to a
  // help-center question while the backend lacks /reports.
  static const String reports = '/reports';
  static const String blocks = '/blocks';
  static String blockByUser(String userId) =>
      '/blocks/${Uri.encodeComponent(userId)}';
}
