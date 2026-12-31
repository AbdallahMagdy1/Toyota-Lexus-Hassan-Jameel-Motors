/// Compile-time switches for features whose app side is built but whose
/// backend endpoint does not exist yet. Each stays `false` until its
/// endpoint ships (see docs/BACKEND_INTEGRATION.md and docs/integration/*.md).
abstract final class FeatureFlags {
  /// BuyReserve (guest): reserve a car without signing in, details filled
  /// from Absher. Off → the sign-in gate stays in front of the reservation.
  static const guestReservation = false;

  /// ModelDetail: "Notify me when available online" toggle.
  static const notifyWhenOnline = false;

  /// BuyDone: "Tax invoice (PDF)" row on the purchase-complete state.
  static const taxInvoicePdf = false;

  /// Analytics (`core/analytics/analytics.dart`): funnel events and screen
  /// views through one `Analytics.track()` into Firebase Analytics (owner
  /// 2026-10-31). ON, but every event still needs the user's consent (the
  /// one-time card / Settings › Privacy) — without it nothing is sent and
  /// SDK collection stays off. Off → every track() call is a no-op.
  static const analytics = true;

  /// Marketing tracking (`core/telemetry/marketing_sink.dart`,
  /// MARKETING_TRACKING.md): the same consented events, renamed to the
  /// website's event names, also POSTed to the website's first-party
  /// `/api/track/collect` in its own batch format (site_be TrackBatchDto).
  /// OFF by default; the control panel turns it on (remote ON allowed).
  /// Still needs the user's consent and [analytics].
  static const marketingTracking = false;

  /// Coupons («قسائمي»): list the user's own coupons (with expiry and
  /// minimum order) from the planned wallet endpoint. Off → the brand's
  /// active home-banner coupons are listed (no expiry shown).
  static const couponWallet = false;

  /// Coupons («قسائمي»): the "enter a code" field (planned redeem
  /// endpoint). Off → the field is hidden.
  static const couponRedeem = false;

  /// FinanceLead: finance-advisor callback form («اطلب اتصالًا») opened
  /// from the finance hub and the installment calculator. Off → the
  /// «تفضّل أن نتصل بك؟» entries are hidden.
  static const financeCallback = false;

  /// PartsCheckout: «توصيل للمنزل» beside branch pickup (address + quoted
  /// fee). Off → branch pickup only, checkout payload unchanged.
  static const partsHomeDelivery = false;

  /// TrackSheet / TrackApproved / TrackRejected: approve or decline an
  /// extra workshop item (technician photo, totals, undo). Off → the
  /// «بانتظار قرارك» prompt on the live tracking page stays hidden.
  static const workshopDecisions = false;

  /// Tracking: per-stage timestamps, branch name, ETA and the service
  /// advisor (call / WhatsApp) for the live tracking page. Off → only the
  /// fields the work-orders API already returns are shown.
  static const liveTrackingDetails = false;

  /// Packages: basic vs extended tiers with prices and the per-item
  /// replace / inspect tag. Off → the schedule items only, and the CTA
  /// opens the regular booking flow.
  static const maintenancePackageTiers = false;

  /// SignUp: the «الاسم الكامل» field. The Absher register call
  /// (ActionType 3) takes no name, so the field is hidden until the
  /// register endpoint accepts one. Off → the field is hidden.
  static const signUpFullName = false;

  /// SignUp / SignIn: «التسجيل باستخدام Apple». Needs the
  /// `sign_in_with_apple` package, the Sign in with Apple capability /
  /// entitlement, and a backend endpoint that verifies Apple identity
  /// tokens. Off → the button is hidden.
  static const signInWithApple = false;

  /// News: category chips and the «الأكثر قراءة» list. The news API returns
  /// no category or read-count fields yet. Off → the plain news list.
  static const newsCategories = false;

