// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get onboardingTermsLead => 'بالمتابعة، أنت توافق على';

  @override
  String get onboardingTermsLink => 'شروط الخدمة';

  @override
  String get cmpTrackOne => 'متابعة الشكوى';

  @override
  String get cmpTicketLabel => 'رقم التذكرة';

  @override
  String get cmpTlReceived => 'استلمنا ملاحظتك';

  @override
  String get cmpTlResolve => 'الحل والتواصل معك';

  @override
  String get cmpTlClose => 'إغلاق وتقييم';

  @override
  String get cmpBranchReply => 'رد الفرع';

  @override
  String get cmpReplyToBranch => 'رد على الفرع';

  @override
  String get cmpOpenTicket => 'افتح التذكرة';

  @override
  String get acFieldCar => 'السيارة';

  @override
  String get acFieldModel => 'الموديل';

  @override
  String get pfDelBeforeTitle => 'قبل حذف حسابك';

  @override
  String get pfDelPoint1 => 'يبقى سجل صيانة سياراتك لدى الفرع لأغراض الضمان.';

  @override
  String get pfDelPoint2 => 'تُلغى قسائمك وطلباتك المفتوحة.';

  @override
  String get pfDelPoint3 => 'يمكنك إنشاء حساب جديد في أي وقت.';

  @override
  String get pfDelRetention =>
      'نحذف بياناتك خلال 30 يومًا وفق نظام حماية البيانات الشخصية.';

  @override
  String get pfDelConsent => 'أفهم أن حذف الحساب نهائي ولا يمكن التراجع عنه.';

  @override
  String get pfDelForever => 'احذف حسابي نهائيًا';

  @override
  String get pfDelBack => 'تراجع';

  @override
  String get authSignInPhoneSubtitle => 'أدخل رقم جوالك وسنرسل لك رمز تحقق.';

  @override
  String get authSignInWithPassword => 'الدخول بكلمة المرور';

  @override
  String get authSignInWithCode => 'الدخول برمز التحقق';

  @override
  String get authCreateAccountCta => 'أنشئ حسابًا';

  @override
  String get finStepBank => 'البنك';

  @override
  String get finStepPersonal => 'بياناتك';

  @override
  String get finStepWork => 'العمل والدخل';

  @override
  String get finStepDocs => 'المستندات';

  @override
  String finNextStep(String label) {
    return 'التالي: $label';
  }

  @override
  String finStepOf(int n, int total, String label) {
    return 'الخطوة $n من $total: $label';
  }

  @override
  String get finEstimateNote =>
      'تقدير مبدئي، ويحدد البنك القسط النهائي بعد الموافقة.';

  @override
  String get authSignInSubtitle =>
      'أدخل جوالك أو بريدك الإلكتروني لنكمل تسجيل دخولك.';

  @override
  String get authBrowseAsGuest => 'تصفّح كزائر';

  @override
  String get authOtpChangeNumber => 'تغيير رقم الجوال';

  @override
  String get authOtpVerify => 'تحقّق';

  @override
  String get appTitle => 'حسن جميل';

  @override
  String get onboardingGetStarted => 'ابدأ الآن';

  @override
  String get onboardingSignIn => 'تسجيل الدخول';

  @override
  String get onboardingSkip => 'تخطَّ';

  @override
  String get onboardingTerms => 'بالمتابعة، أنت توافق على شروط الخدمة';

  @override
  String get authWelcomeBack => 'مرحباً بعودتك';

  @override
  String get authLoginSubtitle => 'سجّل الدخول إلى حسابك';

  @override
  String get authEmailOrPhone => 'البريد أو الجوال أو الهوية';

  @override
  String get authEmailOrPhoneHint => '05xxxxxxxx / you@example.com';

  @override
  String get authContinue => 'متابعة';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authSignIn => 'تسجيل الدخول';

  @override
  String get authOr => 'أو';

  @override
  String get authContinueAsGuest => 'المتابعة كزائر';

  @override
  String get authNoAccount => 'ليس لديك حساب؟';

  @override
  String get authSignUp => 'إنشاء حساب';

  @override
  String get authInvalidAccess =>
      'أدخل بريداً إلكترونياً أو رقم جوال أو رقم هوية صحيح.';

  @override
  String get authRequiredField => 'هذا الحقل مطلوب';

  @override
  String get authInvalidEmail => 'أدخل بريداً إلكترونياً صحيحاً';

  @override
  String get authInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authOtpTitle => 'أدخل رمز التحقق';

  @override
  String get authOtpSentTo => 'أرسلنا رمزًا من 4 أرقام إلى';

  @override
  String get authOtpInvalid => 'رمز التحقق غير صحيح.';

  @override
  String get otpVerifiedTitle => 'تم التحقق بنجاح';

  @override
  String otpValidFor(String time) {
    return 'الرمز صالح لمدة $time';
  }

  @override
  String get otpExpired => 'انتهت صلاحية الرمز — اطلب رمزًا جديدًا.';

  @override
  String get otpWrongRetry =>
      'الرمز غير صحيح. أدخله مرة أخرى كما وصلك في الرسالة.';

  @override
  String get otpIncorrectTitle => 'الرمز غير صحيح';

  @override
  String get otpIncorrectHint => 'تحقق من الرمز واضغط للمحاولة مرة أخرى.';

  @override
  String get otpVerifying => 'جارٍ التحقق…';

  @override
  String get otpVerifiedShort => 'تم التحقق';

  @override
  String otpCodeLabel(int count) {
    return 'رمز التحقق من $count أرقام';
  }

  @override
  String get mediaModelPhotoMissing => 'صورة الموديل غير متوفرة';

  @override
  String get authOtpResend => 'إعادة إرسال الرمز';

  @override
  String get authBack => 'رجوع';

  @override
  String authDevOtpHint(String code) {
    return 'رمز التطوير: $code';
  }

  @override
  String get absherTitle => 'إنشاء حساب عبر أبشر';

  @override
  String get absherStep1 => 'خطوة 1 من 2 — إكمال التحقق عبر أبشر';

  @override
  String get absherStep2 => 'خطوة 2 من 2 — تأكيد رمز أبشر';

  @override
  String get absherLanguage => 'اللغة';

  @override
  String get absherArabic => 'العربية';

  @override
  String get absherEnglish => 'الإنجليزية';

  @override
  String get absherIdentity => 'رقم الهوية';

  @override
  String get absherMobile => 'رقم الجوال';

  @override
  String get absherBirthdate => 'تاريخ الميلاد';

  @override
  String get absherBirthdateHint => '1995-05';

  @override
  String get absherRegister => 'تسجيل';

  @override
  String get absherOtpSent => 'أرسلنا رمز التحقق عبر أبشر إلى جوالك المسجّل.';

  @override
  String get absherConfirm => 'تأكيد الرمز';

  @override
  String get absherInvalidIdentity => 'أدخل رقم هوية صحيح.';

  @override
  String get absherInvalidMobile =>
      'رقم الجوال يجب أن يكون 9 أرقام (مثال: 5xxxxxxxx).';

  @override
  String get absherInvalidBirthdate =>
      'تاريخ الميلاد بصيغة YYYY-MM (مثال: 1995-05).';

  @override
  String get absherFailed => 'تعذّر إكمال التسجيل عبر أبشر.';

  @override
  String get absherOtpInvalid => 'رمز التحقق غير صحيح أو منتهي.';

  @override
  String get absherSessionExpired => 'انتهت الجلسة، أعد المحاولة.';

  @override
  String get absherHaveAccount => 'عندي حساب — تسجيل دخول';

  @override
  String get authSessionExpired => 'انتهت الجلسة، سجّل الدخول مجددًا';

  @override
  String get authRegisteredNotice =>
      'تم إنشاء الحساب عبر أبشر — سجّل الدخول برقم جوالك.';

  @override
  String get authNotFoundNotice =>
      'لم نجد حساباً بهذه البيانات — أنشئ حساباً جديداً.';

  @override
  String get forgotTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get forgotSubtitle =>
      'اكتب رقم الجوال المسجّل لدينا. بعد التحقق يمكنك تعيين كلمة مرور جديدة أو الدخول بـ Face ID.';

  @override
  String get forgotPhone => 'رقم الجوال';

  @override
  String get forgotSendCode => 'أرسل الرمز';

  @override
  String get forgotSendFailed => 'تعذّر إرسال الرمز. تحقق من الرقم.';

  @override
  String get forgotNewPassword => 'كلمة المرور الجديدة';

  @override
  String get forgotConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get forgotSave => 'حفظ كلمة المرور';

  @override
  String get forgotFailed => 'تعذّر تحديث كلمة المرور.';

  @override
  String get forgotDoneNotice => 'تم تحديث كلمة المرور — سجّل الدخول.';

  @override
  String get authPasswordTooShort => 'كلمة المرور يجب ألا تقل عن 6 أحرف';

  @override
  String get authPasswordsDontMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get authInvalidPhone => 'أدخل رقم جوال سعودي صحيح (05xxxxxxxx)';

  @override
  String get authNetworkError =>
      'تعذّر الاتصال. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.';

  @override
  String get authGenericError => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get homeWelcome => 'مرحباً';

  @override
  String get homeGuest => 'زائر';

  @override
  String get homeOnlineStore => 'المتجر الإلكتروني';

  @override
  String get homeOnlineStoreSub => 'اشترِ سيارتك أونلاين مع التوصيل إلى المنزل';

  @override
  String get homeViewAll => 'عرض الكل';

  @override
  String get homeMeetTheModels => 'تعرف على الموديلات';

  @override
  String get homeAll => 'الكل';

  @override
  String get homeProtection => 'الحماية والتظليل';

  @override
  String get homeProtectionDesc =>
      'حافظ على لمعان سيارتك مع خدمات التظليل والحماية المتقدمة.';

  @override
  String get homeSelectCar => 'اختر السيارة';

  @override
  String get homeSelectModel => 'اختر الموديل';

  @override
  String get homeServiceType => 'نوع الخدمة';

  @override
  String get homeCheckAvailability => 'تحقق من التوفر';

  @override
  String get homeSpareParts => 'قطع الغيار الأصلية';

  @override
  String get homeSparePartsSub => 'اعثر على القطع المتوافقة مع سيارتك';

  @override
  String get homeAddToCart => 'أضف للسلة';

  @override
  String get homeUsedCars => 'سيارات مستعملة موثوقة';

  @override
  String get homeUsedCarsSub => 'بعضها مفحوص من حسن جميل';

  @override
  String get homeUsedCarsEmpty =>
      'لا توجد سيارات معروضة بعد — كن أول من يعرض سيارته.';

  @override
  String get homeListYourCar => 'اعرض سيارتك';

  @override
  String get homeInspected => 'مفحوصة من حسن جميل';

  @override
  String get homeMaintenanceSpecials => 'عروض الصيانة';

  @override
  String get homeMaintenanceSpecialsSub => 'حافظ على سيارتك بأفضل حال';

  @override
  String get homeVehicleOffers => 'اقتنِ سيارتك بعرض مميز';

  @override
  String get homeBuyNow => 'اشترِ الآن';

  @override
  String get homeBook => 'احجز';

  @override
  String get homeViewOffer => 'شاهد العرض';

  @override
  String get homeReserveNow => 'احجز الآن';

  @override
  String homeDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متبقٍ $count يومًا',
      many: 'متبقٍ $count يومًا',
      few: 'متبقٍ $count أيام',
      two: 'متبقٍ يومان',
      one: 'متبقٍ يوم واحد',
      zero: 'ينتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get homeFrom => 'يبدأ من';

  @override
  String get currency => 'ر.س';

  @override
  String get homeContactForPrice => 'تواصل لمعرفة السعر';

  @override
  String get homeComingSoonFeature => 'قريباً';

  @override
  String get homeErrorRetry => 'تعذّر تحميل الصفحة. اضغط لإعادة المحاولة.';

  @override
  String get stateErrorTitle => 'حدث خطأ ما';

  @override
  String get stateErrorBody => 'تحقق من اتصالك بالإنترنت وحاول مرة أخرى.';

  @override
  String get stateRetry => 'إعادة المحاولة';

  @override
  String get stateLoadMoreFailed => 'تعذّر تحميل المزيد · أعد المحاولة';

  @override
  String get stateShowAll => 'عرض الكل';

  @override
  String get homeSignOut => 'تسجيل الخروج';

  @override
  String get homeThemeMode => 'الوضع الداكن';

  @override
  String get settingsLanguage => 'English';

  @override
  String get brandToyota => 'تويوتا';

  @override
  String get brandLexus => 'لكزس';

  @override
  String storeModelsCount(int count) {
    return '$count موديلًا متاحًا للشراء الفوري';
  }

  @override
  String get storeFilters => 'التصفية';

  @override
  String get storeSearchModelOrTrim => 'ابحث عن موديل أو فئة';

  @override
  String get storeOffersNow => 'عليها عروض الآن';

  @override
  String get storeSearch => 'ابحث عن سيارة';

  @override
  String osHeroGreeting(String name) {
    return 'مرحبًا $name';
  }

  @override
  String get osHeroGreetingGuest => 'مرحبًا بك';

  @override
  String get osHeroTitle => 'اعثر على سيارتك المثالية';

  @override
  String get storePriceUpTo => 'السعر حتى';

  @override
  String get storeCategories => 'الفئات';

  @override
  String get storeColor => 'اللون';

  @override
  String get storeAllColors => 'كل الألوان';

  @override
  String get storeClearFilters => 'مسح كل الفلاتر';

  @override
  String get storeApplyFilters => 'عرض النتائج';

  @override
  String get storeNoResults => 'لا توجد سيارات مطابقة للفلاتر.';

  @override
  String get storeAvailableOnline => 'متاحة أونلاين';

  @override
  String get storeFrom => 'يبدأ من';

  @override
  String get carVatPlates => 'شامل الضريبة 15% واللوحات';

  @override
  String get storeVatNote =>
      'شامل ضريبة القيمة المضافة 15% واللوحات ورسوم التسجيل';

  @override
  String get storeAddToCart => 'أضف للسلة';

  @override
  String get cartAdded => 'تمت الإضافة إلى السلة';

  @override
  String get cartTitle => 'السلة';

  @override
  String get cartMakePayment => 'إتمام الدفع';

  @override
  String get cartEmpty => 'سلتك فارغة — تصفح المتجر الإلكتروني.';

  @override
  String get cartBrowse => 'تصفح السيارات';

  @override
  String get cartTabVehicles => 'السيارات';

  @override
  String get cartTabParts => 'القطع';

  @override
  String get favTitle => 'المفضلة';

  @override
  String get favEmpty => 'لا توجد مفضلات بعد — اضغط على القلب في أي سيارة.';

  @override
  String get favLoadFailed =>
      'تعذّر تحميل سياراتك المفضلة. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get favGoneTitle => 'لم تعد هذه السيارة متاحة';

  @override
  String get favGoneRemove => 'إزالة';

  @override
  String get favGoneSimilar => 'سيارات مشابهة متاحة الآن';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get drawerSettings => 'الإعدادات';

  @override
  String get sheetPickColor => 'اختر اللون';

  @override
  String get sheetFinancingOptions => 'خيارات التمويل';

  @override
  String get sheetPickBank => 'اختر البنك';

  @override
  String sheetBanksCount(int count) {
    return '$count بنوك توفر تمويلاً لهذه السيارة.';
  }

  @override
  String get bankMonthly => 'شهرياً';

  @override
  String get bankDown => 'الدفعة الأولى';

  @override
  String get bankAdminFees => 'رسوم إدارية';

  @override
  String get bankTotal => 'الإجمالي';

  @override
  String bankMonths(int count) {
    return '$count شهراً';
  }

  @override
  String get sheetHowToBuy => 'كيف تود شراء هذه السيارة؟';

  @override
  String get sheetSelectYourCar => 'اختر سيارتك';

  @override
  String get sheetLearnMore => 'اعرف المزيد';

  @override
  String get sheetNext => 'التالي';

  @override
  String get ghHeroTitle => 'سيارتك الجديدة تبدأ من هنا';

  @override
  String ghHeroSubtitle(String brand) {
    return 'اكتشف سيارات $brand وعروض التمويل';
  }

  @override
  String get ghBrowseCars => 'استعرض السيارات';

  @override
  String get ghCalcFinance => 'احسب التمويل';

  @override
  String get ghQuickActions => 'إجراءات سريعة';

  @override
  String get ghBookMaintenance => 'حجز صيانة';

  @override
  String get ghCarOffers => 'عروض السيارات';

  @override
  String get ghMaintOffers => 'عروض الصيانة';

  @override
  String get ghSpareParts => 'قطع الغيار';

  @override
  String get ghBrowseByType => 'استعرض السيارات';

  @override
  String ghCarsCount(int count) {
    return '$count سيارة';
  }

  @override
  String get ghFinanceOffers => 'عروض التمويل';

  @override
  String get ghServices => 'خدمات حسن جميل';

  @override
  String get ghSvcMaintenance => 'الصيانة';

  @override
  String get ghSvcProtection => 'الحماية والتظليل';

  @override
  String get ghSvcParts => 'قطع الغيار';

  @override
  String get ghSvcFinance => 'التمويل';

  @override
  String get ghLoginBenefit =>
      'سجّل دخولك لمتابعة سيارتك، حجوزاتك، فواتيرك وعروضك الخاصة.';

  @override
  String get ghLoginRequired =>
      'هذه الخدمة تحتاج تسجيل الدخول — سجّل لمتابعة حجوزاتك وطلباتك.';

  @override
  String get tabOverview => 'نظرة عامة';

  @override
  String get tabGallery => 'المعرض';

  @override
  String get tabSpecs => 'المواصفات';

  @override
  String get tabFeatures => 'المميزات';

  @override
  String get tabComparison => 'المقارنة';

  @override
  String get modelsPrice => 'السعر';

  @override
  String get modelsTrims => 'الفئات والأسعار';

  @override
  String get modelsNoData => 'لا توجد بيانات لهذا الموديل.';

  @override
  String get specYear => 'السنة';

  @override
  String get specHp => 'حصان';

  @override
  String get specFuel => 'الوقود';

  @override
  String get specSeats => 'المقاعد';

  @override
  String get specCylinders => 'الأسطوانات';

  @override
  String get methodReserveTitle => 'شراء سريع';

  @override
  String get methodReserveBadge => 'الاختيار الأفضل';

  @override
  String get methodSignIn => 'تسجيل دخول';

  @override
  String get methodRefundable => 'مستردة';

  @override
  String get methodFree => 'مجانًا';

  @override
  String get methodReserveB1 => 'أسرع طريقة لاستلام سيارتك';

  @override
  String get methodReserveB2 => 'يثبت السعر حتى تكمل الشراء';

  @override
  String get methodReserveB3 => 'تُحجز السيارة لك يوم عمل واحد';

  @override
  String get methodFinanceTitle => 'قدّم طلب تمويل';

  @override
  String get methodFinanceB1 => 'موافقة مبدئية من البنك';

  @override
  String get methodFinanceB2 => 'خيارات متنوعة تناسب دخلك';

  @override
  String get methodFinanceB3 => 'فريق تمويل يساعدك خطوة بخطوة';

  @override
  String get methodContactTitle => 'اطلب تواصلًا';

  @override
  String get methodContactB1 => 'يتصل بك مستشار مبيعات في أوقات العمل';

  @override
  String get methodContactB2 => 'يعرّفك بتفاصيل السيارة وأنسب العروض';

  @override
  String get sheetTerms => 'لقد قرأت الشروط والأحكام وسياسة الموقع وأوافق.';

  @override
  String get sheetContinue => 'متابعة';

  @override
  String get formApplicant => 'نوع العميل';

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String get fieldOptional => 'اختياري';

  @override
  String get wzTitle => 'اشترِ هذه السيارة';

  @override
  String get wzStepCar => 'السيارة وطريقة الشراء';

  @override
  String get wzStepDetails => 'بياناتك';

  @override
  String get wzStepPay => 'الدفع';

  @override
  String get wzCash => 'كاش بعربون';

  @override
  String get wzFinance => 'تمويل بنكي';

  @override
  String get wzCallback => 'اطلب اتصالًا';

  @override
  String get wzHowBuy => 'كيف تريد الشراء؟';

  @override
  String get wzYourData => 'بياناتك';

  @override
  String get wzYourDataSub => 'من حسابك · نستخدمها في العقد وأبشر لاحقًا';

  @override
  String get wzEdit => 'تعديل';

  @override
  String get wzReserveCta => 'أكمل الشراء بعربون';

  @override
  String wzStepOf(int n, int total) {
    return 'الخطوة $n من $total';
  }

  @override
  String get usTitle => 'ملفات الاستخدام';

  @override
  String get usProfileHeat => 'الحرارة العالية';

  @override
  String get usProfileCoast => 'المناطق الساحلية';

  @override
  String get usProfileHybrid => 'الهايبرد';

  @override
  String get usProfileLow => 'الاستخدام المحدود';

  @override
  String get usProfileOffroad => 'الطرق البرية والوعرة';

  @override
  String get usProfileSport => 'القيادة على الحلبات';

  @override
  String get usProfileTow => 'القطر والأحمال';

  @override
  String get usProfileFleet => 'الأساطيل والمسافات الطويلة';

  @override
  String get usShortHeat => 'الحرارة';

  @override
  String get usShortCoast => 'الساحل';

  @override
  String get usShortHybrid => 'الهايبرد';

  @override
  String get usCareOffroad => 'عناية الطرق البرية';

  @override
  String get usCareSport => 'عناية الحلبات';

  @override
  String get usCareCoast => 'عناية المناطق الساحلية';

  @override
  String get usSeasonOffroad => 'موسم الرحلات البرية';

  @override
  String get usSeasonSport => 'موسم الحلبات';

  @override
  String get usSealOffroad => 'جاهزة للرحلات البرية';

  @override
  String get usSealSport => 'جاهزة للحلبة';

  @override
  String get usSealHeat => 'جاهزة للصيف';

  @override
  String get usSealSeason => 'جاهزة للموسم';

  @override
  String get usActiveSection => 'مفعّلة لسيارتك';

  @override
  String get usAvailableSection => 'حسب استخدامك';

  @override
  String get usAdd => 'أضف';

  @override
  String get usLater => 'لاحقًا';

  @override
  String get usUndo => 'تراجع';

  @override
  String get usRetry => 'أعد المحاولة';

  @override
  String get usStop => 'إيقاف هذا الملف';

  @override
  String get usAddTrackDay => 'أضف يوم حلبة';

  @override
  String get usShareCert => 'شارك الشهادة';

  @override
  String get usAddCarQ => 'كيف تستخدم سيارتك غالبًا؟';

  @override
  String get usDismissed => 'لن نعرض هذا الاقتراح حتى الموسم القادم';

  @override
  String get usErrTitle => 'تعذّر تحميل ملفات سيارتك';

  @override
  String get usErrBody =>
      'جدول صيانتك الحالي لم يتغيّر، والتذكيرات تعمل كالمعتاد.';

  @override
  String get usConsent =>
      'لا يُفعَّل إلا بموافقتك، ويمكنك إيقافه في أي وقت من سياراتي.';

  @override
  String get usWhatChanges => 'ما الذي يتغيّر في جدول الصيانة';

  @override
  String get usSeasonChecks => 'فحوص الموسم';

  @override
  String get usNearer => 'أقرب';

  @override
  String get usFromTable => 'من جدول قسم الخدمة';

  @override
  String get usCertTitle => 'شهادة الموسم';

  @override
  String get usSchedule => 'الجدول';

  @override
  String get usChange => 'تغيير';

  @override
  String get usDetails => 'التفاصيل';

  @override
  String get usSuggestedFor => 'مقترح لسيارتك';

  @override
  String get usReminders => 'تذكيرات الموسم';

  @override
  String get usRemindersSub => 'قبل الموسم وبعده، مرتان في الموسم كحد أقصى';

  @override
  String get usBenefitTrip => 'تذكير قبل الرحلة وبعدها';

  @override
  String get usBenefitOffers => 'عروض الموسم لسيارتك';

  @override
  String get usCertPrivacy =>
      'تُشارَك كصورة فقط: النتيجة وصور الفني، بدون رابط ولا رقم الهيكل';

  @override
  String get usFullReport => 'التقرير الكامل';

  @override
  String get usTechPhotos => 'صور الفني';

  @override
  String get usOk => 'سليمة';

  @override
  String get usWatch => 'قيد المتابعة';

  @override
  String get usAutoTag => 'تلقائي';

  @override
  String get usNextMaint => 'صيانتك القادمة';

  @override
  String usActivate(String care) {
    return 'فعّل $care';
  }

  @override
  String usActivated(String care) {
    return 'تم تفعيل $care';
  }

  @override
  String usHomeHeadOffroad(String car) {
    return 'للرحلات البرية: صيانة $car حسب ظروف قيادتها';
  }

  @override
  String usHomeHeadSport(String car) {
    return 'لأيام الحلبة: صيانة $car حسب ظروف قيادتها';
  }

  @override
  String usBasis(String basis) {
    return 'حسب ملف: $basis';
  }

  @override
  String usBenefitSchedule(String brand) {
    return 'جدول $brand لظروف التشغيل الصعبة';
  }

  @override
  String get usAddCarStep => 'الخطوة 2 من 2 · الاستخدام';

  @override
  String get usAddCarHint =>
      'اختر استخدامًا أو أكثر لنضبط التذكيرات وجدول الصيانة على ظروف قيادتك. يمكنك التغيير لاحقًا.';

  @override
  String get usFitsModel => 'يناسب موديلك';

  @override
  String get usAutoLine =>
      'نفعّل تلقائيًا حسب مدينتك وموديل سيارتك، دون تتبّع الموقع.';

  @override
  String get usContinue => 'متابعة';

  @override
  String get usSkip => 'تخطَّ';

  @override
  String get usTechTitle => 'الفني يقترح';

  @override
  String get usTechPhotos2 => 'صور الفني';

  @override
  String get usBookDoneTitle => 'تم حجز الفحص';

  @override
  String get usBookDoneBody =>
      'تم حجز فحص الموسم لهذه السيارة، وتصلك الشهادة بعد الفحص.';

  @override
  String get usBookCheck => 'احجز الفحص';

  @override
  String get usGuestTitle => 'فحوص الموسم';

  @override
  String get usGuestNudge => 'سجّل دخولك ونذكّرك كل موسم';

  @override
  String get usSignIn => 'تسجيل الدخول';

  @override
  String get usFleetTitle => 'الأساطيل والمسافات الطويلة';

  @override
  String get usFleetOne => 'إشعار واحد للأسطول';

  @override
  String get usFleetPending => 'اقتراح من الفرع بانتظار موافقتك';

  @override
  String get usFleetApprove => 'موافقة';

  @override
  String get usSeasonFrom => 'من إشعار بداية الموسم · جهّزنا لك التفاصيل';

  @override
  String usFleetApproved(String name) {
    return 'مفعّل تلقائيًا بموافقة $name';
  }

  @override
  String usFleetDue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سيارة حان موعد فحصها',
      many: '$n سيارة حان موعد فحصها',
      few: '$n سيارات حان موعد فحصها',
      two: 'سيارتان حان موعد فحصهما',
      one: 'سيارة واحدة حان موعد فحصها',
      zero: 'لا سيارات حان موعد فحصها',
    );
    return '$_temp0';
  }

  @override
  String usFleetGroup(int n, int due) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سيارة',
      many: '$n سيارة',
      few: '$n سيارات',
      two: 'سيارتان',
      one: 'سيارة واحدة',
    );
    return '$_temp0 · $due حان موعدها';
  }

  @override
  String get wzPickup => 'الاستلام';

  @override
  String get formName => 'الاسم الكامل';

  @override
  String get formPhone => 'رقم الجوال';

  @override
  String get formEmail => 'البريد الإلكتروني';

  @override
  String get formCity => 'المدينة';

  @override
  String get formIdentity => 'رقم الهوية';

  @override
  String get formCN => 'السجل التجاري';

  @override
  String get formQuantity => 'الكمية';

  @override
  String get formNote => 'ملاحظة (اختياري)';

  @override
  String get formSend => 'إرسال الطلب';

  @override
  String get formNameAr => 'الاسم الكامل (عربي)';

  @override
  String get formNameEn => 'الاسم الكامل (إنجليزي)';

  @override
  String get formGender => 'الجنس';

  @override
  String get genderMale => 'ذكر';

  @override
  String get genderFemale => 'أنثى';

  @override
  String get formWhatsapp => 'استلام التحديثات عبر واتساب';

  @override
  String get stepPersonal => 'البيانات الشخصية';

  @override
  String get stepWork => 'العمل';

  @override
  String get stepDocuments => 'المستندات';

  @override
  String get formJob => 'المسمى الوظيفي';

  @override
  String get formIncome => 'الدخل الشهري';

  @override
  String get formFirstPayment => 'الدفعة الأولى (اختياري)';

  @override
  String get formMonthlyAmount => 'القسط الشهري المفضل (اختياري)';

  @override
  String get formPeriod => 'مدة التمويل (شهور)';

  @override
  String get formWorkType => 'قطاع العمل';

  @override
  String get workPrivate => 'خاص';

  @override
  String get workGovernmental => 'حكومي';

  @override
  String get formSalaryBank => 'بنك الراتب';

  @override
  String get financeQ1 => 'هل أنت مسجل في سمة؟';

  @override
  String get financeQ2 => 'هل لديك مخالفات مرورية؟';

  @override
  String get financeQ3 => 'هل لديك قرض عقاري؟';

  @override
  String get financeQ4 => 'هل لديك التزامات أخرى؟';

  @override
  String get answerYes => 'نعم';

  @override
  String get answerNo => 'لا';

  @override
  String get formViolationsAmount => 'قيمة المخالفات';

  @override
  String get formObligationsAmount => 'قيمة الالتزامات الشهرية';

  @override
  String get formFinanceBank => 'جهة التمويل';

  @override
  String get docIdentity => 'الهوية الوطنية / السجل';

  @override
  String get docLicense => 'رخصة القيادة';

  @override
  String get docInsurance => 'شهادة التأمينات';

  @override
  String get docAccount => 'كشف حساب بنكي';

  @override
  String get docSalary => 'خطاب تعريف بالراتب';

  @override
  String get docUpload => 'رفع';

  @override
  String get docReplace => 'استبدال';

  @override
  String get errIdentity => 'أدخل رقماً صحيحاً من 10 أرقام.';

  @override
  String get errDocTooBig => 'حجم الملف أكبر من 4MB.';

  @override
  String get errAnswerAll => 'فضلاً أجب على جميع الأسئلة.';

  @override
  String get formNext => 'التالي';

  @override
  String get successTitle => 'تم استلام طلبك!';

  @override
  String get successReserve =>
      'ثبّتنا سيارتك بالعربون — سيتواصل معك فريقنا لإتمام الشراء.';

  @override
  String get successFinance =>
      'تم استلام طلب التمويل — سيتواصل معك مختص قريباً.';

  @override
  String get successContact =>
      'تم استلام الطلب — سيتصل بك مستشار المبيعات خلال أوقات العمل.';

  @override
  String get successRef => 'رقم المرجع';

  @override
  String get successClose => 'تم';

  @override
  String get reserveSignInFirst => 'سجّل الدخول لإتمام الشراء السريع.';

  @override
  String get sheetDownPayment => 'الدفعة الأولى';

  @override
  String get sheetAmountRequired => 'المبلغ المطلوب';

  @override
  String get offersTitle => 'العروض';

  @override
  String get offersEmpty => 'لا توجد عروض نشطة حاليًا.';

  @override
  String get offersView => 'عرض التفاصيل';

  @override
  String get offersEnded => 'انتهى';

  @override
  String offersEndedOn(String date) {
    return 'انتهى في $date';
  }

  @override
  String offersEndedNoticeTitle(String date) {
    return 'انتهى هذا العرض في $date';
  }

  @override
  String get offersEndedNoticeBody =>
      'لم يعد متاحًا للحجز، والعروض المنتهية لا تظهر في قائمة العروض. وصلتَ إليه من رابط أو تنبيه سابق.';

  @override
  String get offersEndedCta => 'انتهى العرض';

  @override
  String get offersDay => 'يوم';

  @override
  String get offersHour => 'ساعة';

  @override
  String get offersMin => 'دقيقة';

  @override
  String get offersSec => 'ثانية';

  @override
  String get offersPackages => 'الباقات';

  @override
  String get offersSupportedVehicles => 'اختر الفئة';

  @override
  String get offersTerms => 'الشروط والأحكام';

  @override
  String get offersApplyFinance => 'قدّم طلب تمويل';

  @override
  String get offersBuyWithOffer => 'اشترِ بالعرض';

  @override
  String get offersRemindMe => 'ذكّرني قبل الانتهاء بيوم';

  @override
  String offersReminderTitle(String title) {
    return 'ينتهي العرض غدًا: $title';
  }

  @override
  String get offersReminderBody => 'غدًا آخر يوم، اطّلع على العرض قبل انتهائه.';

  @override
  String get rmdSet => 'تم ضبط التذكير';

  @override
  String rmdOnLabel(String date) {
    return 'سنذكّرك · $date';
  }

  @override
  String get rmdCancelled => 'أُلغي التذكير';

  @override
  String get rmdDenied =>
      'الإشعارات متوقفة للتطبيق. فعّلها من الإعدادات لتصلك التذكيرات.';

  @override
  String docsReminderMonthTitle(String item, String car) {
    return 'تنتهي صلاحية $item لسيارتك $car بعد شهر';
  }

  @override
  String docsReminderSoonTitle(String item, String car) {
    return 'تنتهي صلاحية $item لسيارتك $car غدًا';
  }

  @override
  String docsReminderBody(String date) {
    return 'تاريخ الانتهاء $date، احرص على التجديد قبل ذلك.';
  }

  @override
  String get offersReserve => 'احجز العرض';

  @override
  String get offersRequest => 'اطلب العرض';

  @override
  String offersRate(String rate) {
    return 'نسبة التمويل $rate';
  }

  @override
  String offersFinanceNavTitle(String bank) {
    return 'عرض تمويل $bank';
  }

  @override
  String get ordFinAtBank => 'لدى البنك';

  @override
  String get ordFinAtBankSub => 'نُبلغك فور وصول رد البنك';

  @override
  String get protDiffAllGlassTint => 'تظليل حراري لكل الزجاج';

  @override
  String offersOldPriceA11y(String price) {
    return 'السعر قبل العرض $price ريال';
  }

  @override
  String get carInShowroom => 'في المعرض';

  @override
  String hmSalesCallbackCar(String car) {
    return 'يتواصل معك مستشار المبيعات لتأكيد التوفر والسعر النهائي لـ$car.';
  }

  @override
  String get offersSentTrack => 'تابع طلباتي';

  @override
  String get offersSentHome => 'العودة إلى الرئيسية';

  @override
  String get offersSentOffer => 'العرض';

  @override
  String get offersSubmitted => 'تم استلام طلبك — سيتواصل معك فريقنا قريبًا.';

  @override
  String get offersSubmitFailed => 'حدث خطأ ما — حاول مرة أخرى.';

  @override
  String get offersVehicle => 'السيارة';

  @override
  String get offersPackage => 'الباقة';

  @override
  String get offersYear => 'سنة الصنع';

  @override
  String get offersMeter => 'قراءة العداد';

  @override
  String get offersVinOptional => 'رقم الهيكل (اختياري)';

  @override
  String get offersIncome => 'صافي الدخل الشهري';

  @override
  String get offersPeriod => 'مدة التمويل';

  @override
  String get commonDone => 'تم';

  @override
  String get commonSubmit => 'إرسال';

  @override
  String get formFullName => 'الاسم الكامل';

  @override
  String get formFirstName => 'الاسم الأول';

  @override
  String get formLastName => 'اسم العائلة';

  @override
  String get formEmailOptional => 'البريد الإلكتروني (اختياري)';

  @override
  String get formNoteOptional => 'ملاحظات (اختياري)';

  @override
  String get formCheckFields => 'فضلًا تحقق من الحقول المطلوبة.';

  @override
  String get finTitle => 'موّل سيارتك';

  @override
  String get finSubtitle =>
      'اختر البنك وحدّد ميزانيتك واحصل على قسط شهري فوري.';

  @override
  String get finModeMonthly => 'بالقسط';

  @override
  String get finModeModel => 'بالموديل';

  @override
  String get finModeBudget => 'بالميزانية';

  @override
  String get finMonthlyPayment => 'القسط الشهري';

  @override
  String get finPeriodMonths => 'المدة (أشهر)';

  @override
  String get finFinalPayment => 'الدفعة الأخيرة';

  @override
  String get finSar => 'ر.س';

  @override
  String get finMo => 'شهر';

  @override
  String get finMaxPrice => 'أقصى سعر';

  @override
  String get finRefine => 'تصفية';

  @override
  String get finNoCars => 'لا توجد سيارات مطابقة للفلاتر.';

  @override
  String finFromMonthly(String amount) {
    return 'يبدأ من $amount / شهريًا';
  }

  @override
  String get finApply => 'موّلها';

  @override
  String get finEstMonthly => 'القسط الشهري';

  @override
  String get finEstAdvance => 'الدفعة الأولى';

  @override
  String get finEstBalloon => 'الدفعة الأخيرة';

  @override
  String get finEstTotal => 'الإجمالي';

  @override
  String get finEstFees => 'رسوم إدارية (شاملة الضريبة)';

  @override
  String get finBuyingAs => 'الشراء بصفة';

  @override
  String get finCommercialReg => 'السجل التجاري';

  @override
  String get finAdvanceOptional => 'الدفعة الأولى (اختياري)';

  @override
  String get finCashPrice => 'سعر الكاش';

  @override
  String get finCalculate => 'احسب التمويل';

  @override
  String get finCalcSub => 'اختر سيارتك وقارن القسط الشهري بين كل البنوك.';

  @override
  String get finBestOffer => 'أفضل العروض لك';

  @override
  String get finDownPct => 'نسبة الدفعة الأولى';

  @override
  String get finBankDefault => 'حسب البنك';

  @override
  String get finPerMonth => 'شهريًا';

  @override
  String get partsTitle => 'قطع غيار أصلية';

  @override
  String get partsSubtitle => 'ابحث عن القطع المتوافقة مع سيارتك.';

  @override
  String get partsSearchHint => 'ابحث بالاسم أو رقم القطعة';

  @override
  String partsResults(int count) {
    return '$count قطعة';
  }

  @override
  String get offerOnThisCar => 'عرض على هذه السيارة';

  @override
  String offerEndsInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'ينتهي بعد $days يومًا',
      many: 'ينتهي بعد $days يومًا',
      few: 'ينتهي بعد $days أيام',
      two: 'ينتهي بعد يومين',
      one: 'ينتهي بعد يوم واحد',
      zero: 'ينتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get storeAllServices => 'الكل';

  @override
  String partsMyCarOnly(String car) {
    return 'قطع $car فقط';
  }

  @override
  String get partsInStockOnly => 'متوفر فقط';

  @override
  String get partsEmpty => 'لا توجد قطع — جرّب بحثًا مختلفًا.';

  @override
  String get partsSearchFailed =>
      'تعذّر تحميل القطع. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get partsClearFilters => 'مسح الفلاتر';

  @override
  String get partsAskAdvisor => 'اسأل مستشار القطع';

  @override
  String get partsAskAdvisorText =>
      'مرحبًا، أبحث عن قطعة غيار ولم أجدها في التطبيق.';

  @override
  String partsAskAdvisorAbout(String topic) {
    return 'مرحبًا، أبحث عن قطعة غيار ولم أجدها في التطبيق: $topic';
  }

  @override
  String get partsCouponCheckFailed =>
      'تعذّر التحقق من الرمز. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get partsSortPriceDesc => 'السعر: من الأعلى للأقل';

  @override
  String get partsSortPriceAsc => 'السعر: من الأقل للأعلى';

  @override
  String partsDiscountPct(int pct) {
    return 'خصم $pct%';
  }

  @override
  String get partsSortNo => 'رقم القطعة';

  @override
  String get partsInStock => 'متوفر';

  @override
  String get partsOutOfStock => 'بالطلب';

  @override
  String get partsDetailHint =>
      'قطعة أصلية بضمان الوكيل. أضفها إلى السلة واستلمها من فرع حسن جميل.';

  @override
  String get protTitle => 'الحماية والتظليل';

  @override
  String get protSubtitle => 'اختر سيارتك لعرض الباقات المتاحة.';

  @override
  String get protPickToStart => 'اختر سيارتك للبدء';

  @override
  String get protNoPackages => 'لا توجد باقات لهذا الموديل حاليًا.';

  @override
  String get protVehicleType => 'فئة السيارة';

  @override
  String get protTierSilver => 'فضي';

  @override
  String get protTierGold => 'ذهبي';

  @override
  String get protTierPlatinum => 'بلاتيني';

  @override
  String get protTierDiamond => 'ماسي';

  @override
  String get protBookTitle => 'احجز الباقة';

  @override
  String get protBranch => 'الفرع';

  @override
  String get protPickDate => 'اختر التاريخ';

  @override
  String get protNoHours =>
      'لا توجد مواعيد متاحة في هذا اليوم — اختر يومًا آخر.';

  @override
  String get hoursLoadFailed => 'تعذّر تحميل المواعيد لهذا اليوم.';

  @override
  String get hoursLoadFailedRetry => 'تعذّر تحميل المواعيد · أعد المحاولة';

  @override
  String get protBooked => 'تم استلام حجزك — سيتواصل معك فريق الصيانة للتأكيد.';

  @override
  String get protConfirmBooking => 'تأكيد الحجز';

  @override
  String get acGoodMorning => 'صباح الخير';

  @override
  String get acGoodAfternoon => 'مساء الخير';

  @override
  String get acGoodEvening => 'مساء الخير';

  @override
  String get acGreetingSub => 'سياراتك جاهزة لمشوارك القادم.';

  @override
  String get acCarInService => 'سيارتك قيد الصيانة';

  @override
  String get acCarReady => 'سيارتك جاهزة للاستلام';

  @override
  String get acStageReceived => 'الاستلام';

  @override
  String get acStageInProgress => 'قيد العمل';

  @override
  String get acStageQuality => 'الفحص النهائي';

  @override
  String get acStageReady => 'جاهزة';

  @override
  String get acStagePayment => 'بانتظار الدفع';

  @override
  String get acAmountDue => 'المبلغ المطلوب';

  @override
  String get acSadad => 'رقم سداد';

  @override
  String get acUpcomingBooking => 'موعد الصيانة القادم';

  @override
  String get acCarDetails => 'تفاصيل السيارة';

  @override
  String get acNoCarsTitle => 'أضف سيارتك وتابع كل ما يخصها';

  @override
  String get acNoCarsSub =>
      'الصيانة والحجوزات والفواتير والعروض المخصصة لسيارتك — في مكان واحد.';

  @override
  String get acMyGarage => 'سياراتي';

  @override
  String get acAddCarShort => 'أضف سيارة';

  @override
  String get acAddCarTitle => 'أضف سيارتك';

  @override
  String get acAddCarSub =>
      'لديك سيارة؟ سجّلها برقم الهيكل. تبحث عن سيارة؟ تصفّح المتجر.';

  @override
  String get acHaveCar => 'لديّ سيارة، سجّلها';

  @override
  String get acNoCar => 'ليس لديّ سيارة، تصفّح السيارات';

  @override
  String get acAddCarCta => 'أضف سيارتي';

  @override
  String get acAddCarDone => 'تمت إضافة سيارتك إلى سياراتك.';

  @override
  String get acVin => 'رقم الهيكل (VIN)';

  @override
  String get acVinHelp => '17 خانة، تجده في استمارة السيارة';

  @override
  String get acPlateOptional => 'رقم اللوحة (اختياري)';

  @override
  String get acAliasOptional => 'اسم السيارة (اختياري)';

  @override
  String get acDuplicateVin => 'رقم الهيكل هذا مسجّل بالفعل في سياراتك.';

  @override
  String get acInvalidVin => 'أكمل رقم الهيكل: يجب أن يكون 17 خانة.';

  @override
  String get acUpdateMeter => 'تحديث العداد';

  @override
  String get acCurrentKm => 'القراءة الحالية';

  @override
  String get acInvalidReading => 'أدخل قراءة صحيحة.';

  @override
  String acLowerReading(String latest) {
    return 'لا يمكن أن تكون القراءة أقل من آخر قراءة مسجلة، وهي $latest كم.';
  }

  @override
  String acLastBranchReading(String km) {
    return 'آخر قراءة موثقة: $km كم';
  }

  @override
  String get acChipReady => 'جاهزة';

  @override
  String acNextShort(String km) {
    return 'الصيانة عند $km كم';
  }

  @override
  String acNextPm(String next, String remaining) {
    return 'الصيانة القادمة عند $next كم — متبقي تقريبًا $remaining كم';
  }

  @override
  String acPmOverdue(String next) {
    return 'حان موعد صيانة $next كم';
  }

  @override
  String get acPmNeedsReading => 'أدخل قراءة العداد لمعرفة الصيانة المناسبة';

  @override
  String get acPmNoPlan => 'لا تتوفر خطة صيانة لهذا الموديل حاليًا.';

  @override
  String acOdometerLine(String km, String source) {
    return 'العداد: $km كم ($source)';
  }

  @override
  String get acSourceBranch => 'موثقة من الفرع';

  @override
  String get acSourceCustomer => 'إدخالك';

  @override
  String get acBuyCar => 'شراء سيارة';

  @override
  String get acMyOrders => 'متابعة طلباتي';

  @override
  String get acAllServices => 'جميع الخدمات';

  @override
  String get acJourneys => 'متابعة طلباتك';

  @override
  String get acJourneyService => 'صيانة';

  @override
  String get acJourneyBooking => 'حجز';

  @override
  String get acJourneyOrder => 'طلب';

  @override
  String get acJourneyFinance => 'طلب تمويل';

  @override
  String get acActionNeeded => 'مطلوب إجراء';

  @override
  String get acOrderTracking => 'تتبع الطلب';

  @override
  String get acNoTracking => 'لا توجد تحديثات تتبع بعد.';

  @override
  String get acOffersForYou => 'عروض مختارة لك';

  @override
  String get acTabForYou => 'لك';

  @override
  String get acVinLabel => 'رقم الهيكل';

  @override
  String get acPlate => 'اللوحة';

  @override
  String get acModelCode => 'كود الموديل';

  @override
  String get acLastMaintenance => 'آخر صيانة';

  @override
  String get acMeter => 'العداد';

  @override
  String get mbTitle => 'حجز صيانة';

  @override
  String get mbService => 'الخدمة';

  @override
  String get mbPackage => 'باقة الصيانة';

  @override
  String get notifTitle => 'التنبيهات';

  @override
  String get notifClear => 'مسح الكل';

  @override
  String get notifEmpty => 'لا توجد تنبيهات بعد.';

  @override
  String get notifLoadFailed =>
      'تعذّر تحميل الإشعارات. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get newsTitle => 'الأخبار';

  @override
  String get newsSubtitle => 'آخر الإطلاقات والفعاليات والإعلانات.';

  @override
  String get newsEmpty => 'لا توجد أخبار بعد.';

  @override
  String newsReadTime(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دقيقة قراءة',
      few: '$n دقائق قراءة',
      two: 'دقيقتان قراءة',
      one: 'دقيقة قراءة',
    );
    return '$_temp0';
  }

  @override
  String get newsTextSize => 'حجم الخط';

  @override
  String newsNext(String title) {
    return 'التالي: $title';
  }

  @override
  String get newsLatest => 'الأحدث';

  @override
  String get contactTitle => 'تواصل معنا';

  @override
  String get contactSubtitle => 'اختر الفرع وأرسل رسالتك وسيتواصل معك فريقنا.';

  @override
  String get contactOpenMaps => 'افتح في خرائط Google';

  @override
  String get contactFormTitle => 'أرسل رسالة';

  @override
  String get contactSent => 'تم استلام رسالتك — سيتواصل معك فريقنا.';

  @override
  String get contactSubject => 'الموضوع';

  @override
  String get contactMessage => 'رسالتك';

  @override
  String get contactBranches => 'فروعنا';

  @override
  String get finReqTitle => 'طلبات التمويل';

  @override
  String get finReqEmpty => 'لا توجد طلبات تمويل بعد.';

  @override
  String get finReqReason => 'السبب';

  @override
  String get finReqTimeline => 'سجل المتابعة';

  @override
  String get finStageReceived => 'تم استلام طلبك';

  @override
  String get finStageContacting => 'جارِ التواصل معك';

  @override
  String get finStageSentToBank => 'تم إرساله للبنك';

  @override
  String get finStageApproved => 'تمت الموافقة';

  @override
  String get finStageRejected => 'تعذّر القبول';

  @override
  String get trackTitle => 'تتبع الصيانة';

  @override
  String get trackLive => 'مباشر';

  @override
  String get trackReconnecting => 'جارِ إعادة الاتصال…';

  @override
  String get trackEmpty =>
      'لا توجد سيارات في الورشة حاليًا — عند استلام سيارتك ستتابعها هنا لحظة بلحظة.';

  @override
  String get acAllServicesSub => 'كل خدمات حسن جميل على بُعد ضغطة.';

  @override
  String get offersForMyCar => 'لسيارتي';

  @override
  String get offersAnotherCar => 'سيارة أخرى';

  @override
  String mbStepOf(int step) {
    return 'الخطوة $step من 3';
  }

  @override
  String get mbStep1Title => 'اختر الخدمة';

  @override
  String get mbStep1Sub => 'ما الذي تحتاج إليه سيارتك؟';

  @override
  String get mbStep2Title => 'بيانات السيارة';

  @override
  String get mbStep2Sub => 'احجز لإحدى سياراتك أو لسيارة أخرى.';

  @override
  String get mbStep3Title => 'الموعد وبيانات التواصل';

  @override
  String get mbStep3Sub => 'اختر اليوم والوقت وأكّد بياناتك.';

  @override
  String get mbForMyCar => 'حجز لإحدى سياراتي';

  @override
  String get mbForAnotherCar => 'حجز لسيارة أخرى';

  @override
  String get mbVinAuto => 'تمت تعبئته تلقائيًا';

  @override
  String get mbNext => 'التالي';

  @override
  String get mbBack => 'السابق';

  @override
  String get mbBadgeSecure => 'حجز آمن';

  @override
  String get mbBadgeWarranty => 'ضمان 12 شهر';

  @override
  String get mbBadgeFreeCancel => 'إلغاء مجاني';

  @override
  String get calSun => 'أحد';

  @override
  String get calMon => 'إثنين';

  @override
  String get calTue => 'ثلاثاء';

  @override
  String get calWed => 'أربعاء';

  @override
  String get calThu => 'خميس';

  @override
  String get calFri => 'جمعة';

  @override
  String get calSat => 'سبت';

  @override
  String get calAvailable => 'مختار';

  @override
  String calSlotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موعد',
      many: '$count موعدًا',
      few: '$count مواعيد',
      two: 'موعدان',
      one: 'موعد واحد',
    );
    return '$_temp0';
  }

  @override
  String get calFull => 'ممتلئ';

  @override
  String get calHoliday => 'إجازة';

  @override
  String get calUnavailable => 'غير متاح';

  @override
  String get mbSubService => 'الخدمة الفرعية';

  @override
  String get protBasePrice => 'السعر الأساسي';

  @override
  String get protVat => 'الضريبة (15%)';

  @override
  String get protTotal => 'السعر الإجمالي';

  @override
  String get protReservePay => 'احجز وادفع بأمان';

  @override
  String get protMyCars => 'سياراتي';

  @override
  String get payMethodTitle => 'طريقة الدفع';

  @override
  String get payTinting => 'درجة التظليل';

  @override
  String get payConfirm => 'تأكيد ومتابعة الدفع';

  @override
  String get paySuccess => 'تم تأكيد الدفع — حجزك مؤكد.';

  @override
  String get payFailed => 'لم يكتمل الدفع — يمكنك المحاولة مرة أخرى.';

  @override
  String get payStartFailed =>
      'تعذّر بدء عملية الدفع، ولم يُخصم أي مبلغ. حاول مرة أخرى.';

  @override
  String get payOutOfStock =>
      'هذه الباقة غير متوفرة في الفرع حاليًا، ولم يُخصم أي مبلغ. اختر باقة أخرى أو حاول لاحقًا.';

  @override
  String get reserveNotOnline =>
      'هذه السيارة غير متاحة للحجز الإلكتروني حاليًا. تواصل معنا أو اختر سيارة أخرى.';

  @override
  String get payPending =>
      'استلمنا عملية الدفع ونؤكدها الآن. لا تُعِد الدفع، سيظهر الطلب مدفوعًا بمجرد تأكيده.';

  @override
  String get paySadad => 'ادفع عبر سداد بهذا الرقم:';

  @override
  String get payGatewayTitle => 'دفع آمن';

  @override
  String get protVinLabel => 'رقم الهيكل (VIN)';

  @override
  String get protVinHelper => 'مطلوب لإنشاء طلبك، تجده في الاستمارة.';

  @override
  String get protVinError => 'أدخل رقم هيكل صحيحًا من 17 خانة.';

  @override
  String get payMyfatoorahTag => 'بطاقة / Apple Pay / STC Pay';

  @override
  String get payTabbyTag => 'قسّمها على 4 — بدون فوائد';

  @override
  String get payTamaraTag => 'قسّمها حتى 12 — متوافقة مع الشريعة';

  @override
  String get homeProtForCar => 'باقات الحماية لسيارتك';

  @override
  String get offersForYourCar => 'لسيارتك';

  @override
  String get offersPickTime => 'اختر الوقت';

  @override
  String get profileAccount => 'الحساب والملف الشخصي';

  @override
  String get profileVehiclesSub => 'سياراتك وتفاصيلها';

  @override
  String get profileOrdersSub => 'تابع طلباتك وخدماتك';

  @override
  String get profileFinanceSub => 'تابع طلبات التمويل';

  @override
  String get profileFavoritesSub => 'سياراتك المحفوظة';

  @override
  String get profileNotifSub => 'صندوق إشعاراتك';

  @override
  String get profileContactSub => 'الفروع والدعم';

  @override
  String get profilePrefs => 'التفضيلات';

  @override
  String get profileDarkMode => 'الوضع الداكن';

  @override
  String get profileLanguage => 'اللغة';

  @override
  String get profileOn => 'مفعّل';

  @override
  String get profileOff => 'متوقف';

  @override
  String get profilePersonal => 'البيانات الشخصية';

  @override
  String get acActiveBadge => 'نشطة';

  @override
  String get svcProtectionSub => 'أفلام حماية وتظليل بجودة متميزة لسيارتك.';

  @override
  String get svcFinanceSub => 'خطط تمويل مرنة لترقيتك القادمة.';

  @override
  String get svcOffersSub => 'أحدث عروض السيارات والصيانة.';

  @override
  String get svcStoreSub => 'اطلب سيارتك أونلاين بخطوات بسيطة.';

  @override
  String get svcModelsSub => 'استكشف كل الموديلات والفئات.';

  @override
  String get svcFavoritesSub => 'السيارات التي أعجبتك في مكان واحد.';

  @override
  String get svcFinReqSub => 'تابع حالة طلبات التمويل الخاصة بك.';

  @override
  String get svcNewsSub => 'آخر أخبار حسن جميل والإصدارات.';

  @override
  String get svcContactSub => 'فروعنا وقنوات التواصل معنا.';

  @override
  String get svcTrackingSub => 'تابع سيارتك في الورشة لحظة بلحظة.';

  @override
  String get protPopular => 'الأكثر طلبًا';

  @override
  String get protSelectPackage => 'اختر الباقة';

  @override
  String get offersClaim => 'احصل على العرض الآن';

  @override
  String get protChoose => 'اختيار';

  @override
  String get protWhyTitle => 'لماذا تختار خدماتنا؟';

  @override
  String get protWhyUv => 'حماية UV';

  @override
  String get protWhyUvSub => 'حماية من أشعة الشمس.';

  @override
  String get protWhyWater => 'طارد للمياه';

  @override
  String get protWhyWaterSub => 'تقنية النانو الهايدروفوبية.';

  @override
  String get protWhyInstall => 'تركيب احترافي';

  @override
  String get protWhyInstallSub => 'على يد فنيين معتمدين.';

  @override
  String get protWhyWarranty => 'جودة مضمونة';

  @override
  String get protWhyWarrantySub => 'ضمان على جميع الخدمات.';

  @override
  String get protBookNow => 'احجز موعد الآن';

  @override
  String get protSelectedCar => 'السيارة المختارة';

  @override
  String get protPlate => 'رقم اللوحة';

  @override
  String get protOtherModel => 'اختيار موديل آخر';

  @override
  String get contactCallNow => 'اتصل الآن';

  @override
  String get partsSortRelevance => 'الأنسب';

  @override
  String get jdStatus => 'الحالة';

  @override
  String get jdReference => 'رقم المرجع';

  @override
  String get jdDate => 'التاريخ';

  @override
  String get jdTotal => 'الإجمالي';

  @override
  String get jdPayNow => 'ادفع الآن';

  @override
  String get jdDetailsTitle => 'تفاصيل الطلب';

  @override
  String get pcTitle => 'سلة قطع الغيار';

  @override
  String get pcEmpty => 'سلتك فارغة';

  @override
  String get pcSummary => 'الملخص';

  @override
  String get pcCoupon => 'كود الخصم';

  @override
  String get pcApply => 'تطبيق';

  @override
  String get pcCouponInvalid => 'الكود غير صالح';

  @override
  String get pcSubtotal => 'الإجمالي الفرعي';

  @override
  String get pcDiscount => 'الخصم';

  @override
  String get pcVat => 'ضريبة القيمة المضافة (15%)';

  @override
  String get pcTotal => 'الإجمالي';

  @override
  String get pcCheckout => 'إتمام الطلب';

  @override
  String get pcContinue => 'متابعة التسوق';

  @override
  String get pcRemove => 'إزالة';

  @override
  String pcStockMax(int n) {
    return 'المتوفر الآن: $n';
  }

  @override
  String pcStockRestLater(int n, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '$n متوفرة الآن · الباقي خلال $_temp0';
  }

  @override
  String get pcAddToCart => 'أضف إلى السلة';

  @override
  String get pcInCart => 'في السلة';

  @override
  String get pcQty => 'الكمية';

  @override
  String get pcCheckoutTitle => 'إتمام الطلب والدفع';

  @override
  String get pcPickup => 'استلام من الفرع';

  @override
  String get pcPickupMethod => 'طريقة الاستلام';

  @override
  String get pcChooseBranch => 'اختر الفرع';

  @override
  String get pcContact => 'بيانات التواصل';

  @override
  String get pcPayMethod => 'طريقة الدفع';

  @override
  String get pcOrder => 'الطلب';

  @override
  String get pcPayMyfatoorah => 'بطاقة ائتمان (ماي فاتورة)';

  @override
  String get pcPayTabby => 'تابي — قسّمها على 4 دفعات';

  @override
  String get pcPayTamara => 'تمارا — قسط حتى 12 دفعة';

  @override
  String get pcPaySadad => 'سداد';

  @override
  String get pcSadadTitle => 'رقم سداد';

  @override
  String get pcSadadHint => 'ادفع عبر سداد باستخدام هذا الرقم.';

  @override
  String get pcSuccess => 'تم استلام طلبك بنجاح!';

  @override
  String get pcOrderNo => 'رقم الطلب';

  @override
  String get pcPayFailed => 'لم يكتمل الدفع. حاول مرة أخرى.';

  @override
  String get pcAdded => 'تمت الإضافة إلى السلة';

  @override
  String get pcViewCart => 'عرض السلة';

  @override
  String get ucTitle => 'سيارات مستعملة';

  @override
  String get ucSubtitle =>
      'سيارات معروضة من ملّاكها، وبعضها مفحوص لدى حسن جميل لراحة بالك.';

  @override
  String get ucFilterAll => 'الكل';

  @override
  String get ucFilterInspected => 'المفحوصة';

  @override
  String get ucFilterUnder80k => 'أقل من 80 ألف';

  @override
  String get ucFilter2022 => '2022 وأحدث';

  @override
  String get ucFilterNoMatch => 'لا توجد سيارات تطابق هذا الفلتر.';

  @override
  String get ucSellCta => 'اعرض سيارتك';

  @override
  String get ucEmpty => 'لا توجد سيارات معروضة حالياً.';

  @override
  String get ucLoadFailed => 'تعذّر تحميل السيارات المستعملة.';

  @override
  String get ucDetailLoadFailed => 'تعذّر تحميل تفاصيل هذه السيارة.';

  @override
  String get ucCarNotFound => 'لم تعد هذه السيارة معروضة، ربما تم بيعها.';

  @override
  String get ucInspected => 'مفحوصة بواسطة حسن جميل';

  @override
  String get ucPriceOnContact => 'السعر عند التواصل';

  @override
  String get ucKm => 'كم';

  @override
  String get ucWhatsapp => 'تواصل للشراء عبر واتساب';

  @override
  String get ucCarInfo => 'معلومات السيارة';

  @override
  String get ucInspectionTitle => 'فحص السيارة الشامل';

  @override
  String get ucInspectionSub => 'فحص دقيق لكل أجزاء السيارة لدى حسن جميل.';

  @override
  String get ucSafety => 'الأمان';

  @override
  String get ucComfort => 'الراحة';

  @override
  String get ucTech => 'تقنيات';

  @override
  String get ucExterior => 'تجهيزات خارجية';

  @override
  String get ucYear => 'السنة';

  @override
  String get ucMileage => 'الممشى';

  @override
  String get ucFuel => 'الوقود';

  @override
  String get ucGearbox => 'الجير';

  @override
  String get ucDrive => 'الدفع';

  @override
  String get ucCondition => 'الحالة';

  @override
  String get ucSeats => 'المقاعد';

  @override
  String get ucDoors => 'الأبواب';

  @override
  String get ucExtColor => 'اللون الخارجي';

  @override
  String get ucIntColor => 'اللون الداخلي';

  @override
  String get ucOrigin => 'الوارد';

  @override
  String get ucLicenseDuration => 'مدة الرخصة';

  @override
  String get ucNotes => 'ملاحظات';

  @override
  String get ucAddTitle => 'اعرض سيارتك المستعملة';

  @override
  String get ucStepOwner => 'المالك';

  @override
  String get ucStepCar => 'السيارة';

  @override
  String get ucStepSpecs => 'المواصفات';

  @override
  String get ucStepLicense => 'الرخصة والملاحظات';

  @override
  String get ucStepPhotos => 'الصور';

  @override
  String get ucStepReview => 'المراجعة';

  @override
  String get ucBrand => 'العلامة';

  @override
  String get ucCarName => 'اسم السيارة';

  @override
  String get ucModelName => 'الموديل / الفئة';

  @override
  String get ucBodyType => 'نوع الهيكل';

  @override
  String get ucPrice => 'السعر (اختياري)';

  @override
  String get ucChassis => 'رقم الهيكل (VIN)';

  @override
  String get ucLicenseNo => 'رقم اللوحة / الرخصة';

  @override
  String get ucLicenseExpiry => 'تاريخ انتهاء الرخصة';

  @override
  String ucLicenseYearsUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سنة',
      few: 'سنوات',
      two: 'سنتان',
      one: 'سنة',
    );
    return '$_temp0';
  }

  @override
  String get ucReqInspection => 'أطلب فحص حسن جميل لسيارتي';

  @override
  String get ucAddPhotos => 'أضف صور السيارة';

  @override
  String get ucSubmit => 'إرسال الطلب';

  @override
  String get ucSubmitted =>
      'تم استلام طلبك! سنراجع البيانات ونتواصل معك عند الموافقة.';

  @override
  String ucRefNo(String ref) {
    return 'رقم الطلب $ref';
  }

  @override
  String get ucInspOk => 'سليم';

  @override
  String ucInspIssues(int count) {
    return '$count ملاحظات';
  }

  @override
  String get ucInspectedAt => 'مفحوصة لدى حسن جميل';

  @override
  String get ucInspectedShort => 'مفحوصة';

  @override
  String get ucDetailTitle => 'تفاصيل السيارة';

  @override
  String get ucContactNote =>
      'يرد عليك البائع مباشرة. نقترح المعاينة في فرع حسن جميل.';

  @override
  String get ucFeatures => 'التجهيزات';

  @override
  String get ucSellerNotes => 'ملاحظات البائع:';

  @override
  String ucStepOf(int step, int total, String name) {
    return 'الخطوة $step من $total · $name';
  }

  @override
  String get ucIntroOwner => 'نراجع بياناتك ونتواصل معك قبل نشر سيارتك.';

  @override
  String get ucMileageKm => 'الممشى (كم)';

  @override
  String get ucPriceHint => 'اتركه فارغًا ليظهر «السعر عند التواصل».';

  @override
  String get ucNotesOptional => 'ملاحظات (اختياري)';

  @override
  String get ucReqInspectionSub => 'تظهر سيارتك بشارة «مفحوصة» بعد الفحص';

  @override
  String get ucIntroPhotos =>
      'أضف صورًا واضحة من كل الجهات. الصور الجيدة تجذب المشترين أسرع.';

  @override
  String ucPhotosAdded(int count) {
    return '$count صور مضافة';
  }

  @override
  String get ucIntroReview =>
      'راجع البيانات قبل الإرسال. يمكنك الرجوع إلى أي خطوة بزر «السابق».';

  @override
  String get ucInspectionRow => 'فحص حسن جميل';

  @override
  String get ucRequested => 'مطلوب';

  @override
  String get ucNotRequested => 'غير مطلوب';

  @override
  String get ucConsent =>
      'بالإرسال توافق على مراجعة حسن جميل لبيانات سيارتك قبل نشرها.';

  @override
  String get ucSentTitle => 'تم استلام طلبك';

  @override
  String ucSentBody(String car) {
    return 'سنراجع بيانات $car ونتواصل معك على جوالك عند الموافقة.';
  }

  @override
  String get ucSentBodyGeneric =>
      'سنراجع بيانات سيارتك ونتواصل معك على جوالك عند الموافقة.';

  @override
  String get ucPickDate => 'اختر التاريخ';

  @override
  String get ucRemovePhoto => 'حذف الصورة';

  @override
  String get favFrom => 'من';

  @override
  String get favAvailableNow => 'متاحة الآن';

  @override
  String get trkHubTitle => 'متابعة الطلبات';

  @override
  String get trkAll => 'الكل';

  @override
  String get trkKindMaintenance => 'الصيانة';

  @override
  String get trkKindProtection => 'الحماية والتظليل';

  @override
  String get trkKindOrders => 'طلباتي';

  @override
  String get trkHubEmpty => 'لا توجد طلبات للمتابعة.';

  @override
  String get trkStageBooked => 'الحجز';

  @override
  String get trkStageReceived => 'الاستلام';

  @override
  String get trkStageAgreement => 'الاتفاقية';

  @override
  String get trkStageInProgress => 'قيد العمل';

  @override
  String get trkStageQuality => 'الفحص النهائي';

  @override
  String get trkStageReady => 'جاهزة';

  @override
  String get trkStageDelivered => 'التسليم';

  @override
  String get trkAgreementTitle => 'بانتظار موافقتك';

  @override
  String get trkAgreementBody =>
      'راجع عرض الإصلاح ووقّع الاتفاقية ليبدأ الورشة بالعمل.';

  @override
  String get trkAgreementCta => 'عرض الاتفاقية';

  @override
  String get trkEta => 'الجاهزية المتوقعة';

  @override
  String get trkCanceled => 'ملغي';

  @override
  String get trkRateTitle => 'كيف كانت خدمتنا؟';

  @override
  String get trkRateBody =>
      'تم تسليم سيارتك. قيّم الخدمة — لن يستغرق الأمر دقيقة.';

  @override
  String get trkRateCta => 'قيّم الخدمة';

  @override
  String get evalTitle => 'تقييم الزيارة';

  @override
  String get evalNote => 'هل تودّ إضافة ملاحظة؟ (اختياري)';

  @override
  String get evalNoteHint => 'مثال: كان المستشار متعاونًا جدًا';

  @override
  String get evalTellUs => 'أخبرنا بالتفاصيل';

  @override
  String get evalSubmit => 'أرسل التقييم';

  @override
  String get evalMissingAnswers => 'من فضلك أجب على جميع الأسئلة المطلوبة.';

  @override
  String get evalThanksTitle => 'شكراً لك!';

  @override
  String get evalThanksBody => 'تم تسجيل تقييمك. رأيك يهمنا.';

  @override
  String get evalUnavailable => 'التقييم غير متاح';

  @override
  String get evalUnavailableBody => 'رابط التقييم هذا لم يعد صالحاً.';

  @override
  String get mbuyType => 'نوع الشراء';

  @override
  String get mbuyOnline => 'أونلاين';

  @override
  String get mbuyOrder => 'أمر شراء';

  @override
  String get mbuyFastReserve => 'شراء سريع';

  @override
  String get mbuyCash => 'كاش';

  @override
  String get mbuyDelivery => 'طريقة الاستلام';

  @override
  String get mbuyBranch => 'استلام من الفرع';

  @override
  String get mbuyAddress => 'توصيل لعنوان';

  @override
  String get mbuyAddressHint => 'اكتب عنوان التوصيل';

  @override
  String get mbuySwipe => 'اسحب لإتمام الطلب';

  @override
  String get mbuySelect => 'اختر...';

  @override
  String get onboardingHello => 'أهلاً';

  @override
  String get modelsAvailableTrims => 'الفئات المتوفرة';

  @override
  String get modelsChooseTrim => 'اختر الفئة';

  @override
  String get modelsChosen => 'تم الاختيار';

  @override
  String get modelsDiffsOnly => 'إظهار الاختلافات فقط';

  @override
  String get modelsCompareHint => 'اختر فئتين للمقارنة جنبًا إلى جنب';

  @override
  String get modelsColorsTitle => 'الألوان المتاحة';

  @override
  String get modelsSpecsFor => 'مواصفات الفئة';

  @override
  String get pfTitle => 'حسابي';

  @override
  String get pfMyData => 'بياناتي';

  @override
  String get pfMyCars => 'سياراتي';

  @override
  String get pfMyOrders => 'طلباتي';

  @override
  String get pfMyBookings => 'حجوزاتي';

  @override
  String get pfFinanceRequests => 'طلبات التمويل';

  @override
  String get pfFavorites => 'المفضلة';

  @override
  String get pfNotifications => 'التنبيهات';

  @override
  String get pfContactData => 'بيانات الاتصال';

  @override
  String get pfPassword => 'كلمة المرور';

  @override
  String get pfDeleteAccount => 'حذف الحساب';

  @override
  String get pfSave => 'حفظ التغييرات';

  @override
  String get pfSaved => 'تم الحفظ بنجاح';

  @override
  String get pfSaveFailed => 'تعذّر حفظ بعض البيانات';

  @override
  String get pfNameAr => 'الاسم بالعربية';

  @override
  String get pfNameEn => 'الاسم بالإنجليزية';

  @override
  String get pfFirstName => 'الاسم الأول';

  @override
  String get pfMiddleName => 'اسم الأب';

  @override
  String get pfLastName => 'اسم العائلة';

  @override
  String get pfGender => 'الجنس';

  @override
  String get pfCountry => 'الدولة';

  @override
  String get pfCity => 'المدينة';

  @override
  String get pfAddress => 'العنوان';

  @override
  String get pfIdentity => 'رقم الهوية';

  @override
  String get pfCr => 'السجل التجاري';

  @override
  String get pfAccountType => 'صفة الحساب';

  @override
  String get pfPhone => 'رقم الجوال';

  @override
  String get pfEmail => 'البريد الإلكتروني';

  @override
  String get pfPhoneExists => 'رقم الجوال مستخدم بالفعل في حساب آخر';

  @override
  String get pfEmailExists => 'البريد الإلكتروني مستخدم بالفعل';

  @override
  String get pfIdentityExists => 'رقم الهوية مستخدم بالفعل';

  @override
  String get pfOldPassword => 'كلمة المرور الحالية';

  @override
  String get pfNewPassword => 'كلمة المرور الجديدة';

  @override
  String get pfConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get pfPasswordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get pfPasswordShort => '6 أحرف على الأقل';

  @override
  String get pfWrongOldPassword => 'كلمة المرور الحالية غير صحيحة';

  @override
  String get pfChangePassword => 'تغيير كلمة المرور';

  @override
  String get pfDeleteWarning =>
      'سيتم تعطيل حسابك وإخفاء بياناتك من التطبيق. لا يمكن التراجع عن هذا الإجراء من التطبيق.';

  @override
  String get pfDeleteConfirmHint => 'اكتب \"حذف\" للتأكيد';

  @override
  String get pfDeleteWord => 'حذف';

  @override
  String get pfSignedInAs => 'مسجّل الدخول باسم';

  @override
  String get pfChangePhoto => 'تغيير الصورة';

  @override
  String get pfViewPhoto => 'عرض الصورة';

  @override
  String get pfPhotoUpdated => 'تم تحديث الصورة';

  @override
  String get pfPhotoFailed => 'تعذّر تحديث الصورة — حاول مرة أخرى.';

  @override
  String get pfGuest => 'زائر';

  @override
  String get pfSignIn => 'تسجيل الدخول';

  @override
  String get pfNoNotifications => 'لا توجد إشعارات بعد';

  @override
  String get pfNoFavorites => 'لا توجد عناصر في المفضلة';

  @override
  String get cmpTitle => 'الشكاوى';

  @override
  String get cmpSubmit => 'تقديم شكوى';

  @override
  String get cmpSubmitSub => 'أخبرنا بما حدث وسيتابع فريقنا شكواك خطوة بخطوة';

  @override
  String get cmpTrack => 'متابعة الشكاوى';

  @override
  String get cmpTrackSub => 'تابع حالة شكاواك وردود فريقنا خطوة بخطوة';

  @override
  String get cmpType => 'نوع الشكوى';

  @override
  String get cmpTypeSales => 'المبيعات';

  @override
  String get cmpTypeParts => 'قطع الغيار';

  @override
  String get cmpTypeMaintenance => 'الصيانة';

  @override
  String get cmpTypeOther => 'أخرى';

  @override
  String get cmpName => 'الاسم';

  @override
  String get cmpPhone => 'الهاتف';

  @override
  String get cmpEmail => 'البريد الإلكتروني (اختياري)';

  @override
  String get cmpSubject => 'الموضوع (اختياري)';

  @override
  String get cmpBody => 'تفاصيل الشكوى';

  @override
  String get cmpBodyHint => 'اشرح لنا ما حدث بالتفصيل…';

  @override
  String get cmpAttach => 'صور مرفقة (اختياري)';

  @override
  String get cmpAttachHint =>
      'يمكنك إرفاق حتى 6 صور (بحد أقصى 4 ميجابايت للصورة)';

  @override
  String get cmpConsent => 'أوافق على سياسة الخصوصية ومعالجة بياناتي الشخصية';

  @override
  String get cmpSend => 'إرسال الشكوى';

  @override
  String get cmpSent => 'تم استلام شكواك';

  @override
  String get cmpRef => 'رقم الشكوى';

  @override
  String get cmpStageReceived => 'تم استلام الشكوى';

  @override
  String get cmpStageUpdated => 'تحديث / رد';

  @override
  String get cmpStageSolved => 'تم الحل';

  @override
  String get cmpStatusNew => 'تم الاستلام';

  @override
  String get cmpStatusUpdated => 'يوجد رد جديد';

  @override
  String get cmpStatusSolved => 'تم الحل';

  @override
  String get cmpConversation => 'المحادثة';

  @override
  String get cmpYou => 'أنت';

  @override
  String get cmpStaff => 'فريق خدمة العملاء';

  @override
  String get cmpReplyHint => 'اكتب ردك…';

  @override
  String get cmpReplySend => 'إرسال الرد';

  @override
  String get cmpEmpty => 'لا توجد شكاوى بعد';

  @override
  String get cmpBodyText => 'نص الشكوى';

  @override
  String get finReqSub => 'امتلك سيارتك مع عروض تمويل لا تفوتك';

  @override
  String get finAbsher => 'تعبئة البيانات من أبشر';

  @override
  String get finAbsherOtp => 'رمز التحقق';

  @override
  String get finAbsherId => 'رقم الهوية';

  @override
  String get finAbsherMobile => 'رقم الجوال';

  @override
  String get finAbsherBirth => 'تاريخ الميلاد (الشهر والسنة)';

  @override
  String get finAbsherSend => 'أرسل رمز التحقق';

  @override
  String get finAbsherConfirm => 'تأكيد';

  @override
  String get finAbsherFilled => 'تمت تعبئة البيانات من أبشر';

  @override
  String get finDocs => 'المستندات المطلوبة';

  @override
  String get finDocsHint =>
      'اختياري الآن — يمكنك إرفاقها لتسريع طلبك، أو سيتواصل معك فريقنا لاستلامها';

  @override
  String get finWorkSector => 'جهة العمل';

  @override
  String get finGov => 'حكومي';

  @override
  String get finPrivate => 'قطاع خاص';

  @override
  String get finIdDoc => 'الهوية الوطنية';

  @override
  String get finLicenseDoc => 'رخصة القيادة';

  @override
  String get finSalaryDoc => 'تعريف بالراتب';

  @override
  String get finInsuranceDoc => 'برنت التأمينات';

  @override
  String get finStatementDoc => 'كشف حساب بنكي';

  @override
  String get finUpload => 'رفع';

  @override
  String get finUploaded => 'تم الإرفاق';

  @override
  String get finPickFile => 'اختر ملفًا (صورة أو PDF)';

  @override
  String get finFileTooBig => 'الحد الأقصى 4 ميجابايت';

  @override
  String get docTakePhoto => 'التقط صورة';

  @override
  String get docFromPhotos => 'اختر من الصور';

  @override
  String get docFromFiles => 'ملف (PDF أو صورة)';

  @override
  String get docTooBigTakePhoto =>
      'الملف أكبر من 4 ميجابايت. التقط صورة للمستند أو اختره من الصور ليُصغَّر تلقائيًا.';

  @override
  String get docPickFailed =>
      'تعذّر فتح الكاميرا أو الصور. تحقق من الأذونات في الإعدادات.';

  @override
  String get finIncome => 'صافي الدخل الشهري';

  @override
  String get finFirstPayOptional => 'الدفعة الأولى (اختياري)';

  @override
  String get finLastPay => 'الدفعة الأخيرة';

  @override
  String get finMonthly => 'القسط الشهري';

  @override
  String get finFinalPrice => 'السعر النهائي';

  @override
  String get finPeriodTitle => 'مدة التمويل';

  @override
  String get finMonths => 'شهر';

  @override
  String get finNotes => 'ملاحظات';

  @override
  String get finFullName => 'الاسم الكامل';

  @override
  String get finSendReq => 'إرسال الطلب';

  @override
  String get finReqSent => 'تم استلام طلبك';

  @override
  String get finReqRef => 'رقم الطلب';

  @override
  String get finTrackCta => 'تابع الطلب';

  @override
  String get finBankRate => 'جهة التمويل';

  @override
  String get finIncomeRequired => 'أدخل صافي الدخل';

  @override
  String get trkKindFinance => 'التمويل';

  @override
  String get acJobCard => 'بطاقة العمل';

  @override
  String get acTabMyCars => 'سياراتي';

  @override
  String get acStoreToyota => 'متجر تويوتا';

  @override
  String get acStoreLexus => 'متجر لكزس';

  @override
  String get acKm => 'كم';

  @override
  String get acQuickTitle => 'خدمات سريعة';

  @override
  String get cpnExclusive => 'عرض حصري';

  @override
  String get cpnCopied => 'تم نسخ الكود';

  @override
  String get cpnRemove => 'إزالة';

  @override
  String get cpnCouponDiscount => 'خصم الكوبون';

  @override
  String get svcPartsSub => 'قطع غيار أصلية لسيارتك — استلام من الفرع';

  @override
  String get mhTitle => 'خدمات الصيانة';

  @override
  String get mhHeroBadge => 'مركز الصيانة';

  @override
  String get mhHeroTitle => 'احجز صيانتك';

  @override
  String get mhHeroAccent => 'في 10 ثوانٍ';

  @override
  String get mhHeroSub =>
      'مركز صيانة معتمد بخبرة تتجاوز 60 عامًا. قطع غيار أصلية وفنيون معتمدون من المصنع.';

  @override
  String get mhBadgeCertified => 'صيانة معتمدة رسميًا';

  @override
  String get mhBadgeSaso => 'معتمد من SASO';

  @override
  String get mhReserveNow => 'احجز الآن';

  @override
  String get mhPeriodic => 'الجدول الدوري';

  @override
  String get mhYears => 'عام خبرة';

  @override
  String get mhCars => 'سيارة خُدمت';

  @override
  String get mhSatisfaction => 'رضا الضيوف';

  @override
  String get mhBranches => 'فرع';

  @override
  String get mhJourney => 'رحلة صيانتك';

  @override
  String get mhJourneySub => 'أربع خطوات بسيطة فقط من الحجز إلى الاستلام.';

  @override
  String get mhStep1 => 'حجز موعد';

  @override
  String get mhStep1Sub => 'اختر الخدمة والوقت المناسب لك';

  @override
  String get mhStep2 => 'فحص السيارة';

  @override
  String get mhStep2Sub => 'يقوم خبراؤنا بفحص دقيق وشامل';

  @override
  String get mhStep3 => 'تنفيذ الصيانة';

  @override
  String get mhStep3Sub => 'تتم الصيانة بأعلى معايير الجودة';

  @override
  String get mhStep4 => 'استلام السيارة';

  @override
  String get mhStep4Sub => 'استلم سيارتك جاهزة وبأفضل حال';

  @override
  String get mhOffers => 'عروض الصيانة';

  @override
  String get mhWhyTitle => 'لماذا تختار حسن جميل؟';

  @override
  String get mhWhySub => 'أرقام وحقائق تتحدث عن نفسها.';

  @override
  String get mhFeatures => 'المزايا';

  @override
  String get mhUs => 'نحن';

  @override
  String get mhOthers => 'غيرنا';

  @override
  String get mhRowParts => 'قطع غيار أصلية 100%';

  @override
  String get mhRowDiag => 'أجهزة فحص معتمدة من المصنع';

  @override
  String get mhRowTeam => 'فريق عمل متخصص';

  @override
  String get mhRowReport => 'تقرير فني رقمي بالصور';

  @override
  String get mhRowTech => 'فنيون معتمدون من المصنع';

  @override
  String get mhFeedback => 'آراء الضيوف';

  @override
  String get mhVerified => 'ضيف موثّق';

  @override
  String get mhPeriodicTitle => 'جدول الصيانة الدورية';

  @override
  String get mhPeriodicSub => 'اختر المسافة لعرض بنود الصيانة المجدولة.';

  @override
  String get mhPeriodicEmpty => 'لا توجد بيانات صيانة دورية حالياً.';

  @override
  String get mhImportant => 'ملاحظة هامة';

  @override
  String get mhReady => 'جاهز للحجز؟';

  @override
  String get mhReadySub => 'احجز موعدك خلال ثوانٍ واستلم سيارتك بأفضل حال.';

  @override
  String get mhBookService => 'احجز خدمة';

  @override
  String get mhWhatsApp => 'تحدث عبر واتساب';

  @override
  String get alNickname => 'الاسم المستعار';

  @override
  String get alRename => 'تغيير الاسم';

  @override
  String get alSaved => 'تم حفظ الاسم';

  @override
  String get contactPopTitle => 'خدمة العملاء';

  @override
  String get contactPopOnline => 'متصل الآن';

  @override
  String get contactPopWhatsApp => 'محادثة واتساب';

  @override
  String get contactPopCall => 'اتصل بنا';

  @override
  String get osOrderDetails => 'تفاصيل الطلب';

  @override
  String get osInclVat => 'شامل ضريبة القيمة المضافة';

  @override
  String get osExteriorColor => 'اللون الخارجي';

  @override
  String get osInnerColor => 'اللون الداخلي';

  @override
  String get osTotal => 'الإجمالي';

  @override
  String get osAmountRequired => 'المبلغ المطلوب دفعه';

  @override
  String get osHowYouPay => 'طريقة الدفع';

  @override
  String get osPayHint =>
      'تُدفع الدفعة الأولى عبر فيزا أو مدى، والمبلغ المتبقي عبر سداد.';

  @override
  String get formPayConfirm => 'ادفع وأكّد الطلب';

  @override
  String get reserveWillPay => 'ستدفع الآن';

  @override
  String get linkTerms => 'الشروط والأحكام';

  @override
  String get linkPrivacy => 'سياسة الخصوصية';

  @override
  String get termsPrefix => 'قرأت ';

  @override
  String get termsJoin => ' و';

  @override
  String get termsSuffix => ' وأوافق عليهما.';

  @override
  String get finReqLearnTitle => 'متطلبات التمويل والمستندات';

  @override
  String get finReqLearnMore => 'اعرف أكثر';

  @override
  String get finReqDialogReqs => 'متطلبات التمويل';

  @override
  String get finReqDialogDocs => 'المستندات المطلوبة';

  @override
  String get finReqSaudi => 'سعودي';

  @override
  String get finReqResident => 'مقيم';

  @override
  String get finReqAge => 'عمر المتقدّم 21 سنة أو أكثر';

  @override
  String get finReqWorkDuration => 'مدة العمل 95 يومًا على الأقل';

  @override
  String get finReqSalarySaudi => 'الراتب يبدأ من 3,000 ريال';

  @override
  String get finReqSalaryResident => 'الراتب يبدأ من 5,000 ريال';

  @override
  String get finReqDoc1 => 'الهوية الشخصية سارية المفعول';

  @override
  String get finReqDoc2 => 'رخصة قيادة سارية المفعول';

  @override
  String get finReqDoc3 => 'برنت التأمينات الاجتماعية، لا يتجاوز عمره 10 أيام';

  @override
  String get finReqDoc4 =>
      'تعريف بالراتب مصدّق من الغرفة التجارية، لا يتجاوز عمره شهرين';

  @override
  String get finReqDoc5 => 'كشف حساب آخر 3 أشهر';

  @override
  String get cpcTitle => 'أكمل شراء سيارتك';

  @override
  String get cpcDepositBanner =>
      'تم استلام العربون وتأكيد حجز سيارتك. أكمل خطوات الشراء أدناه.';

  @override
  String get cpcYourCar => 'سيارتك';

  @override
  String get cpcStepProtection => 'الحماية والتظليل';

  @override
  String get cpcStepContract => 'العقد والتوقيع';

  @override
  String get cpcStepDelivery => 'جدولة التسليم';

  @override
  String get cpcStepPayment => 'المبلغ المتبقي';

  @override
  String get cpcProtectionHint =>
      'نركّبها قبل التسليم، وتُضاف قيمتها إلى المبلغ المتبقي.';

  @override
  String get cpcNoPackages =>
      'لا توجد باقات حماية متاحة لهذه المركبة. يمكنك المتابعة بدون إضافة.';

  @override
  String get cpcNoneSelected => 'لم تختر أي باقة';

  @override
  String cpcSelectedCount(int count) {
    return '$count باقة مختارة';
  }

  @override
  String get cpcByChoice => 'حسب الاختيار';

  @override
  String get cpcConfirmSelection => 'تأكيد الاختيار';

  @override
  String get cpcContinueWithout => 'متابعة بدون إضافة';

  @override
  String get cpcLockedStep =>
      'هذه الخطوة قريبًا في التطبيق — سيتواصل معك فريقنا لإكمالها.';

  @override
  String get cpcNotFound => 'تعذّر العثور على حجز السيارة المرتبط بهذا الرابط.';

  @override
  String get cpcResumeBanner => 'أكمل عملية شراء سيارتك';

  @override
  String get cpcSelectionDone =>
      'تم تسجيل اختيارك — سيتم إكمال الخطوات التالية مع فريقنا.';

  @override
  String get cpcCompletePurchase => 'أكمل الشراء';

  @override
  String get cpcBack => 'السابق';

  @override
  String get cpcSignInFirst => 'سجّل الدخول لمتابعة خطوات شراء سيارتك.';

  @override
  String get cpcContractTitle => 'عقد البيع';

  @override
  String get cpcAddons => 'الإضافات:';

  @override
  String get cpcContractPreparing =>
      'جارٍ إنشاء أمر البيع وتجهيز العقد، من فضلك لا تغلق الشاشة…';

  @override
  String get cpcContractFailed => 'تعذّر إنشاء أمر البيع.';

  @override
  String get cpcContractReady => 'عقد البيع الخاص بك جاهز.';

  @override
  String get cpcViewContract => 'اقرأ العقد (PDF)';

  @override
  String get cpcAgreeContract => 'أوافق على شروط وأحكام عقد البيع.';

  @override
  String get cpcAgreeFirst => 'يجب الموافقة على الشروط أولاً.';

  @override
  String get cpcNoIdentity => 'رقم الهوية غير متوفر في حسابك.';

  @override
  String get cpcSignAbsher => 'التوقيع عبر أبشر';

  @override
  String get cpcSignOtpHint => 'أرسلنا رمز التحقق إلى جوالك المسجّل في أبشر';

  @override
  String get cpcSignConfirm => 'وقّع العقد';

  @override
  String get cpcSignResend => 'إعادة إرسال الرمز';

  @override
  String get cpcSignSendFailed => 'تعذّر إرسال رمز التوثيق، حاول مجددًا.';

  @override
  String get cpcSignInvalidOtp => 'رمز التحقق غير صحيح.';

  @override
  String get cpcTestModeSign => 'وضع الاختبار: يتم التوقيع بدون أبشر.';

  @override
  String get cpcSignTest => 'توقيع العقد (اختبار)';

  @override
  String get cpcAlreadySigned => 'تم توقيع العقد.';

  @override
  String get cpcContinue => 'متابعة';

  @override
  String get cpcDeliveryHint => 'اختر تاريخ ووقت استلام سيارتك.';

  @override
  String get cpcDeliveryLoading => 'جارٍ تحميل جدولة التسليم…';

  @override
  String get cpcDeliveryNotReady =>
      'سيتم تفعيل جدولة التسليم بعد تأكيد أمر البيع. يمكنك متابعة الدفع الآن وجدولة التسليم لاحقًا.';

  @override
  String get cpcDeliveryDate => 'التاريخ';

  @override
  String get cpcDeliveryTimes => 'الوقت';

  @override
  String get cpcDeliveryNoSlots =>
      'لا توجد أوقات متاحة في هذا اليوم. جرّب تاريخًا آخر.';

  @override
  String get cpcDeliveryBooked => 'تم حجز موعد التسليم';

  @override
  String get cpcDeliveryBookFailed => 'تعذّر حجز الموعد، حاول مجددًا.';

  @override
  String get cpcDeliveryConfirm => 'تأكيد الموعد';

  @override
  String get cpcDeliveryLater => 'جدولة لاحقًا';

  @override
  String get cpcContinuePayment => 'متابعة للدفع';

  @override
  String get cpcPayTitle => 'سداد المبلغ المتبقي';

  @override
  String get cpcPayCar => 'سعر السيارة (شامل الضريبة)';

  @override
  String get cpcPayAddons => 'الإضافات (حماية وتظليل)';

  @override
  String get cpcPayDeposit => 'العربون المدفوع';

  @override
  String get cpcPayRemaining => 'المبلغ المتبقي';

  @override
  String get cpcPayProceed => 'إتمام الدفع';

  @override
  String get cpcSadadOpenBank =>
      'افتح تطبيق البنك ← سداد وأدخل الرقم لإتمام الدفع.';

  @override
  String get cpcPayDone => 'تم إتمام شراء سيارتك بنجاح';

  @override
  String get cpcPayProcessing => 'عملية الدفع قيد المعالجة';

  @override
  String get cpcPayThanks =>
      'شكرًا لاختيارك حسن جميل. ستصلك تفاصيل التسليم قريبًا.';

  @override
  String get cpcPayConfirming => 'جارٍ التحقق من حالة الدفع…';

  @override
  String get cpcTestModePay =>
      'وضع الاختبار: يتم اعتبار الدفع مكتملًا بدون التوجه لبوابة الدفع.';

  @override
  String get cpcPayTest => 'إتمام الشراء (اختبار)';

  @override
  String get cpcTestPaid => 'تم إتمام الشراء (وضع الاختبار)';

  @override
  String get cpcTestPaidHint => 'تم اجتياز جميع الخطوات بنجاح بدون دفع فعلي.';

  @override
  String get offersFinancingBy => 'جهة التمويل';

  @override
  String get offersRateLabel => 'نسبة التمويل';

  @override
  String get offersDefaultMonths => 'شهرًا مدة افتراضية';

  @override
  String get offersMaxMonths => 'شهرًا حدًا أقصى';

  @override
  String get pfDeleteNote =>
      'تنبيه: هذا الإجراء سيحذف حسابك ويخفي جميع بياناتك نهائيًا ولا يمكن التراجع عنه من التطبيق.';

  @override
  String get pfDeleteDialogTitle => 'حذف الحساب؟';

  @override
  String get pfDeleteDialogBody =>
      'هل أنت متأكد أنك تريد حذف حسابك؟ سيتم إخفاء بياناتك من التطبيق ولا يمكن التراجع عن هذا الإجراء.';

  @override
  String get pfCancel => 'إلغاء';

  @override
  String get osGrade => 'الفئة';

  @override
  String get osModelYear => 'سنة الصنع';

  @override
  String get osVehicleSpecs => 'مواصفات السيارة';

  @override
  String get secFingerprint => 'البصمة';

  @override
  String get secDevicePasscode => 'رمز الجوال';

  @override
  String get secLockTitle => 'التطبيق مقفل';

  @override
  String get secUnlockReason => 'افتح تطبيق حسن جميل';

  @override
  String secUnlockWith(String method) {
    return 'افتح بـ $method';
  }

  @override
  String get secEnableReason => 'أكّد هويتك لتفعيل القفل';

  @override
  String secPromptTitle(String method) {
    return 'ادخل بـ $method في المرة القادمة';
  }

  @override
  String get secPromptBody =>
      'يفتح التطبيق بنظرة بدلًا من الرمز، وتبقى بياناتك على جهازك.';

  @override
  String secPromptEnable(String method) {
    return 'استخدم $method';
  }

  @override
  String get secPromptLater => 'ليس الآن';

  @override
  String get pushPrimerTitle => 'نخبرك أول ما تجهز سيارتك';

  @override
  String get pushPrimerBody =>
      'تنبيهات بموعد الصيانة، ومرحلة سيارتك في الورشة، والفواتير. لا تصلك العروض إلا إذا فعّلتها.';

  @override
  String get pushPrimerAllow => 'فعّل التنبيهات';

  @override
  String get wdNextService => 'الصيانة القادمة';

  @override
  String get wdKmLeft => 'كم متبقية';

  @override
  String get wdOverdue => 'الصيانة متأخرة';

  @override
  String get wdNeedsReading => 'حدّث قراءة العداد';

  @override
  String get wdInWorkshop => 'سيارتك في الورشة';

  @override
  String get wdReadyToPay => 'الفاتورة جاهزة للدفع';

  @override
  String get woReadyForPickup => 'السيارة جاهزة للاستلام';

  @override
  String get woPayAtPickup =>
      'ادفع الآن واستلمها مباشرة، أو ادفع عند الاستلام.';

  @override
  String get wdBookService => 'احجز صيانة';

  @override
  String get wdSignIn => 'سجّل الدخول لترى سيارتك';

  @override
  String get wdNoCar => 'أضف سيارتك';

  @override
  String get wdUpcomingBooking => 'موعدك القادم';

  @override
  String get wdStageReceived => 'تم الاستلام';

  @override
  String get wdStageInProgress => 'قيد العمل';

  @override
  String get wdStageQualityCheck => 'الفحص النهائي';

  @override
  String get wdStageReady => 'جاهزة للتسليم';

  @override
  String get wdStagePayment => 'بانتظار الدفع';

  @override
  String get stAccount => 'الحساب';

  @override
  String get stAccountDetails => 'بياناتي وسياراتي';

  @override
  String get stSecurity => 'الأمان والخصوصية';

  @override
  String get stSecurityFooter =>
      'عند التفعيل يطلب التطبيق هويتك كلما رجعت إليه بعد المدة المحددة.';

  @override
  String stLockWith(String method) {
    return 'قفل التطبيق بـ $method';
  }

  @override
  String get stLockUnavailable => 'قفل التطبيق (غير متاح على هذا الجوال)';

  @override
  String get stLockAfter => 'اطلب الفتح';

  @override
  String get stLockImmediately => 'فورًا';

  @override
  String stLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count دقيقة',
      many: 'بعد $count دقيقة',
      few: 'بعد $count دقائق',
      two: 'بعد دقيقتين',
      one: 'بعد دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get stPrivacyShield => 'إخفاء المحتوى في قائمة التطبيقات';

  @override
  String get stNotifications => 'التنبيهات';

  @override
  String get stNotifFooter => 'تنبيهات الاستدعاء والسلامة تصلك دائمًا.';

  @override
  String get stNotifSystemOff => 'التنبيهات متوقفة على الجوال';

  @override
  String get stTurnOn => 'تفعيل';

  @override
  String get stNotifService => 'الصيانة وحالة سيارتي';

  @override
  String get stNotifPayments => 'الموافقات والمدفوعات';

  @override
  String get stNotifOrders => 'الطلبات والتمويل';

  @override
  String get stNotifMarketing => 'العروض والأخبار';

  @override
  String get stLiveActivity => 'التتبع المباشر على شاشة القفل';

  @override
  String get stLiveProgress => 'متابعة السيارة في شريط الإشعارات';

  @override
  String get stAppearance => 'المظهر واللغة';

  @override
  String get stTheme => 'المظهر';

  @override
  String get stThemeSystem => 'تلقائي';

  @override
  String get stThemeLight => 'فاتح';

  @override
  String get stThemeDark => 'داكن';

  @override
  String get stLangSystem => 'تلقائي';

  @override
  String get stLanguage => 'اللغة';

  @override
  String get stFeedback => 'اللمس';

  @override
  String get stHaptics => 'اهتزاز خفيف عند اللمس';

  @override
  String get stHapticsFooter => 'اهتزاز قصير يؤكد الإضافة للسلة والدفع والحجز.';

  @override
  String get stWidgets => 'الودجت';

  @override
  String get stAddWidget => 'أضف ودجت سيارتك';

  @override
  String get stWidgetIntro =>
      'يعرض الودجت سيارتك والصيانة القادمة، ومرحلة سيارتك في الورشة، بدون فتح التطبيق.';

  @override
  String get stWidgetIos1 =>
      'اضغط مطولًا على مكان فارغ في الشاشة الرئيسية حتى تهتز الأيقونات.';

  @override
  String get stWidgetIos2 => 'اضغط «تعديل» ثم «إضافة ودجت».';

  @override
  String get stWidgetIos3 => 'ابحث عن «حسن جميل» واختر الحجم المناسب.';

  @override
  String get stWidgetIos4 =>
      'يمكنك إضافته أيضًا إلى شاشة القفل، ويظهر في CarPlay تلقائيًا.';

  @override
  String get stWidgetAndroid1 =>
      'اضغط مطولًا على مكان فارغ في الشاشة الرئيسية.';

  @override
  String get stWidgetAndroid2 => 'اختر «الأدوات» (Widgets) ثم «حسن جميل».';

  @override
  String get stWidgetAndroid3 => 'اسحب الودجت للمكان الذي تريده.';

  @override
  String get stPrivacy => 'الخصوصية والبيانات';

  @override
  String get stPrivacyPolicy => 'سياسة الخصوصية';

  @override
  String get stClearCache => 'مسح البيانات المؤقتة';

  @override
  String get stCacheCleared => 'تم مسح البيانات المؤقتة';

  @override
  String get stDeleteAccount => 'حذف الحساب';

  @override
  String get stAbout => 'عن التطبيق';

  @override
  String get stRateApp => 'قيّم التطبيق';

  @override
  String get stContactUs => 'تواصل معنا';

  @override
  String get stTerms => 'الشروط والأحكام';

  @override
  String get stOpenSourceLicenses => 'تراخيص البرامج مفتوحة المصدر';

  @override
  String get stVersion => 'الإصدار';

  @override
  String get stSignOutConfirm => 'تسجيل الخروج من هذا الجوال؟';

  @override
  String get storeTitle => 'المتجر';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navOnlineCars => 'السيارات أونلاين';

  @override
  String get navSectionStore => 'أقسام المتجر';

  @override
  String get navSectionAccount => 'الحساب';

  @override
  String get navTools => 'أدوات';

  @override
  String get navSearchApp => 'ابحث في التطبيق';

  @override
  String get navSections => 'الأقسام';

  @override
  String get navCtxNotifKinds => 'أنواع التنبيهات';

  @override
  String get navCtxOrdersFilter => 'تصفية الطلبات';

  @override
  String get navCollapseSidebar => 'طي الشريط الجانبي';

  @override
  String get navExpandSidebar => 'توسيع الشريط الجانبي';

  @override
  String get storeSub => 'سيارات، صيانة، حماية وقطع غيار';

  @override
  String get storeSvcCars => 'السيارات';

  @override
  String get storeSvcProtection => 'الحماية';

  @override
  String get storeSvcMaintenance => 'الصيانة';

  @override
  String get storeSvcUsed => 'المستعملة';

  @override
  String get storeSvcFinance => 'التمويل';

  @override
  String get storeSvcParts => 'قطع الغيار';

  @override
  String get partsCategories => 'الأقسام';

  @override
  String get pfMyCarsOrders => 'سياراتي وطلباتي';

  @override
  String get pfHelp => 'المساعدة';

  @override
  String get modelRequestQuote => 'اطلب عرض سعر';

  @override
  String acPmTitle(String km) {
    return 'صيانة $km كم';
  }

  @override
  String acPmLeft(String km) {
    return 'باقي $km كم';
  }

  @override
  String acLastVisit(String date) {
    return 'آخر زيارة $date';
  }

  @override
  String get pfEdit => 'تعديل';

  @override
  String get trkTabActive => 'النشطة';

  @override
  String get trkTabDone => 'المكتملة';

  @override
  String trkFinanceTitle(String bank) {
    return 'طلب تمويل · $bank';
  }

  @override
  String get acAddCarQuick => 'أضف سيارة في ثوانٍ';

  @override
  String get acAddCarCardSub =>
      'صوّر الاستمارة أو أدخل رقم الهيكل، ونجلب التفاصيل وسجل الصيانة تلقائيًا.';

  @override
  String get acAddCarCardCta => 'صوّر الاستمارة';

  @override
  String get mbChange => 'تغيير';

  @override
  String get mbSlotTaken => 'هذا الموعد حُجز للتو. اختر وقتًا آخر.';

  @override
  String get bookingHourNotAllowed =>
      'الوقت المختار غير متاح لهذه الخدمة، اختر وقتًا أبكر أو يومًا آخر.';

  @override
  String mbStepOfTotal(int step, int total) {
    return 'الخطوة $step من $total';
  }

  @override
  String get mbTime => 'الوقت';

  @override
  String get finAbsherSub => 'الاسم ورقم الهوية والجوال';

  @override
  String finReqNo(String id) {
    return 'رقم الطلب $id';
  }

  @override
  String get notifToday => 'اليوم';

  @override
  String get notifThisWeek => 'هذا الأسبوع';

  @override
  String get notifEarlier => 'أقدم';

  @override
  String get stNavStyle => 'شريط التنقل';

  @override
  String get stGlass => 'زجاج سائل';

  @override
  String get stClassic => 'كلاسيكي';

  @override
  String get stGlassHint =>
      'الزجاج السائل هو الافتراضي، ويتحول تلقائيًا لكلاسيكي إذا فعّلت «زيادة التباين» في الجوال.';

  @override
  String get storeSearchHint => 'ابحث عن سيارة أو قطعة أو باقة';

  @override
  String get storeSearchCars => 'السيارات';

  @override
  String get storeSearchParts => 'قطع الغيار';

  @override
  String get storeSearchServices => 'الخدمات';

  @override
  String get storeSearchEmpty => 'لا توجد نتائج — جرّب كلمة أخرى.';

  @override
  String get storeBuyOnline => 'اشترِ أونلاين';

  @override
  String get storeBuyOnlineSub => 'سيارات جاهزة بسعر واضح';

  @override
  String get storeProtectionSub => 'تركيب في الفرع بموعد';

  @override
  String get storePartsSub => 'أصلية ومضمونة';

  @override
  String get modelsAll => 'كل الموديلات';

  @override
  String modelsCount(int count) {
    return '$count موديلاً';
  }

  @override
  String get a11yBranches => 'الفروع';

  @override
  String get a11yRemoveFavorite => 'إزالة من المفضلة';

  @override
  String get a11yIncrease => 'زيادة';

  @override
  String get a11yDecrease => 'إنقاص';

  @override
  String get a11yShowPassword => 'إظهار كلمة المرور';

  @override
  String get a11yHidePassword => 'إخفاء كلمة المرور';

  @override
  String get dashInWorkshop => 'في الورشة الآن';

  @override
  String get dashModelYear => 'سنة الصنع';

  @override
  String get dashFullTracking => 'التتبع الكامل';

  @override
  String get dashContactSub => 'الفرع ومستشارك';

  @override
  String get dashMessage => 'رسالة';

  @override
  String get ghReadyOnline => 'جاهزة للشراء أونلاين';

  @override
  String get ghRegisterAddCar => 'سجّل وأضف سيارتك';

  @override
  String get ghRegisterAddCarSub =>
      'تذكير بالصيانة، وتتبع سيارتك في الورشة، وعروض لسيارتك.';

  @override
  String get storeAllModels => 'كل الموديلات';

  @override
  String get storeNoOnlineCars => 'لا توجد سيارات أونلاين حاليًا';

  @override
  String get storeNoOnlineCarsBody =>
      'تصفّح كل الموديلات أو السيارات المستعملة.';

  @override
  String get storeNoModels => 'لا توجد موديلات معروضة حاليًا';

  @override
  String get storeFromShort => 'من';

  @override
  String get storeOfferEyebrow => 'عرض المتجر';

  @override
  String storeOfferDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متبقٍ $count يومًا',
      many: 'متبقٍ $count يومًا',
      few: 'متبقٍ $count أيام',
      two: 'متبقٍ يومان',
      one: 'متبقٍ يوم واحد',
      zero: 'ينتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get storePartsMine => 'قطع غيار أصلية لسيارتك';

  @override
  String get storePartsMineSub => 'مطابقة لموديل سيارتك وسنتها';

  @override
  String get storePartsOther => 'سيارة أخرى؟';

  @override
  String get storePartsOtherSub => 'اختر الموديل والسنة لعرض القطع المطابقة';

  @override
  String get storePartsSubFit => 'أصلية ومطابقة لسيارتك';

  @override
  String get storeProtectionSubLong => 'تركيب في الفرع بموعد تختاره';

  @override
  String get storeUsedCars => 'السيارات المستعملة';

  @override
  String get pmTitle => 'طريقة الدفع';

  @override
  String get pmSecure => 'دفع آمن عبر ماي فاتورة';

  @override
  String get pmApplePay => 'Apple Pay';

  @override
  String get pmApplePaySub => 'بلمسة Face ID';

  @override
  String get pmCard => 'بطاقة مدى أو ائتمانية';

  @override
  String get pmCardSub => 'مدى أو فيزا أو ماستركارد';

  @override
  String get pmStcPay => 'STC Pay';

  @override
  String get pmStcPaySub => 'من محفظتك برقم جوالك';

  @override
  String get pmBnpl => 'قسّطها بدون فوائد';

  @override
  String pmBnplSub(String amount) {
    return '4 دفعات × $amount مع تابي · أو 3 مع تمارا';
  }

  @override
  String get pmSadad => 'سداد';

  @override
  String get pmSadadSub => 'رقم فاتورة تدفعه من تطبيق بنكك خلال 24 ساعة';

  @override
  String get pmUnavailable => 'غير متاح هنا';

  @override
  String get pmWhyDeposit => 'عربون السيارة يُدفع فورًا ليثبت الحجز';

  @override
  String get pmWhyCar => 'لتقسيط السيارة اطلب تمويلًا بنكيًا';

  @override
  String get pmWhyNoPath => 'لا ندعمه لهذا الطلب بعد';

  @override
  String get pmWhyBnplPaused => 'التقسيط متوقف حاليًا لهذا الطلب';

  @override
  String get pmTabbyChip => 'تابي · 4 دفعات';

  @override
  String get pmTamaraChip => 'تمارا · 3 دفعات';

  @override
  String pmCtaCard(String amount) {
    return 'ادفع $amount بالبطاقة';
  }

  @override
  String pmCtaStcPay(String amount) {
    return 'ادفع $amount عبر STC Pay';
  }

  @override
  String pmCtaTabby(String amount) {
    return 'ادفع $amount مع تابي';
  }

  @override
  String pmCtaTamara(String amount) {
    return 'ادفع $amount مع تمارا';
  }

  @override
  String pmCtaSadad(String amount) {
    return 'أصدر رقم سداد بـ $amount';
  }

  @override
  String get pmApplePayButton => 'الدفع باستخدام';

  @override
  String get pmApplePayButtonLabel => 'الدفع باستخدام Apple Pay';

  @override
  String get pmTotalVat => 'الإجمالي شامل الضريبة';

  @override
  String get pmStripTitle => 'طرق الدفع المتاحة';

  @override
  String pmStripBnplNote(String why) {
    return 'التقسيط بدون فوائد غير متاح هنا · $why';
  }

  @override
  String get pmScreenTitle => 'طرق الدفع';

  @override
  String get pmScreenIntro =>
      'ادفع بالطريقة التي تناسبك. كل المدفوعات آمنة ومشفّرة عبر ماي فاتورة، ونصدر لك فاتورة ضريبية بعد الدفع.';

  @override
  String get pmHowApplePay => 'بلمسة Face ID من محفظة جهازك';

  @override
  String get pmHowCard => 'احفظ بطاقتك للمرة القادمة';

  @override
  String get pmHowBnpl => '4 دفعات مع تابي أو 3 مع تمارا';

  @override
  String get pmWhereTitle => 'أين تتوفر كل طريقة';

  @override
  String get pmColParts => 'القطع';

  @override
  String get pmColService => 'الخدمات';

  @override
  String get pmColDeposit => 'عربون السيارة';

  @override
  String get pmColCar => 'باقي السيارة';

  @override
  String get pmAvailable => 'متاح';

  @override
  String get pmNotAvailable => 'غير متاح';

  @override
  String get pmScreenNote =>
      'عربون السيارة يُدفع فورًا ليثبت حجزك. ولتقسيط السيارة نفسها اطلب تمويلًا من أحد البنوك عبر التطبيق.';

  @override
  String get pmFinanceCta => 'اطلب تمويلًا لسيارتك';

  @override
  String get pmDepositToday => 'العربون اليوم';

  @override
  String get pmPayNow => 'تدفع الآن';

  @override
  String get trkEmptyActiveTitle => 'لا توجد طلبات حالية';

  @override
  String get trkEmptyActiveBody =>
      'عندما تحجز صيانة أو تطلب قطعًا أو تتقدّم بطلب تمويل، تجده هنا لتتابعه خطوة بخطوة.';

  @override
  String get trkEmptyBook => 'احجز صيانة';

  @override
  String get trkEmptyShowDone => 'عرض الطلبات المكتملة';

  @override
  String get trkEmptyDoneTitle => 'لا توجد طلبات مكتملة';

  @override
  String get trkEmptyDoneBody => 'تظهر هنا طلباتك بعد اكتمالها.';

  @override
  String todayWorkOrder(String no) {
    return 'أمر عمل $no';
  }

  @override
  String get hmPartsForMyCar => 'قطع لسيارتي';

  @override
  String get protPkgDetails => 'تفاصيل الباقة';

  @override
  String get protPickInstallTime => 'اختر موعد التركيب';

  @override
  String get pfEditMyData => 'تعديل بياناتي';

  @override
  String get pfBranchesContact => 'الفروع والتواصل';

  @override
  String get pfComplaints => 'الشكاوى والملاحظات';

  @override
  String pfCarsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سيارة',
      many: '$count سيارة',
      few: '$count سيارات',
      two: 'سيارتان',
      one: 'سيارة واحدة',
      zero: 'لا توجد سيارات',
    );
    return '$_temp0';
  }

  @override
  String pfNewCount(int count) {
    return '$count جديد';
  }

  @override
  String get mhNotesTitle => 'ملاحظات وتفاصيل الصيانة';

  @override
  String get mhJourneyTitle => 'رحلة صيانتك';

  @override
  String get mhJourney1 => 'احجز موعدك';

  @override
  String get mhJourney1Sub => 'اختر الخدمة والوقت المناسب لك';

  @override
  String get mhJourney2 => 'نفحص سيارتك';

  @override
  String get mhJourney2Sub => 'يفحصها فنيونا فحصًا دقيقًا وشاملًا';

  @override
  String get mhJourney3 => 'ننفّذ الصيانة';

  @override
  String get mhJourney3Sub => 'بقطع أصلية، ونطلب موافقتك على أي بند إضافي';

  @override
  String get mhJourney4 => 'استلم سيارتك';

  @override
  String get mhJourney4Sub => 'ادفع من التطبيق واستلمها جاهزة';

  @override
  String get notifFilterAll => 'الكل';

  @override
  String get notifFilterService => 'الصيانة';

  @override
  String get notifFilterPayments => 'المدفوعات';

  @override
  String get notifFilterOrders => 'الطلبات';

  @override
  String get notifFilterOffers => 'العروض';

  @override
  String get notifFilterEmpty => 'لا توجد تنبيهات في هذا التصنيف.';

  @override
  String get notifActionTrackCar => 'تتبع السيارة';

  @override
  String get notifActionViewBooking => 'عرض الحجز';

  @override
  String get notifActionViewOffer => 'عرض العرض';

  @override
  String get notifActionViewInvoice => 'عرض الفاتورة';

  @override
  String get notifActionViewReply => 'عرض الرد';

  @override
  String get notifActionRateVisit => 'قيّم الزيارة';

  @override
  String get notifActionViewModel => 'اكتشفها';

  @override
  String get notifKindApproval => 'بند بانتظار قرارك';

  @override
  String get notifKindCarStatus => 'حالة السيارة';

  @override
  String get notifKindCarReceived => 'استلام السيارة';

  @override
  String get notifKindReply => 'ردّ على ملاحظتك';

  @override
  String get notifKindBooking => 'الحجز';

  @override
  String get notifKindRating => 'تقييم الزيارة';

  @override
  String get notifKindOffer => 'عرض';

  @override
  String get notifKindPayment => 'المدفوعات';

  @override
  String get notifKindLaunch => 'جديد';

  @override
  String get notifKindGreeting => 'تهنئة';

  @override
  String get notifKindGeneral => 'تنبيه';

  @override
  String get notifDetailEmpty => 'اختر تنبيهًا لعرض تفاصيله';

  @override
  String get notifDetailRef => 'المرجع';

  @override
  String get finReqNew => 'قدّم طلب تمويل جديدًا';

  @override
  String get finReqEmptyBody =>
      'اختر سيارتك والبنك، ونتابع طلبك معك خطوة بخطوة حتى رد البنك.';

  @override
  String finReqStepOf(int n, int total, String stage) {
    return 'الخطوة $n من $total: $stage';
  }

  @override
  String get csHowToBuy => 'كيف تريد الشراء؟';

  @override
  String get csPurchaseMethod => 'طريقة الشراء';

  @override
  String get csCashTitle => 'كاش بعربون';

  @override
  String get csDeposit => 'عربون';

  @override
  String get csRefundable => 'مسترد بالكامل';

  @override
  String get csFinanceTitle => 'تمويل';

  @override
  String csFinanceSub(int count) {
    return 'عروض $count بنوك';
  }

  @override
  String get csFinanceSubNoBanks => 'احصل على موافقة مبدئية';

  @override
  String get csCallbackTitle => 'اطلب اتصال';

  @override
  String get csCallbackSub => 'يتصل بك مستشار';

  @override
  String get csReserveCta => 'اشترِها';

  @override
  String get csFinanceCta => 'ابدأ الطلب';

  @override
  String get csCallbackCta => 'اطلب';

  @override
  String get csNextReserve => 'اشترِها الآن';

  @override
  String get csNextFinance => 'ابدأ طلب التمويل';

  @override
  String get csNextCallback => 'اطلب اتصالًا';

  @override
  String get ccEmptyTitle => 'لا توجد سيارات في السلة';

  @override
  String get ccEmptyBody =>
      'اختر سيارتك من المتجر وأكمل شراءها بعربون مسترد، وتابع خطوات الشراء من «طلباتي».';

  @override
  String get ccBrowseCars => 'تصفّح السيارات';

  @override
  String get ccTrackReserved => 'اشتريت سيارة؟ تابعها في طلباتي';

  @override
  String get csDoneTitle => 'استلمنا طلبك';

  @override
  String get csDoneContact => 'يتصل بك مستشارنا في أوقات العمل';

  @override
  String get csDoneRef => 'رقم الطلب';

  @override
  String get qsTitle => 'وصل طلب عرض السعر';

  @override
  String get qsBody =>
      'سيتصل بك مستشار المبيعات خلال ساعات العمل بعرض السعر والتوفر.';

  @override
  String qsModelYear(String year) {
    return 'موديل $year';
  }

  @override
  String get qsBackToModels => 'العودة إلى الموديلات';

  @override
  String get csDoneFinanceHint =>
      'تريد البدء الآن؟ يمكنك تقديم طلب التمويل كاملًا من التطبيق.';

  @override
  String get csBackToStore => 'العودة إلى المتجر';

  @override
  String get csApplyFinance => 'قدّم طلب التمويل';

  @override
  String get csReserveTitle => 'إتمام الشراء';

  @override
  String get partsGuestTitle => 'اختر سيارتك';

  @override
  String get partsGuestSubtitle => 'نعرض لك القطع المطابقة لها فقط';

  @override
  String get partsGuestModel => 'الموديل';

  @override
  String get partsGuestYear => 'سنة الصنع';

  @override
  String get partsGuestTrim => 'الفئة';

  @override
  String get partsGuestNoMatch =>
      'لم نجد رمز قطع لهذا الموديل وهذه السنة. تصفّح كل القطع أو ابحث برقم القطعة.';

  @override
  String get partsGuestSearchByNo => 'تعرف رقم القطعة؟ ابحث به مباشرة';

  @override
  String get partsGuestSignIn => 'سجّل الدخول لنختار سيارتك تلقائيًا';

  @override
  String get partsGuestSignInHint => 'ونعرض لك القطع المطابقة لسيارتك المسجّلة';

  @override
  String partsGuestShow(String car) {
    return 'اعرض قطع $car';
  }

  @override
  String get partsGuestPickFirst => 'اختر موديل سيارتك';

  @override
  String get partsGuestBrowseAll => 'تصفّح كل القطع';

  @override
  String get partsGuestChange => 'تغيير';

  @override
  String get offersForAnotherCar => 'سيارة أخرى';

  @override
  String get offersCoveredByOffer => 'مشمولة بالعرض';

  @override
  String get finApplyTitle => 'طلب تمويل';

  @override
  String get finSelectedBank => 'البنك المختار';

  @override
  String get finChangeBank => 'تغيير';

  @override
  String finEstimateLine(String amount, String rate) {
    return 'قسط تقديري $amount شهريًا · نسبة $rate';
  }

  @override
  String get finPrevious => 'السابق';

  @override
  String get finStepDone => 'مكتملة';

  @override
  String get signUpOneStepTitle => 'أنشئ حسابك في خطوة واحدة';

  @override
  String get signUpOneStepSubtitle =>
      'نحتاج رقم جوالك ورقم هويتك وتاريخ ميلادك للتحقق عبر أبشر. يمكنك إضافة سيارتك لاحقًا.';

  @override
  String get signUpCodeTitle => 'أدخل رمز التحقق';

  @override
  String get signUpSendCode => 'أرسل رمز التحقق';

  @override
  String get iaOffersForCar => 'عروض لسيارتك';

  @override
  String get iaAllOffers => 'كل العروض';

  @override
  String get iaStoreCarsSub => 'اشترِ أونلاين بسعر واضح، أو تصفّح كل الموديلات';

  @override
  String get iaSegOnline => 'أونلاين';

  @override
  String iaSegOnlineCount(int count) {
    return 'أونلاين · $count';
  }

  @override
  String get iaSegUsed => 'المستعملة';

  @override
  String get iaStoreMaintSub => 'احجز موعدك أو اختر باقة';

  @override
  String get iaBookMaint => 'احجز موعد صيانة';

  @override
  String get iaBookMaintSub => 'اختر الفرع والوقت المناسب لك';

  @override
  String get iaMaintPackages => 'باقات الصيانة الدورية';

  @override
  String get iaMaintPackagesSub => 'سعر ثابت لكل عداد';

  @override
  String get iaStoreOffers => 'عروض المتجر';

  @override
  String get iaGuestCarTitle => 'أضف سيارتك وتابع صيانتها';

  @override
  String get iaGuestCarBody =>
      'سجّل الدخول لتذكيرات الصيانة وتتبّع سيارتك في الورشة';

  @override
  String get iaOrdAll => 'الكل';

  @override
  String iaOrdAllCount(int count) {
    return 'الكل · $count';
  }

  @override
  String get iaOrdMaint => 'الصيانة';

  @override
  String get iaOrdPurchase => 'الشراء';

  @override
  String get iaOrdFinance => 'التمويل';

  @override
  String get iaOrdParts => 'القطع';

  @override
  String iaJumpTo(String section) {
    return 'انتقل إلى قسم $section';
  }

  @override
  String get iaOrdersSignInTitle => 'سجّل الدخول لمتابعة طلباتك';

  @override
  String get iaOrdersSignInBody =>
      'تابع صيانة سيارتك وطلبات الشراء والتمويل في مكان واحد.';

  @override
  String get iaSignIn => 'تسجيل الدخول';

  @override
  String get protZoneBumper => 'الصدام الأمامي';

  @override
  String get protZoneHood => 'الكبوت';

  @override
  String get protZoneMirrors => 'المرايا';

  @override
  String get protZoneWindshield => 'الزجاج الأمامي';

  @override
  String get protZoneSideWindows => 'النوافذ الجانبية';

  @override
  String get protZoneRearGlass => 'الزجاج الخلفي';

  @override
  String get protZoneHandles => 'مقابض الأبواب';

  @override
  String get protZoneSides => 'الأكتاف والجوانب';

  @override
  String get protZoneWheels => 'الجنوط';

  @override
  String get protZoneRoof => 'السقف';

  @override
  String get protZoneTrunk => 'الشنطة';

  @override
  String get protLegendOn => 'محمي';

  @override
  String get protLegendOff => 'غير مشمول';

  @override
  String protCoversParts(int count) {
    return 'تحمي $count أجزاء';
  }

  @override
  String get protFullBody => 'كامل الهيكل';

  @override
  String protWarrantyYears(int years) {
    return 'ضمان $years سنوات';
  }

  @override
  String protCoverageOf(String name) {
    return 'تغطية $name';
  }

  @override
  String get protPartsProtected => 'أجزاء محمية';

  @override
  String protCarProtects(String name, String zones) {
    return '$name تحمي: $zones';
  }

  @override
  String protCarNotCovered(String zones) {
    return 'غير مشمول: $zones';
  }

  @override
  String get protChooseLevel => 'اختر مستوى الحماية';

  @override
  String get protCompare => 'قارن الباقات';

  @override
  String get protAllIncluded => 'كل ما تشمله الباقة';

  @override
  String get protTaxInstall => 'شامل الضريبة · ركّب في يوم واحد';

  @override
  String get protTaxBranchInstall => 'شامل الضريبة · التركيب في الفرع';

  @override
  String get protFrom => 'من';

  @override
  String get protForYourCar => 'لسيارتك';

  @override
  String get protTintOnly => 'التظليل الحراري وحده';

  @override
  String get protTintOnlySub => 'اختر الدرجة وشاهدها قبل التركيب';

  @override
  String get protInstallSub => 'تركيب في الفرع بموعد تختاره';

  @override
  String get protVatNote =>
      'الأسعار شاملة ضريبة القيمة المضافة 15%، والسعر المعروض هو السعر المدفوع.';

  @override
  String get protTintSub => 'شاهد الدرجة قبل التركيب';

  @override
  String get protTintTitle => 'التظليل الحراري';

  @override
  String protTintWith(int pct) {
    return 'مع التظليل $pct%';
  }

  @override
  String get protTintWithout => 'بدون تظليل';

  @override
  String get protTintDarkness => 'درجة الإعتام';

  @override
  String get protTintVltNote => 'النسبة = الضوء الذي يمر';

  @override
  String get protTintLight => 'فاتح';

  @override
  String get protTintMedium => 'متوسط';

  @override
  String get protTintDark => 'داكن';

  @override
  String get protTintDarkest => 'الأغمق';

  @override
  String get protTintClear => 'شفاف';

  @override
  String get protTintVeryDark => 'داكن جدًا';

  @override
  String get protTintChoose => 'اختر درجة التظليل';

  @override
  String get protTintApproxNote => 'النسب تقريبية وقد تختلف حسب نوع الفيلم';

  @override
  String get protTintRear => 'الخلفية والزجاج الخلفي';

  @override
  String get protTintRearSub => 'بالدرجة المختارة';

  @override
  String get protTintFrontSides => 'الأمامية الجانبية';

  @override
  String get protTintFrontSidesSub => 'حراري شفاف فقط';

  @override
  String get protTintWindshield => 'شريط الزجاج الأمامي';

  @override
  String get protTintWindshieldSub => 'شريط علوي شفاف';

  @override
  String get protTintShaded => 'مظلّل';

  @override
  String get protTintNone => 'بدون';

  @override
  String get protTintShowBefore => 'عرض بدون تظليل';

  @override
  String get protTintShowAfter => 'عرض مع التظليل';

  @override
  String get protTintSplit => 'فاصل المقارنة';

  @override
  String get protTintPreviewNote =>
      'معاينة تقريبية؛ تُختار الدرجة النهائية في الفرع.';

  @override
  String get protTintNoService => 'لا تتوفر خدمة تظليل لهذا الطراز حاليًا.';

  @override
  String get protTintSelected => 'مظلّل:';

  @override
  String get protSpecWarranty => 'الضمان';

  @override
  String get protSpecParts => 'الأجزاء المحمية';

  @override
  String protSpecYears(int years) {
    return '$years سنوات';
  }

  @override
  String get protWarrantyCardTitle => 'ضمان مكتوب';

  @override
  String protWarrantyCardBody(int years) {
    return 'ضمان يصل إلى $years سنوات كما تذكره الباقة، وتستلم شهادته مع السيارة.';
  }

  @override
  String get protDayTitle => 'يوم التركيب';

  @override
  String get protDayStep1 => 'استلام السيارة في الفرع';

  @override
  String get protDayStep2 => 'غسيل وتجهيز السطح';

  @override
  String get protDayStep3 => 'تركيب الطبقات';

  @override
  String get protDayStep4 => 'فحص الجودة والتسليم';

  @override
  String protOnCar(String car) {
    return 'على $car';
  }

  @override
  String get protHeroWith => 'مع الطبقة: الماء ينزلق والخدوش الخفيفة تختفي';

  @override
  String get protHeroWithout => 'بدون حماية';

  @override
  String get protIncludedTitle => 'ما تشمله';

  @override
  String get mxPaying => 'جارٍ الدفع';

  @override
  String get mxPaid => 'تم الدفع';

  @override
  String get mxReminderAdded => 'أُضيف تذكير بموعدك';

  @override
  String get mxReminderAddedSub => 'سنذكّرك قبل الموعد';

  @override
  String get mxSkip => 'تخطَّ';

  @override
  String get mxBookingConfirmed => 'تم تأكيد الموعد';

  @override
  String foldStageOf(int n, int total) {
    return 'المرحلة $n من $total';
  }

  @override
  String hmOdoLast(Object km) {
    return 'آخر قراءة $km كم';
  }

  @override
  String get hmOdoUpdate => 'حدّث العداد';

  @override
  String hmPmLeftSentence(Object km) {
    return 'متبقٍ $km كم.';
  }

  @override
  String get partsMatchedFor => 'قطع مطابقة لـ';

  @override
  String get partsMatchedForMyCar => 'قطع مطابقة لسيارتك';

  @override
  String get partsPaneHint =>
      'اختيار قطعة يفتح تفاصيلها في هذه اللوحة، والرجوع يعيدك للقائمة.';

  @override
  String partsMatchedA11y(Object car) {
    return 'القطع مطابقة لـ $car، تغيير السيارة';
  }

  @override
  String partsMatchedChip(Object car) {
    return 'مطابقة لـ $car';
  }

  @override
  String partsCountForCar(Object count) {
    return '$count قطعة لسيارتك';
  }

  @override
  String partsInCartOne(Object name, Object qty) {
    return 'في سلتك: $name × $qty';
  }

  @override
  String partsInCartMany(Object count) {
    return 'في سلتك: $count قطع';
  }

  @override
  String get reservePrefilled => 'أكملنا البيانات من حسابك، ويمكنك تعديلها.';

  @override
  String get modelNotifyOnline => 'نبّهني عند توفرها أونلاين';

  @override
  String get modelNotifyOnlineSub => 'نرسل لك إشعارًا عند إتاحتها للشراء';

  @override
  String get csDoneCallOn => 'نتصل بك على';

  @override
  String get buyDoneInvoice => 'الفاتورة الضريبية (PDF)';

  @override
  String get buyDoneCalendar => 'أضف الموعد إلى التقويم';

  @override
  String get buyDoneDirections => 'الاتجاهات إلى الفرع';

  @override
  String get buyDoneViewOrder => 'عرض الطلب';

  @override
  String get buyDoneHome => 'إلى الرئيسية';

  @override
  String get buyDoneCalendarTitle => 'استلام سيارتك';

  @override
  String get cartShopParts => 'تسوّق قطع الغيار';

  @override
  String get cartEmptyBody =>
      'أضف قطعًا مطابقة لسيارتك، أو اختر سيارتك القادمة من المتجر.';

  @override
  String cartEmptyBodyCar(String forCar) {
    return 'أضف قطعًا مطابقة $forCar، أو اختر سيارتك القادمة من المتجر.';
  }

  @override
  String get protDiffFront => 'حماية مقدمة السيارة من الحصى';

  @override
  String protDiffParts(String name, String count) {
    return '$name $count أجزاء';
  }

  @override
  String get mbDoneTitle => 'تم تأكيد حجزك';

  @override
  String get mbAddToCalendar => 'أضف إلى التقويم';

  @override
  String get mbDirections => 'الاتجاهات إلى الفرع';

  @override
  String get mbChangeOrCancel => 'تغيير الموعد أو إلغاؤه';

  @override
  String get mbBrandDealer => 'حسن جميل';

  @override
  String get mbOpenFailed => 'تعذّر فتح التطبيق المطلوب';

  @override
  String get jcPaidTitle => 'تم الدفع، شكرًا لك';

  @override
  String jcOrderNo(Object no) {
    return 'أمر عمل $no';
  }

  @override
  String refBookingNo(Object no) {
    return 'حجز $no';
  }

  @override
  String refReceptionNo(Object no) {
    return 'استقبال $no';
  }

  @override
  String get jcPickupTitle => 'استلم سيارتك من الفرع';

  @override
  String get jcPickupSub => 'لا حاجة لمراجعة الكاشير';

  @override
  String get jcTaxInvoice => 'الفاتورة الضريبية';

  @override
  String get fhSubtitle =>
      'قارن عروض البنوك، وقدّم طلبك من التطبيق، ويصلك رد مبدئي.';

  @override
  String fhFixedRate(String rate) {
    return 'ثابتة $rate سنويًا';
  }

  @override
  String get fhAllCars => 'كل السيارات';

  @override
  String get fhUnderMonthly => 'قسط أقل من';

  @override
  String get fhHybrid => 'هايبرد';

  @override
  String fhRowTerms(String pct, String months) {
    return 'دفعة أولى $pct% · $months شهرًا';
  }

  @override
  String get fhPerMonth => 'شهريًا';

  @override
  String get fhStart => 'ابدأ طلب التمويل';

  @override
  String get fhCallMeTitle => 'تفضّل أن نتصل بك؟';

  @override
  String get fhCallMeBody => 'يساعدك مستشار التمويل في اختيار البنك';

  @override
  String get fhClose => 'إغلاق';

  @override
  String get fhCalcTitle => 'احسب قسطك';

  @override
  String get fhCalcMonthly => 'القسط الشهري';

  @override
  String fhCalcTerms(String months, String rate, String bank) {
    return '$months شهرًا · نسبة ثابتة $rate مع $bank';
  }

  @override
  String get fhCalcDown => 'الدفعة الأولى';

  @override
  String get fhCalcPeriod => 'المدة بالأشهر';

  @override
  String fhCalcFixedMargin(String rate) {
    return 'هامش ثابت $rate';
  }

  @override
  String fhStartWithBank(String bank) {
    return 'اطلب التمويل من $bank';
  }

  @override
  String get fhCalcBank => 'البنك';

  @override
  String get fhCalcLast => 'الدفعة الأخيرة';

  @override
  String get fhCalcNote =>
      'تقدير مبدئي، ويحدد البنك القسط النهائي بعد الموافقة.';

  @override
  String get fhCalcAdvisor => 'تفضّل أن يتصل بك مستشار؟';

  @override
  String get fhLeadTitle => 'اطلب اتصالًا';

  @override
  String get fhLeadHeading => 'يتصل بك مستشار التمويل';

  @override
  String get fhLeadBody =>
      'اترك رقمك، ويساعدك المستشار في اختيار البنك والقسط المناسب. لا نحتاج إلى مستندات الآن.';

  @override
  String fhLeadCarTerms(String bank, String months) {
    return '$bank · $months شهرًا';
  }

  @override
  String get fhLeadEstimate => 'شهريًا (تقديري)';

  @override
  String get fhLeadName => 'الاسم';

  @override
  String get fhLeadPhone => 'رقم الجوال';

  @override
  String get fhLeadTime => 'الوقت المناسب للاتصال';

  @override
  String get fhLeadMorning => 'صباحًا';

  @override
  String get fhLeadEvening => 'مساءً';

  @override
  String get fhLeadReady => 'جاهز الآن؟';

  @override
  String get fhLeadFull => 'قدّم طلب التمويل كاملًا';

  @override
  String get fhLeadSubmit => 'اطلب الاتصال';

  @override
  String get fhLeadSentTitle => 'وصلنا طلبك';

  @override
  String get fhLeadSentBody => 'يتصل بك مستشار التمويل في الوقت الذي اخترته.';

  @override
  String get fhLeadNameError => 'اكتب اسمك';

  @override
  String get fhLeadPhoneError => 'اكتب رقم جوال صحيحًا يبدأ بـ 5';

  @override
  String get fhLeadFailed => 'تعذّر إرسال الطلب، حاول مرة أخرى.';

  @override
  String get cpnsTitle => 'قسائمي';

  @override
  String get cpnsOff => 'خصم';

  @override
  String get cpnsUse => 'استخدمها';

  @override
  String cpnsUseLabel(String code) {
    return 'استخدم القسيمة $code';
  }

  @override
  String get cpnsCodeLabel => 'رمز القسيمة';

  @override
  String get cpnsCodeHint => 'أدخل الرمز';

  @override
  String get cpnsApply => 'تطبيق';

  @override
  String cpnsApplied(String code) {
    return 'أُضيفت القسيمة $code إلى قسائمك';
  }

  @override
  String get cpnsInvalid =>
      'الرمز غير صحيح أو انتهت صلاحيته. تأكد منه وحاول مرة أخرى.';

  @override
  String cpnsExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تنتهي خلال $count يومًا',
      many: 'تنتهي خلال $count يومًا',
      few: 'تنتهي خلال $count أيام',
      two: 'تنتهي خلال يومين',
      one: 'تنتهي خلال يوم واحد',
      zero: 'تنتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String cpnsForVehicle(String name) {
    return 'لسيارتك $name';
  }

  @override
  String get cpnsMinOrder => 'للطلبات فوق';

  @override
  String get cpnsEmptyTitle => 'لا توجد قسائم بعد';

  @override
  String get cpnsEmptyBody => 'تظهر هنا القسائم التي تصلك من حسن جميل.';

  @override
  String cpnsCopied(String code) {
    return 'تم نسخ الرمز $code';
  }

  @override
  String get cpnsErrorTitle => 'تعذّر تحميل القسائم';

  @override
  String get cpnsRetry => 'حاول مرة أخرى';

  @override
  String get cpnsRemindMe => 'ذكّرني قبل انتهائها';

  @override
  String cpnsReminderTitle(String name) {
    return 'تنتهي قسيمتك غدًا: $name';
  }

  @override
  String get pcFromBranch => 'من الفرع';

  @override
  String get pcPickupFree => 'مجانًا';

  @override
  String get pcDelivery => 'توصيل للمنزل';

  @override
  String get pcDeliveryByAddress => 'الرسوم حسب العنوان';

  @override
  String get pcCity => 'المدينة';

  @override
  String get pcAddress => 'العنوان';

  @override
  String get pcGetQuote => 'احسب رسوم التوصيل';

  @override
  String get pcDeliveryFee => 'رسوم التوصيل';

  @override
  String get pcDeliveryUnavailable => 'التوصيل غير متاح لهذا العنوان حاليًا';

  @override
  String get mhForYourCar => 'لسيارتك';

  @override
  String mhDueService(Object km) {
    return 'صيانة $km كم';
  }

  @override
  String mhKmLeft(Object km) {
    return 'متبقٍ $km كم';
  }

  @override
  String get mhPackageItems => 'بنود الباقة';

  @override
  String get mhRowPeriodic => 'صيانة دورية';

  @override
  String get mhRowPeriodicSub => 'حسب جدول تويوتا';

  @override
  String get mhRowRepair => 'فحص وإصلاح';

  @override
  String get mhRowRepairSub => 'صوت، أو تنبيه في لوحة العدادات، أو تسريب';

  @override
  String get mhRowPickup => 'استلام السيارة وتوصيلها';

  @override
  String get mhRowPickupSub => 'داخل الخبر والدمام';

  @override
  String get mhRowCurrentVisit => 'زيارتك الحالية';

  @override
  String stLockRequired(String when) {
    return 'يُطلب $when من الخروج';
  }

  @override
  String pfFavCount(int count) {
    return '$count محفوظة';
  }

  @override
  String get pfCoupons => 'قسائمي';

  @override
  String get trlTitle => 'تتبع السيارة';

  @override
  String trlOrderNo(String no) {
    return 'أمر عمل $no';
  }

  @override
  String get trlUpdatedNow => 'آخر تحديث الآن';

  @override
  String trlUpdatedMins(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'آخر تحديث قبل $n دقيقة',
      few: 'آخر تحديث قبل $n دقائق',
      two: 'آخر تحديث قبل دقيقتين',
      one: 'آخر تحديث قبل دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get trlStageReceived => 'تم الاستلام';

  @override
  String get trlStageInProgress => 'قيد العمل';

  @override
  String get trlStageFinalCheck => 'الفحص النهائي';

  @override
  String get trlStageReady => 'جاهزة للتسليم';

  @override
  String get trlStagePayPickup => 'الدفع والاستلام';

  @override
  String get trlNow => 'الآن';

  @override
  String trlExpected(String time) {
    return 'متوقع $time';
  }

  @override
  String get trlDueSoFar => 'المستحق حتى الآن';

  @override
  String get trlVatIncluded => 'شامل الضريبة';

  @override
  String trlItemsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n بندًا',
      few: '$n بنود',
      two: 'بندان',
      one: 'بند واحد',
    );
    return '$_temp0';
  }

  @override
  String trlAdvisorRole(String name) {
    return '$name، مستشار الخدمة';
  }

  @override
  String get trlAdvisor => 'مستشار الخدمة';

  @override
  String get trlAdvisorContactBranch => 'تواصل مع الفرع';

  @override
  String trlAdvisorReplies(int n) {
    return 'يرد عادة خلال $n دقائق';
  }

  @override
  String get trlCallAdvisor => 'اتصل بالمستشار';

  @override
  String get trlWhatsAdvisor => 'راسل المستشار عبر واتساب';

  @override
  String get trlNotFound => 'لم نجد أمر العمل هذا، ربما اكتمل أو أُغلق.';

  @override
  String get trlLoadError => 'تعذّر تحميل حالة سيارتك.';

  @override
  String trlStageNow(String stage) {
    return '$stage الآن';
  }

  @override
  String trlReadyAt(String time) {
    return 'جاهزة $time';
  }

  @override
  String get wsdAwaiting => 'بانتظار قرارك';

  @override
  String wsdSuggested(String text) {
    return 'اقترح الفني $text';
  }

  @override
  String get wsdKeepsEta => 'لا يغيّر موعد الجاهزية';

  @override
  String get wsdReview => 'راجع البند وقرّر';

  @override
  String get wsdSheetLabel => 'بند إضافي بانتظار قرارك';

  @override
  String get wsdLinesTitle => 'بنود أمر العمل';

  @override
  String get wsdLineDone => 'تم';

  @override
  String get wsdLineApproved => 'موافَق عليه';

  @override
  String get wsdLineRejected => 'مرفوض';

  @override
  String get wsdFree => 'مجانًا';

  @override
  String get wsdTotalIfApproved => 'الإجمالي إن وافقت';

  @override
  String get wsdTotalIfRejected => 'الإجمالي إن رفضت';

  @override
  String get wsdFootnote =>
      'لن يبدأ الفني هذا البند إلا بموافقتك، وموعد الجاهزية لا يتغير.';

  @override
  String get wsdReject => 'ارفض البند';

  @override
  String wsdApprove(String amount) {
    return 'وافق · $amount';
  }

  @override
  String get wsdClose => 'إغلاق';

  @override
  String get wsdCarSeg => 'السيارة';

  @override
  String get wsdPhoto => 'صورة الفني للبند';

  @override
  String wsdApprovedTitle(String text) {
    return 'وافقت على تغيير $text';
  }

  @override
  String wsdApprovedBody(String time) {
    return 'أضفناه إلى أمر العمل، وموعد الجاهزية كما هو $time.';
  }

  @override
  String get wsdApprovedBodyNoEta =>
      'أضفناه إلى أمر العمل، وموعد الجاهزية كما هو.';

  @override
  String wsdRejectedTitle(String text) {
    return 'لن نغيّر $text هذه المرة';
  }

  @override
  String get wsdRejectedBody =>
      'سجّلنا ملاحظة الفني في ملف سيارتك، وسنذكّرك بها في زيارتك القادمة.';

  @override
  String get wsdUndo => 'تراجع';

  @override
  String get wsdVatLine => 'منها ضريبة القيمة المضافة 15%';

  @override
  String get wsdDueVat => 'المستحق · شامل الضريبة';

  @override
  String get wsdPayHint => 'ادفع الآن واستلم سيارتك دون انتظار';

  @override
  String wsdReviewPay(String amount) {
    return 'راجع الفاتورة وادفع $amount';
  }

  @override
  String wsdPay(String amount) {
    return 'ادفع $amount';
  }

  @override
  String get wsdError => 'تعذّر حفظ قرارك، حاول مرة أخرى.';

  @override
  String get wsdConflict =>
      'بدأ الفني العمل على هذا البند، لذا لا يمكن تغيير القرار الآن.';

  @override
  String get pkgTitle => 'باقات الصيانة';

  @override
  String get pkgForCar => 'لسيارتك';

  @override
  String get pkgChange => 'تغيير';

  @override
  String get pkgMileage => 'المسافة';

  @override
  String pkgPackageKm(String km) {
    return 'باقة $km كم';
  }

  @override
  String get pkgDueForCar => 'المستحقة لسيارتك';

  @override
  String get pkgTierGroup => 'مستوى الباقة';

  @override
  String get pkgPricesNote =>
      'الأسعار شاملة ضريبة القيمة المضافة، والسعر المعروض هو السعر المدفوع.';

  @override
  String pkgBookTier(String tier, String amount) {
    return 'احجز الباقة $tier · $amount';
  }

  @override
  String get pkgBook => 'احجز موعد الصيانة';

  @override
  String get pkgPickCar => 'اختر سيارتك';

  @override
  String get pkgReplace => 'تغيير';

  @override
  String get pkgInspect => 'فحص';

  @override
  String get contactCallCenter => 'اتصل بالمركز الموحد';

  @override
  String get contactCallHours => 'خلال أوقات العمل';

  @override
  String get contactWhatsApp => 'واتساب';

  @override
  String get contactWhatsAppSub => 'تواصل معنا في أوقات العمل';

  @override
  String get contactCantOpenTitle => 'تعذّر فتح الاتصال على هذا الجهاز';

  @override
  String get contactCantOpenBody =>
      'انسخ الرقم واتصل من هاتفك، أو راسلنا عبر واتساب.';

  @override
  String get contactCopyNumber => 'نسخ الرقم';

  @override
  String get helpWithThis => 'تحتاج مساعدة بخصوص هذا الطلب؟';

  @override
  String get helpCallCare => 'اتصل بخدمة العملاء';

  @override
  String helpWaAbout(String topic) {
    return 'مرحبًا، أحتاج مساعدة بخصوص $topic';
  }

  @override
  String helpOrderRef(String ref) {
    return 'الطلب رقم $ref';
  }

  @override
  String waHelloAbout(String topic) {
    return 'مرحبًا، أتواصل بخصوص: $topic';
  }

  @override
  String waJobOrder(String no) {
    return 'أمر العمل $no';
  }

  @override
  String waPlate(String plate) {
    return 'اللوحة $plate';
  }

  @override
  String waUsedCarAbout(String title) {
    return 'مرحبًا، أنا مهتم بسيارتك المعروضة: $title';
  }

  @override
  String get contactFormSub => 'نرد عليك بالبريد أو الجوال';

  @override
  String get contactBranchesShort => 'الفروع';

  @override
  String get cmpSubmitShort => 'قدّم ملاحظة أو شكوى';

  @override
  String get cmpTrackShort => 'تابع ملاحظاتك السابقة';

  @override
  String secLockSubtitle(String method) {
    return 'افتحه بـ $method للمتابعة.';
  }

  @override
  String get secOtpFallback => 'الدخول برمز التحقق';

  @override
  String get wnTitle => 'الجديد في هذا التحديث';

  @override
  String get wnItemLockScreen => 'تابع سيارتك في الورشة من شاشة القفل';

  @override
  String get wnItemFaceId => 'ادخل بـ Face ID دون كلمة مرور';

  @override
  String get wnItemApprove => 'وافق على الإصلاحات وادفع من التطبيق';

  @override
  String get wnSkip => 'تخطَّ';

  @override
  String get wnStart => 'ابدأ';

  @override
  String get signUpFullName => 'الاسم الكامل';

  @override
  String get signUpFullNameHint => 'مثال: عبدالله القحطاني';

  @override
  String get signUpIdentityLabel => 'رقم الهوية الوطنية أو الإقامة';

  @override
  String get signUpIdentityHint => '10 أرقام';

  @override
  String get signUpTerms =>
      'بإنشاء الحساب فإنك توافق على الشروط وسياسة الخصوصية.';

  @override
  String get signUpWithApple => 'التسجيل باستخدام Apple';

  @override
  String get newsForYou => 'لك';

  @override
  String get newsMostRead => 'الأكثر قراءة';

  @override
  String get notifSettingsA11y => 'إعدادات التنبيهات';

  @override
  String get protTaxTint => 'شامل الضريبة · ساعتان في الفرع';

  @override
  String get mhRowPeriodicSubLexus => 'حسب جدول لكزس';

  @override
  String mhKmOverdue(Object km) {
    return 'متأخرة $km كم';
  }

  @override
  String get hmLive => 'مباشر';

  @override
  String hmWorkOrderNo(String no) {
    return 'أمر العمل $no';
  }

  @override
  String hmCarNowIn(String car) {
    return '$car الآن في';
  }

  @override
  String hmYourNamedCarNowIn(String car) {
    return 'سيارتك $car الآن في';
  }

  @override
  String get hmYourCarNowIn => 'سيارتك الآن في';

  @override
  String get hmDetails => 'التفاصيل';

  @override
  String hmVisitOn(String date) {
    return 'زيارة $date';
  }

  @override
  String hmCarsInWorkshop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سيارة في الورشة',
      few: '$count سيارات في الورشة',
      two: 'سيارتان في الورشة',
    );
    return '$_temp0';
  }

  @override
  String get hmSwipeToSwitch => 'اسحب للتبديل';

  @override
  String get hmStageNow0 => 'الاستقبال';

  @override
  String get hmStageNow1 => 'قيد الإصلاح';

  @override
  String get hmStageNow2 => 'الفحص النهائي';

  @override
  String get hmStageNow3 => 'جاهزة للاستلام';

  @override
  String get hmStageNow4 => 'بانتظار الدفع';

  @override
  String get hmCouponsSection => 'قسائم حصرية';

  @override
  String hmCodeCopied(String code) {
    return 'تم نسخ الكود $code';
  }

  @override
  String hmCopyCode(String code) {
    return 'انسخ الرمز $code';
  }

  @override
  String get cpnsEmptyBodyRedeem =>
      'تظهر هنا القسائم التي تصلك من حسن جميل. وإذا عندك رمز، أدخله في الأعلى.';

  @override
  String get cpnsYours => 'قسائمك';

  @override
  String get cpnsAddedNow => 'أُضيفت الآن';

  @override
  String get cpnsBrowseOffers => 'تصفّح العروض';

  @override
  String get cpnsWhereToFind =>
      'تجد الرمز في رسائل حسن جميل أو على بطاقات العروض في الرئيسية. يُطبّق الخصم في السلة أو عند الدفع.';

  @override
  String partsCountInCat(Object cat, Object count) {
    return '$count قطعة في $cat';
  }

  @override
  String get calNew => 'الجديد';

  @override
  String get calCurrent => 'الحالي';

  @override
  String get rsTitle => 'تعديل الموعد';

  @override
  String get rsCurrent => 'موعدك الحالي';

  @override
  String rsPickTime(Object day) {
    return '$day · اختر الوقت';
  }

  @override
  String get rsConfirm => 'أكّد الموعد الجديد';

  @override
  String get rsCancel => 'إلغاء الحجز';

  @override
  String rsCancelQ(Object when) {
    return 'إلغاء حجز $when؟';
  }

  @override
  String get rsCancelSub => 'يمكنك الحجز من جديد في أي وقت.';

  @override
  String get rsKeep => 'الإبقاء على الحجز';

  @override
  String get rsNoHours => 'لا توجد أوقات متاحة في هذا اليوم.';

  @override
  String get rsDone => 'تم تعديل موعد حجزك بنجاح.';

  @override
  String get rsCancelled => 'تم إلغاء الحجز';

  @override
  String get rsFailed => 'تعذّر تعديل الحجز. حاول مرة أخرى.';

  @override
  String get rsSameDayNotAllowed =>
      'لا يمكن نقل هذه الخدمة إلى اليوم — اختر يوماً من الغد.';

  @override
  String get rsCancelFailed => 'تعذّر إلغاء الحجز. حاول مرة أخرى.';

  @override
  String get evalLater => 'لاحقًا';

  @override
  String get evalLow => 'غير راضٍ';

  @override
  String get evalHigh => 'راضٍ جدًا';

  @override
  String get evalNext => 'التالي';

  @override
  String evalStep(Object n, Object total) {
    return 'السؤال $n من $total';
  }

  @override
  String get hmBookWithOffer => 'احجز بالعرض';

  @override
  String get hmStartFinance => 'ابدأ طلب التمويل';

  @override
  String get hmSendRequest => 'أرسل الطلب';

  @override
  String get hmSendRequestFin => 'إرسال الطلب';

  @override
  String get hmMeterKm => 'قراءة العداد (كم)';

  @override
  String get hmPrefDate => 'التاريخ المفضّل';

  @override
  String get hmPrefTime => 'الوقت المفضّل';

  @override
  String get hmConsentHint =>
      'وافق على سياسة الخصوصية في أسفل النموذج لإرسال طلبك';

  @override
  String get mbStepCarService => 'السيارة والخدمة';

  @override
  String get mbStepWhen => 'الموعد';

  @override
  String get mbSecCar => 'السيارة';

  @override
  String get mbSecService => 'الخدمة';

  @override
  String get mbOtherCar => 'سيارة أخرى';

  @override
  String get mbNextWhen => 'التالي: اختر الموعد';

  @override
  String get mbNextCar => 'التالي: بيانات السيارة';

  @override
  String get mbConfirm => 'أكّد الحجز';

  @override
  String get stSignOutBody =>
      'تبقى سياراتك وطلباتك محفوظة في حسابك، وتعود إليها متى سجّلت الدخول.';

  @override
  String stLockTimeoutFooter(String method) {
    return 'عند التفعيل يطلب التطبيق $method كلما رجعت إليه بعد المدة المحددة.';
  }

  @override
  String get rsDoneTitle => 'تم تعديل موعدك';

  @override
  String get rsDoneBody =>
      'نقلنا حجزك إلى الموعد الجديد، والتفاصيل الأخرى كما هي.';

  @override
  String get rsNewWhen => 'موعدك الجديد';

  @override
  String get ordGuestTitle => 'سجّل الدخول لمتابعة طلباتك';

  @override
  String get ordGuestBody =>
      'تابع صيانة سيارتك وطلبات الشراء والتمويل والقطع في مكان واحد.';

  @override
  String get ordGuestSignUp => 'إنشاء حساب';

  @override
  String get fwHelp => 'مساعدة: تواصل معنا';

  @override
  String fwDownPct(String pct) {
    return 'الدفعة الأولى $pct%';
  }

  @override
  String get fwChooseBank => 'اختر البنك';

  @override
  String get fwEditPayments => 'تعديل الدفعات';

  @override
  String get fwLowest => 'أقل قسط';

  @override
  String lmLowestAmong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أقل قسط بين $count بنك',
      many: 'أقل قسط بين $count بنكًا',
      few: 'أقل قسط بين $count بنوك',
      two: 'أقل قسط بين بنكين',
      one: 'مع بنك واحد',
    );
    return '$_temp0';
  }

  @override
  String lmWithBank(String bank) {
    return 'مع $bank';
  }

  @override
  String lmTermMonths(int months) {
    return '$months شهرًا';
  }

  @override
  String lmDownPct(String pct) {
    return 'دفعة أولى $pct';
  }

  @override
  String lmBalloonPct(String pct) {
    return 'دفعة أخيرة $pct';
  }

  @override
  String get lmEstimateNote => 'قسط تقديري يحدده البنك';

  @override
  String get lmInfoTitle => 'القسط الشهري المتوقع';

  @override
  String get lmInfoHint => 'تفاصيل القسط';

  @override
  String get lmPerMonthShort => '/شهر';

  @override
  String get lmPreferInstalments => 'تفضّل التقسيط؟';

  @override
  String lmBanksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بنك',
      many: '$count بنكًا',
      few: '$count بنوك',
      two: 'بنكان',
      one: 'بنك واحد',
    );
    return '$_temp0';
  }

  @override
  String get lmLowestTotal => 'الأقل تكلفة إجمالية';

  @override
  String lmOfferWith(String bank) {
    return 'مع عرض $bank';
  }

  @override
  String get lmOfferSaves => 'أقل من أقل قسط عادي بين البنوك بـ';

  @override
  String lmOfferNotLowest(String bank) {
    return 'قسط أقل متاح مع $bank:';
  }

  @override
  String get lmSortLowestMonthly => 'الأقل قسطًا';

  @override
  String get lmNoBankForCar => 'لا يوجد بنك يموّل هذه السيارة حاليًا';

  @override
  String get lmBaseTrim => 'الفئة الأساسية';

  @override
  String fwBankTerms(String rate, String months) {
    return 'نسبة ثابتة $rate · $months شهرًا';
  }

  @override
  String get fwEstimateNote =>
      'أرقام تقديرية، ويحدد البنك القسط النهائي بعد الموافقة.';

  @override
  String get fwAbsher => 'املأ البيانات من أبشر';

  @override
  String get fwCustType => 'نوع العميل';

  @override
  String get fwIndividual => 'فرد';

  @override
  String get fwCompany => 'شركة / مؤسسة';

  @override
  String get fwNameAr => 'الاسم بالعربية';

  @override
  String get fwNameEn => 'الاسم بالإنجليزية';

  @override
  String get fwNationalId => 'رقم الهوية الوطنية';

  @override
  String get fwGender => 'الجنس';

  @override
  String get fwMale => 'ذكر';

  @override
  String get fwFemale => 'أنثى';

  @override
  String get fwCity => 'المدينة';

  @override
  String get fwWhatsapp => 'أرسلوا لي تحديثات الطلب عبر واتساب';

  @override
  String get fwJobTitle => 'المسمى الوظيفي';

  @override
  String get fwNetSalary => 'صافي الراتب الشهري';

  @override
  String get fwQuestionsTitle => 'أربعة أسئلة يطلبها البنك';

  @override
  String get fwQSimah => 'هل لديك متأخرات مسجّلة في سمة؟';

  @override
  String get fwQFines => 'هل عليك مخالفات مرورية غير مسددة؟';

  @override
  String get fwFinesAmount => 'قيمة المخالفات';

  @override
  String get fwQMortgage => 'هل لديك تمويل عقاري؟';

  @override
  String get fwQOther => 'هل لديك التزامات مالية أخرى؟';

  @override
  String get fwNo => 'لا';

  @override
  String get fwYes => 'نعم';

  @override
  String get fwSalaryBank => 'البنك الذي يُحوَّل إليه الراتب';

  @override
  String get fwDocsTitle => 'المستندات المطلوبة';

  @override
  String get fwDocsHint =>
      'اختيارية الآن، وإرفاقها يسرّع طلبك. ملف PDF أو صورة، حتى 4 MB لكل مستند.';

  @override
  String get fwDocGosi => 'شهادة التأمينات الاجتماعية';

  @override
  String get fwDocStatement => 'كشف حساب آخر 3 أشهر';

  @override
  String get fwAttach => 'إرفاق';

  @override
  String fwChangeDoc(String doc) {
    return 'تغيير $doc';
  }

  @override
  String fwAttachDoc(String doc) {
    return 'إرفاق $doc';
  }

  @override
  String get fwNote => 'ملاحظة لمستشار التمويل (اختياري)';

  @override
  String get fwNoteHint => 'مثال: أفضّل التواصل بعد الساعة 4:00 م';

  @override
  String get fwConsent => 'أوافق على مشاركة بياناتي مع البنك لدراسة الطلب';

  @override
  String fwAttachedCount(String n, String total) {
    return 'أرفقت $n من $total مستندات';
  }

  @override
  String get fwSend => 'أرسل طلب التمويل';

  @override
  String get fwSentTitle => 'أرسلنا طلب التمويل';

  @override
  String fwSentRef(String ref) {
    return 'رقم الطلب $ref · يصلك رد مبدئي';
  }

  @override
  String get fwSentNoRef => 'يصلك رد مبدئي';

  @override
  String get fwWhatNext => 'ما الذي يحدث الآن؟';

  @override
  String get fwT1 => 'أرسلت الطلب';

  @override
  String get fwToday => 'اليوم';

  @override
  String get fwT2 => 'مراجعة المستندات';

  @override
  String get fwT2s => 'يراجعها مستشار التمويل';

  @override
  String get fwT3 => 'الموافقة المبدئية';

  @override
  String get fwT3s => 'يرسلها البنك';

  @override
  String get fwT4 => 'توقيع العقد والتسليم';

  @override
  String get fwT4s => 'نحدد معك موعد التسليم';

  @override
  String get fwTrack => 'تابع طلبك';

  @override
  String get fwNameError => 'اكتب اسمك';

  @override
  String get fwPhoneError => 'اكتب رقم جوال صحيحًا';

  @override
  String get fwIncomeError => 'اكتب صافي الراتب';

  @override
  String get frWaitingDoc => 'بانتظار مستند';

  @override
  String get frInReview => 'قيد المراجعة';

  @override
  String frBankAsked(String doc) {
    return 'طلب البنك $doc.';
  }

  @override
  String frAttachDoc(String doc) {
    return 'أرفق $doc';
  }

  @override
  String get frDocSent => 'أرسلنا المستند للبنك';

  @override
  String get frDocFailed => 'تعذّر رفع المستند، حاول مرة أخرى.';

  @override
  String get storeOnlineLoading => 'جارٍ تحميل السيارات';

  @override
  String get storeUpTo => 'حتى';

  @override
  String get storeActiveFilters => 'الفلاتر المفعّلة';

  @override
  String get storeOnlineNoResults => 'لا توجد سيارات مطابقة للفلاتر';

  @override
  String get storeOnlineNoResultsBody => 'وسّع نطاق السعر أو اختر فئة أخرى.';

  @override
  String get storeFilterSearchLabel => 'البحث';

  @override
  String get storeFilterSearchHint => 'ابحث عن موديل…';

  @override
  String get storeSearchTitle => 'بحث المتجر';

  @override
  String get storeSearchClear => 'مسح البحث';

  @override
  String get storeSearchPartsLoading => 'نبحث في قطع الغيار…';

  @override
  String storeSearchNoResultsFor(String query) {
    return 'لا نتائج لـ «$query»';
  }

  @override
  String get storeSearchDidYouMean => 'هل تقصد:';

  @override
  String get storeSearchBrowseInstead => 'تصفّح بدلًا من ذلك';

  @override
  String get storeSearchNoResults => 'لا توجد نتائج';

  @override
  String get storeSearchNoResultsBody =>
      'جرّب كلمة أخرى: اسم سيارة، أو اسم قطعة أو رقمها، أو خدمة مثل الصيانة.';

  @override
  String get pickerSearchHint => 'ابحث في القائمة';

  @override
  String get pickerNoMatch => 'لا نتائج مطابقة';

  @override
  String get calPickDate => 'اختر التاريخ';

  @override
  String get calNote => 'الرقم الصغير على كل يوم هو عدد المواعيد المتبقية.';

  @override
  String get calPrevMonth => 'الشهر السابق';

  @override
  String get calNextMonth => 'الشهر التالي';

  @override
  String get methodNeedsSignIn => 'يتطلب تسجيل الدخول';

  @override
  String get reserveSignInTitle => 'سجّل الدخول أولًا';

  @override
  String get reserveSignInBody =>
      'سجّل الدخول لإتمام الشراء السريع. نحفظ اختيارك ونعيدك إلى هنا.';

  @override
  String get reserveOtherMethods => 'طرق الشراء الأخرى';

  @override
  String get methodsNotOnline =>
      'هذه السيارة غير متاحة للشراء أونلاين حاليًا. اطلب تواصلًا ويساعدك مستشار المبيعات.';

  @override
  String get methodsAcceptHint => 'وافق على الشروط للمتابعة';

  @override
  String get formIdentityOrIqama => 'رقم الهوية الوطنية أو الإقامة';

  @override
  String get csFinanceFrom => 'من';

  @override
  String csFinanceBanks(Object count) {
    return '$count بنوك';
  }

  @override
  String get acRegisterCar => 'سجّل سيارتك';

  @override
  String get acAliasHint => 'مثل: سيارة العائلة';

  @override
  String get acAddCarDoneTitle => 'تمت إضافة سيارتك';

  @override
  String acAddCarDoneBody(Object car) {
    return 'أصبحت $car في سياراتي. يمكنك الآن حجز صيانتها وطلب قطعها.';
  }

  @override
  String get acAddCarDoneBodyGeneric =>
      'أصبحت سيارتك في سياراتي. يمكنك الآن حجز صيانتها وطلب قطعها.';

  @override
  String get acCompleteFields => 'اختر سنة الصنع والسيارة.';

  @override
  String get alHelp => 'يظهر هذا الاسم في سياراتي وفي الرئيسية. حتى 40 حرفًا.';

  @override
  String get alSave => 'حفظ';

  @override
  String get acMeterHelp =>
      'قراءات الفرع تبقى محفوظة، ونعرض أحدث قراءة مع مصدرها.';

  @override
  String get acMeterSave => 'حفظ القراءة';

  @override
  String get acNextService => 'الصيانة القادمة';

  @override
  String acNextServiceKm(Object km) {
    return 'صيانة $km كم';
  }

  @override
  String acKmLeft(Object km) {
    return 'باقي $km كم';
  }

  @override
  String acKmOverdue(Object km) {
    return 'متأخرة $km كم';
  }

  @override
  String get acMeterUpdate => 'تحديث';

  @override
  String get acMeterUpdateA11y => 'تحديث قراءة العداد';

  @override
  String get acRenameA11y => 'تغيير اسم السيارة';

  @override
  String get myCarsCurrent => 'السيارة الحالية';

  @override
  String get myCarsCard => 'بطاقة السيارة';

  @override
  String get myCarsBook => 'احجز';

  @override
  String get myCarsSell => 'اعرض سيارتك للبيع';

  @override
  String get myCarsSellSub => 'أرسل بياناتها وصورها ونتواصل معك';

  @override
  String myCarsWarrantyUntil(String date) {
    return 'حتى $date';
  }

  @override
  String myCarsNextLine(String service, String km) {
    return '$service · متبقٍ $km كم';
  }

  @override
  String get acNameCar => 'تسمية السيارة';

  @override
  String get acBookService => 'احجز صيانة';

  @override
  String get signUpBarTitle => 'حساب جديد';

  @override
  String get forgotBarTitle => 'استعادة الدخول';

  @override
  String get forgotPhoneTitle => 'سنرسل لك رمز تحقق';

  @override
  String get protDiffs => 'الفروقات';

  @override
  String get protInAllPackages => 'في كل الباقات';

  @override
  String protOnlyPackage(String name) {
    return '$name فقط';
  }

  @override
  String protAndPackages(String first, String last) {
    return '$first و$last';
  }

  @override
  String get sadadAmountRemaining => 'المبلغ المتبقي لشراء سيارتك';

  @override
  String get sadadAmountDeposit => 'عربون السيارة';

  @override
  String get sadadStep1 => 'افتح تطبيق بنكك ثم اختر «سداد».';

  @override
  String get sadadStep2 => 'أدخل الرقم وادفع خلال 24 ساعة.';

  @override
  String get sadadStep3 => 'نؤكد الدفع ونرسل لك الفاتورة.';

  @override
  String get sadadCopied => 'تم نسخ الرقم';

  @override
  String get sadadCopy => 'نسخ الرقم';

  @override
  String get gatewayNote =>
      'صفحة مزوّد الدفع تُعرض كما هي داخل التطبيق، ونعود تلقائيًا عند اكتمال الدفع.';

  @override
  String get gatewayMerchant => 'حسن جميل للسيارات';

  @override
  String get gatewayDepositPurpose => 'عربون الحجز';

  @override
  String get reserveDepositTitle => 'دفع العربون';

  @override
  String get reserveDepositNote =>
      'مسترد بالكامل إذا ألغيت قبل توقيع العقد. الباقي يُدفع بعد التوقيع.';

  @override
  String get reserveContinueToPay => 'متابعة إلى الدفع';

  @override
  String get depCarPrice => 'سعر السيارة شامل الضريبة';

  @override
  String get depRemaining => 'المتبقي بعد توقيع العقد';

  @override
  String get depNote =>
      'العربون يُخصم من سعر السيارة، ويعود إليك كاملًا خلال 5 أيام عمل إذا ألغيت قبل توقيع العقد.';

  @override
  String get depTermsPrefix => 'بالدفع توافق على';

  @override
  String get depTermsLink => 'شروط الحجز';

  @override
  String get reservedTitle => 'حجزنا سيارتك';

  @override
  String get reservedPaid => 'دفعت عربون';

  @override
  String get reservedOrderNo => 'رقم الطلب';

  @override
  String get reservedNext => 'لإكمال الشراء';

  @override
  String get reservedStep1 => 'الحماية والتظليل';

  @override
  String get reservedStep1Sub => 'اختر باقة أو تخطَّ هذه الخطوة';

  @override
  String get reservedStep2 => 'العقد والتوقيع عبر أبشر';

  @override
  String get reservedStep2Sub => 'توقيع إلكتروني برمز يصل إلى جوالك';

  @override
  String get reservedStep3 => 'موعد التسليم';

  @override
  String get reservedStep3Sub => 'اختر اليوم والوقت في المعرض';

  @override
  String get reservedStep4 => 'دفع المتبقي';

  @override
  String get reservedStep4Sub => 'قبل موعد التسليم';

  @override
  String get reservedLaterNote => 'يمكنك المتابعة الآن أو لاحقًا من «طلباتي».';

  @override
  String get reservedLater => 'لاحقًا';

  @override
  String get callbackIntro =>
      'اترك بياناتك ويتصل بك مستشار المبيعات في أوقات العمل.';

  @override
  String get formCarsCount => 'عدد السيارات';

  @override
  String get callbackFixErrors => 'صحّح البيانات المطلوبة للمتابعة';

  @override
  String get callbackSubmit => 'اطلب الاتصال';

  @override
  String get errPhone9 => 'رقم الجوال 9 أرقام ويبدأ بـ 5';

  @override
  String get hmCalcInstallment => 'احسب قسطك';

  @override
  String get hmCalcSub => 'قدّر قسطك الشهري حسب الدفعة الأولى والمدة';

  @override
  String get hmFinanceAvailable => 'يتوفر التمويل على هذا العرض';

  @override
  String get brHint => 'اختر فرعًا لفتح موقعه في الخرائط.';

  @override
  String get brMaps => 'الخرائط';

  @override
  String get brAllContact => 'كل طرق التواصل';

  @override
  String get brLoadFailed => 'تعذّر تحميل الفروع.';

  @override
  String get brLoading => 'جارٍ تحميل الفروع';

  @override
  String get quoteFormLoading => 'جارٍ تحميل النموذج…';

  @override
  String get uploadSending => 'جارٍ رفع الصور…';

  @override
  String uploadProgress(String percent) {
    return 'جارٍ رفع الصور $percent٪';
  }

  @override
  String get uploadCancel => 'إلغاء';

  @override
  String get expiryTitle => 'تواريخ الانتهاء';

  @override
  String get expiryCardTitle => 'تذكيرات سيارتك';

  @override
  String get expiryRegistration => 'الاستمارة';

  @override
  String get expiryInsurance => 'التأمين';

  @override
  String get expiryInspection => 'الفحص الدوري';

  @override
  String expiryDue(String item, String car, String date) {
    return '$item · $car: تنتهي $date';
  }

  @override
  String expiryPast(String item, String car, String date) {
    return '$item · $car: انتهت $date';
  }

  @override
  String get expiryEdit => 'تعديل التواريخ';

  @override
  String get expiryNotSet => 'غير محدد';

  @override
  String get expiryClear => 'مسح';

  @override
  String get expirySave => 'حفظ';

  @override
  String expiryHint(String days) {
    return 'تُحفظ على هذا الجهاز فقط، ونرسل لك تنبيهًا قبل $days يومًا من كل تاريخ.';
  }

  @override
  String get recallTag => 'استدعاء';

  @override
  String get recallTagScheduled => 'مجدول';

  @override
  String recallTagScheduledOn(String date) {
    return 'مجدول · $date';
  }

  @override
  String get recallTagHint => 'يفتح تفاصيل الاستدعاء والحجز';

  @override
  String get recallSafety => 'استدعاء سلامة';

  @override
  String get recallService => 'حملة خدمة';

  @override
  String get recallFreeRepair => 'إصلاح مجاني';

  @override
  String get recallStatusOpen => 'مفتوحة · لم تُصلح بعد';

  @override
  String recallStatusScheduled(String date) {
    return 'موعد الإصلاح $date';
  }

  @override
  String get recallCampaignCode => 'رقم الحملة';

  @override
  String recallAnnounced(String date) {
    return 'أُعلنت في $date';
  }

  @override
  String get recallRemedyPending =>
      'قطع الإصلاح غير متوفرة بعد. احجز وسيتواصل معك الفرع عند توفرها.';

  @override
  String get recallBookFree => 'احجز الإصلاح المجاني';

  @override
  String get recallBook => 'احجز موعد الإصلاح';

  @override
  String get recallBookAgain => 'حجز موعد آخر';

  @override
  String recallBannerSafety(String car) {
    return 'استدعاء سلامة لسيارتك $car';
  }

  @override
  String recallBannerNew(String car) {
    return 'حملة جديدة لسيارتك $car';
  }

  @override
  String get recallDetails => 'التفاصيل';

  @override
  String get recallHide => 'إخفاء';

  @override
  String recallBookedToast(String date) {
    return 'تم حجز الإصلاح · $date';
  }

  @override
  String get notifKindRecall => 'استدعاء';

  @override
  String get notifActionBookRecall => 'احجز الإصلاح المجاني';

  @override
  String get brRetry => 'إعادة المحاولة';

  @override
  String get cpcStepsTitle => 'إكمال الشراء';

  @override
  String cpcProgress(Object name, Object step, Object total) {
    return 'الخطوة $step من $total: $name';
  }

  @override
  String get cpcShortContract => 'العقد';

  @override
  String get cpcShortDelivery => 'التسليم';

  @override
  String get cpcShortPayment => 'دفع المتبقي';

  @override
  String get cpcSignInTitle => 'سجّل الدخول للمتابعة';

  @override
  String get cpcNotFoundTitle => 'لم نجد هذا الحجز';

  @override
  String get buyCallDealer => 'اتصل بنا';

  @override
  String get cpcNoProtection => 'بدون حماية';

  @override
  String get cpcNoProtectionSub => 'يمكنك إضافتها لاحقًا من المتجر';

  @override
  String get cpcAfterDeposit => 'المتبقي بعد العربون';

  @override
  String get cpcAfterProtection => 'المتبقي بعد الحماية';

  @override
  String get cpcNextContract => 'التالي: العقد';

  @override
  String get cpcLineCar => 'السيارة';

  @override
  String get cpcTotalVat => 'الإجمالي شامل الضريبة';

  @override
  String get cpcDepositPaid => 'العربون المدفوع';

  @override
  String get cpcRemaining => 'المتبقي';

  @override
  String get cpcSignAbsherTitle => 'وقّع عبر أبشر';

  @override
  String get cpcSignByCode => 'بإدخال الرمز توافق على العقد';

  @override
  String get cpcPayNow => 'تدفع الآن';

  @override
  String cpcDeliveryOn(Object when) {
    return 'التسليم $when';
  }

  @override
  String get cpcDoneTitle => 'مبروك، اكتمل الشراء';

  @override
  String cpcDoneWhen(Object when) {
    return 'نسلّمك سيارتك $when';
  }

  @override
  String get cpcTotalPaid => 'إجمالي المدفوع';

  @override
  String get cpcDoneNote =>
      'يوم التسليم: أحضر هويتك الوطنية، وسنشرح لك مزايا سيارتك.';

  @override
  String pfPasswordIntro(int count) {
    return 'اختر كلمة مرور من $count أحرف على الأقل.';
  }

  @override
  String get pfOldPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get pfOptional => '(اختياري)';

  @override
  String get pfOldPasswordHelper => 'اتركها فارغة إن كنت تدخل برمز التحقق فقط';

  @override
  String get pfContactIntro =>
      'يُحفظ كل حقل وحده. نستخدم جوالك لرموز التحقق وتنبيهات سيارتك.';

  @override
  String get pfMobileLabel => 'رقم الجوال';

  @override
  String get pfSavePhone => 'حفظ الجوال';

  @override
  String get pfSaveEmail => 'حفظ البريد';

  @override
  String get catSedan => 'سيدان';

  @override
  String get catSuv => 'SUV';

  @override
  String get catCoupe => 'كوبيه';

  @override
  String get catCommercial => 'تجاري';

  @override
  String get catPickup => 'بيك أب';

  @override
  String get catMpv => 'عائلية';

  @override
  String get catHybrid => 'هايبرد';

  @override
  String get modelsOnRequest => 'عند الطلب';

  @override
  String get modelsInShowroom => 'في المعرض · اطلب عرض سعر';

  @override
  String get cpcDeliveryNote => 'يستغرق التسليم نحو ساعة. أحضر هويتك الوطنية.';

  @override
  String cpcDeliveryConfirmAt(Object when) {
    return 'ثبّت التسليم: $when';
  }

  @override
  String get finAbsherCardTitle => 'املأ البيانات من أبشر';

  @override
  String get finAbsherIntro =>
      'نملأ الاسم ورقم الهوية والجوال من أبشر بعد التحقق.';

  @override
  String finAbsherOtpSent(Object phone) {
    return 'أدخل رمز التحقق الذي أرسلته أبشر إلى $phone';
  }

  @override
  String get finAbsherEdit => 'تعديل البيانات';

  @override
  String get finAbsherBadOtp => 'رمز التحقق غير صحيح. تحقق منه وحاول مرة أخرى.';

  @override
  String get protTintWindowsTitle => 'النوافذ';

  @override
  String get protTintWindowsSub => 'اختر ما تريد تظليله';

  @override
  String get authPasswordSubtitle => 'أدخل كلمة المرور لحسابك.';

  @override
  String get authSigningInAs => 'تسجّل الدخول بـ';

  @override
  String get authChange => 'تغيير';

  @override
  String get forgotNewTitle => 'اختر كلمة مرور جديدة';

  @override
  String forgotNewSubtitle(int count) {
    return 'تحققنا من جوالك. اختر كلمة مرور من $count أحرف أو أكثر.';
  }

  @override
  String forgotStepOf(int step, int total, String name) {
    return 'الخطوة $step من $total · $name';
  }

  @override
  String get loginPromptTitle => 'سجّل الدخول للمتابعة';

  @override
  String get loginPromptBody =>
      'هذه الخدمة تحتاج حسابًا، لتتابع حجوزاتك وطلباتك في مكان واحد.';

  @override
  String get loginPromptSignUp => 'إنشاء حساب';

  @override
  String get stWidgetOnIphone => 'على iPhone';

  @override
  String get stWidgetOnAndroid => 'على Android';

  @override
  String get stGotIt => 'فهمت';

  @override
  String get pfPhotoHint => 'قرّب بإصبعين · اضغط في أي مكان للإغلاق';

  @override
  String get pfPhotoLabel => 'صورة الحساب';

  @override
  String modelTrimsCount(Object count) {
    return '$count فئات';
  }

  @override
  String get modelPriceOnRequest => 'السعر عند الطلب';

  @override
  String get modelInShowroom => 'متوفرة في المعرض';

  @override
  String get cmpPhoto => 'صورة مرفقة';

  @override
  String cmpPhotoOf(int index, int total) {
    return 'صورة مرفقة · $index من $total';
  }

  @override
  String cpcResumeTitle(Object car) {
    return 'أكمل شراء $car';
  }

  @override
  String get cpcResumeSub => 'دفعت العربون · الخطوة التالية: الحماية';

  @override
  String get pfGuestTitle => 'أهلًا بك في حسن جميل';

  @override
  String get pfGuestBody =>
      'سجّل الدخول لتتابع سيارتك في الورشة، وتحفظ طلباتك وقسائمك، وتحجز أسرع.';

  @override
  String get pfGuestBookService => 'احجز صيانة';

  @override
  String get pcPickupBranch => 'فرع الاستلام';

  @override
  String get pcCouponRow => 'القسيمة';

  @override
  String pcCouponDiscount(Object code) {
    return 'خصم القسيمة $code';
  }

  @override
  String get pcBranchPickupLine => 'الاستلام من الفرع';

  @override
  String get pcEditContact => 'تعديل بيانات التواصل';

  @override
  String get mbPickDayFirst => 'اختر يومًا لعرض الأوقات المتاحة.';

  @override
  String get hmPendingItem => 'بند إضافي بانتظار موافقتك';

  @override
  String get hmReadyToday => 'جاهزة اليوم';

  @override
  String get hmReadyOn => 'جاهزة';

  @override
  String get hmReviewItem => 'راجع البند';

  @override
  String cpnsActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قسيمة فعّالة',
      many: '$count قسيمة فعّالة',
      few: '$count قسائم فعّالة',
      two: 'قسيمتان فعّالتان',
      one: 'قسيمة فعّالة',
      zero: 'لا توجد قسائم فعّالة',
    );
    return '$_temp0';
  }

  @override
  String get protScheduleTitle => 'موعد التركيب';

  @override
  String get protChangePackage => 'تغيير الباقة';

  @override
  String get protTimeTitle => 'الوقت';

  @override
  String get protConfirmSchedule => 'أكّد الحجز';

  @override
  String get protSpecThickness => 'سماكة الطبقة';

  @override
  String get protSpecInstall => 'مدة التركيب';

  @override
  String get csFullSpecs => 'المواصفات الكاملة';

  @override
  String get csReserveCar => 'اشترِ الآن';

  @override
  String get cmpBoardTitle => 'ملاحظة أو شكوى';

  @override
  String get cmpBoardSub => 'تصل ملاحظتك مباشرة إلى الفريق المختص ونرد عليك.';

  @override
  String get cmpTypeLabel => 'النوع';

  @override
  String get cmpWhatHappened => 'ماذا حدث؟';

  @override
  String get cmpBodyHintShort => 'اكتب التفاصيل هنا';

  @override
  String get cmpAttachBoard => 'أرفق صورة (اختياري)';

  @override
  String get cmpSendBoard => 'أرسل الملاحظة';

  @override
  String get protWarrantyTwo => 'ضمان سنتان';

  @override
  String get protZoneShortBumper => 'الصدام';

  @override
  String get protZoneShortHandles => 'المقابض';

  @override
  String get protZoneShortSides => 'الأكتاف';

  @override
  String get protZoneAllGlass => 'كل الزجاج';

  @override
  String authOtpResendIn(String time) {
    return 'إعادة الإرسال بعد $time';
  }

  @override
  String get cmpPrevious => 'ملاحظاتك السابقة';

  @override
  String get pfNameLabel => 'الاسم';

  @override
  String get pfMobileShort => 'الجوال';

  @override
  String get pfAbsherVerified => 'موثّق عبر أبشر';

  @override
  String get pfAllDetails => 'كل البيانات';

  @override
  String get pfSaveChanges => 'احفظ التغييرات';

  @override
  String get pfFullNameRequired => 'اكتب الاسم الأول واسم العائلة';

  @override
  String wnVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get wnItemLockScreenSub =>
      'المرحلة الحالية ووقت الجاهزية دون فتح التطبيق.';

  @override
  String get wnItemFaceIdSub => 'فعّله مرة واحدة من الإعدادات.';

  @override
  String get wnItemApproveSub => 'كل بند إضافي يصلك بسعره قبل التنفيذ.';

  @override
  String get protYearsTwo => 'سنتان';

  @override
  String get authPanelTitle => 'سيارتك وكل خدماتها في مكان واحد';

  @override
  String get authPanelBody =>
      'احجز الصيانة، وتابع سيارتك في الورشة، وادفع فاتورتك من جوالك.';

  @override
  String get hmNetSalary => 'صافي الراتب الشهري';

  @override
  String get hmMonthlyEstimate => 'القسط الشهري التقديري';

  @override
  String get hmCalcDisclaimer =>
      'أرقام تقديرية، ويحدد البنك القسط النهائي بعد الموافقة.';

  @override
  String hmMonths(int n) {
    return '$n شهرًا';
  }

  @override
  String get pcSumLabel => 'المجموع';

  @override
  String get pcTermsAgree => 'بالدفع توافق على شروط البيع والاسترجاع';

  @override
  String pcSavedCoupon(String amount) {
    return 'وفّرت $amount بالقسيمة';
  }

  @override
  String get cpcSignInSteps => 'بعد الدخول تكمل 4 خطوات';

  @override
  String mbLastServiceAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'آخر صيانة قبل $n شهرًا',
      few: 'آخر صيانة قبل $n أشهر',
      two: 'آخر صيانة قبل شهرين',
      one: 'آخر صيانة قبل شهر',
      zero: 'آخر صيانة هذا الشهر',
    );
    return '$_temp0';
  }

  @override
  String get hmSalesCallback =>
      'يتواصل معك مستشار المبيعات لتأكيد التوفر والسعر النهائي.';

  @override
  String get partsWarranty => 'الضمان';

  @override
  String get partsWarrantyDealer => 'ضمان الوكيل';

  @override
  String get mbServiceType => 'نوع الخدمة';

  @override
  String get mbConfirmWide => 'تأكيد الحجز';

  @override
  String get hmSwitchCar => 'بدّل السيارة';

  @override
  String get mbDueNow => 'مستحقة الآن';

  @override
  String get mbSubRepair => 'صِف المشكلة، ويقدّر الفني التكلفة قبل البدء';

  @override
  String get mbSubInspect => 'يحدّد الفني سبب المشكلة قبل أي إصلاح';

  @override
  String get mbSubBody => 'أرفق صور الضرر لتقدير أدق';

  @override
  String mbIncludes(String name, String items) {
    return 'تشمل $name: $items';
  }

  @override
  String get hmBookOther => 'موعد آخر';

  @override
  String hmForCar(String car) {
    return 'ل$car';
  }

  @override
  String get storeSubWide => 'سيارات، قطع، حماية، صيانة، وتمويل';

  @override
  String get storeSearchHintWide => 'ابحث عن سيارة، قطعة أو باقة';

  @override
  String get calOfferFromTomorrow => 'حجز العروض يبدأ من الغد.';

  @override
  String get protSavingBundles => 'باقات توفيرية';

  @override
  String get protSingleServices => 'خدمات فردية';

  @override
  String get protAddons => 'إضافات';

  @override
  String get stLockShort => 'قفل التطبيق';

  @override
  String get stLockNotHere => 'غير متاح على هذا الجوال';

  @override
  String get mbAfterInspection => 'بعد الفحص';

  @override
  String get homeLoading => 'جارٍ تحميل الرئيسية';

  @override
  String get homeNoCarTitle => 'أضف سيارتك لتبدأ';

  @override
  String get homeNoCarBody =>
      'برقم الهيكل أو صورة الاستمارة. بعدها نذكّرك بالصيانة، ونعرض القطع والعروض المناسبة لسيارتك.';

  @override
  String get cpcDonePlace => 'مكان التسليم';

  @override
  String trlNowIn(String car) {
    return '$car الآن في';
  }

  @override
  String trlLiveStage(int n, int total) {
    return 'مباشر · المرحلة $n من $total';
  }

  @override
  String get trlToday => 'اليوم';

  @override
  String trlWorkOrderNo(String no) {
    return 'أمر العمل $no';
  }

  @override
  String get trlStageReceivedShort => 'الاستلام';

  @override
  String get trlStageReadyShort => 'جاهزة';

  @override
  String get trlStageDeliveredShort => 'التسليم';

  @override
  String get trlCall => 'اتصال';

  @override
  String get trlMessage => 'رسالة';

  @override
  String get trlDueNow => 'المستحق الآن';

  @override
  String get trlTotalVat => 'الإجمالي شامل الضريبة';

  @override
  String get trlPayNoWait => 'ادفع الآن واستلم بدون انتظار';

  @override
  String trlWithItemAfter(String item, String amount) {
    return 'مع $item بعد موافقتك: $amount';
  }

  @override
  String get trlPayApple => 'ادفع بـ Apple Pay';

  @override
  String get wsdAwaitingApproval => 'بانتظار موافقتك';

  @override
  String get wsdReviewApprove => 'مراجعة وموافقة';

  @override
  String get wsdRejectShort => 'رفض';

  @override
  String get wsdApproveShort => 'موافقة';

  @override
  String get wsdLineInProgress => 'قيد التنفيذ';

  @override
  String wsdPendingCount(int n) {
    return '$n بانتظار موافقتك';
  }

  @override
  String get foldCarNowIn => 'سيارتك الآن في';

  @override
  String modelOffersFor(String name) {
    return 'عروض تشمل $name';
  }

  @override
  String modelOffersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عرض',
      many: '$count عرضًا',
      few: '$count عروض',
      two: 'عرضان',
      one: 'عرض واحد',
    );
    return '$_temp0';
  }

  @override
  String partsFitsOn(String car) {
    return 'تركب على $car';
  }

  @override
  String get specsCompare => 'قارن';

  @override
  String get mbAddExtras => 'إضافة قراءة العداد أو ملاحظة';

  @override
  String get fwStepPersonalFull => 'بياناتك الشخصية';

  @override
  String get fwStepSend => 'الإرسال والمتابعة';

  @override
  String get fwPrivacyNote => 'نرسل بياناتك للبنك المختار فقط لدراسة طلبك.';

  @override
  String get homeHello => 'أهلًا';

  @override
  String homeHelloName(String name) {
    return 'أهلًا $name';
  }

  @override
  String get homeNoCarYet => 'لم تُضف سيارة بعد';

  @override
  String get homeNoCarCars => 'السيارات';

  @override
  String get homeNoCarParts => 'قطع الغيار';

  @override
  String get hmEmailHint => 'أضفه إن رغبت';

  @override
  String get hmAddLaterHint => 'أضفه لاحقًا';

  @override
  String get hmNoteHint => 'مثل: أفضّل الاستلام قبل الظهر';

  @override
  String get hmRequestNo => 'رقم الطلب';

  @override
  String get fwMonthlyObligations => 'الالتزامات الشهرية';

  @override
  String get shareCopied => 'نسخنا الرابط';

  @override
  String get modelShare => 'مشاركة';

  @override
  String hmOfferLine(String offer) {
    return 'عرض: $offer';
  }

  @override
  String get csVatOr => 'شامل الضريبة · أو';

  @override
  String get csPerMonthEst => 'شهريًا تقديريًا';

  @override
  String get csTrim => 'الفئة';

  @override
  String get cpcRailDeposit => 'الحجز والعربون';

  @override
  String get cpcRailProtection => 'الحماية';

  @override
  String get cpcRailPayment => 'الدفع';

  @override
  String get cpcRailReceive => 'الاستلام';

  @override
  String get cpcAmounts => 'المبالغ';

  @override
  String get cpcLineProtection => 'الحماية';

  @override
  String get cpcLineTotal => 'الإجمالي';

  @override
  String cpcOrderRef(String id) {
    return 'طلب $id';
  }

  @override
  String get cpcViewPdf => 'عرض PDF';

  @override
  String get cpcSignSentTo => 'أرسلنا الرمز إلى جوالك المسجّل في أبشر';

  @override
  String cpcReadyFrom(String date) {
    return 'سيارتك جاهزة للتسليم من $date';
  }

  @override
  String cpcResendIn(String time) {
    return 'إعادة الإرسال بعد $time';
  }

  @override
  String get cpcSignFootnote =>
      'بالتوقيع توافق على شروط العقد. الخطوة التالية: موعد التسليم.';

  @override
  String get cpcSignFootnoteNext => 'الخطوة التالية: موعد التسليم.';

  @override
  String pfCouponsActive(int count) {
    return '$count فعّالة';
  }

  @override
  String get storePartsForCar => 'قطع الغيار لسيارتك';

  @override
  String storePartsFitsCar(String car) {
    return 'مطابقة ل$car';
  }

  @override
  String storeOnlineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سيارة متاحة للشراء أونلاين',
      few: '$count سيارات متاحة للشراء أونلاين',
      two: 'سيارتان متاحتان للشراء أونلاين',
      one: 'سيارة واحدة متاحة للشراء أونلاين',
    );
    return '$_temp0';
  }

  @override
  String get homeOfferForCar => 'عرض لسيارتك';

  @override
  String get pcPayHeading => 'الدفع';

  @override
  String get pcAllCoupons => 'كل القسائم';

  @override
  String get pcCouponApplied => 'مطبّقة';

  @override
  String get pcCouponLocked => 'غير مفعّلة بعد';

  @override
  String pcCouponAddToUnlock(String amount) {
    return 'أضف قطعًا بقيمة $amount لتفعيلها';
  }

  @override
  String pcCouponEnds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متبقٍ $count يومًا',
      many: 'متبقٍ $count يومًا',
      few: 'متبقٍ $count أيام',
      two: 'متبقٍ يومان',
      one: 'متبقٍ يوم واحد',
      zero: 'تنتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get offTypeCarsChip => 'السيارات';

  @override
  String get offTypeCarsSection => 'عروض السيارات';

  @override
  String get offTypeCarsLabel => 'سيارات';

  @override
  String get offTypeMaintChip => 'الصيانة';

  @override
  String get offTypeMaintSection => 'عروض الصيانة';

  @override
  String get offTypeMaintLabel => 'صيانة';

  @override
  String get offTypePartsChip => 'قطع الغيار';

  @override
  String get offTypePartsSection => 'عروض قطع الغيار';

  @override
  String get offTypePartsLabel => 'قطع غيار';

  @override
  String get storeSearchModel => 'ابحث عن موديل';

  @override
  String pcForCar(String car) {
    return 'لـ$car';
  }

  @override
  String cartPartsForCar(String car) {
    return 'قطع لسيارتك $car';
  }

  @override
  String get pdTitle => 'أكّدنا طلبك';

  @override
  String pdPaidVia(String amount, String method) {
    return 'دفعت $amount عبر $method.';
  }

  @override
  String pdPaidViaEmail(String amount, String method) {
    return 'دفعت $amount عبر $method، وأرسلنا الفاتورة إلى بريدك.';
  }

  @override
  String get pdPickup => 'الاستلام';

  @override
  String get pdReadyAt => 'جاهز للاستلام';

  @override
  String get pdNotify => 'نرسل لك تنبيهًا حين يصبح طلبك جاهزًا.';

  @override
  String get pdTrack => 'تابع الطلب';

  @override
  String get offlineBanner => 'لا يوجد اتصال بالإنترنت';

  @override
  String get offlineRetryShort => 'أعد المحاولة';

  @override
  String offlineUpdatedAt(String when) {
    return 'آخر تحديث $when';
  }

  @override
  String get linkNotFoundTitle => 'لم نجد هذه الصفحة';

  @override
  String get linkNotFoundBody =>
      'ربما تغيّر الرابط أو لم يعد ما يشير إليه متاحًا.';

  @override
  String get linkNotFoundHome => 'العودة إلى الرئيسية';

  @override
  String get linkItemGone => 'لم يعد هذا متاحًا في التطبيق';

  @override
  String get draftResumeTitle => 'تابع من حيث توقفت';

  @override
  String get draftResumeBody => 'حفظنا ما أدخلته في هذا الطلب على جهازك.';

  @override
  String get draftResume => 'تابع';

  @override
  String get draftDiscard => 'ابدأ من جديد';

  @override
  String get offlineStoreTitle => 'تعذّر تحميل المتجر';

  @override
  String get offlineHomeTitle => 'تعذّر تحميل الرئيسية';

  @override
  String get offlineBody =>
      'تحقّق من اتصالك بالإنترنت ثم حاول مرة أخرى. سلتك ومفضلتك محفوظتان على جهازك.';

  @override
  String get ordGuestWhatTitle => 'ما ستتابعه هنا';

  @override
  String get ordGuestMaint => 'الصيانة';

  @override
  String get ordGuestMaintSub =>
      'مراحل سيارتك في الورشة، والبنود الإضافية والفاتورة';

  @override
  String get ordGuestBuy => 'الشراء';

  @override
  String get ordGuestBuySub => 'العربون وخطوات إكمال شراء سيارتك';

  @override
  String get ordGuestFin => 'التمويل';

  @override
  String get ordGuestFinSub => 'حالة طلبك لدى البنك حتى الرد';

  @override
  String get ordGuestParts => 'القطع';

  @override
  String get ordGuestPartsSub => 'طلبات قطع الغيار وموعد الاستلام';

  @override
  String get mbHaveAccount => 'لديك حساب؟';

  @override
  String get mbHaveAccountBody =>
      'سجّل الدخول لتختار من سياراتك المحفوظة وتتابع الصيانة مباشرة.';

  @override
  String get mbEnterCar => 'أدخل بيانات سيارتك';

  @override
  String get mbMeterHint => 'نقترح لك الصيانة المستحقة حسب الموديل والعداد.';

  @override
  String get pcMyCoupons => 'كل قسائمي';

  @override
  String pcCouponOff(String code) {
    return 'خصم $code';
  }

  @override
  String pcSavedWith(String amount, String code) {
    return 'وفّرت $amount بقسيمة $code';
  }

  @override
  String pcFitsCar(String car) {
    return 'متوافق مع $car';
  }

  @override
  String get jcFree => 'مجانًا';

  @override
  String get storeProtCatPackages => 'باقات الحماية';

  @override
  String get storeProtCatPackagesSub => 'نانو سيراميك للهيكل';

  @override
  String get storeProtCatTintSub => 'يقلل الحرارة حتى 60%';

  @override
  String get storeProtCatPpf => 'حماية PPF';

  @override
  String get storeProtCatPpfSub => 'الواجهة والمرايا';

  @override
  String get storeProtCatTint => 'التظليل';

  @override
  String get storeProtVatIncluded => 'شامل الضريبة';

  @override
  String get storeProtViewAllSub => 'كل الباقات والإضافات';

  @override
  String get protCarSheetNote =>
      'نعرض الباقات والأسعار المناسبة للسيارة التي تختارها.';

  @override
  String get protPickCarFirst => 'اختر السيارة أولًا';

  @override
  String get pdGenuine => 'قطعة أصلية';

  @override
  String get pdVinVerified => 'تحققنا منها برقم الهيكل المسجّل لسيارتك';

  @override
  String get pdInstallTitle => 'التركيب في موعد صيانتك';

  @override
  String get pdInstallSub => 'يركّبها الفني في زيارتك القادمة';

  @override
  String get pdInstallIncluded => 'السعر يشمل التركيب';

  @override
  String get pdOfferCaption => 'عرض على هذه القطعة';

  @override
  String get pdOfferFreeInstall => 'التركيب مجاني مع العرض';

  @override
  String pdOfferDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'متبقٍ $n يومًا',
      many: 'متبقٍ $n يومًا',
      few: 'متبقٍ $n أيام',
      two: 'متبقٍ يومان',
      one: 'متبقٍ يوم واحد',
      zero: 'ينتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get pcInstallLine => '+ التركيب في موعد صيانتك';

  @override
  String pdReadyFrom(String day, String time) {
    return '$day، من $time';
  }

  @override
  String get buyDoneInvoiceNotReady =>
      'الفاتورة غير جاهزة بعد. نرسلها إلى بريدك فور إصدارها.';

  @override
  String get pmBrandMada => 'مدى';

  @override
  String get pmBrandVisa => 'فيزا';

  @override
  String get pmBrandMaster => 'ماستركارد';

  @override
  String pmSavedCard(String brand) {
    return 'محفوظة: $brand ';
  }

  @override
  String get partsSortPopular => 'الأكثر طلبًا';

  @override
  String cmpTlWith(String role) {
    return 'مع $role';
  }

  @override
  String get cmpBranchManager => 'مدير الفرع';

  @override
  String cmpExpectedBy(String when) {
    return 'متوقع قبل $when';
  }

  @override
  String cmpExpectedWithin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'متوقع خلال $n يوم عمل',
      many: 'متوقع خلال $n يوم عمل',
      few: 'متوقع خلال $n أيام عمل',
      two: 'متوقع خلال يومي عمل',
      one: 'متوقع خلال يوم عمل',
    );
    return '$_temp0';
  }

  @override
  String partsKitDue(String km) {
    return 'مستحق لصيانة $km كم';
  }

  @override
  String get partsKitTitle => 'طقم الصيانة الأصلي';

  @override
  String get partsKitAdded => 'أضفنا الطقم إلى سلتك';

  @override
  String get partsKitInCart => 'في السلة';

  @override
  String partsKitA11y(String title, String price, String before) {
    return '$title، $price ريال بدلًا من $before';
  }

  @override
  String get partsCarOfferCaption => 'عرض على قطع سيارتك';

  @override
  String partsCarOfferFits(String car) {
    return 'يشمل $car';
  }

  @override
  String get partsCarOfferFreeInstall => 'التركيب مجاني';

  @override
  String ofkPieces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n قطعة',
      many: '$n قطعة',
      few: '$n قطع',
      two: 'قطعتان',
      one: 'قطعة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get ofkInKit => 'في الطقم';

  @override
  String ofkPickupHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ساعة',
      many: '$n ساعة',
      few: '$n ساعات',
      two: 'ساعتان',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String get ofkForPickup => 'للاستلام';

  @override
  String get ofkInsteadOf => 'بدلًا من ';

  @override
  String get ofkCouponCode => 'رمز القسيمة';

  @override
  String get ofkAutoApplied => 'يُطبَّق تلقائيًا في السلة';

  @override
  String get ofkBranches => 'الفروع المشمولة';

  @override
  String get ofkAfterDiscount => 'بعد الخصم';

  @override
  String get ofkShopKit => 'تسوّق الطقم';

  @override
  String ofkCaption(String type, String days) {
    return '$type · $days';
  }

  @override
  String get ofDiscountWord => 'خصم';

  @override
  String get mbGuestDueTitle => 'الصيانة المستحقة لسيارتك';

  @override
  String get gcInWorkshop => 'في الورشة الآن';

  @override
  String gcReadyAt(String time) {
    return 'جاهزة $time';
  }

  @override
  String gcServiceIn(String km, String left) {
    return 'صيانة $km كم بعد $left كم';
  }

  @override
  String gcServiceOverdue(String km, String over) {
    return 'صيانة $km كم متأخرة $over كم';
  }

  @override
  String hmCarReadyToday(String time) {
    return 'سيارتك جاهزة اليوم $time';
  }

  @override
  String hmCarReadyOn(String day, String time) {
    return 'سيارتك جاهزة $day $time';
  }

  @override
  String jcReadyAtHour(String time) {
    return 'جاهزة الساعة $time';
  }

  @override
  String dashLastInvoice(String title) {
    return 'آخر فاتورة · $title';
  }

  @override
  String get dashLastInvoiceTitle => 'آخر فاتورة';

  @override
  String get pfNewsToday => 'جديد اليوم';

  @override
  String pcPickupTodayAfter(String time) {
    return 'اليوم بعد $time';
  }

  @override
  String pcPickupTomorrowAfter(String time) {
    return 'غدًا بعد $time';
  }

  @override
  String pcPickupFromReady(String branch, String when) {
    return 'الاستلام من $branch · جاهز $when';
  }

  @override
  String get partsOnOrder => 'بالطلب';

  @override
  String get partsPickupToday => 'استلام اليوم';

  @override
  String partsWithinDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'خلال $n يومًا',
      many: 'خلال $n يومًا',
      few: 'خلال $n أيام',
      two: 'خلال يومين',
      one: 'خلال يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String homeTileKit(String km) {
    return 'طقم $km كم';
  }

  @override
  String get homeTileInstead => 'بدل';

  @override
  String get mbDoneNote =>
      'سنذكّرك قبل الموعد بيوم. وفي يوم الزيارة تتابع سيارتك من التطبيق ومن شاشة القفل.';

  @override
  String get partsInStockOnlyPhone => 'المتوفر فقط';

  @override
  String get offTypeFinanceChip => 'التمويل';

  @override
  String get offTypeFinanceSection => 'عروض التمويل';

  @override
  String get offTypeFinanceLabel => 'تمويل';

  @override
  String get offTypeProtectionChip => 'الحماية';

  @override
  String get offTypeProtectionSection => 'عروض الحماية';

  @override
  String get offTypeProtectionPartsSection => 'الحماية وقطع الغيار';

  @override
  String get offFinanceAnnualRate => 'نسبة سنوية';

  @override
  String get offFinanceMaxMonths => 'شهرًا حدًا أقصى';

  @override
  String offFinanceDownFrom(String pct) {
    return 'دفعة أولى من $pct';
  }

  @override
  String get offFinanceMonthlyFrom => 'قسط من';

  @override
  String offFinanceCarMonthlyFrom(String car) {
    return 'قسط $car من';
  }

  @override
  String get jcRateVisit => 'قيّم زيارتك';

  @override
  String get jcBackHome => 'العودة للرئيسية';

  @override
  String jcPickupFrom(String branch) {
    return 'استلم سيارتك من $branch';
  }

  @override
  String dashWarrantyUntil(String year) {
    return 'حتى $year';
  }

  @override
  String get dashWarranty => 'الضمان';

  @override
  String hmWarrantyEndsSoon(String date) {
    return 'ينتهي الضمان $date · احجز فحصًا قبل انتهائه';
  }

  @override
  String get mbNextService => 'التالي: اختر الخدمة';

  @override
  String get partsGuestSignInHintKit => 'ونعرض لك طقم الصيانة المستحق';

  @override
  String get foldDirections => 'الاتجاهات';

  @override
  String get foldPrepay => 'ادفع مسبقًا';

  @override
  String foldReplyIn(int n) {
    return 'يرد خلال $n دقائق';
  }

  @override
  String get dashActiveCoupon => 'قسيمة نشطة';

  @override
  String dashCouponEndsAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تنتهي بعد $count يومًا',
      many: 'تنتهي بعد $count يومًا',
      few: 'تنتهي بعد $count أيام',
      two: 'تنتهي بعد يومين',
      one: 'تنتهي بعد يوم واحد',
      zero: 'تنتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get dashInWorkshopShort => 'في الورشة';

  @override
  String get storeOffersTitle => 'عروض المتجر';

  @override
  String get storeOffersSub => 'عروض السيارات والصيانة لفترة محدودة';

  @override
  String get hmServiceHistory => 'سجل الصيانة';

  @override
  String get hmServiceHistorySub => 'زياراتك وفواتيرك السابقة';

  @override
  String hmServiceHistoryKm(String km) {
    return 'عند $km كم';
  }

  @override
  String schedMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months شهر',
      many: '$months شهرًا',
      few: '$months أشهر',
      two: 'شهرين',
      one: 'شهر واحد',
    );
    return '$_temp0';
  }

  @override
  String schedWhicheverFirst(String km, String months) {
    return 'عند $km كم أو $months، أيهما أسبق';
  }

  @override
  String get schedPassed => 'سابقة';

  @override
  String get schedReplacements => 'بنود التغيير';

  @override
  String get schedInspections => 'بنود الفحص';

  @override
  String get schedOtherItems => 'بنود أخرى';

  @override
  String schedBookInterval(String km) {
    return 'احجز باقة $km كم';
  }

  @override
  String get schedAddReading => 'أضف قراءة العداد لنحدد صيانتك القادمة';

  @override
  String get schedAddReadingCta => 'أضف القراءة';

  @override
  String schedGeneric(String brand) {
    return 'الجدول العام لسيارات $brand';
  }

  @override
  String get schedIntervals => 'مسافات الصيانة';

  @override
  String get cpSearch => 'ابحث عن موديل';

  @override
  String get cpCurrent => 'الموديلات الحالية';

  @override
  String get cpOld => 'موديلات سابقة';

  @override
  String get cpNoMatch => 'لا يوجد موديل مطابق للبحث';

  @override
  String get cpSedan => 'سيدان';

  @override
  String get cpSuv => 'دفع رباعي (SUV)';

  @override
  String get cpCoupe => 'رياضية وكوبيه';

  @override
  String get cpMpv => 'عائلية';

  @override
  String get cpCommercial => 'تجارية ونقل';

  @override
  String get cpOther => 'موديلات أخرى';

  @override
  String get svcPlanTitle => 'جدول الصيانة الدورية';

  @override
  String get svcPlanOpenA11y => 'يفتح جدول الصيانة الدورية';

  @override
  String get svcPlanLoadFailed => 'تعذّر تحميل جدول الصيانة.';

  @override
  String svcPlanBook(String km) {
    return 'احجز صيانة $km كم';
  }

  @override
  String get svcPlanDueNow => 'حان موعدها';

  @override
  String get svcPlanNeedsReading => 'أضف قراءة العداد لنعرف كم تبقّى لك عليها.';

  @override
  String get svcPlanPastPlanTitle => 'تجاوزت جدول الصيانة المنشور';

  @override
  String get svcPlanPastPlanBody =>
      'تجاوزت سيارتك آخر صيانة في جدولها المنشور. احجز زيارة وسيحدد لك الفرع صيانتك القادمة.';

  @override
  String get svcPlanPastPlanShort => 'تجاوزت جدول الصيانة';

  @override
  String get svcPlanPastPlanAdvise => 'سيحدد لك الفرع صيانتك القادمة.';

  @override
  String get svcPlanNoPlan =>
      'لا يوجد جدول صيانة منشور لهذا الموديل بعد. احجز زيارة وسيحدد لك الفرع ما تحتاجه.';

  @override
  String svcPlanOverdueSentence(String km) {
    return 'متأخرة $km كم.';
  }

  @override
  String get svcPlanProgressA11y => 'التقدّم نحو الصيانة القادمة';

  @override
  String get svcPlanOdometerNone => 'لا توجد قراءة للعداد بعد';

  @override
  String svcPlanOdometerByBranch(String date) {
    return 'مسجّلة في زيارتك بتاريخ $date';
  }

  @override
  String svcPlanOdometerByYou(String date) {
    return 'أدخلتها بتاريخ $date';
  }

  @override
  String get svcPlanAddReading => 'أضف القراءة';

  @override
  String get svcPlanBasisTitle => 'احسب صيانتي القادمة حسب';

  @override
  String get svcPlanBasisLast => 'آخر صيانة';

  @override
  String get svcPlanBasisOdo => 'قراءة العداد';

  @override
  String svcPlanBasisLastHint(String km) {
    return 'الصيانة التي تلي آخر صيانة لدينا ($km كم).';
  }

  @override
  String svcPlanBasisOdoHint(String km) {
    return 'أول صيانة عند قراءة العداد ($km كم) أو بعدها لم تُنجز بعد.';
  }

  @override
  String get svcPlanBasisNoLast =>
      'لا توجد صيانة دورية مسجّلة لدينا بعد، لذا نحسبها من قراءة العداد.';

  @override
  String get svcPlanLastTitle => 'آخر صيانة لدينا';

  @override
  String get svcPlanLastNone => 'لا توجد صيانة دورية مسجّلة لدينا بعد.';

  @override
  String svcPlanLastAtKm(String km) {
    return 'عند $km كم';
  }

  @override
  String get svcPlanStepsTitle => 'مراحل الصيانة';

  @override
  String get svcPlanStepsSub => 'كل صيانات سيارتك حسب المسافة';

  @override
  String get svcPlanStepDone => 'تمت لدينا';

  @override
  String svcPlanStepDoneWithUs(String date) {
    return 'تمت لدينا · $date';
  }

  @override
  String get svcPlanStepPassed => 'تم تجاوزها';

  @override
  String get svcPlanStepNotRecorded => 'غير مسجّلة لدينا';

  @override
  String get svcPlanStepNext => 'القادمة';

  @override
  String svcPlanStepIn(String km) {
    return 'بعد $km كم';
  }

  @override
  String get partsGuestAllTrims => 'كل الفئات';

  @override
  String get partsGuestTrimOptional => 'الفئة (اختياري)';

  @override
  String get shLoadFailed => 'تعذّر تحميل سجل الصيانة.';

  @override
  String get shEmpty => 'لا توجد صيانات سابقة لدينا لهذه السيارة بعد.';

  @override
  String shCount(String count) {
    return 'عدد الزيارات: $count';
  }

  @override
  String get shVisit => 'زيارة صيانة';

  @override
  String get shLatest => 'الأحدث';

  @override
  String get shSar => 'ر.س';

  @override
  String svcPlanOdoFromService(String km) {
    return 'عند آخر صيانة $km كم';
  }

  @override
  String svcPlanOdometerByService(String date) {
    return 'حسب آخر صيانة لدينا بتاريخ $date';
  }

  @override
  String get galZoomHint => 'قرّب الصورة بإصبعين أو بالنقر مرتين';

  @override
  String get galPhotosTab => 'الصور';

  @override
  String get galColorsTab => 'الألوان';

  @override
  String bioSignInWith(String method) {
    return 'الدخول باستخدام $method';
  }

  @override
  String bioContinueAs(String name) {
    return 'المتابعة باسم $name';
  }

  @override
  String get bioReason => 'تسجيل الدخول إلى حسن جميل';

  @override
  String get bioOrCode => 'أو ادخل برمز التحقق';

  @override
  String get bioRevoked =>
      'الدخول بالوجه أو البصمة لم يعد مفعّلاً على هذا الجوال. ادخل برمز التحقق ثم فعّله من الإعدادات.';

  @override
  String get secSignInSetupFailed =>
      'تم تفعيل القفل، لكن تعذّر إعداد الدخول بالوجه أو البصمة. حاول لاحقاً.';

  @override
  String get offersValidity => 'مدة العرض';

  @override
  String offersValidFromTo(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String offersValidUntil(String date) {
    return 'ساري حتى $date';
  }

  @override
  String get offersImagesA11y => 'صور العرض';

  @override
  String get carCardOfferChip => 'عرض';

  @override
  String get carCardOrFrom => 'أو من';

  @override
  String get carCardPerMonth => '/شهريًا';

  @override
  String get carOffersHeading => 'عروض على هذه السيارة';

  @override
  String get carOfferSave => 'وفّر';

  @override
  String carOnlineStock(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متوفر أونلاين: $count سيارة',
      few: 'متوفر أونلاين: $count سيارات',
      two: 'متوفر أونلاين: سيارتان',
      one: 'متوفر أونلاين: سيارة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get carAboutModel => 'عن الموديل';

  @override
  String get carFinanceIt => 'التمويل';

  @override
  String get offersSaveWord => 'وفّر';

  @override
  String offersSavingA11y(String amount, int pct) {
    return 'وفّر $amount ريال، $pct بالمئة';
  }

  @override
  String get offersCoversYourCar => 'يشمل سيارتك';

  @override
  String offersNotYourCar(String car, String range) {
    return 'لا يشمل سيارتك ($car) — يشمل $range';
  }

  @override
  String offersNotYourCarShort(String car) {
    return 'لا يشمل سيارتك ($car)';
  }

  @override
  String offersNotStarted(String date) {
    return 'يبدأ العرض في $date';
  }

  @override
  String get offersPricesNoteHidden =>
      'السعر النهائي يؤكده مستشارنا عند التواصل.';

  @override
  String get offersPkgIncludes => 'يشمل';

  @override
  String get ofkCouponFailed =>
      'تعذّر تطبيق رمز العرض، فالإجمالي أدناه بدون خصم العرض.';

  @override
  String get ofkCartTotal => 'إجمالي السلة';

  @override
  String get ofkGoToCart => 'متابعة إلى السلة';

  @override
  String get ofkNoStacking => 'قسيمة واحدة لكل طلب، ولا تُجمع مع قسيمة أخرى.';

  @override
  String pcCouponRemoved(String code) {
    return 'أُزيلت القسيمة $code لأن السلة تغيّرت ولم تعد تنطبق.';
  }

  @override
  String get copiedGeneric => 'تم النسخ';

  @override
  String copyLabel(String label) {
    return 'نسخ $label';
  }

  @override
  String copiedLabel(String label) {
    return 'تم نسخ $label';
  }

  @override
  String get cpyVin => 'رقم الهيكل';

  @override
  String get cpyPlate => 'رقم اللوحة';

  @override
  String get cpyOrderNo => 'رقم الطلب';

  @override
  String get cpyRequestNo => 'رقم الطلب';

  @override
  String get cpyJobCardNo => 'رقم أمر العمل';

  @override
  String get cpyBookingRef => 'رقم الحجز';

  @override
  String get cpySadadNo => 'رقم سداد';

  @override
  String get cpyInvoiceNo => 'رقم الفاتورة';

  @override
  String get cpyTaxNo => 'الرقم الضريبي';

  @override
  String get cpyPaymentRef => 'مرجع الدفع';

  @override
  String get cpyFinanceReqNo => 'رقم طلب التمويل';

  @override
  String get cpyTicketNo => 'رقم التذكرة';

  @override
  String get cpyComplaintNo => 'رقم الشكوى';

  @override
  String get cpyCouponCode => 'الكود';

  @override
  String get cpyIban => 'رقم الآيبان';

  @override
  String get cpyPhone => 'رقم الهاتف';

  @override
  String get cpyReference => 'رقم المرجع';

  @override
  String ofnMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عرض آخر',
      many: '$count عرضًا آخر',
      few: '$count عروض أخرى',
      two: 'عرضان آخران',
      one: 'عرض آخر',
    );
    return '$_temp0';
  }

  @override
  String get carBenefitsHeading => 'مزايا تشملها هذه السيارة';

  @override
  String get carBenefitsOtherOffers => 'عروض أخرى على هذه السيارة';

  @override
  String carBenefitsA11y(String list) {
    return 'مزايا: $list';
  }

  @override
  String get carBenefitWorth => 'بقيمة';

  @override
  String carBenefitFinanceRate(String rate) {
    return 'تمويل $rate%';
  }

  @override
  String get carBenefitNoDownPayment => 'بدون دفعة أولى';

  @override
  String get carBenefitFreeMaintenance => 'صيانة مجانية';

  @override
  String carBenefitFreeMaintenanceFor(String span) {
    return 'صيانة مجانية $span';
  }

  @override
  String carBenefitMaintenanceDiscount(String pct) {
    return 'خصم $pct% على الصيانة';
  }

  @override
  String get carBenefitWarranty => 'ضمان ممتد';

  @override
  String carBenefitWarrantyFor(String span) {
    return 'ضمان ممتد $span';
  }

  @override
  String carBenefitWarrantyPlainFor(String span) {
    return 'ضمان $span';
  }

  @override
  String get carBenefitFreeProtection => 'حماية مجانية';

  @override
  String get carBenefitFreeTint => 'تظليل مجاني';

  @override
  String carBenefitProtectionDiscount(String pct) {
    return 'خصم $pct% على الحماية';
  }

  @override
  String carBenefitYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سنة',
      many: '$count سنة',
      few: '$count سنوات',
      two: 'سنتين',
      one: 'سنة واحدة',
    );
    return '$_temp0';
  }

  @override
  String carBenefitMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شهر',
      many: '$count شهرًا',
      few: '$count أشهر',
      two: 'شهرين',
      one: 'شهر واحد',
    );
    return '$_temp0';
  }

  @override
  String carBenefitVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زيارة',
      many: '$count زيارة',
      few: '$count زيارات',
      two: 'زيارتين',
      one: 'زيارة واحدة',
    );
    return '$_temp0';
  }

  @override
  String carBenefitKm(String km) {
    return '$km كم';
  }

  @override
  String get cpColorInPrice => 'ضمن السعر';

  @override
  String cpColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لون',
      many: '$count لونًا',
      few: '$count ألوان',
      two: 'لونان',
      one: 'لون واحد',
    );
    return '$_temp0';
  }

  @override
  String cpModelPhotos(int count) {
    return 'صور الموديل · $count';
  }

  @override
  String get cpRealPhotos => 'صور السيارة الفعلية';

  @override
  String cpRealPhotosCount(int count) {
    return 'صور السيارة الفعلية · $count';
  }

  @override
  String get cpRealCaption => 'صور هذه السيارة نفسها';

  @override
  String get cpStockNumber => 'رقم المخزون';

  @override
  String get cpRealEmptyTitle => 'ستتوفر صور السيارة قريبًا';

  @override
  String get cpRealEmptyBody =>
      'يرفع الفرع صور هذه السيارة نفسها (برقم الهيكل) قبل التسليم. نعرض صور الموديل حتى ذلك الحين.';

  @override
  String cpRealPhotoN(int index, int count) {
    return 'الصورة $index من $count';
  }

  @override
  String cpRealViewerTitle(int index, int count) {
    return 'صور السيارة الفعلية · $index / $count';
  }

  @override
  String get cpRealViewerNote => 'صورة فعلية لهذه السيارة';

  @override
  String get cpRealSetsLabel => 'اختر السيارة واللون';

  @override
  String cpRealSetN(int index) {
    return 'سيارة $index';
  }

  @override
  String get cpAboutOpenModel => 'كل تفاصيل الموديل';

  @override
  String get cpAboutEmpty => 'لا يتوفر وصف لهذا الموديل حاليًا.';

  @override
  String get cpShowroomOnly =>
      'في المعرض فقط حاليًا، نؤكد السعر والتوفر عند التواصل.';

  @override
  String get cpNotOnline => 'غير متاحة أونلاين حاليًا';

  @override
  String get cpBuyNow => 'اشترِ الآن';

  @override
  String cpAvailableInColor(String color) {
    return 'متوفرة باللون $color';
  }

  @override
  String cpAvailableAsTrim(String trim, String color) {
    return 'متوفرة بفئة $trim باللون $color';
  }

  @override
  String cpViewOnlineCars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض $count سيارة متاحة أونلاين',
      few: 'عرض $count سيارات متاحة أونلاين',
      two: 'عرض السيارتين المتاحتين أونلاين',
      one: 'عرض السيارة المتاحة أونلاين',
    );
    return '$_temp0';
  }

  @override
  String get cpOnlineNoPrice =>
      'متاحة للشراء أونلاين، ويظهر سعرها في خطوات إتمام الشراء.';

  @override
  String get cpBuyOnlineSub => 'متاحة للشراء أونلاين';

  @override
  String carBenefitInSalesOffer(String benefit, String offer) {
    return '$benefit ضمن عرض «$offer»';
  }

  @override
  String carBenefitWithPurchase(String benefit) {
    return '$benefit مع شراء السيارة';
  }

  @override
  String get ksEngine => 'المحرك';

  @override
  String get ksPower => 'القوة (حصان)';

  @override
  String get ksTorque => 'العزم';

  @override
  String get ksTransmission => 'ناقل الحركة';

  @override
  String get ksDrive => 'نظام الدفع';

  @override
  String get ksEconomy => 'استهلاك الوقود';

  @override
  String get ksSeats => 'المقاعد';

  @override
  String get ksFuel => 'الوقود';

  @override
  String get specsCompareTrims => 'قارن الفئات';

  @override
  String get specsSearchHint => 'ابحث في المواصفات';

  @override
  String get specsNoMatch => 'لا توجد مواصفات مطابقة لبحثك.';

  @override
  String get specsIncluded => 'متوفر';

  @override
  String get specsDiffOnly => 'الاختلافات فقط';

  @override
  String get specsShowAll => 'كل المواصفات';

  @override
  String get specsCompareNote =>
      'تظهر هنا المواصفات التي ترسلها بيانات الفئات فقط.';

  @override
  String get specsNoDifference => 'لا اختلاف بين الفئات في المواصفات المتاحة.';

  @override
  String specsRowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بند',
      many: '$count بندًا',
      few: '$count بنود',
      two: 'بندان',
      one: 'بند واحد',
    );
    return '$_temp0';
  }

  @override
  String ksCylinders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أسطوانة',
      many: '$count أسطوانة',
      few: '$count أسطوانات',
      two: 'أسطوانتان',
      one: 'أسطوانة واحدة',
    );
    return '$_temp0';
  }

  @override
  String galPhotoOf(int index, int count) {
    return 'صورة $index من $count';
  }

  @override
  String galViewAll(int count) {
    return 'عرض كل الصور ($count)';
  }

  @override
  String get galAllPhotos => 'كل الصور';

  @override
  String get galGroupExterior => 'الخارج';

  @override
  String get galGroupInterior => 'الداخل';

  @override
  String get galGroupDetails => 'التفاصيل';

  @override
  String carGeneralOffersHeading(int count) {
    return 'عروض تمويل وشراء عامة ($count)';
  }

  @override
  String cpInterior(String name) {
    return 'المقصورة: $name';
  }

  @override
  String get cpDownPaymentFrom => 'أقل دفعة أولى للتمويل';

  @override
  String get cpReservationDeposit => 'عربون الحجز';

  @override
  String carPurchaseOffersHeading(int count) {
    return 'عروض الشراء على هذه السيارة ($count)';
  }

  @override
  String get cpMoreSpecs => 'عرض المواصفات';

  @override
  String get clBudgetTitle => 'ميزانيتك الشهرية';

  @override
  String clUpTo(String amount) {
    return 'حتى $amount';
  }

  @override
  String clUpToMonthly(String amount) {
    return 'حتى $amount شهريًا';
  }

  @override
  String get clAllBudgets => 'كل الميزانيات';

  @override
  String get clHasOffer => 'عليها عرض';

  @override
  String get clOnline => 'أونلاين';

  @override
  String clCars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سيارة',
      many: '$count سيارة',
      few: '$count سيارات',
      two: 'سيارتان',
      one: 'سيارة واحدة',
      zero: 'لا سيارات',
    );
    return '$_temp0';
  }

  @override
  String clRealChip(int count) {
    return 'صور حقيقية · $count';
  }

  @override
  String get clSort => 'ترتيب';

  @override
  String get clSortTitle => 'ترتيب حسب';

  @override
  String get clSortBest => 'الأنسب';

  @override
  String get clSortPriceAsc => 'السعر: من الأقل';

  @override
  String get clSortPriceDesc => 'السعر: من الأعلى';

  @override
  String get clSortMonthly => 'القسط الشهري: من الأقل';

  @override
  String get clSortNewest => 'سنة الصنع: الأحدث';

  @override
  String get clSortNote =>
      'السيارات بلا سعر أو بلا قسط معروض تأتي في آخر القائمة. يُطبّق الترتيب فورًا.';

  @override
  String get hPendingPayTitle => 'طلب بانتظار الدفع';

  @override
  String get hPendingPayBody =>
      'لديك طلب سابق لهذه السيارة لم يكتمل دفعه. أكمل الدفع عليه بدل إنشاء طلب جديد.';

  @override
  String get hPendingPayCta => 'أكمل الدفع';

  @override
  String hCartRemoved(String car) {
    return 'أُزيلت $car من السلة';
  }

  @override
  String get hWhatsNew => 'الجديد في التطبيق';

  @override
  String get hSendFeedback => 'أرسل ملاحظاتك';

  @override
  String get hFeedbackSubject => 'ملاحظات على التطبيق';

  @override
  String get hFeedbackIntro => 'اكتب ملاحظتك هنا:';

  @override
  String get hShare => 'مشاركة';

  @override
  String get hShareEstimate => 'شارك التقدير';

  @override
  String get hSignUpIdWhy =>
      'نستخدم رقم الهوية للتحقق منك عبر أبشر وإنشاء حسابك.';

  @override
  String hCartPriceChanged(String old) {
    return 'تغيّر السعر · كان $old';
  }

  @override
  String get hCartUnavailable => 'لم تعد متاحة أونلاين';

  @override
  String get mbCallBranch => 'اتصل بالفرع';

  @override
  String get trlVisitAbout => 'عن هذه الزيارة';

  @override
  String get trlOdometerIn => 'العداد عند الاستلام';

  @override
  String get trlYouReported => 'ما أبلغت عنه';

  @override
  String trlPaidSoFar(String amount) {
    return 'المدفوع حتى الآن $amount';
  }

  @override
  String get finReqDownPayment => 'الدفعة الأولى';

  @override
  String get finReqTerm => 'المدة';

  @override
  String get finReqTeamNote => 'ملاحظة من فريق التمويل';

  @override
  String get cntFollowUs => 'تابعنا';

  @override
  String paAvailableAt(String branch) {
    return 'متوفر في $branch';
  }

  @override
  String paFewLeftAt(int count, String branch) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'باقي $count فقط في $branch',
      two: 'باقي قطعتان فقط في $branch',
      one: 'باقي قطعة واحدة فقط في $branch',
    );
    return '$_temp0';
  }

  @override
  String paNotAtBranch(String branch) {
    return 'غير متوفر في $branch';
  }

  @override
  String get paUnavailable => 'غير متوفر في الفروع حاليًا';

  @override
  String paAvailableIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يتوفر خلال $days يومًا',
      few: 'يتوفر خلال $days أيام',
      two: 'يتوفر خلال يومين',
      one: 'يتوفر خلال يوم',
    );
    return '$_temp0';
  }

  @override
  String get paOtherBranches => 'فروع أخرى';

  @override
  String paDeliveryDays(int days, String city) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يوصلك خلال $days يومًا إلى $city',
      few: 'يوصلك خلال $days أيام إلى $city',
      two: 'يوصلك خلال يومين إلى $city',
      one: 'يوصلك خلال يوم إلى $city',
    );
    return '$_temp0';
  }

  @override
  String paDeliveryRange(int min, int max, String city) {
    return 'يوصلك خلال $min–$max أيام إلى $city';
  }

  @override
  String paDeliveryHours(int hours, String city) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'يوصلك خلال $hours ساعة إلى $city',
      few: 'يوصلك خلال $hours ساعات إلى $city',
      two: 'يوصلك خلال ساعتين إلى $city',
      one: 'يوصلك خلال ساعة إلى $city',
    );
    return '$_temp0';
  }

  @override
  String paNoDeliveryTo(String city) {
    return 'لا يتوفر تقدير للتوصيل إلى $city بعد';
  }

  @override
  String get paPickCity => 'اختر مدينتك';

  @override
  String get paCityTitle => 'مدينة التوصيل';

  @override
  String get consentTitle => 'ساعدنا نطوّر التطبيق';

  @override
  String get consentBody =>
      'نجمع بيانات استخدام مجهولة (بدون اسمك أو رقمك) لتحسين التجربة. يمكنك تغيير ذلك من الإعدادات.';

  @override
  String get consentAccept => 'موافق';

  @override
  String get consentDecline => 'لا، شكرًا';

  @override
  String get stShareUsage => 'مشاركة بيانات الاستخدام';

  @override
  String get stShareUsageCaption => 'مجهولة، بدون اسمك أو رقمك';

  @override
  String get woAmountDue => 'المبلغ المستحق';

  @override
  String get acStagePaymentShort => 'الدفع';

  @override
  String get woStageProcessing => 'قيد المعالجة';

  @override
  String get opPhaseAwaitingDocs => 'بانتظار المستندات';

  @override
  String get opPhaseCompleted => 'مكتمل';

  @override
  String get opUploadDocs => 'إرفاق المستندات';

  @override
  String get rcPreviewBadge => 'معاينة';

  @override
  String get rcPreviewBadgeA11y => 'وضع المعاينة مفعّل: يُعرض محتوى غير منشور';

  @override
  String get rcPreviewExit => 'إنهاء المعاينة';

  @override
  String get rcPreviewExitCaption => 'عرض المحتوى المنشور فقط';

  @override
  String get rcPreviewStarted => 'بدأت المعاينة';

  @override
  String get rcPreviewInvalid => 'رابط المعاينة غير صالح';

  @override
  String get rcPopupClose => 'إغلاق';

  @override
  String get rcNoticeDismiss => 'إخفاء التنبيه';

  @override
  String get rcNoticeA11y => 'تنبيه';

  @override
  String get rcUpdateTitle => 'حدّث التطبيق للمتابعة';

  @override
  String get rcUpdateBody =>
      'يلزم تثبيت إصدار أحدث من التطبيق لمواصلة استخدام خدماته.';

  @override
  String get rcUpdateNow => 'حدّث الآن';

  @override
  String get rcUpdateSoft => 'يتوفر إصدار أحدث من التطبيق';

  @override
  String get rcUpdateSoftAction => 'حدّث';

  @override
  String get rcUpdateSoftDismiss => 'ليس الآن';

  @override
  String get rcStoreOpenFailed =>
      'تعذّر فتح المتجر. حدّث التطبيق من App Store أو Google Play.';

  @override
  String get rcUnavailableTitle => 'هذه الخدمة غير متاحة مؤقتًا';

  @override
  String get rcUnavailableBody =>
      'يمكنك متابعة استخدام بقية خدمات التطبيق في الأثناء.';

  @override
  String get rcUnavailableHome => 'العودة إلى الرئيسية';

  @override
  String get rcSplashSkip => 'تخطَّ';

  @override
  String get rcGreetingThanks => 'شكرًا';

  @override
  String get rcOccasionLook => 'مظهر المناسبة';

  @override
  String get rcUsualLook => 'العودة للمظهر المعتاد';

  @override
  String get rcUsualLookDone => 'عُدنا إلى مظهرك المعتاد';

  @override
  String get protPayTitle => 'الدفع';

  @override
  String get protYourBooking => 'حجزك';

  @override
  String get protSumPackage => 'الباقة';

  @override
  String get protSumCar => 'السيارة';

  @override
  String get protSumWhen => 'الموعد';

  @override
  String get protSumEdit => 'تعديل';

  @override
  String get mhWhatsIncluded => 'ماذا تشمل الباقة؟';

  @override
  String get mhCarSchedule => 'جدول الصيانة لسيارتك';

  @override
  String mhNextKm(Object km) {
    return 'التالية $km كم';
  }

  @override
  String get mhSelfAdded => 'أضفتها بنفسك';

  @override
  String mhOdoBranch(Object km) {
    return 'آخر قراءة للعداد $km كم من الفرع';
  }

  @override
  String mhOdoYours(Object km) {
    return 'آخر قراءة للعداد $km كم منك';
  }

  @override
  String get mhUpdateIt => 'حدّثها';

  @override
  String get mhBook => 'احجز';

  @override
  String get mhNoPmTitle => 'لا نعرف موعد صيانتها القادمة بعد';

  @override
  String get mhNoPmBodyNeutral =>
      'أدخل قراءة العداد ليحدّد الفرع الصيانة المستحقة وموعدها.';

  @override
  String get mhNoPmBody =>
      'لا يوجد لها سجل صيانة لدينا. أدخل قراءة العداد ليحدّد الفرع الصيانة المستحقة وموعدها.';

  @override
  String get mhEnterReading => 'أدخل قراءة العداد';

  @override
  String get mhBookChooseSelf => 'احجز صيانة واختر الخدمة بنفسك';

  @override
  String get mhWhyNoDate => 'لماذا لا يظهر موعد؟';

  @override
  String get mhWhyNoDate1 =>
      'لا نعرض كيلومترات أو أشهرًا تقديرية: الموعد القادم يصل من سجل الفرع أو من قراءة العداد.';

  @override
  String get mhWhyNoDate2 =>
      'تحتاج مساعدة؟ مستشارنا يحدّد لك الصيانة المناسبة.';

  @override
  String get mhNoVisitsTitle => 'لا زيارات مسجّلة بعد';

  @override
  String get mhNoVisitsBody => 'ستظهر هنا زياراتك لفروع حسن جميل.';

  @override
  String mhOdoKm(Object km) {
    return '$km كم';
  }

  @override
  String get pcCartTitle => 'سلة القطع';

  @override
  String pcCartFor(Object car) {
    return 'ل$car · الاستلام من الفرع';
  }

  @override
  String storeSearchAllN(Object n) {
    return 'الكل $n';
  }

  @override
  String storeSearchCarsN(Object n) {
    return 'سيارات $n';
  }

  @override
  String storeSearchPartsN(Object n) {
    return 'قطع $n';
  }

  @override
  String storeSearchServicesN(Object n) {
    return 'خدمات $n';
  }

  @override
  String favSavedCount(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سيارة محفوظة',
      few: '$n سيارات محفوظة',
      two: 'سيارتان محفوظتان',
      one: 'سيارة واحدة محفوظة',
    );
    return '$_temp0';
  }

  @override
  String notifUnreadLine(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n غير مقروء',
      few: '$n غير مقروءة',
      two: 'إشعاران غير مقروءين',
      one: 'إشعار واحد غير مقروء',
    );
    return '$_temp0 · تُقرأ حين تفتح صفحتها';
  }

  @override
  String get notifMarkAllRead => 'قرأتها كلها';

  @override
  String cfCompareBanks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قارن $count بنك',
      many: 'قارن $count بنكًا',
      few: 'قارن $count بنوك',
      two: 'قارن بنكين',
      one: 'احسب قسطك',
    );
    return '$_temp0';
  }

  @override
  String get cfBestBank => 'أفضل بنك لك:';

  @override
  String cfRate(String rate) {
    return 'نسبة $rate';
  }

  @override
  String get cfTerm => 'المدة';

  @override
  String cfYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سنة',
      many: '$count سنة',
      few: '$count سنوات',
      two: 'سنتان',
      one: 'سنة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get fbModeCalc => 'احسب القسط';

  @override
  String get fbModeBudget => 'ميزانيتي الشهرية';

  @override
  String get fbQuestion => 'كم تريد أن تدفع شهريًا؟';

  @override
  String get fbEstimate => 'تقديري';

  @override
  String fbCarsWithin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سيارة ضمن ميزانيتك',
      many: '$count سيارة ضمن ميزانيتك',
      few: '$count سيارات ضمن ميزانيتك',
      two: 'سيارتان ضمن ميزانيتك',
      one: 'سيارة واحدة ضمن ميزانيتك',
      zero: 'لا توجد سيارات ضمن ميزانيتك',
    );
    return '$_temp0';
  }

  @override
  String get fbInStore => 'في المتجر';

  @override
  String get fbNote => 'القسط تقديري ويؤكّده البنك بعد الطلب.';

  @override
  String get lmCarPriceNote => 'قسط تقديري حسب سعر السيارة وإعدادات البنك';

  @override
  String get cfNoPriceTitle => 'احسب قسطك الشهري';

  @override
  String cfNoPriceBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'يظهر سعر هذه السيارة عند الطلب. أدخل السعر من عرضك لتقدير القسط مع $count بنك.',
      many:
          'يظهر سعر هذه السيارة عند الطلب. أدخل السعر من عرضك لتقدير القسط مع $count بنكًا.',
      few:
          'يظهر سعر هذه السيارة عند الطلب. أدخل السعر من عرضك لتقدير القسط مع $count بنوك.',
      two:
          'يظهر سعر هذه السيارة عند الطلب. أدخل السعر من عرضك لتقدير القسط مع بنكين.',
      one: 'يظهر سعر هذه السيارة عند الطلب. أدخل السعر من عرضك لتقدير القسط.',
    );
    return '$_temp0';
  }

  @override
  String get cfNoPriceCta => 'أدخل السعر واحسب';

  @override
  String get fhCalcPriceLabel => 'سعر السيارة شامل الضريبة';

  @override
  String get fhCalcPriceHint => 'مثال: سعر عرضك';

  @override
  String get fhCalcPriceEmpty => 'أدخل سعر السيارة لعرض القسط الشهري لكل بنك.';

  @override
  String get offersDetailsNav => 'تفاصيل العرض';

  @override
  String get docsTitle => 'وثائق السيارة والتذكير';

  @override
  String docsEndsOn(String date) {
    return 'تنتهي $date · نذكّرك قبلها بشهر';
  }

  @override
  String get docsAddHint => 'أضف تاريخ الانتهاء لنذكّرك';

  @override
  String get docsAddInspection => 'أضف التاريخ · واحجز فحصًا قبله';

  @override
  String get docsReminderOn => 'تذكير ✓';

  @override
  String get docsAdd => 'أضف';

  @override
  String get docsLocalNote => 'التواريخ تُحفظ على جهازك فقط وتُستخدم للتذكير.';

  @override
  String get offersOfferPrice => 'سعر العرض';

  @override
  String fhCalcMonthlyWith(String bank) {
    return 'القسط الشهري مع $bank';
  }

  @override
  String get ksUnitHp => 'حصانًا';

  @override
  String get ksUnitSeats => 'مقاعد';

  @override
  String get ksUnitKmL => 'كم/لتر';

  @override
  String get finNoPricedCars =>
      'لا توجد سيارات بأسعار تمويل لهذه العلامة حاليًا.';

  @override
  String finBankOfferFrom(String rate) {
    return 'عروض من $rate على سيارات مختارة';
  }

  @override
  String finOfferUntil(String date) {
    return 'حتى $date';
  }

  @override
  String finCarOfferRate(String rate) {
    return 'عرض $rate';
  }

  @override
  String listShowAllCount(int count) {
    return 'عرض الكل ($count)';
  }

  @override
  String get listShowLess => 'عرض أقل';

  @override
  String listShowMoreA11y(int count, String items) {
    return 'عرض $count أخرى: $items';
  }

  @override
  String storeOfferSlideA11y(int n, int total, String title) {
    return 'عرض $n من $total: $title';
  }

  @override
  String get bkMyBookings => 'حجوزاتي';

  @override
  String get bkEntryTitle => 'حجوزات العروض والصيانة';

  @override
  String get bkEntrySub => 'تابع حالة كل حجز';

  @override
  String bkEntryActive(int count) {
    return 'النشطة: $count';
  }

  @override
  String get bkFilterAll => 'الكل';

  @override
  String get bkFilterOffers => 'العروض';

  @override
  String get bkFilterMaint => 'الصيانة';

  @override
  String get bkKindOffer => 'حجز عرض';

  @override
  String get bkKindMaint => 'حجز صيانة';

  @override
  String bkRef(String ref) {
    return 'رقم الحجز $ref';
  }

  @override
  String get bkRefLabel => 'رقم الحجز';

  @override
  String get bkSlot => 'الموعد';

  @override
  String get bkBranch => 'الفرع';

  @override
  String get bkCar => 'السيارة';

  @override
  String get bkRequestedOn => 'تاريخ الطلب';

  @override
  String get bkEmptyTitle => 'لا توجد حجوزات';

  @override
  String get bkEmptyBody =>
      'تظهر هنا حجوزات العروض والصيانة التي ترسلها مع حالة كل حجز.';

  @override
  String get bkBrowseOffers => 'تصفح العروض';

  @override
  String get bkDetailTitle => 'تفاصيل الحجز';

  @override
  String get bkProgress => 'حالة الحجز';

  @override
  String get bkStageReceived => 'تم استلام الطلب';

  @override
  String get bkStageContacted => 'تم التواصل معك';

  @override
  String get bkStageConfirmed => 'تم تأكيد الحجز';

  @override
  String get bkStageVisited => 'تمت الزيارة';

  @override
  String get bkStageMissed => 'لم يتم الحضور';

  @override
  String get bkStageCancelled => 'تم إلغاء الحجز';

  @override
  String get bkTimeline => 'سجل الحجز';

  @override
  String get bkSmsSent => 'أرسلنا لك رسالة';

  @override
  String get bkCancel => 'إلغاء الحجز';

  @override
  String get bkCancelTitle => 'هل تريد إلغاء هذا الحجز؟';

  @override
  String get bkCancelBody => 'يمكنك ذكر سبب الإلغاء (اختياري).';

  @override
  String get bkCancelReasonHint => 'سبب الإلغاء (اختياري)';

  @override
  String get bkCancelKeep => 'تراجع';

  @override
  String get bkCancelConfirm => 'إلغاء الحجز';

  @override
  String get bkCancelDone => 'تم إلغاء الحجز';

  @override
  String get bkCancelFailed => 'تعذر إلغاء الحجز. حاول مرة أخرى.';

  @override
  String get bkRebook => 'احجز من جديد';

  @override
  String get bkNotFoundTitle => 'لم نجد هذا الحجز';

  @override
  String get bkNotFoundBody =>
      'قد يستغرق ظهوره بضع دقائق. تجد كل حجوزاتك في «حجوزاتي».';

  @override
  String get bkOpenList => 'عرض حجوزاتي';

  @override
  String get bkTrackThis => 'تابع حجزك';
}