  /// MainMulti: several cars in the workshop at once — the home live card
  /// becomes a swipeable rail («سيارتان في الورشة · اسحب للتبديل») fed by
  /// the planned `workOrders` array of /api/app/account/home-state. Off (or
  /// fewer than two orders) → the single `workOrder` card.
  static const multiWorkOrders = false;

  /// FinPersonal / FinWork: the board fields the current finance-request
  /// endpoint does not accept (English name, customer type, gender, city,
  /// WhatsApp updates, job title, salary bank and the four bank questions).
  /// Off → hidden and the payload is unchanged; on → sent as
  /// `applicationExtras`.
  static const financeExtendedApplication = false;

  /// FinanceRequests: «أرفق …» — upload the document the bank asked for.
  static const financeDocRequest = false;

  /// PartDetail: «التركيب في موعد صيانتك» — add fitting at the next
  /// service visit (+ price). Needs `installable` / `installPrice` on the
  /// parts payload and the checkout accepting `installWithService` per line
  /// (integration/part_install_and_offers.md). Off → hidden, the cart and
  /// checkout payloads are unchanged.
  static const partInstallAddon = false;

  /// PartDetail: «عرض على هذه القطعة» card (title, free fitting, days
  /// left; opens the offer). Needs `offerId` / `offerTitle*` / `offerEndsAt`
  /// / `offerFreeInstall` on the parts payload. Also the Parts home card
  /// «عرض على قطع سيارتك» (`carOffer` of the planned home-extras endpoint,
  /// integration/parts_maintenance_kit.md). Off → hidden.
  static const partOffers = false;

  /// PurchaseDone (parts): «جاهز للاستلام · الأربعاء 21 أكتوبر، من 10:00 ص».
  /// Needs `readyAt` on the parts checkout / payment-status response
  /// (integration/parts_pickup_ready.md). Off → the row stays hidden.
  static const partsPickupReadyTime = false;

  /// Pay methods: «محفوظة: مدى •••• 4821» under the card row. Needs the
  /// saved-cards endpoint (integration/saved_pay_card.md). Off → hidden,
  /// no request is sent.
  static const savedPaymentCards = false;

  /// BuyReserve / BuyCallback: the board's short customer-type labels
  /// «فرد / منشأة» on the segmented control (`shortNameAr/En` on the
  /// form-settings custGroups; integration/cust_group_labels.md). Off → the
  /// API names («أفراد / شركات ومؤسسات»).
  static const custGroupShortLabels = false;

  /// PartsCategory: the «الأكثر طلبًا» sort (default when on). Needs the
  /// parts search to accept `sortBy: "Popularity"`
  /// (integration/parts_popularity_sort.md). Off → not offered.
  static const partsPopularitySort = false;

  /// ComplaintTracker: the «مع مدير الفرع» stage with its time, the
  /// expected-resolution caption and the reply author
  /// (integration/complaint_stages.md). Off → the three-step timeline.
  static const complaintEscalation = false;

  /// Nav: the «طلباتي» badge (active orders count) from
  /// `activeOrdersCount` on home-state (integration/orders_badge.md).
  /// Off → no badge.
  static const ordersBadge = false;

  /// Parts: «مستحق لصيانة 45,000 كم · طقم الصيانة الأصلي» card with price
  /// and «أضف إلى السلة» (integration/parts_maintenance_kit.md). Off →
  /// hidden, no request is sent.
  static const partsMaintenanceKit = false;

  /// Offers list: «يبدأ من ⃀ 129,900» on car offers and the old / new
  /// price on service offers (`priceFrom` / `priceBefore` / `priceAfter`;
  /// integration/offer_prices_and_kit.md). Off → hidden.
  static const offerPrices = false;

  /// OfferDetail: the parts-kit offer page (kit lines, price, «4 قطع في
  /// الطقم», pickup time, auto-applied code, branches, «تسوّق الطقم»)
  /// (integration/offer_prices_and_kit.md). Off → the regular detail.
  static const offerPartsKit = false;

  /// BookingCar (guest): the typed odometer names the due service
  /// («صيانة 45,000 كم · مستحقة الآن») via the planned estimate endpoint
  /// (integration/guest_odometer.md). Off → no request, no suggestion.
  static const guestDueService = false;

  /// MyCars / CarHub: each car's status line («صيانة 45,000 كم بعد 300 كم»
  /// / «في الورشة الآن · جاهزة 6:15 م») and the colour on the hub
  /// subtitle, from planned garage-row fields
  /// (integration/garage_car_status.md). Off → hidden.
  static const garageCarStatus = false;

  /// OfferReserve: the «الفرع» row on a car-offer request (branch picker;
  /// `branchId` on the contact request) and the Arabic car name
  /// (`groupAr` on supported vehicles; integration/offer_prices_and_kit.md).
  /// Off → no row, the contact payload is unchanged.
  static const offerRequestBranch = false;

  /// StoreOnline / CarHowToBuy: the car-card badge («صيانة 3 سنوات»,
  /// «تمويل 0%») from planned `badges` on /api/app/online/vehicles
  /// (integration/store_car_badges.md). Off → no badge.
  static const storeCarBadges = false;

  /// iPad_Home / iPad_Portrait_Home: «آخر فاتورة · صيانة 40,000 · 12 أغسطس
  /// · ⃀ 745» under the offer card, from planned `lastInvoice` on
  /// home-state (integration/home_last_invoice.md). Off → hidden.
  static const homeLastInvoice = false;

  /// Account: «الأخبار · جديد اليوم» when an article was published today.
  /// Needs no new backend (existing news list dates) but adds a news request
  /// on the account page (integration/account_news_today.md). Off → no
  /// caption, no request.
  static const accountNewsToday = false;

  /// Checkout / PartsCheckout: the pickup estimate before ordering («جاهز
  /// الأربعاء 21 أكتوبر», «اليوم بعد 4:00 م») from the planned
  /// pickup-estimate endpoint (integration/parts_pickup_estimate.md).
  /// Off → no request, the lines keep «مجانًا» only.
  static const partsPickupEstimate = false;

  /// Parts / PartsCategory: per-category and sub-category counts («الفرامل
  /// 18», «الفحمات · 4») and the per-part lead time («متوفر · استلام
  /// اليوم», «بالطلب · خلال 3 أيام») (integration/parts_category_counts.md).
  /// Off → hidden.
  static const partsCategoryCounts = false;

  /// iPad / Duo / Fold dashboard tiles: second lines «طقم 45,000 كم ·
  /// ⃀520 بدل 612» (kit endpoint) and «فرع الخبر» (integration/
  /// home_tile_details.md). Off → the tiles as shipped.
  static const homeTileDetails = false;

  /// Offers: the board's full chip set «التمويل» / «الحماية» / «قطع
  /// الغيار» and their sections when the backend sends those offer types
  /// (integration/offer_extra_categories.md). Off → the current chips.
  static const offerExtraCategories = false;

  /// Garage: safety recalls / service campaigns per VIN — the «استدعاء»
  /// tag on every garage car card, the recall sheet with «احجز الإصلاح
  /// المجاني», the home banner for an open safety recall and the `recall`
  /// push (integration/vehicle_recalls.md). Needs the per-VIN endpoint
  /// `GET /api/app/garage/recalls` (or `recalls` on the garage rows). Off →
  /// no request, nothing shown.
  static const recalls = false;

  // ── H (proactive backlog): owner input pending, see docs/OWNER_TODO.md ──

  /// Settings «أرسل ملاحظاتك»: mail to the feedback inbox with version,
  /// platform and brand prefilled. Needs the inbox address
  /// (AppFeedback.email). Off → the row is hidden.
  static const appFeedback = false;

  /// «ملفات الاستخدام» (USAGE_SPEC): off until the service department's
  /// table and the server endpoints exist. Off = no screen, no API call.
  static const usageProfiles = false;
}
