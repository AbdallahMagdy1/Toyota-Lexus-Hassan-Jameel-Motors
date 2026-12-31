// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get onboardingTermsLead => 'By continuing, you agree to the';

  @override
  String get onboardingTermsLink => 'Terms of Service';

  @override
  String get cmpTrackOne => 'Complaint status';

  @override
  String get cmpTicketLabel => 'Ticket no.';

  @override
  String get cmpTlReceived => 'We received your note';

  @override
  String get cmpTlResolve => 'Resolution and follow-up with you';

  @override
  String get cmpTlClose => 'Closed and rated';

  @override
  String get cmpBranchReply => 'Branch reply';

  @override
  String get cmpReplyToBranch => 'Reply to the branch';

  @override
  String get cmpOpenTicket => 'Open ticket';

  @override
  String get acFieldCar => 'Car';

  @override
  String get acFieldModel => 'Model';

  @override
  String get pfDelBeforeTitle => 'Before you delete your account';

  @override
  String get pfDelPoint1 =>
      'Your cars\' service history stays with the branch for warranty purposes.';

  @override
  String get pfDelPoint2 => 'Your coupons and open requests are cancelled.';

  @override
  String get pfDelPoint3 => 'You can create a new account at any time.';

  @override
  String get pfDelRetention =>
      'We delete your data within 30 days under the Personal Data Protection Law.';

  @override
  String get pfDelConsent =>
      'I understand that deleting the account is permanent and cannot be undone.';

  @override
  String get pfDelForever => 'Delete my account permanently';

  @override
  String get pfDelBack => 'Go back';

  @override
  String get authSignInPhoneSubtitle =>
      'Enter your mobile number and we\'ll send you a verification code.';

  @override
  String get authSignInWithPassword => 'Sign in with password';

  @override
  String get authSignInWithCode => 'Sign in with a code';

  @override
  String get authCreateAccountCta => 'Create an account';

  @override
  String get finStepBank => 'Bank';

  @override
  String get finStepPersonal => 'Your details';

  @override
  String get finStepWork => 'Work & income';

  @override
  String get finStepDocs => 'Documents';

  @override
  String finNextStep(String label) {
    return 'Next: $label';
  }

  @override
  String finStepOf(int n, int total, String label) {
    return 'Step $n of $total: $label';
  }

  @override
  String get finEstimateNote =>
      'A preliminary estimate; the bank confirms the final installment after approval.';

  @override
  String get authSignInSubtitle =>
      'Enter your mobile number or email to continue.';

  @override
  String get authBrowseAsGuest => 'Browse as guest';

  @override
  String get authOtpChangeNumber => 'Change mobile number';

  @override
  String get authOtpVerify => 'Verify';

  @override
  String get appTitle => 'Hassan Jameel';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingSignIn => 'Sign In';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingTerms =>
      'By continuing, you agree to our Terms of Service';

  @override
  String get authWelcomeBack => 'Welcome Back';

  @override
  String get authLoginSubtitle => 'Log in to your account';

  @override
  String get authEmailOrPhone => 'Email, phone or identity';

  @override
  String get authEmailOrPhoneHint => '05xxxxxxxx / you@example.com';

  @override
  String get authContinue => 'Continue';

  @override
  String get authPassword => 'Password';

  @override
  String get authForgotPassword => 'Forgot Password?';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authOr => 'OR';

  @override
  String get authContinueAsGuest => 'Continue as Guest';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authSignUp => 'Sign Up';

  @override
  String get authInvalidAccess =>
      'Enter a valid email, phone, or identity number.';

  @override
  String get authRequiredField => 'This field is required';

  @override
  String get authInvalidEmail => 'Enter a valid email address';

  @override
  String get authInvalidCredentials => 'Invalid email or password.';

  @override
  String get authOtpTitle => 'Enter the verification code';

  @override
  String get authOtpSentTo => 'We sent a 4-digit code to';

  @override
  String get authOtpInvalid => 'Invalid verification code.';

  @override
  String get otpVerifiedTitle => 'Verified successfully';

  @override
  String otpValidFor(String time) {
    return 'Code valid for $time';
  }

  @override
  String get otpExpired => 'The code has expired — request a new one.';

  @override
  String get otpWrongRetry =>
      'Wrong code. Enter it again exactly as it arrived in the message.';

  @override
  String get otpIncorrectTitle => 'Incorrect code';

  @override
  String get otpIncorrectHint => 'Check the code and tap to try again.';

  @override
  String get otpVerifying => 'Verifying…';

  @override
  String get otpVerifiedShort => 'Verified';

  @override
  String otpCodeLabel(int count) {
    return '$count-digit verification code';
  }

  @override
  String get mediaModelPhotoMissing => 'Model photo not available';

  @override
  String get authOtpResend => 'Resend code';

  @override
  String get authBack => 'Back';

  @override
  String authDevOtpHint(String code) {
    return 'Dev OTP: $code';
  }

  @override
  String get absherTitle => 'Register with Absher';

  @override
  String get absherStep1 => 'Step 1 of 2 — complete Absher verification';

  @override
  String get absherStep2 => 'Step 2 of 2 — confirm the Absher code';

  @override
  String get absherLanguage => 'Language';

  @override
  String get absherArabic => 'Arabic';

  @override
  String get absherEnglish => 'English';

  @override
  String get absherIdentity => 'Identity number';

  @override
  String get absherMobile => 'Mobile number';

  @override
  String get absherBirthdate => 'Birth date';

  @override
  String get absherBirthdateHint => '1995-05';

  @override
  String get absherRegister => 'Register';

  @override
  String get absherOtpSent =>
      'We sent an Absher verification code to your registered mobile.';

  @override
  String get absherConfirm => 'Confirm OTP';

  @override
  String get absherInvalidIdentity => 'Enter a valid identity number.';

  @override
  String get absherInvalidMobile => 'Mobile must be 9 digits (e.g. 5xxxxxxxx).';

  @override
  String get absherInvalidBirthdate =>
      'Birth date must be YYYY-MM (e.g. 1995-05).';

  @override
  String get absherFailed => 'Could not complete Absher registration.';

  @override
  String get absherOtpInvalid => 'Invalid or expired OTP.';

  @override
  String get absherSessionExpired => 'Session expired, please try again.';

  @override
  String get absherHaveAccount => 'I have an account — sign in';

  @override
  String get authSessionExpired =>
      'Your session has ended. Please sign in again.';

  @override
  String get authRegisteredNotice =>
      'Account created via Absher — sign in with your mobile number.';

  @override
  String get authNotFoundNotice =>
      'No account found for these details — create a new one.';

  @override
  String get forgotTitle => 'Reset password';

  @override
  String get forgotSubtitle =>
      'Enter the mobile number registered with us. After verifying, you can set a new password or sign in with Face ID.';

  @override
  String get forgotPhone => 'Phone number';

  @override
  String get forgotSendCode => 'Send the code';

  @override
  String get forgotSendFailed => 'Could not send the code. Check the number.';

  @override
  String get forgotNewPassword => 'New password';

  @override
  String get forgotConfirmPassword => 'Confirm password';

  @override
  String get forgotSave => 'Save password';

  @override
  String get forgotFailed => 'Could not update password.';

  @override
  String get forgotDoneNotice => 'Password updated — sign in.';

  @override
  String get authPasswordTooShort => 'Password must be at least 6 characters';

  @override
  String get authPasswordsDontMatch => 'Passwords do not match';

  @override
  String get authInvalidPhone =>
      'Enter a valid Saudi phone number (05xxxxxxxx)';

  @override
  String get authNetworkError =>
      'Could not connect. Check your internet connection and try again.';

  @override
  String get authGenericError => 'Something went wrong. Please try again.';

  @override
  String get homeWelcome => 'Welcome';

  @override
  String get homeGuest => 'Guest';

  @override
  String get homeOnlineStore => 'Online Store';

  @override
  String get homeOnlineStoreSub => 'Buy your car online with home delivery';

  @override
  String get homeViewAll => 'View all';

  @override
  String get homeMeetTheModels => 'Meet the models';

  @override
  String get homeAll => 'All';

  @override
  String get homeProtection => 'Protection & Shading';

  @override
  String get homeProtectionDesc =>
      'Keep the factory shine with advanced shading and protective coatings.';

  @override
  String get homeSelectCar => 'Select Car';

  @override
  String get homeSelectModel => 'Select Model';

  @override
  String get homeServiceType => 'Service Type';

  @override
  String get homeCheckAvailability => 'Check Availability';

  @override
  String get homeSpareParts => 'Genuine spare parts';

  @override
  String get homeSparePartsSub => 'Find parts compatible with your vehicle';

  @override
  String get homeAddToCart => 'Add to cart';

  @override
  String get homeUsedCars => 'Trusted used cars';

  @override
  String get homeUsedCarsSub => 'Some inspected by Hassan Jameel';

  @override
  String get homeUsedCarsEmpty =>
      'No cars listed yet — be the first to list yours.';

  @override
  String get homeListYourCar => 'List your car';

  @override
  String get homeInspected => 'Inspected by Hassan Jameel';

  @override
  String get homeMaintenanceSpecials => 'Maintenance Specials';

  @override
  String get homeMaintenanceSpecialsSub => 'Keep your car in peak condition';

  @override
  String get homeVehicleOffers => 'Drive home with an offer';

  @override
  String get homeBuyNow => 'Buy Now';

  @override
  String get homeBook => 'Book';

  @override
  String get homeViewOffer => 'View offer';

  @override
  String get homeReserveNow => 'Reserve Now';

  @override
  String homeDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String get homeFrom => 'From';

  @override
  String get currency => 'SAR';

  @override
  String get homeContactForPrice => 'Contact for price';

  @override
  String get homeComingSoonFeature => 'Coming soon';

  @override
  String get homeErrorRetry => 'Couldn\'t load the page. Tap to retry.';

  @override
  String get stateErrorTitle => 'Something went wrong';

  @override
  String get stateErrorBody => 'Check your connection and try again.';

  @override
  String get stateRetry => 'Try again';

  @override
  String get stateLoadMoreFailed => 'Couldn\'t load more · Try again';

  @override
  String get stateShowAll => 'Show all';

  @override
  String get homeSignOut => 'Sign Out';

  @override
  String get homeThemeMode => 'Dark mode';

  @override
  String get settingsLanguage => 'العربية';

  @override
  String get brandToyota => 'Toyota';

  @override
  String get brandLexus => 'Lexus';

  @override
  String storeModelsCount(int count) {
    return '$count models available to buy now';
  }

  @override
  String get storeFilters => 'Filters';

  @override
  String get storeSearchModelOrTrim => 'Search a model or trim';

  @override
  String get storeOffersNow => 'On offer now';

  @override
  String get storeSearch => 'Search for a car';

  @override
  String osHeroGreeting(String name) {
    return 'Hello $name';
  }

  @override
  String get osHeroGreetingGuest => 'Welcome';

  @override
  String get osHeroTitle => 'Find your perfect car';

  @override
  String get storePriceUpTo => 'Price up to';

  @override
  String get storeCategories => 'Categories';

  @override
  String get storeColor => 'Color';

  @override
  String get storeAllColors => 'All colors';

  @override
  String get storeClearFilters => 'Clear all filters';

  @override
  String get storeApplyFilters => 'Show results';

  @override
  String get storeNoResults => 'No cars match your filters.';

  @override
  String get storeAvailableOnline => 'Available online';

  @override
  String get storeFrom => 'From';

  @override
  String get carVatPlates => 'Incl. 15% VAT and plates';

  @override
  String get storeVatNote =>
      'Inclusive of 15% VAT, License plate and Registration fees';

  @override
  String get storeAddToCart => 'Add to cart';

  @override
  String get cartAdded => 'Added to cart';

  @override
  String get cartTitle => 'Cart';

  @override
  String get cartMakePayment => 'Make Payment';

  @override
  String get cartEmpty => 'Your cart is empty — browse the online store.';

  @override
  String get cartBrowse => 'Browse cars';

  @override
  String get cartTabVehicles => 'Cars';

  @override
  String get cartTabParts => 'Parts';

  @override
  String get favTitle => 'Favorites';

  @override
  String get favEmpty => 'No favorites yet — tap the heart on any car.';

  @override
  String get favLoadFailed =>
      'Couldn\'t load your saved cars. Check your connection and try again.';

  @override
  String get favGoneTitle => 'This car is no longer available';

  @override
  String get favGoneRemove => 'Remove';

  @override
  String get favGoneSimilar => 'Similar cars available now';

  @override
  String get profileTitle => 'Profile';

  @override
  String get drawerSettings => 'Settings';

  @override
  String get sheetPickColor => 'Pick a color';

  @override
  String get sheetFinancingOptions => 'Financing options';

  @override
  String get sheetPickBank => 'Pick a bank';

  @override
  String sheetBanksCount(int count) {
    return '$count banks offer financing for this vehicle.';
  }

  @override
  String get bankMonthly => 'Monthly';

  @override
  String get bankDown => 'Down';

  @override
  String get bankAdminFees => 'Admin fees';

  @override
  String get bankTotal => 'Total';

  @override
  String bankMonths(int count) {
    return '$count MONTHS';
  }

  @override
  String get sheetHowToBuy => 'How would you like to buy this car?';

  @override
  String get sheetSelectYourCar => 'Select your car';

  @override
  String get sheetLearnMore => 'Learn more';

  @override
  String get sheetNext => 'Next';

  @override
  String get ghHeroTitle => 'Your new car starts here';

  @override
  String ghHeroSubtitle(String brand) {
    return 'Discover $brand vehicles and finance offers';
  }

  @override
  String get ghBrowseCars => 'Browse Cars';

  @override
  String get ghCalcFinance => 'Calculate Finance';

  @override
  String get ghQuickActions => 'Quick Actions';

  @override
  String get ghBookMaintenance => 'Book Service';

  @override
  String get ghCarOffers => 'Car Offers';

  @override
  String get ghMaintOffers => 'Service Offers';

  @override
  String get ghSpareParts => 'Spare Parts';

  @override
  String get ghBrowseByType => 'Browse Cars';

  @override
  String ghCarsCount(int count) {
    return '$count cars';
  }

  @override
  String get ghFinanceOffers => 'Finance Offers';

  @override
  String get ghServices => 'Hassan Jameel Services';

  @override
  String get ghSvcMaintenance => 'Maintenance';

  @override
  String get ghSvcProtection => 'Protection & Shading';

  @override
  String get ghSvcParts => 'Spare Parts';

  @override
  String get ghSvcFinance => 'Finance';

  @override
  String get ghLoginBenefit =>
      'Sign in to track your car, bookings, invoices and your exclusive offers.';

  @override
  String get ghLoginRequired =>
      'This service needs an account — sign in to track your bookings and orders.';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabGallery => 'Gallery';

  @override
  String get tabSpecs => 'Specs';

  @override
  String get tabFeatures => 'Features';

  @override
  String get tabComparison => 'Comparison';

  @override
  String get modelsPrice => 'Price';

  @override
  String get modelsTrims => 'Trims & Prices';

  @override
  String get modelsNoData => 'No data available for this model.';

  @override
  String get specYear => 'Year';

  @override
  String get specHp => 'Horsepower';

  @override
  String get specFuel => 'Fuel';

  @override
  String get specSeats => 'Seats';

  @override
  String get specCylinders => 'Cylinders';

  @override
  String get methodReserveTitle => 'Quick purchase';

  @override
  String get methodReserveBadge => 'Best choice';

  @override
  String get methodSignIn => 'Sign in';

  @override
  String get methodRefundable => 'Refundable';

  @override
  String get methodFree => 'Free';

  @override
  String get methodReserveB1 => 'The fastest way to receive your car';

  @override
  String get methodReserveB2 =>
      'Locks the price until you complete the purchase';

  @override
  String get methodReserveB3 => 'The car is held for you for one working day';

  @override
  String get methodFinanceTitle => 'Apply for finance';

  @override
  String get methodFinanceB1 => 'Initial approval from the bank';

  @override
  String get methodFinanceB2 => 'A variety of options that fit your income';

  @override
  String get methodFinanceB3 => 'A finance team helps you step by step';

  @override
  String get methodContactTitle => 'Request a callback';

  @override
  String get methodContactB1 =>
      'A sales advisor calls you during working hours';

  @override
  String get methodContactB2 => 'Walks you through the car and the best offers';

  @override
  String get sheetTerms =>
      'I have read the terms & conditions and privacy policy.';

  @override
  String get sheetContinue => 'Continue';

  @override
  String get formApplicant => 'Customer type';

  @override
  String get fieldRequired => 'required';

  @override
  String get fieldOptional => 'optional';

  @override
  String get wzTitle => 'Buy this car';

  @override
  String get wzStepCar => 'Car and how to buy';

  @override
  String get wzStepDetails => 'Your details';

  @override
  String get wzStepPay => 'Payment';

  @override
  String get wzCash => 'Cash with a deposit';

  @override
  String get wzFinance => 'Bank finance';

  @override
  String get wzCallback => 'Request a call';

  @override
  String get wzHowBuy => 'How would you like to buy?';

  @override
  String get wzYourData => 'Your details';

  @override
  String get wzYourDataSub =>
      'From your account · used for the contract and Absher later';

  @override
  String get wzEdit => 'Edit';

  @override
  String get wzReserveCta => 'Buy with a deposit';

  @override
  String wzStepOf(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get usTitle => 'Usage profiles';

  @override
  String get usProfileHeat => 'High heat';

  @override
  String get usProfileCoast => 'Coastal areas';

  @override
  String get usProfileHybrid => 'Hybrid';

  @override
  String get usProfileLow => 'Limited use';

  @override
  String get usProfileOffroad => 'Desert and rough roads';

  @override
  String get usProfileSport => 'Track driving';

  @override
  String get usProfileTow => 'Towing and loads';

  @override
  String get usProfileFleet => 'Fleets and long distances';

  @override
  String get usShortHeat => 'Heat';

  @override
  String get usShortCoast => 'Coast';

  @override
  String get usShortHybrid => 'Hybrid';

  @override
  String get usCareOffroad => 'Desert-road care';

  @override
  String get usCareSport => 'Track care';

  @override
  String get usCareCoast => 'Coastal care';

  @override
  String get usSeasonOffroad => 'Desert-trip season';

  @override
  String get usSeasonSport => 'Track season';

  @override
  String get usSealOffroad => 'Ready for desert trips';

  @override
  String get usSealSport => 'Ready for the track';

  @override
  String get usSealHeat => 'Ready for summer';

  @override
  String get usSealSeason => 'Ready for the season';

  @override
  String get usActiveSection => 'On for your car';

  @override
  String get usAvailableSection => 'By how you drive';

  @override
  String get usAdd => 'Add';

  @override
  String get usLater => 'Later';

  @override
  String get usUndo => 'Undo';

  @override
  String get usRetry => 'Try again';

  @override
  String get usStop => 'Turn this profile off';

  @override
  String get usAddTrackDay => 'Add a track day';

  @override
  String get usShareCert => 'Share the certificate';

  @override
  String get usAddCarQ => 'How do you mostly use your car?';

  @override
  String get usDismissed =>
      'We will not show this suggestion until next season';

  @override
  String get usErrTitle => 'Could not load your car\'s profiles';

  @override
  String get usErrBody =>
      'Your current maintenance schedule has not changed, and reminders work as usual.';

  @override
  String get usConsent =>
      'Only turned on with your consent; you can turn it off any time from My cars.';

  @override
  String get usWhatChanges => 'What changes in the maintenance schedule';

  @override
  String get usSeasonChecks => 'Season checks';

  @override
  String get usNearer => 'Sooner';

  @override
  String get usFromTable => 'From the service table';

  @override
  String get usCertTitle => 'Season certificate';

  @override
  String get usSchedule => 'Schedule';

  @override
  String get usChange => 'Change';

  @override
  String get usDetails => 'Details';

  @override
  String get usSuggestedFor => 'Suggested for your car';

  @override
  String get usReminders => 'Season reminders';

  @override
  String get usRemindersSub =>
      'Before and after the season, at most twice a season';

  @override
  String get usBenefitTrip => 'A reminder before and after the trip';

  @override
  String get usBenefitOffers => 'Season offers for your car';

  @override
  String get usCertPrivacy =>
      'Shared as an image only: the results and the technician\'s photos, no link and no VIN';

  @override
  String get usFullReport => 'Full report';

  @override
  String get usTechPhotos => 'Technician photos';

  @override
  String get usOk => 'Good';

  @override
  String get usWatch => 'Being watched';

  @override
  String get usAutoTag => 'Automatic';

  @override
  String get usNextMaint => 'Your next maintenance';

  @override
  String usActivate(String care) {
    return 'Turn on $care';
  }

  @override
  String usActivated(String care) {
    return '$care is on';
  }

  @override
  String usHomeHeadOffroad(String car) {
    return 'For desert trips: maintenance for your $car by its driving conditions';
  }

  @override
  String usHomeHeadSport(String car) {
    return 'For track days: maintenance for your $car by its driving conditions';
  }

  @override
  String usBasis(String basis) {
    return 'By profile: $basis';
  }

  @override
  String usBenefitSchedule(String brand) {
    return '$brand schedule for severe operating conditions';
  }

  @override
  String get usAddCarStep => 'Step 2 of 2 · Usage';

  @override
  String get usAddCarHint =>
      'Pick one use or more so reminders and the schedule fit how you drive. You can change it later.';

  @override
  String get usFitsModel => 'Fits your model';

  @override
  String get usAutoLine =>
      'Set automatically from your city and model, without location tracking.';

  @override
  String get usContinue => 'Continue';

  @override
  String get usSkip => 'Skip';

  @override
  String get usTechTitle => 'The technician suggests';

  @override
  String get usTechPhotos2 => 'Technician photos';

  @override
  String get usBookDoneTitle => 'Check booked';

  @override
  String get usBookDoneBody =>
      'The season check for this car is booked; the certificate follows the check.';

  @override
  String get usBookCheck => 'Book the check';

  @override
  String get usGuestTitle => 'Season checks';

  @override
  String get usGuestNudge => 'Sign in and we will remind you every season';

  @override
  String get usSignIn => 'Sign in';

  @override
  String get usFleetTitle => 'Fleets and long distances';

  @override
  String get usFleetOne => 'One notification for the fleet';

  @override
  String get usFleetPending => 'A branch suggestion awaiting your approval';

  @override
  String get usFleetApprove => 'Approve';

  @override
  String get usSeasonFrom =>
      'From the season-start notification · details filled in for you';

  @override
  String usFleetApproved(String name) {
    return 'On automatically, approved by $name';
  }

  @override
  String usFleetDue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cars due for a check',
      one: '1 car due for a check',
    );
    return '$_temp0';
  }

  @override
  String usFleetGroup(int n, int due) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cars',
      one: '1 car',
    );
    return '$_temp0 · $due due';
  }

  @override
  String get wzPickup => 'Pickup';

  @override
  String get formName => 'Full name';

  @override
  String get formPhone => 'Mobile number';

  @override
  String get formEmail => 'Email';

  @override
  String get formCity => 'City';

  @override
  String get formIdentity => 'Identity number';

  @override
  String get formCN => 'Commercial registration (CN)';

  @override
  String get formQuantity => 'Quantity';

  @override
  String get formNote => 'Note (optional)';

  @override
  String get formSend => 'Send request';

  @override
  String get formNameAr => 'Full name (Arabic)';

  @override
  String get formNameEn => 'Full name (English)';

  @override
  String get formGender => 'Gender';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get formWhatsapp => 'Receive updates on WhatsApp';

  @override
  String get stepPersonal => 'Personal';

  @override
  String get stepWork => 'Work';

  @override
  String get stepDocuments => 'Documents';

  @override
  String get formJob => 'Job title';

  @override
  String get formIncome => 'Monthly income';

  @override
  String get formFirstPayment => 'First payment (optional)';

  @override
  String get formMonthlyAmount => 'Preferred monthly installment (optional)';

  @override
  String get formPeriod => 'Finance period (months)';

  @override
  String get formWorkType => 'Work sector';

  @override
  String get workPrivate => 'Private';

  @override
  String get workGovernmental => 'Governmental';

  @override
  String get formSalaryBank => 'Salary bank';

  @override
  String get financeQ1 => 'Are you registered in SIMAH?';

  @override
  String get financeQ2 => 'Do you have traffic violations?';

  @override
  String get financeQ3 => 'Do you have a real-estate loan?';

  @override
  String get financeQ4 => 'Do you have other obligations?';

  @override
  String get answerYes => 'Yes';

  @override
  String get answerNo => 'No';

  @override
  String get formViolationsAmount => 'Violations amount';

  @override
  String get formObligationsAmount => 'Monthly obligations amount';

  @override
  String get formFinanceBank => 'Financing entity';

  @override
  String get docIdentity => 'National ID / CN';

  @override
  String get docLicense => 'Driving license';

  @override
  String get docInsurance => 'GOSI certificate';

  @override
  String get docAccount => 'Bank statement';

  @override
  String get docSalary => 'Salary definition letter';

  @override
  String get docUpload => 'Upload';

  @override
  String get docReplace => 'Replace';

  @override
  String get errIdentity => 'Enter a valid 10-digit number.';

  @override
  String get errDocTooBig => 'File is larger than 4MB.';

  @override
  String get errAnswerAll => 'Please answer all questions.';

  @override
  String get formNext => 'Next';

  @override
  String get successTitle => 'Request received!';

  @override
  String get successReserve =>
      'Your car is secured with the deposit — our team will contact you to complete the purchase.';

  @override
  String get successFinance =>
      'Your finance request was received — a specialist will contact you shortly.';

  @override
  String get successContact =>
      'Request received — a sales consultant will call you within work hours.';

  @override
  String get successRef => 'Reference';

  @override
  String get successClose => 'Done';

  @override
  String get reserveSignInFirst => 'Sign in to complete a quick purchase.';

  @override
  String get sheetDownPayment => 'Down Payment';

  @override
  String get sheetAmountRequired => 'Amount required';

  @override
  String get offersTitle => 'Offers';

  @override
  String get offersEmpty => 'No active offers right now.';

  @override
  String get offersView => 'View offer';

  @override
  String get offersEnded => 'Ended';

  @override
  String offersEndedOn(String date) {
    return 'Ended on $date';
  }

  @override
  String offersEndedNoticeTitle(String date) {
    return 'This offer ended on $date';
  }

  @override
  String get offersEndedNoticeBody =>
      'It can no longer be booked, and ended offers are not listed. You reached it from an earlier link or notification.';

  @override
  String get offersEndedCta => 'Offer ended';

  @override
  String get offersDay => 'Day';

  @override
  String get offersHour => 'Hour';

  @override
  String get offersMin => 'Min';

  @override
  String get offersSec => 'Sec';

  @override
  String get offersPackages => 'Packages';

  @override
  String get offersSupportedVehicles => 'Choose a trim';

  @override
  String get offersTerms => 'Terms & Conditions';

  @override
  String get offersApplyFinance => 'Apply for finance';

  @override
  String get offersBuyWithOffer => 'Buy with this offer';

  @override
  String get offersRemindMe => 'Remind me a day before it ends';

  @override
  String offersReminderTitle(String title) {
    return 'Offer ends tomorrow: $title';
  }

  @override
  String get offersReminderBody =>
      'Tomorrow is the last day. Take a look before it ends.';

  @override
  String get rmdSet => 'Reminder set';

  @override
  String rmdOnLabel(String date) {
    return 'We\'ll remind you · $date';
  }

  @override
  String get rmdCancelled => 'Reminder cancelled';

  @override
  String get rmdDenied =>
      'Notifications are off for the app. Turn them on in Settings to get reminders.';

  @override
  String docsReminderMonthTitle(String item, String car) {
    return '$item for your $car ends in a month';
  }

  @override
  String docsReminderSoonTitle(String item, String car) {
    return '$item for your $car ends tomorrow';
  }

  @override
  String docsReminderBody(String date) {
    return 'Ends $date. Renew it in time.';
  }

  @override
  String get offersReserve => 'Reserve this offer';

  @override
  String get offersRequest => 'Request this offer';

  @override
  String offersRate(String rate) {
    return 'Financing rate $rate';
  }

  @override
  String offersFinanceNavTitle(String bank) {
    return '$bank finance offer';
  }

  @override
  String get ordFinAtBank => 'With the bank';

  @override
  String get ordFinAtBankSub => 'We\'ll notify you as soon as the bank replies';

  @override
  String get protDiffAllGlassTint => 'Heat tint on all glass';

  @override
  String offersOldPriceA11y(String price) {
    return 'Price before the offer $price SAR';
  }

  @override
  String get carInShowroom => 'In the showroom';

  @override
  String hmSalesCallbackCar(String car) {
    return 'A sales advisor will contact you to confirm availability and the final price of the $car.';
  }

  @override
  String get offersSentTrack => 'Track my requests';

  @override
  String get offersSentHome => 'Back to home';

  @override
  String get offersSentOffer => 'Offer';

  @override
  String get offersSubmitted =>
      'Your request was received — our team will contact you shortly.';

  @override
  String get offersSubmitFailed => 'Something went wrong — please try again.';

  @override
  String get offersVehicle => 'Vehicle';

  @override
  String get offersPackage => 'Package';

  @override
  String get offersYear => 'Manufacture year';

  @override
  String get offersMeter => 'Meter reading';

  @override
  String get offersVinOptional => 'VIN (optional)';

  @override
  String get offersIncome => 'Net monthly income';

  @override
  String get offersPeriod => 'Finance period';

  @override
  String get commonDone => 'Done';

  @override
  String get commonSubmit => 'Submit';

  @override
  String get formFullName => 'Full name';

  @override
  String get formFirstName => 'First name';

  @override
  String get formLastName => 'Last name';

  @override
  String get formEmailOptional => 'Email (optional)';

  @override
  String get formNoteOptional => 'Notes (optional)';

  @override
  String get formCheckFields => 'Please check the required fields.';

  @override
  String get finTitle => 'Finance your car';

  @override
  String get finSubtitle =>
      'Pick a bank, set your budget, and get an instant monthly-payment estimate.';

  @override
  String get finModeMonthly => 'Monthly';

  @override
  String get finModeModel => 'By model';

  @override
  String get finModeBudget => 'By budget';

  @override
  String get finMonthlyPayment => 'Monthly payment';

  @override
  String get finPeriodMonths => 'Period (months)';

  @override
  String get finFinalPayment => 'Final payment';

  @override
  String get finSar => 'SAR';

  @override
  String get finMo => 'mo';

  @override
  String get finMaxPrice => 'Max price';

  @override
  String get finRefine => 'Refine';

  @override
  String get finNoCars => 'No cars match these filters.';

  @override
  String finFromMonthly(String amount) {
    return 'From $amount / month';
  }

  @override
  String get finApply => 'Finance';

  @override
  String get finEstMonthly => 'Monthly payment';

  @override
  String get finEstAdvance => 'Down payment';

  @override
  String get finEstBalloon => 'Final payment';

  @override
  String get finEstTotal => 'Total payable';

  @override
  String get finEstFees => 'Admin fees (incl. VAT)';

  @override
  String get finBuyingAs => 'Buying as';

  @override
  String get finCommercialReg => 'Commercial register';

  @override
  String get finAdvanceOptional => 'Advance payment (optional)';

  @override
  String get finCashPrice => 'Cash price';

  @override
  String get finCalculate => 'Calculate finance';

  @override
  String get finCalcSub =>
      'Pick your car and compare every bank\'s monthly payment.';

  @override
  String get finBestOffer => 'Best offers for you';

  @override
  String get finDownPct => 'Down payment %';

  @override
  String get finBankDefault => 'Bank default';

  @override
  String get finPerMonth => 'per month';

  @override
  String get partsTitle => 'Genuine spare parts';

  @override
  String get partsSubtitle => 'Find parts compatible with your vehicle.';

  @override
  String get partsSearchHint => 'Search by name or part number';

  @override
  String partsResults(int count) {
    return '$count parts';
  }

  @override
  String get offerOnThisCar => 'Offer on this car';

  @override
  String offerEndsInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Ends in $days days',
      one: 'Ends in 1 day',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String get storeAllServices => 'All';

  @override
  String partsMyCarOnly(String car) {
    return 'Parts for $car only';
  }

  @override
  String get partsInStockOnly => 'In stock';

  @override
  String get partsEmpty => 'No parts found — try a different search.';

  @override
  String get partsSearchFailed =>
      'Couldn\'t load parts. Check your connection and try again.';

  @override
  String get partsClearFilters => 'Clear filters';

  @override
  String get partsAskAdvisor => 'Ask a parts advisor';

  @override
  String get partsAskAdvisorText =>
      'Hello, I\'m looking for a spare part I couldn\'t find in the app.';

  @override
  String partsAskAdvisorAbout(String topic) {
    return 'Hello, I\'m looking for a spare part I couldn\'t find in the app: $topic';
  }

  @override
  String get partsCouponCheckFailed =>
      'Couldn\'t check the code. Check your connection and try again.';

  @override
  String get partsSortPriceDesc => 'Price: high → low';

  @override
  String get partsSortPriceAsc => 'Price: low → high';

  @override
  String partsDiscountPct(int pct) {
    return '$pct% off';
  }

  @override
  String get partsSortNo => 'Part number';

  @override
  String get partsInStock => 'In stock';

  @override
  String get partsOutOfStock => 'On order';

  @override
  String get partsDetailHint =>
      'Genuine part with dealer warranty. Add it to your cart and pick it up at a Hassan Jameel branch.';

  @override
  String get protTitle => 'Protection & shading';

  @override
  String get protSubtitle => 'Pick your car to load the available packages.';

  @override
  String get protPickToStart => 'Pick your vehicle to start';

  @override
  String get protNoPackages => 'No packages available for this model yet.';

  @override
  String get protVehicleType => 'Vehicle type';

  @override
  String get protTierSilver => 'Silver';

  @override
  String get protTierGold => 'Gold';

  @override
  String get protTierPlatinum => 'Platinum';

  @override
  String get protTierDiamond => 'Diamond';

  @override
  String get protBookTitle => 'Book this package';

  @override
  String get protBranch => 'Branch';

  @override
  String get protPickDate => 'Pick a date';

  @override
  String get protNoHours =>
      'No available hours on this day — pick another date.';

  @override
  String get hoursLoadFailed => 'We couldn\'t load the times for this day.';

  @override
  String get hoursLoadFailedRetry => 'Couldn\'t load times · Try again';

  @override
  String get protBooked =>
      'Your booking was received — our service team will contact you to confirm.';

  @override
  String get protConfirmBooking => 'Confirm booking';

  @override
  String get acGoodMorning => 'Good morning';

  @override
  String get acGoodAfternoon => 'Good afternoon';

  @override
  String get acGoodEvening => 'Good evening';

  @override
  String get acGreetingSub => 'Your vehicles are ready for your next journey.';

  @override
  String get acCarInService => 'Your car is in service';

  @override
  String get acCarReady => 'Your car is ready for pickup';

  @override
  String get acStageReceived => 'Received';

  @override
  String get acStageInProgress => 'In progress';

  @override
  String get acStageQuality => 'Final check';

  @override
  String get acStageReady => 'Ready';

  @override
  String get acStagePayment => 'Awaiting payment';

  @override
  String get acAmountDue => 'Amount due';

  @override
  String get acSadad => 'Sadad no.';

  @override
  String get acUpcomingBooking => 'Upcoming service appointment';

  @override
  String get acCarDetails => 'Car details';

  @override
  String get acNoCarsTitle => 'Add your car and follow everything about it';

  @override
  String get acNoCarsSub =>
      'Maintenance, bookings, invoices and offers made for your car — all in one place.';

  @override
  String get acMyGarage => 'My garage';

  @override
  String get acAddCarShort => 'Add car';

  @override
  String get acAddCarTitle => 'Add your car';

  @override
  String get acAddCarSub =>
      'Own a car? Register it with its VIN. Looking for one? Browse the store.';

  @override
  String get acHaveCar => 'I have a car, register it';

  @override
  String get acNoCar => 'I don\'t have a car, browse cars';

  @override
  String get acAddCarCta => 'Add my car';

  @override
  String get acAddCarDone => 'Your car was added to your garage.';

  @override
  String get acVin => 'VIN (chassis number)';

  @override
  String get acVinHelp => '17 characters, on the registration card';

  @override
  String get acPlateOptional => 'Plate no. (optional)';

  @override
  String get acAliasOptional => 'Car name (optional)';

  @override
  String get acDuplicateVin => 'This VIN is already in your garage.';

  @override
  String get acInvalidVin => 'Complete the VIN: it must be 17 characters.';

  @override
  String get acUpdateMeter => 'Update odometer';

  @override
  String get acCurrentKm => 'Current reading';

  @override
  String get acInvalidReading => 'Please enter a valid reading.';

  @override
  String acLowerReading(String latest) {
    return 'The reading can\'t be lower than the last recorded one, $latest km.';
  }

  @override
  String acLastBranchReading(String km) {
    return 'Last documented reading: $km km';
  }

  @override
  String get acChipReady => 'Ready';

  @override
  String acNextShort(String km) {
    return 'Next service $km km';
  }

  @override
  String acNextPm(String next, String remaining) {
    return 'Next maintenance at $next km — about $remaining km to go';
  }

  @override
  String acPmOverdue(String next) {
    return 'Your $next km service is due';
  }

  @override
  String get acPmNeedsReading =>
      'Enter your odometer reading to find the right maintenance';

  @override
  String get acPmNoPlan =>
      'No maintenance plan is available for this model yet.';

  @override
  String acOdometerLine(String km, String source) {
    return 'Odometer: $km km ($source)';
  }

  @override
  String get acSourceBranch => 'branch documented';

  @override
  String get acSourceCustomer => 'your entry';

  @override
  String get acBuyCar => 'Buy a car';

  @override
  String get acMyOrders => 'My orders';

  @override
  String get acAllServices => 'All services';

  @override
  String get acJourneys => 'Your journeys';

  @override
  String get acJourneyService => 'Service';

  @override
  String get acJourneyBooking => 'Booking';

  @override
  String get acJourneyOrder => 'Order';

  @override
  String get acJourneyFinance => 'Finance request';

  @override
  String get acActionNeeded => 'Action needed';

  @override
  String get acOrderTracking => 'Order tracking';

  @override
  String get acNoTracking => 'No tracking updates yet.';

  @override
  String get acOffersForYou => 'Offers picked for you';

  @override
  String get acTabForYou => 'For you';

  @override
  String get acVinLabel => 'VIN';

  @override
  String get acPlate => 'Plate';

  @override
  String get acModelCode => 'Model code';

  @override
  String get acLastMaintenance => 'Last maintenance';

  @override
  String get acMeter => 'Odometer';

  @override
  String get mbTitle => 'Book a service';

  @override
  String get mbService => 'Service';

  @override
  String get mbPackage => 'Maintenance package';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifClear => 'Clear all';

  @override
  String get notifEmpty => 'No notifications yet.';

  @override
  String get notifLoadFailed =>
      'Couldn\'t load your notifications. Check your connection and try again.';

  @override
  String get newsTitle => 'News';

  @override
  String get newsSubtitle => 'Latest launches, events and announcements.';

  @override
  String get newsEmpty => 'No news yet.';

  @override
  String newsReadTime(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n min read',
      one: '1 min read',
    );
    return '$_temp0';
  }

  @override
  String get newsTextSize => 'Text size';

  @override
  String newsNext(String title) {
    return 'Next: $title';
  }

  @override
  String get newsLatest => 'Latest';

  @override
  String get contactTitle => 'Contact us';

  @override
  String get contactSubtitle =>
      'Pick a branch and send us a message — our team will reach out.';

  @override
  String get contactOpenMaps => 'Open in Google Maps';

  @override
  String get contactFormTitle => 'Send a message';

  @override
  String get contactSent =>
      'Your message was received — our team will contact you.';

  @override
  String get contactSubject => 'Subject';

  @override
  String get contactMessage => 'Your message';

  @override
  String get contactBranches => 'Our branches';

  @override
  String get finReqTitle => 'Finance requests';

  @override
  String get finReqEmpty => 'No finance requests yet.';

  @override
  String get finReqReason => 'Reason';

  @override
  String get finReqTimeline => 'Follow-up log';

  @override
  String get finStageReceived => 'Received';

  @override
  String get finStageContacting => 'Contacting you';

  @override
  String get finStageSentToBank => 'Sent to bank';

  @override
  String get finStageApproved => 'Approved';

  @override
  String get finStageRejected => 'Not approved';

  @override
  String get trackTitle => 'Service tracking';

  @override
  String get trackLive => 'Live';

  @override
  String get trackReconnecting => 'Reconnecting…';

  @override
  String get trackEmpty =>
      'No cars in the workshop right now — when your car is checked in, you\'ll follow it live here.';

  @override
  String get acAllServicesSub =>
      'Everything Hassan Jameel offers, one tap away.';

  @override
  String get offersForMyCar => 'For my car';

  @override
  String get offersAnotherCar => 'Another car';

  @override
  String mbStepOf(int step) {
    return 'Step $step of 3';
  }

  @override
  String get mbStep1Title => 'Choose the service';

  @override
  String get mbStep1Sub => 'What does your car need?';

  @override
  String get mbStep2Title => 'Vehicle details';

  @override
  String get mbStep2Sub => 'Book for one of your cars or another vehicle.';

  @override
  String get mbStep3Title => 'Slot & contact details';

  @override
  String get mbStep3Sub => 'Pick the day and time, and confirm your details.';

  @override
  String get mbForMyCar => 'One of my cars';

  @override
  String get mbForAnotherCar => 'Another vehicle';

  @override
  String get mbVinAuto => 'filled automatically';

  @override
  String get mbNext => 'Next';

  @override
  String get mbBack => 'Back';

  @override
  String get mbBadgeSecure => 'Secure booking';

  @override
  String get mbBadgeWarranty => '12-month warranty';

  @override
  String get mbBadgeFreeCancel => 'Free cancellation';

  @override
  String get calSun => 'Sun';

  @override
  String get calMon => 'Mon';

  @override
  String get calTue => 'Tue';

  @override
  String get calWed => 'Wed';

  @override
  String get calThu => 'Thu';

  @override
  String get calFri => 'Fri';

  @override
  String get calSat => 'Sat';

  @override
  String get calAvailable => 'Selected';

  @override
  String calSlotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots',
      one: '1 slot',
    );
    return '$_temp0';
  }

  @override
  String get calFull => 'Full';

  @override
  String get calHoliday => 'Holiday';

  @override
  String get calUnavailable => 'Unavailable';

  @override
  String get mbSubService => 'Sub-service';

  @override
  String get protBasePrice => 'Base price';

  @override
  String get protVat => 'VAT (15%)';

  @override
  String get protTotal => 'Total price';

  @override
  String get protReservePay => 'Reserve & pay securely';

  @override
  String get protMyCars => 'My cars';

  @override
  String get payMethodTitle => 'Payment method';

  @override
  String get payTinting => 'Tinting grade';

  @override
  String get payConfirm => 'Confirm & proceed to payment';

  @override
  String get paySuccess => 'Payment confirmed — your reservation is booked.';

  @override
  String get payFailed => 'Payment was not completed — you can try again.';

  @override
  String get payStartFailed =>
      'We couldn\'t start the payment, and nothing was charged. Please try again.';

  @override
  String get payOutOfStock =>
      'This package is not available at the branch right now, and nothing was charged. Please choose another package or try again later.';

  @override
  String get reserveNotOnline =>
      'This car is not available for online reservation right now. Please contact us or pick another car.';

  @override
  String get payPending =>
      'We received your payment and are confirming it. Please don\'t pay again — it will show as paid once it is confirmed.';

  @override
  String get paySadad => 'Pay via Sadad with this number:';

  @override
  String get payGatewayTitle => 'Secure payment';

  @override
  String get protVinLabel => 'Chassis number (VIN)';

  @override
  String get protVinHelper =>
      'Needed to create your order. You can find it on the registration card.';

  @override
  String get protVinError => 'Enter a valid 17-character VIN.';

  @override
  String get payMyfatoorahTag => 'Card / Apple Pay / STC Pay';

  @override
  String get payTabbyTag => 'Split in 4 — no interest';

  @override
  String get payTamaraTag => 'Split up to 12 — sharia-compliant';

  @override
  String get homeProtForCar => 'Protection packages for your car';

  @override
  String get offersForYourCar => 'For your car';

  @override
  String get offersPickTime => 'Pick a time';

  @override
  String get profileAccount => 'Profile & Account';

  @override
  String get profileVehiclesSub => 'Your garage and car details';

  @override
  String get profileOrdersSub => 'Track your orders and services';

  @override
  String get profileFinanceSub => 'Follow your finance applications';

  @override
  String get profileFavoritesSub => 'Your saved cars';

  @override
  String get profileNotifSub => 'Your notifications inbox';

  @override
  String get profileContactSub => 'Branches and support';

  @override
  String get profilePrefs => 'Preferences';

  @override
  String get profileDarkMode => 'Dark mode';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileOn => 'On';

  @override
  String get profileOff => 'Off';

  @override
  String get profilePersonal => 'Personal data';

  @override
  String get acActiveBadge => 'Active';

  @override
  String get svcProtectionSub => 'Premium window film and body protection.';

  @override
  String get svcFinanceSub => 'Flexible plans for your next upgrade.';

  @override
  String get svcOffersSub => 'Latest vehicle and maintenance offers.';

  @override
  String get svcStoreSub => 'Order your car online in simple steps.';

  @override
  String get svcModelsSub => 'Explore every model and trim.';

  @override
  String get svcFavoritesSub => 'Vehicles you liked, in one place.';

  @override
  String get svcFinReqSub => 'Track the status of your finance requests.';

  @override
  String get svcNewsSub => 'The latest Hassan Jameel news.';

  @override
  String get svcContactSub => 'Our branches and ways to reach us.';

  @override
  String get svcTrackingSub => 'Follow your car in the workshop, live.';

  @override
  String get protPopular => 'Popular';

  @override
  String get protSelectPackage => 'Select Package';

  @override
  String get offersClaim => 'Claim offer now';

  @override
  String get protChoose => 'Select';

  @override
  String get protWhyTitle => 'Why choose our services?';

  @override
  String get protWhyUv => 'UV Protection';

  @override
  String get protWhyUvSub => 'Shields against sun rays.';

  @override
  String get protWhyWater => 'Water Repellent';

  @override
  String get protWhyWaterSub => 'Hydrophobic nano technology.';

  @override
  String get protWhyInstall => 'Expert Installation';

  @override
  String get protWhyInstallSub => 'By certified technicians.';

  @override
  String get protWhyWarranty => 'Guaranteed Quality';

  @override
  String get protWhyWarrantySub => 'Warranty on all services.';

  @override
  String get protBookNow => 'Book appointment now';

  @override
  String get protSelectedCar => 'Selected car';

  @override
  String get protPlate => 'Plate number';

  @override
  String get protOtherModel => 'Choose another model';

  @override
  String get contactCallNow => 'Call now';

  @override
  String get partsSortRelevance => 'Best match';

  @override
  String get jdStatus => 'Status';

  @override
  String get jdReference => 'Reference';

  @override
  String get jdDate => 'Date';

  @override
  String get jdTotal => 'Total';

  @override
  String get jdPayNow => 'Pay now';

  @override
  String get jdDetailsTitle => 'Order details';

  @override
  String get pcTitle => 'Parts Cart';

  @override
  String get pcEmpty => 'Your cart is empty';

  @override
  String get pcSummary => 'Summary';

  @override
  String get pcCoupon => 'Coupon code';

  @override
  String get pcApply => 'Apply';

  @override
  String get pcCouponInvalid => 'Invalid code';

  @override
  String get pcSubtotal => 'Subtotal';

  @override
  String get pcDiscount => 'Discount';

  @override
  String get pcVat => 'VAT (15%)';

  @override
  String get pcTotal => 'Total';

  @override
  String get pcCheckout => 'Checkout';

  @override
  String get pcContinue => 'Continue shopping';

  @override
  String get pcRemove => 'Remove';

  @override
  String pcStockMax(int n) {
    return '$n available now';
  }

  @override
  String pcStockRestLater(int n, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$n available now · the rest in $_temp0';
  }

  @override
  String get pcAddToCart => 'Add to cart';

  @override
  String get pcInCart => 'In cart';

  @override
  String get pcQty => 'Quantity';

  @override
  String get pcCheckoutTitle => 'Checkout & Payment';

  @override
  String get pcPickup => 'Branch pickup';

  @override
  String get pcPickupMethod => 'Pickup method';

  @override
  String get pcChooseBranch => 'Choose branch';

  @override
  String get pcContact => 'Contact details';

  @override
  String get pcPayMethod => 'Payment method';

  @override
  String get pcOrder => 'Order';

  @override
  String get pcPayMyfatoorah => 'Card — MyFatoorah';

  @override
  String get pcPayTabby => 'Tabby — split in 4';

  @override
  String get pcPayTamara => 'Tamara — up to 12 installments';

  @override
  String get pcPaySadad => 'Sadad';

  @override
  String get pcSadadTitle => 'Sadad number';

  @override
  String get pcSadadHint => 'Pay via Sadad using this number.';

  @override
  String get pcSuccess => 'Your order was placed successfully!';

  @override
  String get pcOrderNo => 'Order no.';

  @override
  String get pcPayFailed => 'Payment was not completed. Please try again.';

  @override
  String get pcAdded => 'Added to cart';

  @override
  String get pcViewCart => 'View cart';

  @override
  String get ucTitle => 'Used cars';

  @override
  String get ucSubtitle =>
      'Cars listed by their owners, some inspected at Hassan Jameel for your peace of mind.';

  @override
  String get ucFilterAll => 'All';

  @override
  String get ucFilterInspected => 'Inspected';

  @override
  String get ucFilterUnder80k => 'Under 80k km';

  @override
  String get ucFilter2022 => '2022 & newer';

  @override
  String get ucFilterNoMatch => 'No cars match this filter.';

  @override
  String get ucSellCta => 'List your car';

  @override
  String get ucEmpty => 'No cars listed right now.';

  @override
  String get ucLoadFailed => 'We couldn\'t load the used cars.';

  @override
  String get ucDetailLoadFailed => 'We couldn\'t load this car\'s details.';

  @override
  String get ucCarNotFound =>
      'This car is no longer listed. It may have been sold.';

  @override
  String get ucInspected => 'Inspected by Hassan Jameel';

  @override
  String get ucPriceOnContact => 'Price on contact';

  @override
  String get ucKm => 'km';

  @override
  String get ucWhatsapp => 'Contact to buy via WhatsApp';

  @override
  String get ucCarInfo => 'Car information';

  @override
  String get ucInspectionTitle => 'Full car inspection';

  @override
  String get ucInspectionSub =>
      'A thorough check of every part of the car at Hassan Jameel.';

  @override
  String get ucSafety => 'Safety';

  @override
  String get ucComfort => 'Comfort';

  @override
  String get ucTech => 'Technology';

  @override
  String get ucExterior => 'Exterior';

  @override
  String get ucYear => 'Year';

  @override
  String get ucMileage => 'Mileage';

  @override
  String get ucFuel => 'Fuel';

  @override
  String get ucGearbox => 'Gearbox';

  @override
  String get ucDrive => 'Drive';

  @override
  String get ucCondition => 'Condition';

  @override
  String get ucSeats => 'Seats';

  @override
  String get ucDoors => 'Doors';

  @override
  String get ucExtColor => 'Exterior color';

  @override
  String get ucIntColor => 'Interior color';

  @override
  String get ucOrigin => 'Origin';

  @override
  String get ucLicenseDuration => 'License duration';

  @override
  String get ucNotes => 'Notes';

  @override
  String get ucAddTitle => 'List your used car';

  @override
  String get ucStepOwner => 'Owner';

  @override
  String get ucStepCar => 'Car';

  @override
  String get ucStepSpecs => 'Specifications';

  @override
  String get ucStepLicense => 'License & notes';

  @override
  String get ucStepPhotos => 'Photos';

  @override
  String get ucStepReview => 'Review';

  @override
  String get ucBrand => 'Brand';

  @override
  String get ucCarName => 'Car name';

  @override
  String get ucModelName => 'Model / trim';

  @override
  String get ucBodyType => 'Body type';

  @override
  String get ucPrice => 'Price (optional)';

  @override
  String get ucChassis => 'Chassis number (VIN)';

  @override
  String get ucLicenseNo => 'Plate / license number';

  @override
  String get ucLicenseExpiry => 'License expiry';

  @override
  String ucLicenseYearsUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'years',
      one: 'year',
    );
    return '$_temp0';
  }

  @override
  String get ucReqInspection => 'Request a Hassan Jameel inspection';

  @override
  String get ucAddPhotos => 'Add car photos';

  @override
  String get ucSubmit => 'Submit';

  @override
  String get ucSubmitted =>
      'Request received! We will review the details and contact you on approval.';

  @override
  String ucRefNo(String ref) {
    return 'Request no. $ref';
  }

  @override
  String get ucInspOk => 'Sound';

  @override
  String ucInspIssues(int count) {
    return '$count notes';
  }

  @override
  String get ucInspectedAt => 'Inspected at Hassan Jameel';

  @override
  String get ucInspectedShort => 'Inspected';

  @override
  String get ucDetailTitle => 'Car details';

  @override
  String get ucContactNote =>
      'The seller replies to you directly. We suggest viewing the car at a Hassan Jameel branch.';

  @override
  String get ucFeatures => 'Features';

  @override
  String get ucSellerNotes => 'Seller notes:';

  @override
  String ucStepOf(int step, int total, String name) {
    return 'Step $step of $total · $name';
  }

  @override
  String get ucIntroOwner =>
      'We review your details and contact you before your car is published.';

  @override
  String get ucMileageKm => 'Mileage (km)';

  @override
  String get ucPriceHint => 'Leave it empty to show “Price on contact”.';

  @override
  String get ucNotesOptional => 'Notes (optional)';

  @override
  String get ucReqInspectionSub =>
      'Your car gets an “Inspected” badge after the inspection';

  @override
  String get ucIntroPhotos =>
      'Add clear photos from every side. Good photos attract buyers faster.';

  @override
  String ucPhotosAdded(int count) {
    return '$count photos added';
  }

  @override
  String get ucIntroReview =>
      'Review the details before sending. You can go back to any step with “Back”.';

  @override
  String get ucInspectionRow => 'Hassan Jameel inspection';

  @override
  String get ucRequested => 'Requested';

  @override
  String get ucNotRequested => 'Not requested';

  @override
  String get ucConsent =>
      'By sending, you agree that Hassan Jameel reviews your car details before publishing.';

  @override
  String get ucSentTitle => 'Request received';

  @override
  String ucSentBody(String car) {
    return 'We will review the details of $car and contact you on your mobile once approved.';
  }

  @override
  String get ucSentBodyGeneric =>
      'We will review your car details and contact you on your mobile once approved.';

  @override
  String get ucPickDate => 'Pick a date';

  @override
  String get ucRemovePhoto => 'Remove photo';

  @override
  String get favFrom => 'From';

  @override
  String get favAvailableNow => 'Available now';

  @override
  String get trkHubTitle => 'Order tracking';

  @override
  String get trkAll => 'All';

  @override
  String get trkKindMaintenance => 'Maintenance';

  @override
  String get trkKindProtection => 'Protection & shading';

  @override
  String get trkKindOrders => 'My orders';

  @override
  String get trkHubEmpty => 'Nothing to track yet.';

  @override
  String get trkStageBooked => 'Booked';

  @override
  String get trkStageReceived => 'Received';

  @override
  String get trkStageAgreement => 'Agreement';

  @override
  String get trkStageInProgress => 'In progress';

  @override
  String get trkStageQuality => 'Quality check';

  @override
  String get trkStageReady => 'Ready';

  @override
  String get trkStageDelivered => 'Delivered';

  @override
  String get trkAgreementTitle => 'Your approval is needed';

  @override
  String get trkAgreementBody =>
      'Review and sign the repair agreement so the workshop can start.';

  @override
  String get trkAgreementCta => 'Review agreement';

  @override
  String get trkEta => 'Expected ready';

  @override
  String get trkCanceled => 'Canceled';

  @override
  String get trkRateTitle => 'How did we do?';

  @override
  String get trkRateBody =>
      'Your car is delivered. Rate the service — it takes a minute.';

  @override
  String get trkRateCta => 'Rate the service';

  @override
  String get evalTitle => 'Rate your visit';

  @override
  String get evalNote => 'Would you like to add a note? (optional)';

  @override
  String get evalNoteHint => 'e.g. The advisor was very helpful';

  @override
  String get evalTellUs => 'Tell us more';

  @override
  String get evalSubmit => 'Send rating';

  @override
  String get evalMissingAnswers => 'Please answer all required questions.';

  @override
  String get evalThanksTitle => 'Thank you!';

  @override
  String get evalThanksBody =>
      'Your evaluation has been recorded. We value your feedback.';

  @override
  String get evalUnavailable => 'Evaluation unavailable';

  @override
  String get evalUnavailableBody => 'This evaluation link is no longer valid.';

  @override
  String get mbuyType => 'Purchase type';

  @override
  String get mbuyOnline => 'Online';

  @override
  String get mbuyOrder => 'Purchase order';

  @override
  String get mbuyFastReserve => 'Quick purchase';

  @override
  String get mbuyCash => 'Cash';

  @override
  String get mbuyDelivery => 'Delivery method';

  @override
  String get mbuyBranch => 'Branch pickup';

  @override
  String get mbuyAddress => 'Deliver to address';

  @override
  String get mbuyAddressHint => 'Write the delivery address';

  @override
  String get mbuySwipe => 'Swipe to complete';

  @override
  String get mbuySelect => 'Select...';

  @override
  String get onboardingHello => 'Hello';

  @override
  String get modelsAvailableTrims => 'Available trims';

  @override
  String get modelsChooseTrim => 'Choose trim';

  @override
  String get modelsChosen => 'Selected';

  @override
  String get modelsDiffsOnly => 'Show differences only';

  @override
  String get modelsCompareHint => 'Pick two trims to compare side by side';

  @override
  String get modelsColorsTitle => 'Available colors';

  @override
  String get modelsSpecsFor => 'Trim specifications';

  @override
  String get pfTitle => 'My account';

  @override
  String get pfMyData => 'My data';

  @override
  String get pfMyCars => 'My cars';

  @override
  String get pfMyOrders => 'My orders';

  @override
  String get pfMyBookings => 'My bookings';

  @override
  String get pfFinanceRequests => 'Finance requests';

  @override
  String get pfFavorites => 'Favorites';

  @override
  String get pfNotifications => 'Notifications';

  @override
  String get pfContactData => 'Contact details';

  @override
  String get pfPassword => 'Password';

  @override
  String get pfDeleteAccount => 'Delete account';

  @override
  String get pfSave => 'Save changes';

  @override
  String get pfSaved => 'Saved successfully';

  @override
  String get pfSaveFailed => 'Some data could not be saved';

  @override
  String get pfNameAr => 'Name (Arabic)';

  @override
  String get pfNameEn => 'Name (English)';

  @override
  String get pfFirstName => 'First name';

  @override
  String get pfMiddleName => 'Middle name';

  @override
  String get pfLastName => 'Last name';

  @override
  String get pfGender => 'Gender';

  @override
  String get pfCountry => 'Country';

  @override
  String get pfCity => 'City';

  @override
  String get pfAddress => 'Address';

  @override
  String get pfIdentity => 'Identity number';

  @override
  String get pfCr => 'Commercial registration';

  @override
  String get pfAccountType => 'Account type';

  @override
  String get pfPhone => 'Phone number';

  @override
  String get pfEmail => 'Email';

  @override
  String get pfPhoneExists =>
      'This mobile number is already used by another account';

  @override
  String get pfEmailExists => 'Email already in use';

  @override
  String get pfIdentityExists => 'Identity number already in use';

  @override
  String get pfOldPassword => 'Current password';

  @override
  String get pfNewPassword => 'New password';

  @override
  String get pfConfirmPassword => 'Confirm password';

  @override
  String get pfPasswordMismatch => 'Passwords do not match';

  @override
  String get pfPasswordShort => 'At least 6 characters';

  @override
  String get pfWrongOldPassword => 'Current password is incorrect';

  @override
  String get pfChangePassword => 'Change password';

  @override
  String get pfDeleteWarning =>
      'Your account will be deactivated and your data hidden from the app. This cannot be undone from the app.';

  @override
  String get pfDeleteConfirmHint => 'Type \"DELETE\" to confirm';

  @override
  String get pfDeleteWord => 'DELETE';

  @override
  String get pfSignedInAs => 'Signed in as';

  @override
  String get pfChangePhoto => 'Change photo';

  @override
  String get pfViewPhoto => 'View photo';

  @override
  String get pfPhotoUpdated => 'Photo updated';

  @override
  String get pfPhotoFailed => 'Couldn\'t update the photo — try again.';

  @override
  String get pfGuest => 'Guest';

  @override
  String get pfSignIn => 'Sign in';

  @override
  String get pfNoNotifications => 'No notifications yet';

  @override
  String get pfNoFavorites => 'No favorites yet';

  @override
  String get cmpTitle => 'Complaints';

  @override
  String get cmpSubmit => 'Submit a complaint';

  @override
  String get cmpSubmitSub =>
      'Tell us what happened and our team will follow up step by step';

  @override
  String get cmpTrack => 'Track complaints';

  @override
  String get cmpTrackSub =>
      'Follow your complaints and our team\'s replies step by step';

  @override
  String get cmpType => 'Complaint type';

  @override
  String get cmpTypeSales => 'Sales';

  @override
  String get cmpTypeParts => 'Spare parts';

  @override
  String get cmpTypeMaintenance => 'Maintenance';

  @override
  String get cmpTypeOther => 'Other';

  @override
  String get cmpName => 'Name';

  @override
  String get cmpPhone => 'Phone';

  @override
  String get cmpEmail => 'Email (optional)';

  @override
  String get cmpSubject => 'Subject (optional)';

  @override
  String get cmpBody => 'Complaint details';

  @override
  String get cmpBodyHint => 'Tell us exactly what happened…';

  @override
  String get cmpAttach => 'Attached photos (optional)';

  @override
  String get cmpAttachHint => 'Up to 6 photos (max 4 MB each)';

  @override
  String get cmpConsent =>
      'I agree to the privacy policy and processing of my personal data';

  @override
  String get cmpSend => 'Submit complaint';

  @override
  String get cmpSent => 'Your complaint was received';

  @override
  String get cmpRef => 'Complaint number';

  @override
  String get cmpStageReceived => 'Complaint received';

  @override
  String get cmpStageUpdated => 'Update / reply';

  @override
  String get cmpStageSolved => 'Solved';

  @override
  String get cmpStatusNew => 'Received';

  @override
  String get cmpStatusUpdated => 'New reply';

  @override
  String get cmpStatusSolved => 'Solved';

  @override
  String get cmpConversation => 'Conversation';

  @override
  String get cmpYou => 'You';

  @override
  String get cmpStaff => 'Customer care team';

  @override
  String get cmpReplyHint => 'Write your reply…';

  @override
  String get cmpReplySend => 'Send reply';

  @override
  String get cmpEmpty => 'No complaints yet';

  @override
  String get cmpBodyText => 'Complaint text';

  @override
  String get finReqSub => 'Own your car with financing offers you can\'t miss';

  @override
  String get finAbsher => 'Autofill from Absher';

  @override
  String get finAbsherOtp => 'Verification code';

  @override
  String get finAbsherId => 'Identity number';

  @override
  String get finAbsherMobile => 'Mobile number';

  @override
  String get finAbsherBirth => 'Date of birth (month and year)';

  @override
  String get finAbsherSend => 'Send the verification code';

  @override
  String get finAbsherConfirm => 'Confirm';

  @override
  String get finAbsherFilled => 'Details filled from Absher';

  @override
  String get finDocs => 'Required documents';

  @override
  String get finDocsHint =>
      'Optional for now — attach them to speed up your request, or our team will collect them';

  @override
  String get finWorkSector => 'Employer type';

  @override
  String get finGov => 'Governmental';

  @override
  String get finPrivate => 'Private sector';

  @override
  String get finIdDoc => 'National ID';

  @override
  String get finLicenseDoc => 'Driving license';

  @override
  String get finSalaryDoc => 'Salary letter';

  @override
  String get finInsuranceDoc => 'GOSI printout';

  @override
  String get finStatementDoc => 'Bank statement';

  @override
  String get finUpload => 'Upload';

  @override
  String get finUploaded => 'Attached';

  @override
  String get finPickFile => 'Choose a file (image or PDF)';

  @override
  String get finFileTooBig => 'Max 4 MB';

  @override
  String get docTakePhoto => 'Take a photo';

  @override
  String get docFromPhotos => 'Choose from photos';

  @override
  String get docFromFiles => 'File (PDF or image)';

  @override
  String get docTooBigTakePhoto =>
      'The file is over 4 MB. Take a photo of the document or pick it from your photos and it will be resized automatically.';

  @override
  String get docPickFailed =>
      'Couldn\'t open the camera or photos. Check the permissions in Settings.';

  @override
  String get finIncome => 'Net monthly income';

  @override
  String get finFirstPayOptional => 'Down payment (optional)';

  @override
  String get finLastPay => 'Final payment';

  @override
  String get finMonthly => 'Monthly installment';

  @override
  String get finFinalPrice => 'Final price';

  @override
  String get finPeriodTitle => 'Finance period';

  @override
  String get finMonths => 'months';

  @override
  String get finNotes => 'Notes';

  @override
  String get finFullName => 'Full name';

  @override
  String get finSendReq => 'Send request';

  @override
  String get finReqSent => 'Your request was received';

  @override
  String get finReqRef => 'Request number';

  @override
  String get finTrackCta => 'Track request';

  @override
  String get finBankRate => 'Financing entity';

  @override
  String get finIncomeRequired => 'Enter your net income';

  @override
  String get trkKindFinance => 'Finance';

  @override
  String get acJobCard => 'Job card';

  @override
  String get acTabMyCars => 'My cars';

  @override
  String get acStoreToyota => 'Toyota Store';

  @override
  String get acStoreLexus => 'Lexus Store';

  @override
  String get acKm => 'km';

  @override
  String get acQuickTitle => 'Quick services';

  @override
  String get cpnExclusive => 'Exclusive offer';

  @override
  String get cpnCopied => 'Code copied';

  @override
  String get cpnRemove => 'Remove';

  @override
  String get cpnCouponDiscount => 'Coupon discount';

  @override
  String get svcPartsSub => 'Genuine parts for your car — branch pickup';

  @override
  String get mhTitle => 'Maintenance services';

  @override
  String get mhHeroBadge => 'Maintenance Center';

  @override
  String get mhHeroTitle => 'Book your maintenance';

  @override
  String get mhHeroAccent => 'in 10 seconds';

  @override
  String get mhHeroSub =>
      'Certified maintenance center with 60+ years of experience. Original parts and factory-certified technicians.';

  @override
  String get mhBadgeCertified => 'Officially certified';

  @override
  String get mhBadgeSaso => 'SASO certified';

  @override
  String get mhReserveNow => 'Reserve now';

  @override
  String get mhPeriodic => 'Periodic schedule';

  @override
  String get mhYears => 'Years of experience';

  @override
  String get mhCars => 'Cars served';

  @override
  String get mhSatisfaction => 'Satisfaction';

  @override
  String get mhBranches => 'Branches';

  @override
  String get mhJourney => 'Your maintenance journey';

  @override
  String get mhJourneySub => 'Four simple steps from booking to handover.';

  @override
  String get mhStep1 => 'Book appointment';

  @override
  String get mhStep1Sub => 'Choose the service and time that suits you';

  @override
  String get mhStep2 => 'Car inspection';

  @override
  String get mhStep2Sub => 'Our experts perform a precise comprehensive check';

  @override
  String get mhStep3 => 'Execution';

  @override
  String get mhStep3Sub =>
      'Maintenance completed with the highest quality standards';

  @override
  String get mhStep4 => 'Delivery';

  @override
  String get mhStep4Sub => 'Receive your car ready and in best condition';

  @override
  String get mhOffers => 'Maintenance offers';

  @override
  String get mhWhyTitle => 'Why choose Hassan Jameel?';

  @override
  String get mhWhySub => 'Numbers and facts that speak for themselves.';

  @override
  String get mhFeatures => 'Features';

  @override
  String get mhUs => 'Us';

  @override
  String get mhOthers => 'Others';

  @override
  String get mhRowParts => '100% original parts';

  @override
  String get mhRowDiag => 'Factory-certified diagnostics';

  @override
  String get mhRowTeam => 'Specialized team';

  @override
  String get mhRowReport => 'Digital technical report with photos';

  @override
  String get mhRowTech => 'Factory-certified technicians';

  @override
  String get mhFeedback => 'Guest feedback';

  @override
  String get mhVerified => 'Verified';

  @override
  String get mhPeriodicTitle => 'Periodic maintenance schedule';

  @override
  String get mhPeriodicSub => 'Pick a mileage to see its scheduled tasks.';

  @override
  String get mhPeriodicEmpty => 'No periodic data available.';

  @override
  String get mhImportant => 'Important';

  @override
  String get mhReady => 'Ready to book?';

  @override
  String get mhReadySub =>
      'Reserve your slot in seconds and drive away with confidence.';

  @override
  String get mhBookService => 'Book a service';

  @override
  String get mhWhatsApp => 'Talk on WhatsApp';

  @override
  String get alNickname => 'Nickname';

  @override
  String get alRename => 'Rename';

  @override
  String get alSaved => 'Name saved';

  @override
  String get contactPopTitle => 'Customer service';

  @override
  String get contactPopOnline => 'Online now';

  @override
  String get contactPopWhatsApp => 'WhatsApp chat';

  @override
  String get contactPopCall => 'Call us';

  @override
  String get osOrderDetails => 'Order details';

  @override
  String get osInclVat => 'Including value added tax';

  @override
  String get osExteriorColor => 'Exterior color';

  @override
  String get osInnerColor => 'Inner color';

  @override
  String get osTotal => 'Total';

  @override
  String get osAmountRequired => 'Amount required to be paid';

  @override
  String get osHowYouPay => 'How you pay';

  @override
  String get osPayHint =>
      'The down payment is paid by Visa or Mada; the remaining amount via SADAD.';

  @override
  String get formPayConfirm => 'Pay & confirm';

  @override
  String get reserveWillPay => 'You will pay now';

  @override
  String get linkTerms => 'terms & conditions';

  @override
  String get linkPrivacy => 'privacy policy';

  @override
  String get termsPrefix => 'I have read the ';

  @override
  String get termsJoin => ' and ';

  @override
  String get termsSuffix => ' and agree to them.';

  @override
  String get finReqLearnTitle => 'Finance requirements & documents';

  @override
  String get finReqLearnMore => 'Learn more';

  @override
  String get finReqDialogReqs => 'Finance requirements';

  @override
  String get finReqDialogDocs => 'Required documents';

  @override
  String get finReqSaudi => 'Saudi';

  @override
  String get finReqResident => 'Resident';

  @override
  String get finReqAge => 'Applicant aged 21 or over';

  @override
  String get finReqWorkDuration => 'At least 95 days in your current job';

  @override
  String get finReqSalarySaudi => 'Salary from SAR 3,000';

  @override
  String get finReqSalaryResident => 'Salary from SAR 5,000';

  @override
  String get finReqDoc1 => 'Valid national ID';

  @override
  String get finReqDoc2 => 'Valid driving license';

  @override
  String get finReqDoc3 => 'GOSI print, no older than 10 days';

  @override
  String get finReqDoc4 =>
      'Salary certificate attested by the Chamber of Commerce, no older than 2 months';

  @override
  String get finReqDoc5 => 'Bank statement for the last 3 months';

  @override
  String get cpcTitle => 'Complete your purchase';

  @override
  String get cpcDepositBanner =>
      'Your deposit is received and your car is reserved. Continue the purchase steps below.';

  @override
  String get cpcYourCar => 'Your car';

  @override
  String get cpcStepProtection => 'Protection & Shading';

  @override
  String get cpcStepContract => 'Contract & signature';

  @override
  String get cpcStepDelivery => 'Delivery scheduling';

  @override
  String get cpcStepPayment => 'Remaining payment';

  @override
  String get cpcProtectionHint =>
      'We fit it before delivery; its price is added to the remaining amount.';

  @override
  String get cpcNoPackages =>
      'No protection packages are available for this vehicle. You can continue without adding any.';

  @override
  String get cpcNoneSelected => 'None selected';

  @override
  String cpcSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get cpcByChoice => 'By selection';

  @override
  String get cpcConfirmSelection => 'Confirm selection';

  @override
  String get cpcContinueWithout => 'Continue without adding';

  @override
  String get cpcLockedStep =>
      'This step is coming soon in the app — our team will contact you to complete it.';

  @override
  String get cpcNotFound =>
      'We couldn\'t find the car reservation for this link.';

  @override
  String get cpcResumeBanner => 'Continue your car purchase';

  @override
  String get cpcSelectionDone =>
      'Your selection is noted — the next steps will be completed with our team.';

  @override
  String get cpcCompletePurchase => 'Complete purchase';

  @override
  String get cpcBack => 'Back';

  @override
  String get cpcSignInFirst =>
      'Sign in to follow the steps of your car purchase.';

  @override
  String get cpcContractTitle => 'Sales contract';

  @override
  String get cpcAddons => 'Add-ons:';

  @override
  String get cpcContractPreparing =>
      'Creating your sales order and preparing the contract, please don\'t close this screen…';

  @override
  String get cpcContractFailed => 'Could not create the sales order.';

  @override
  String get cpcContractReady => 'Your sales contract is ready.';

  @override
  String get cpcViewContract => 'Read the contract (PDF)';

  @override
  String get cpcAgreeContract =>
      'I agree to the terms & conditions of the sales contract.';

  @override
  String get cpcAgreeFirst => 'Please agree to the terms first.';

  @override
  String get cpcNoIdentity => 'Your account has no valid identity number.';

  @override
  String get cpcSignAbsher => 'Sign with Absher';

  @override
  String get cpcSignOtpHint =>
      'We sent a verification code to the phone registered in Absher';

  @override
  String get cpcSignConfirm => 'Sign the contract';

  @override
  String get cpcSignResend => 'Resend code';

  @override
  String get cpcSignSendFailed =>
      'Couldn\'t send the verification code, try again.';

  @override
  String get cpcSignInvalidOtp => 'Invalid verification code.';

  @override
  String get cpcTestModeSign => 'Test mode: signing without Absher.';

  @override
  String get cpcSignTest => 'Sign contract (test)';

  @override
  String get cpcAlreadySigned => 'The contract is signed.';

  @override
  String get cpcContinue => 'Continue';

  @override
  String get cpcDeliveryHint => 'Choose a date and time to receive your car.';

  @override
  String get cpcDeliveryLoading => 'Loading delivery scheduling…';

  @override
  String get cpcDeliveryNotReady =>
      'Delivery scheduling will open once your order is confirmed. You can continue to payment now and schedule delivery later.';

  @override
  String get cpcDeliveryDate => 'Date';

  @override
  String get cpcDeliveryTimes => 'Time';

  @override
  String get cpcDeliveryNoSlots =>
      'No available times on this day. Try another date.';

  @override
  String get cpcDeliveryBooked => 'Delivery slot booked';

  @override
  String get cpcDeliveryBookFailed => 'Couldn\'t book the slot, try again.';

  @override
  String get cpcDeliveryConfirm => 'Confirm slot';

  @override
  String get cpcDeliveryLater => 'Schedule later';

  @override
  String get cpcContinuePayment => 'Continue to payment';

  @override
  String get cpcPayTitle => 'Pay the remaining amount';

  @override
  String get cpcPayCar => 'Car price (incl. VAT)';

  @override
  String get cpcPayAddons => 'Add-ons (protection & shading)';

  @override
  String get cpcPayDeposit => 'Deposit paid';

  @override
  String get cpcPayRemaining => 'Remaining amount';

  @override
  String get cpcPayProceed => 'Proceed to payment';

  @override
  String get cpcSadadOpenBank =>
      'Open your bank app → SADAD and enter the number to pay.';

  @override
  String get cpcPayDone => 'Your car purchase is complete';

  @override
  String get cpcPayProcessing => 'Payment is being processed';

  @override
  String get cpcPayThanks =>
      'Thank you for choosing Hassan Jameel. Your delivery details will follow shortly.';

  @override
  String get cpcPayConfirming => 'Confirming your payment…';

  @override
  String get cpcTestModePay =>
      'Test mode: payment is marked complete without going to the gateway.';

  @override
  String get cpcPayTest => 'Complete purchase (test)';

  @override
  String get cpcTestPaid => 'Purchase completed (test mode)';

  @override
  String get cpcTestPaidHint =>
      'All steps passed successfully without a real charge.';

  @override
  String get offersFinancingBy => 'Financing by';

  @override
  String get offersRateLabel => 'Finance rate';

  @override
  String get offersDefaultMonths => 'months, default term';

  @override
  String get offersMaxMonths => 'months, maximum';

  @override
  String get pfDeleteNote =>
      'Warning: this will permanently delete your account and hide all your data — it cannot be undone from the app.';

  @override
  String get pfDeleteDialogTitle => 'Delete account?';

  @override
  String get pfDeleteDialogBody =>
      'Are you sure you want to delete your account? Your data will be hidden from the app and this cannot be undone.';

  @override
  String get pfCancel => 'Cancel';

  @override
  String get osGrade => 'Grade';

  @override
  String get osModelYear => 'Model year';

  @override
  String get osVehicleSpecs => 'Vehicle specifications';

  @override
  String get secFingerprint => 'Fingerprint';

  @override
  String get secDevicePasscode => 'device passcode';

  @override
  String get secLockTitle => 'App locked';

  @override
  String get secUnlockReason => 'Unlock Hassan Jameel';

  @override
  String secUnlockWith(String method) {
    return 'Unlock with $method';
  }

  @override
  String get secEnableReason => 'Confirm it\'s you to turn on the lock';

  @override
  String secPromptTitle(String method) {
    return 'Use $method next time';
  }

  @override
  String get secPromptBody =>
      'Open the app with a glance or a touch instead of a code. Your data stays on this phone.';

  @override
  String secPromptEnable(String method) {
    return 'Use $method';
  }

  @override
  String get secPromptLater => 'Not now';

  @override
  String get pushPrimerTitle => 'Know the moment your car is ready';

  @override
  String get pushPrimerBody =>
      'Service reminders, your car\'s workshop stage and invoices. Offers only if you turn them on.';

  @override
  String get pushPrimerAllow => 'Turn on notifications';

  @override
  String get wdNextService => 'Next service';

  @override
  String get wdKmLeft => 'km left';

  @override
  String get wdOverdue => 'Service overdue';

  @override
  String get wdNeedsReading => 'Update your odometer';

  @override
  String get wdInWorkshop => 'Your car is in the workshop';

  @override
  String get wdReadyToPay => 'Invoice ready to pay';

  @override
  String get woReadyForPickup => 'The car is ready for pickup';

  @override
  String get woPayAtPickup =>
      'Pay now and pick it up straight away, or pay at pickup.';

  @override
  String get wdBookService => 'Book service';

  @override
  String get wdSignIn => 'Sign in to see your car';

  @override
  String get wdNoCar => 'Add your car';

  @override
  String get wdUpcomingBooking => 'Your next visit';

  @override
  String get wdStageReceived => 'Received';

  @override
  String get wdStageInProgress => 'In progress';

  @override
  String get wdStageQualityCheck => 'Final check';

  @override
  String get wdStageReady => 'Ready for pickup';

  @override
  String get wdStagePayment => 'Awaiting payment';

  @override
  String get stAccount => 'Account';

  @override
  String get stAccountDetails => 'My details and cars';

  @override
  String get stSecurity => 'Security and privacy';

  @override
  String get stSecurityFooter =>
      'When on, the app asks for you whenever you come back after the set time.';

  @override
  String stLockWith(String method) {
    return 'Lock with $method';
  }

  @override
  String get stLockUnavailable => 'App lock (not available on this phone)';

  @override
  String get stLockAfter => 'Require unlock';

  @override
  String get stLockImmediately => 'Immediately';

  @override
  String stLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'After $count minutes',
      one: 'After 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get stPrivacyShield => 'Hide content in the app switcher';

  @override
  String get stNotifications => 'Notifications';

  @override
  String get stNotifFooter => 'Safety and recall notices always reach you.';

  @override
  String get stNotifSystemOff => 'Notifications are off on this phone';

  @override
  String get stTurnOn => 'Turn on';

  @override
  String get stNotifService => 'Service and my car';

  @override
  String get stNotifPayments => 'Approvals and payments';

  @override
  String get stNotifOrders => 'Orders and finance';

  @override
  String get stNotifMarketing => 'Offers and news';

  @override
  String get stLiveActivity => 'Live tracking on the Lock Screen';

  @override
  String get stLiveProgress => 'Follow my car in notifications';

  @override
  String get stAppearance => 'Appearance and language';

  @override
  String get stTheme => 'Appearance';

  @override
  String get stThemeSystem => 'Automatic';

  @override
  String get stThemeLight => 'Light';

  @override
  String get stThemeDark => 'Dark';

  @override
  String get stLangSystem => 'Auto';

  @override
  String get stLanguage => 'Language';

  @override
  String get stFeedback => 'Touch';

  @override
  String get stHaptics => 'Haptic feedback';

  @override
  String get stHapticsFooter =>
      'A short tap confirms adding to cart, paying and booking.';

  @override
  String get stWidgets => 'Widgets';

  @override
  String get stAddWidget => 'Add your car widget';

  @override
  String get stWidgetIntro =>
      'The widget shows your car, the next service and your car\'s workshop stage without opening the app.';

  @override
  String get stWidgetIos1 =>
      'Touch and hold an empty area of your Home Screen until the apps jiggle.';

  @override
  String get stWidgetIos2 => 'Tap Edit, then Add Widget.';

  @override
  String get stWidgetIos3 => 'Search for Hassan Jameel and pick a size.';

  @override
  String get stWidgetIos4 =>
      'You can add it to the Lock Screen too, and it shows up in CarPlay automatically.';

  @override
  String get stWidgetAndroid1 =>
      'Touch and hold an empty area of your Home screen.';

  @override
  String get stWidgetAndroid2 => 'Tap Widgets, then Hassan Jameel.';

  @override
  String get stWidgetAndroid3 => 'Drag the widget where you want it.';

  @override
  String get stPrivacy => 'Privacy and data';

  @override
  String get stPrivacyPolicy => 'Privacy policy';

  @override
  String get stClearCache => 'Clear temporary data';

  @override
  String get stCacheCleared => 'Temporary data cleared';

  @override
  String get stDeleteAccount => 'Delete account';

  @override
  String get stAbout => 'About';

  @override
  String get stRateApp => 'Rate the app';

  @override
  String get stContactUs => 'Contact us';

  @override
  String get stTerms => 'Terms and conditions';

  @override
  String get stOpenSourceLicenses => 'Open-source licenses';

  @override
  String get stVersion => 'Version';

  @override
  String get stSignOutConfirm => 'Sign out of this phone?';

  @override
  String get storeTitle => 'Store';

  @override
  String get navHome => 'Home';

  @override
  String get navOnlineCars => 'Online cars';

  @override
  String get navSectionStore => 'Store sections';

  @override
  String get navSectionAccount => 'Account';

  @override
  String get navTools => 'Tools';

  @override
  String get navSearchApp => 'Search the app';

  @override
  String get navSections => 'Sections';

  @override
  String get navCtxNotifKinds => 'Notification types';

  @override
  String get navCtxOrdersFilter => 'Filter orders';

  @override
  String get navCollapseSidebar => 'Collapse sidebar';

  @override
  String get navExpandSidebar => 'Expand sidebar';

  @override
  String get storeSub => 'Cars, maintenance, protection and parts';

  @override
  String get storeSvcCars => 'Cars';

  @override
  String get storeSvcProtection => 'Protection';

  @override
  String get storeSvcMaintenance => 'Service';

  @override
  String get storeSvcUsed => 'Used';

  @override
  String get storeSvcFinance => 'Finance';

  @override
  String get storeSvcParts => 'Parts';

  @override
  String get partsCategories => 'Categories';

  @override
  String get pfMyCarsOrders => 'My cars & orders';

  @override
  String get pfHelp => 'Help';

  @override
  String get modelRequestQuote => 'Request a quote';

  @override
  String acPmTitle(String km) {
    return '$km km service';
  }

  @override
  String acPmLeft(String km) {
    return '$km km left';
  }

  @override
  String acLastVisit(String date) {
    return 'Last visit $date';
  }

  @override
  String get pfEdit => 'Edit';

  @override
  String get trkTabActive => 'Active';

  @override
  String get trkTabDone => 'Completed';

  @override
  String trkFinanceTitle(String bank) {
    return 'Finance request · $bank';
  }

  @override
  String get acAddCarQuick => 'Add a car in seconds';

  @override
  String get acAddCarCardSub =>
      'Photograph the registration card or enter the VIN, and we fetch the details and service history automatically.';

  @override
  String get acAddCarCardCta => 'Scan registration';

  @override
  String get mbChange => 'Change';

  @override
  String get mbSlotTaken =>
      'This time was just booked. Please pick another time.';

  @override
  String get bookingHourNotAllowed =>
      'That time isn\'t available for this service. Pick an earlier time or another day.';

  @override
  String mbStepOfTotal(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get mbTime => 'Time';

  @override
  String get finAbsherSub => 'Name, ID number and mobile';

  @override
  String finReqNo(String id) {
    return 'Request no. $id';
  }

  @override
  String get notifToday => 'Today';

  @override
  String get notifThisWeek => 'This week';

  @override
  String get notifEarlier => 'Earlier';

  @override
  String get stNavStyle => 'Navigation bar';

  @override
  String get stGlass => 'Liquid glass';

  @override
  String get stClassic => 'Classic';

  @override
  String get stGlassHint =>
      'Liquid glass is the default; it switches to classic automatically when Increase Contrast is on.';

  @override
  String get storeSearchHint => 'Search for a car, part or package';

  @override
  String get storeSearchCars => 'Cars';

  @override
  String get storeSearchParts => 'Parts';

  @override
  String get storeSearchServices => 'Services';

  @override
  String get storeSearchEmpty => 'No results — try another word.';

  @override
  String get storeBuyOnline => 'Buy online';

  @override
  String get storeBuyOnlineSub => 'Ready cars, clear prices';

  @override
  String get storeProtectionSub => 'Fitted at the branch, by appointment';

  @override
  String get storePartsSub => 'Genuine and guaranteed';

  @override
  String get modelsAll => 'All models';

  @override
  String modelsCount(int count) {
    return '$count models';
  }

  @override
  String get a11yBranches => 'Branches';

  @override
  String get a11yRemoveFavorite => 'Remove from favourites';

  @override
  String get a11yIncrease => 'Increase';

  @override
  String get a11yDecrease => 'Decrease';

  @override
  String get a11yShowPassword => 'Show password';

  @override
  String get a11yHidePassword => 'Hide password';

  @override
  String get dashInWorkshop => 'In the workshop now';

  @override
  String get dashModelYear => 'Model year';

  @override
  String get dashFullTracking => 'Full tracking';

  @override
  String get dashContactSub => 'Your branch and advisor';

  @override
  String get dashMessage => 'Message';

  @override
  String get ghReadyOnline => 'Ready to buy online';

  @override
  String get ghRegisterAddCar => 'Sign up and add your car';

  @override
  String get ghRegisterAddCarSub =>
      'Service reminders, live workshop tracking and offers for your car.';

  @override
  String get storeAllModels => 'All models';

  @override
  String get storeNoOnlineCars => 'No online cars right now';

  @override
  String get storeNoOnlineCarsBody => 'Browse all models or used cars.';

  @override
  String get storeNoModels => 'No models to show right now';

  @override
  String get storeFromShort => 'From';

  @override
  String get storeOfferEyebrow => 'Store offer';

  @override
  String storeOfferDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String get storePartsMine => 'Genuine parts for your car';

  @override
  String get storePartsMineSub => 'Matched to your car\'s model and year';

  @override
  String get storePartsOther => 'Another car?';

  @override
  String get storePartsOtherSub =>
      'Choose the model and year to see matching parts';

  @override
  String get storePartsSubFit => 'Genuine and matched to your car';

  @override
  String get storeProtectionSubLong =>
      'Fitted at the branch at a time you choose';

  @override
  String get storeUsedCars => 'Used cars';

  @override
  String get pmTitle => 'Payment method';

  @override
  String get pmSecure => 'Secure payment via MyFatoorah';

  @override
  String get pmApplePay => 'Apple Pay';

  @override
  String get pmApplePaySub => 'With a touch of Face ID';

  @override
  String get pmCard => 'mada or credit card';

  @override
  String get pmCardSub => 'mada, Visa or Mastercard';

  @override
  String get pmStcPay => 'STC Pay';

  @override
  String get pmStcPaySub => 'From your wallet with your mobile number';

  @override
  String get pmBnpl => 'Split it, interest-free';

  @override
  String pmBnplSub(String amount) {
    return '4 payments × $amount with Tabby · or 3 with Tamara';
  }

  @override
  String get pmSadad => 'SADAD';

  @override
  String get pmSadadSub =>
      'A bill number you pay from your bank app within 24 hours';

  @override
  String get pmUnavailable => 'Not available here';

  @override
  String get pmWhyDeposit =>
      'The car deposit is paid at once to secure your reservation';

  @override
  String get pmWhyCar =>
      'To pay for the car in instalments, request bank financing';

  @override
  String get pmWhyNoPath => 'Not supported for this order yet';

  @override
  String get pmWhyBnplPaused => 'Instalments are paused for this order';

  @override
  String get pmTabbyChip => 'Tabby · 4 payments';

  @override
  String get pmTamaraChip => 'Tamara · 3 payments';

  @override
  String pmCtaCard(String amount) {
    return 'Pay $amount by card';
  }

  @override
  String pmCtaStcPay(String amount) {
    return 'Pay $amount with STC Pay';
  }

  @override
  String pmCtaTabby(String amount) {
    return 'Pay $amount with Tabby';
  }

  @override
  String pmCtaTamara(String amount) {
    return 'Pay $amount with Tamara';
  }

  @override
  String pmCtaSadad(String amount) {
    return 'Issue a SADAD number for $amount';
  }

  @override
  String get pmApplePayButton => 'Pay with';

  @override
  String get pmApplePayButtonLabel => 'Pay with Apple Pay';

  @override
  String get pmTotalVat => 'Total incl. VAT';

  @override
  String get pmStripTitle => 'Accepted payment methods';

  @override
  String pmStripBnplNote(String why) {
    return 'Interest-free instalments are not available here · $why';
  }

  @override
  String get pmScreenTitle => 'Payment methods';

  @override
  String get pmScreenIntro =>
      'Pay the way that suits you. Every payment is secure and encrypted through MyFatoorah, and we issue a tax invoice once you pay.';

  @override
  String get pmHowApplePay => 'With Face ID from your device wallet';

  @override
  String get pmHowCard => 'Save your card for next time';

  @override
  String get pmHowBnpl => '4 payments with Tabby or 3 with Tamara';

  @override
  String get pmWhereTitle => 'Where each method works';

  @override
  String get pmColParts => 'Parts';

  @override
  String get pmColService => 'Services';

  @override
  String get pmColDeposit => 'Car deposit';

  @override
  String get pmColCar => 'Car balance';

  @override
  String get pmAvailable => 'Available';

  @override
  String get pmNotAvailable => 'Not available';

  @override
  String get pmScreenNote =>
      'The car deposit is paid at once to secure your reservation. To pay for the car itself in instalments, request financing from a bank through the app.';

  @override
  String get pmFinanceCta => 'Request financing for your car';

  @override
  String get pmDepositToday => 'Deposit today';

  @override
  String get pmPayNow => 'You pay now';

  @override
  String get trkEmptyActiveTitle => 'No current orders';

  @override
  String get trkEmptyActiveBody =>
      'When you book a service, order parts or apply for finance, you can follow it here step by step.';

  @override
  String get trkEmptyBook => 'Book a service';

  @override
  String get trkEmptyShowDone => 'View completed orders';

  @override
  String get trkEmptyDoneTitle => 'No completed orders';

  @override
  String get trkEmptyDoneBody =>
      'Your orders appear here once they are complete.';

  @override
  String todayWorkOrder(String no) {
    return 'Work order $no';
  }

  @override
  String get hmPartsForMyCar => 'Parts for my car';

  @override
  String get protPkgDetails => 'Package details';

  @override
  String get protPickInstallTime => 'Choose a fitting time';

  @override
  String get pfEditMyData => 'Edit my details';

  @override
  String get pfBranchesContact => 'Branches & contact';

  @override
  String get pfComplaints => 'Complaints & feedback';

  @override
  String pfCarsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cars',
      one: '1 car',
      zero: 'No cars',
    );
    return '$_temp0';
  }

  @override
  String pfNewCount(int count) {
    return '$count new';
  }

  @override
  String get mhNotesTitle => 'Maintenance notes & details';

  @override
  String get mhJourneyTitle => 'Your service journey';

  @override
  String get mhJourney1 => 'Book your visit';

  @override
  String get mhJourney1Sub => 'Pick the service and a time that suits you';

  @override
  String get mhJourney2 => 'We inspect your car';

  @override
  String get mhJourney2Sub =>
      'Our technicians check it carefully and thoroughly';

  @override
  String get mhJourney3 => 'We service it';

  @override
  String get mhJourney3Sub =>
      'With genuine parts — we ask before any extra item';

  @override
  String get mhJourney4 => 'Collect your car';

  @override
  String get mhJourney4Sub => 'Pay in the app and pick it up ready';

  @override
  String get notifFilterAll => 'All';

  @override
  String get notifFilterService => 'Service';

  @override
  String get notifFilterPayments => 'Payments';

  @override
  String get notifFilterOrders => 'Orders';

  @override
  String get notifFilterOffers => 'Offers';

  @override
  String get notifFilterEmpty => 'Nothing in this category.';

  @override
  String get notifActionTrackCar => 'Track the car';

  @override
  String get notifActionViewBooking => 'View booking';

  @override
  String get notifActionViewOffer => 'View offer';

  @override
  String get notifActionViewInvoice => 'View invoice';

  @override
  String get notifActionViewReply => 'View reply';

  @override
  String get notifActionRateVisit => 'Rate the visit';

  @override
  String get notifActionViewModel => 'Discover it';

  @override
  String get notifKindApproval => 'Awaiting your decision';

  @override
  String get notifKindCarStatus => 'Car status';

  @override
  String get notifKindCarReceived => 'Car received';

  @override
  String get notifKindReply => 'Reply to your feedback';

  @override
  String get notifKindBooking => 'Booking';

  @override
  String get notifKindRating => 'Visit rating';

  @override
  String get notifKindOffer => 'Offer';

  @override
  String get notifKindPayment => 'Payments';

  @override
  String get notifKindLaunch => 'New arrival';

  @override
  String get notifKindGreeting => 'Greetings';

  @override
  String get notifKindGeneral => 'Notification';

  @override
  String get notifDetailEmpty => 'Select a notification to see its details';

  @override
  String get notifDetailRef => 'Reference';

  @override
  String get finReqNew => 'Apply for new finance';

  @override
  String get finReqEmptyBody =>
      'Pick your car and bank, and we follow your request with you step by step until the bank replies.';

  @override
  String finReqStepOf(int n, int total, String stage) {
    return 'Step $n of $total: $stage';
  }

  @override
  String get csHowToBuy => 'How would you like to buy?';

  @override
  String get csPurchaseMethod => 'Purchase method';

  @override
  String get csCashTitle => 'Cash with deposit';

  @override
  String get csDeposit => 'Deposit';

  @override
  String get csRefundable => 'fully refundable';

  @override
  String get csFinanceTitle => 'Finance';

  @override
  String csFinanceSub(int count) {
    return 'Offers from $count banks';
  }

  @override
  String get csFinanceSubNoBanks => 'Get a preliminary approval';

  @override
  String get csCallbackTitle => 'Request a call';

  @override
  String get csCallbackSub => 'An advisor calls you';

  @override
  String get csReserveCta => 'Buy it';

  @override
  String get csFinanceCta => 'Start';

  @override
  String get csCallbackCta => 'Request';

  @override
  String get csNextReserve => 'Buy it now';

  @override
  String get csNextFinance => 'Start finance request';

  @override
  String get csNextCallback => 'Request a call';

  @override
  String get ccEmptyTitle => 'No cars in your cart';

  @override
  String get ccEmptyBody =>
      'Pick a car in the store, buy it with a refundable deposit, and follow the purchase steps in My orders.';

  @override
  String get ccBrowseCars => 'Browse cars';

  @override
  String get ccTrackReserved => 'Bought a car? Track it in My orders';

  @override
  String get csDoneTitle => 'We received your request';

  @override
  String get csDoneContact => 'Our advisor calls you during working hours';

  @override
  String get csDoneRef => 'Request number';

  @override
  String get qsTitle => 'Your quote request is in';

  @override
  String get qsBody =>
      'A sales advisor will call you during working hours with the price and availability.';

  @override
  String qsModelYear(String year) {
    return '$year model';
  }

  @override
  String get qsBackToModels => 'Back to the models';

  @override
  String get csDoneFinanceHint =>
      'Want to start now? You can submit the full finance request in the app.';

  @override
  String get csBackToStore => 'Back to the store';

  @override
  String get csApplyFinance => 'Apply for finance';

  @override
  String get csReserveTitle => 'Complete the purchase';

  @override
  String get partsGuestTitle => 'Choose your car';

  @override
  String get partsGuestSubtitle => 'We\'ll show only the parts that fit it.';

  @override
  String get partsGuestModel => 'Model';

  @override
  String get partsGuestYear => 'Model year';

  @override
  String get partsGuestTrim => 'Trim';

  @override
  String get partsGuestNoMatch =>
      'We couldn\'t find a parts code for this model and year. Browse all parts or search by part number.';

  @override
  String get partsGuestSearchByNo => 'Know the part number? Search with it';

  @override
  String get partsGuestSignIn => 'Sign in and we\'ll pick your car';

  @override
  String get partsGuestSignInHint =>
      'And see the parts that fit your registered car';

  @override
  String partsGuestShow(String car) {
    return 'Show parts for $car';
  }

  @override
  String get partsGuestPickFirst => 'Choose your car\'s model';

  @override
  String get partsGuestBrowseAll => 'Browse all parts';

  @override
  String get partsGuestChange => 'Change';

  @override
  String get offersForAnotherCar => 'Another car';

  @override
  String get offersCoveredByOffer => 'Covered by the offer';

  @override
  String get finApplyTitle => 'Finance request';

  @override
  String get finSelectedBank => 'Selected bank';

  @override
  String get finChangeBank => 'Change';

  @override
  String finEstimateLine(String amount, String rate) {
    return 'Estimated $amount a month · rate $rate';
  }

  @override
  String get finPrevious => 'Previous';

  @override
  String get finStepDone => 'done';

  @override
  String get signUpOneStepTitle => 'Create your account in one step';

  @override
  String get signUpOneStepSubtitle =>
      'We need your mobile, ID number and birth date to verify you with Absher. You can add your car later.';

  @override
  String get signUpCodeTitle => 'Enter the verification code';

  @override
  String get signUpSendCode => 'Send verification code';

  @override
  String get iaOffersForCar => 'Offers for your car';

  @override
  String get iaAllOffers => 'All offers';

  @override
  String get iaStoreCarsSub =>
      'Buy online at a clear price, or browse every model';

  @override
  String get iaSegOnline => 'Online';

  @override
  String iaSegOnlineCount(int count) {
    return 'Online · $count';
  }

  @override
  String get iaSegUsed => 'Used';

  @override
  String get iaStoreMaintSub => 'Book a visit or pick a package';

  @override
  String get iaBookMaint => 'Book a service visit';

  @override
  String get iaBookMaintSub => 'Pick the branch and time that suit you';

  @override
  String get iaMaintPackages => 'Periodic service packages';

  @override
  String get iaMaintPackagesSub => 'A fixed price per mileage';

  @override
  String get iaStoreOffers => 'Store offers';

  @override
  String get iaGuestCarTitle => 'Add your car and track its service';

  @override
  String get iaGuestCarBody =>
      'Sign in for service reminders and live workshop tracking';

  @override
  String get iaOrdAll => 'All';

  @override
  String iaOrdAllCount(int count) {
    return 'All · $count';
  }

  @override
  String get iaOrdMaint => 'Service';

  @override
  String get iaOrdPurchase => 'Purchase';

  @override
  String get iaOrdFinance => 'Finance';

  @override
  String get iaOrdParts => 'Parts';

  @override
  String iaJumpTo(String section) {
    return 'Jump to $section';
  }

  @override
  String get iaOrdersSignInTitle => 'Sign in to follow your orders';

  @override
  String get iaOrdersSignInBody =>
      'Track your car\'s service, purchases and finance requests in one place.';

  @override
  String get iaSignIn => 'Sign in';

  @override
  String get protZoneBumper => 'Front bumper';

  @override
  String get protZoneHood => 'Hood';

  @override
  String get protZoneMirrors => 'Mirrors';

  @override
  String get protZoneWindshield => 'Windshield';

  @override
  String get protZoneSideWindows => 'Side windows';

  @override
  String get protZoneRearGlass => 'Rear glass';

  @override
  String get protZoneHandles => 'Door handles';

  @override
  String get protZoneSides => 'Shoulders and sides';

  @override
  String get protZoneWheels => 'Wheels';

  @override
  String get protZoneRoof => 'Roof';

  @override
  String get protZoneTrunk => 'Trunk';

  @override
  String get protLegendOn => 'Protected';

  @override
  String get protLegendOff => 'Not covered';

  @override
  String protCoversParts(int count) {
    return 'Protects $count parts';
  }

  @override
  String get protFullBody => 'Full body';

  @override
  String protWarrantyYears(int years) {
    return '$years-year warranty';
  }

  @override
  String protCoverageOf(String name) {
    return '$name coverage';
  }

  @override
  String get protPartsProtected => 'parts protected';

  @override
  String protCarProtects(String name, String zones) {
    return '$name protects: $zones';
  }

  @override
  String protCarNotCovered(String zones) {
    return 'Not covered: $zones';
  }

  @override
  String get protChooseLevel => 'Choose a protection level';

  @override
  String get protCompare => 'Compare packages';

  @override
  String get protAllIncluded => 'Everything included';

  @override
  String get protTaxInstall => 'VAT included · fitted in one day';

  @override
  String get protTaxBranchInstall => 'VAT included · fitted at the branch';

  @override
  String get protFrom => 'From';

  @override
  String get protForYourCar => 'For your car';

  @override
  String get protTintOnly => 'Heat tint only';

  @override
  String get protTintOnlySub => 'Pick a shade and preview it first';

  @override
  String get protInstallSub => 'Fitted at the branch at a time you choose';

  @override
  String get protVatNote =>
      'Prices include 15% VAT; the price shown is the price you pay.';

  @override
  String get protTintSub => 'See the shade before it\'s fitted';

  @override
  String get protTintTitle => 'Heat tint';

  @override
  String protTintWith(int pct) {
    return 'With tint $pct%';
  }

  @override
  String get protTintWithout => 'No tint';

  @override
  String get protTintDarkness => 'Darkness';

  @override
  String get protTintVltNote => '% = light that passes through';

  @override
  String get protTintLight => 'Light';

  @override
  String get protTintMedium => 'Medium';

  @override
  String get protTintDark => 'Dark';

  @override
  String get protTintDarkest => 'Darkest';

  @override
  String get protTintClear => 'Clear';

  @override
  String get protTintVeryDark => 'Very dark';

  @override
  String get protTintChoose => 'Choose a tint grade';

  @override
  String get protTintApproxNote =>
      'Percentages are approximate and vary by film type';

  @override
  String get protTintRear => 'Rear windows and back glass';

  @override
  String get protTintRearSub => 'At the chosen shade';

  @override
  String get protTintFrontSides => 'Front side windows';

  @override
  String get protTintFrontSidesSub => 'Clear heat film only';

  @override
  String get protTintWindshield => 'Windshield strip';

  @override
  String get protTintWindshieldSub => 'Clear top strip';

  @override
  String get protTintShaded => 'Tinted';

  @override
  String get protTintNone => 'None';

  @override
  String get protTintShowBefore => 'Show without tint';

  @override
  String get protTintShowAfter => 'Show with tint';

  @override
  String get protTintSplit => 'Comparison divider';

  @override
  String get protTintPreviewNote =>
      'Approximate preview; the final shade is chosen at the branch.';

  @override
  String get protTintNoService =>
      'No tint service is available for this model yet.';

  @override
  String get protTintSelected => 'Tinted:';

  @override
  String get protSpecWarranty => 'Warranty';

  @override
  String get protSpecParts => 'Protected parts';

  @override
  String protSpecYears(int years) {
    return '$years years';
  }

  @override
  String get protWarrantyCardTitle => 'Written warranty';

  @override
  String protWarrantyCardBody(int years) {
    return 'Up to $years years of warranty as the package states; the certificate comes with your car.';
  }

  @override
  String get protDayTitle => 'Installation day';

  @override
  String get protDayStep1 => 'Drop-off at the branch';

  @override
  String get protDayStep2 => 'Wash and surface prep';

  @override
  String get protDayStep3 => 'Film and coating install';

  @override
  String get protDayStep4 => 'Quality check and handover';

  @override
  String protOnCar(String car) {
    return 'On $car';
  }

  @override
  String get protHeroWith =>
      'With the coating: water beads off and light scratches heal';

  @override
  String get protHeroWithout => 'Unprotected';

  @override
  String get protIncludedTitle => 'What\'s included';

  @override
  String get mxPaying => 'Paying…';

  @override
  String get mxPaid => 'Paid';

  @override
  String get mxReminderAdded => 'Reminder added';

  @override
  String get mxReminderAddedSub => 'We will remind you before your visit';

  @override
  String get mxSkip => 'Skip';

  @override
  String get mxBookingConfirmed => 'Appointment confirmed';

  @override
  String foldStageOf(int n, int total) {
    return 'Stage $n of $total';
  }

  @override
  String hmOdoLast(Object km) {
    return 'Last reading $km km';
  }

  @override
  String get hmOdoUpdate => 'Update odometer';

  @override
  String hmPmLeftSentence(Object km) {
    return '$km km left.';
  }

  @override
  String get partsMatchedFor => 'Parts matched to';

  @override
  String get partsMatchedForMyCar => 'Parts that fit your car';

  @override
  String get partsPaneHint =>
      'Picking a part opens its details in this pane; back returns you to the list.';

  @override
  String partsMatchedA11y(Object car) {
    return 'Parts matched to $car, change car';
  }

  @override
  String partsMatchedChip(Object car) {
    return 'Fits $car';
  }

  @override
  String partsCountForCar(Object count) {
    return '$count parts for your car';
  }

  @override
  String partsInCartOne(Object name, Object qty) {
    return 'In your cart: $name × $qty';
  }

  @override
  String partsInCartMany(Object count) {
    return 'In your cart: $count parts';
  }

  @override
  String get reservePrefilled =>
      'We filled this in from your account — you can edit it.';

  @override
  String get modelNotifyOnline => 'Notify me when it’s available online';

  @override
  String get modelNotifyOnlineSub =>
      'We’ll send you a notification when it can be bought';

  @override
  String get csDoneCallOn => 'We’ll call you on';

  @override
  String get buyDoneInvoice => 'Tax invoice (PDF)';

  @override
  String get buyDoneCalendar => 'Add the appointment to your calendar';

  @override
  String get buyDoneDirections => 'Directions to the branch';

  @override
  String get buyDoneViewOrder => 'View order';

  @override
  String get buyDoneHome => 'Go to home';

  @override
  String get buyDoneCalendarTitle => 'Collect your car';

  @override
  String get cartShopParts => 'Shop spare parts';

  @override
  String get cartEmptyBody =>
      'Add parts that fit your car, or choose your next car from the store.';

  @override
  String cartEmptyBodyCar(String forCar) {
    return 'Add parts that fit your $forCar, or choose your next car from the store.';
  }

  @override
  String get protDiffFront => 'Front stone-chip protection';

  @override
  String protDiffParts(String name, String count) {
    return '$name $count parts';
  }

  @override
  String get mbDoneTitle => 'Booking confirmed';

  @override
  String get mbAddToCalendar => 'Add to calendar';

  @override
  String get mbDirections => 'Directions to the branch';

  @override
  String get mbChangeOrCancel => 'Change or cancel the appointment';

  @override
  String get mbBrandDealer => 'Hassan Jameel';

  @override
  String get mbOpenFailed => 'Couldn\'t open the app';

  @override
  String get jcPaidTitle => 'Payment received, thank you';

  @override
  String jcOrderNo(Object no) {
    return 'Work order $no';
  }

  @override
  String refBookingNo(Object no) {
    return 'Booking $no';
  }

  @override
  String refReceptionNo(Object no) {
    return 'Reception $no';
  }

  @override
  String get jcPickupTitle => 'Pick up your car at the branch';

  @override
  String get jcPickupSub => 'No need to visit the cashier';

  @override
  String get jcTaxInvoice => 'Tax invoice';

  @override
  String get fhSubtitle =>
      'Compare bank offers, apply in the app, and get an initial reply.';

  @override
  String fhFixedRate(String rate) {
    return 'Fixed $rate a year';
  }

  @override
  String get fhAllCars => 'All cars';

  @override
  String get fhUnderMonthly => 'Monthly under';

  @override
  String get fhHybrid => 'Hybrid';

  @override
  String fhRowTerms(String pct, String months) {
    return '$pct% down · $months months';
  }

  @override
  String get fhPerMonth => 'per month';

  @override
  String get fhStart => 'Start finance application';

  @override
  String get fhCallMeTitle => 'Prefer that we call you?';

  @override
  String get fhCallMeBody => 'A finance advisor helps you choose a bank';

  @override
  String get fhClose => 'Close';

  @override
  String get fhCalcTitle => 'Calculate your installment';

  @override
  String get fhCalcMonthly => 'Monthly installment';

  @override
  String fhCalcTerms(String months, String rate, String bank) {
    return '$months months · fixed $rate with $bank';
  }

  @override
  String get fhCalcDown => 'Down payment';

  @override
  String get fhCalcPeriod => 'Term in months';

  @override
  String fhCalcFixedMargin(String rate) {
    return 'Fixed margin $rate';
  }

  @override
  String fhStartWithBank(String bank) {
    return 'Apply for finance with $bank';
  }

  @override
  String get fhCalcBank => 'Bank';

  @override
  String get fhCalcLast => 'Final payment';

  @override
  String get fhCalcNote =>
      'An initial estimate; the bank sets the final installment after approval.';

  @override
  String get fhCalcAdvisor => 'Prefer an advisor to call you?';

  @override
  String get fhLeadTitle => 'Request a call';

  @override
  String get fhLeadHeading => 'A finance advisor will call you';

  @override
  String get fhLeadBody =>
      'Leave your number and the advisor will help you choose the right bank and installment. No documents needed now.';

  @override
  String fhLeadCarTerms(String bank, String months) {
    return '$bank · $months months';
  }

  @override
  String get fhLeadEstimate => 'per month (estimate)';

  @override
  String get fhLeadName => 'Name';

  @override
  String get fhLeadPhone => 'Mobile number';

  @override
  String get fhLeadTime => 'Best time to call';

  @override
  String get fhLeadMorning => 'Morning';

  @override
  String get fhLeadEvening => 'Evening';

  @override
  String get fhLeadReady => 'Ready now?';

  @override
  String get fhLeadFull => 'Submit the full finance application';

  @override
  String get fhLeadSubmit => 'Request the call';

  @override
  String get fhLeadSentTitle => 'We received your request';

  @override
  String get fhLeadSentBody =>
      'A finance advisor will call you at the time you chose.';

  @override
  String get fhLeadNameError => 'Enter your name';

  @override
  String get fhLeadPhoneError => 'Enter a valid mobile number starting with 5';

  @override
  String get fhLeadFailed => 'Couldn\'t send the request. Please try again.';

  @override
  String get cpnsTitle => 'My coupons';

  @override
  String get cpnsOff => 'off';

  @override
  String get cpnsUse => 'Use it';

  @override
  String cpnsUseLabel(String code) {
    return 'Use coupon $code';
  }

  @override
  String get cpnsCodeLabel => 'Coupon code';

  @override
  String get cpnsCodeHint => 'Enter the code';

  @override
  String get cpnsApply => 'Apply';

  @override
  String cpnsApplied(String code) {
    return 'Coupon $code added to your coupons';
  }

  @override
  String get cpnsInvalid =>
      'This code is invalid or has expired. Check it and try again.';

  @override
  String cpnsExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Expires in $count days',
      one: 'Expires in 1 day',
      zero: 'Expires today',
    );
    return '$_temp0';
  }

  @override
  String cpnsForVehicle(String name) {
    return 'for your $name';
  }

  @override
  String get cpnsMinOrder => 'On orders over';

  @override
  String get cpnsEmptyTitle => 'No coupons yet';

  @override
  String get cpnsEmptyBody =>
      'Coupons you receive from Hassan Jameel will appear here.';

  @override
  String cpnsCopied(String code) {
    return 'Code $code copied';
  }

  @override
  String get cpnsErrorTitle => 'Couldn\'t load your coupons';

  @override
  String get cpnsRetry => 'Try again';

  @override
  String get cpnsRemindMe => 'Remind me before it ends';

  @override
  String cpnsReminderTitle(String name) {
    return 'Your coupon ends tomorrow: $name';
  }

  @override
  String get pcFromBranch => 'From the branch';

  @override
  String get pcPickupFree => 'Free';

  @override
  String get pcDelivery => 'Home delivery';

  @override
  String get pcDeliveryByAddress => 'Fee depends on address';

  @override
  String get pcCity => 'City';

  @override
  String get pcAddress => 'Address';

  @override
  String get pcGetQuote => 'Get the delivery fee';

  @override
  String get pcDeliveryFee => 'Delivery fee';

  @override
  String get pcDeliveryUnavailable =>
      'Delivery isn\'t available to this address yet';

  @override
  String get mhForYourCar => 'For your';

  @override
  String mhDueService(Object km) {
    return '$km km service';
  }

  @override
  String mhKmLeft(Object km) {
    return '$km km left';
  }

  @override
  String get mhPackageItems => 'Package items';

  @override
  String get mhRowPeriodic => 'Periodic maintenance';

  @override
  String get mhRowPeriodicSub => 'On the Toyota schedule';

  @override
  String get mhRowRepair => 'Inspection and repair';

  @override
  String get mhRowRepairSub => 'A noise, a dashboard warning or a leak';

  @override
  String get mhRowPickup => 'Car pickup and delivery';

  @override
  String get mhRowPickupSub => 'Within Al Khobar and Dammam';

  @override
  String get mhRowCurrentVisit => 'Your current visit';

  @override
  String stLockRequired(String when) {
    return 'Asked again: $when';
  }

  @override
  String pfFavCount(int count) {
    return '$count saved';
  }

  @override
  String get pfCoupons => 'My coupons';

  @override
  String get trlTitle => 'Car tracking';

  @override
  String trlOrderNo(String no) {
    return 'Work order $no';
  }

  @override
  String get trlUpdatedNow => 'Updated just now';

  @override
  String trlUpdatedMins(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Updated $n minutes ago',
      one: 'Updated a minute ago',
    );
    return '$_temp0';
  }

  @override
  String get trlStageReceived => 'Received';

  @override
  String get trlStageInProgress => 'In progress';

  @override
  String get trlStageFinalCheck => 'Final check';

  @override
  String get trlStageReady => 'Ready for pickup';

  @override
  String get trlStagePayPickup => 'Payment and pickup';

  @override
  String get trlNow => 'Now';

  @override
  String trlExpected(String time) {
    return 'Expected $time';
  }

  @override
  String get trlDueSoFar => 'Due so far';

  @override
  String get trlVatIncluded => 'VAT included';

  @override
  String trlItemsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String trlAdvisorRole(String name) {
    return '$name, service advisor';
  }

  @override
  String get trlAdvisor => 'Service advisor';

  @override
  String get trlAdvisorContactBranch => 'Contact the branch';

  @override
  String trlAdvisorReplies(int n) {
    return 'Usually replies within $n minutes';
  }

  @override
  String get trlCallAdvisor => 'Call the advisor';

  @override
  String get trlWhatsAdvisor => 'Message the advisor on WhatsApp';

  @override
  String get trlNotFound =>
      'We couldn\'t find this work order. It may be complete or closed.';

  @override
  String get trlLoadError => 'Couldn\'t load your car\'s status.';

  @override
  String trlStageNow(String stage) {
    return '$stage now';
  }

  @override
  String trlReadyAt(String time) {
    return 'Ready $time';
  }

  @override
  String get wsdAwaiting => 'Awaiting your decision';

  @override
  String wsdSuggested(String text) {
    return 'The technician suggests: $text';
  }

  @override
  String get wsdKeepsEta => 'Doesn\'t change the ready time';

  @override
  String get wsdReview => 'Review and decide';

  @override
  String get wsdSheetLabel => 'Extra item awaiting your decision';

  @override
  String get wsdLinesTitle => 'Work order items';

  @override
  String get wsdLineDone => 'Done';

  @override
  String get wsdLineApproved => 'Approved';

  @override
  String get wsdLineRejected => 'Declined';

  @override
  String get wsdFree => 'Free';

  @override
  String get wsdTotalIfApproved => 'Total if you approve';

  @override
  String get wsdTotalIfRejected => 'Total if you decline';

  @override
  String get wsdFootnote =>
      'The technician won\'t start this item without your approval, and the ready time stays the same.';

  @override
  String get wsdReject => 'Decline item';

  @override
  String wsdApprove(String amount) {
    return 'Approve · $amount';
  }

  @override
  String get wsdClose => 'Close';

  @override
  String get wsdCarSeg => 'Car';

  @override
  String get wsdPhoto => 'Technician\'s photo of the item';

  @override
  String wsdApprovedTitle(String text) {
    return 'You approved replacing the $text';
  }

  @override
  String wsdApprovedBody(String time) {
    return 'We added it to the work order. The ready time is still $time.';
  }

  @override
  String get wsdApprovedBodyNoEta =>
      'We added it to the work order. The ready time hasn\'t changed.';

  @override
  String wsdRejectedTitle(String text) {
    return 'We won\'t replace the $text this time';
  }

  @override
  String get wsdRejectedBody =>
      'We saved the technician\'s note in your car\'s file and will remind you on your next visit.';

  @override
  String get wsdUndo => 'Undo';

  @override
  String get wsdVatLine => 'Includes 15% VAT';

  @override
  String get wsdDueVat => 'Amount due · VAT included';

  @override
  String get wsdPayHint => 'Pay now and pick up your car without waiting';

  @override
  String wsdReviewPay(String amount) {
    return 'Review the invoice and pay $amount';
  }

  @override
  String wsdPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String get wsdError => 'Couldn\'t save your decision. Please try again.';

  @override
  String get wsdConflict =>
      'The technician has already started this item, so the decision can\'t change now.';

  @override
  String get pkgTitle => 'Maintenance packages';

  @override
  String get pkgForCar => 'For your car';

  @override
  String get pkgChange => 'Change';

  @override
  String get pkgMileage => 'Mileage';

  @override
  String pkgPackageKm(String km) {
    return '$km km package';
  }

  @override
  String get pkgDueForCar => 'Due for your car';

  @override
  String get pkgTierGroup => 'Package level';

  @override
  String get pkgPricesNote =>
      'Prices include VAT; the price shown is the price you pay.';

  @override
  String pkgBookTier(String tier, String amount) {
    return 'Book the $tier package · $amount';
  }

  @override
  String get pkgBook => 'Book a service appointment';

  @override
  String get pkgPickCar => 'Choose your car';

  @override
  String get pkgReplace => 'Replace';

  @override
  String get pkgInspect => 'Inspect';

  @override
  String get contactCallCenter => 'Call our customer centre';

  @override
  String get contactCallHours => 'During working hours';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactWhatsAppSub => 'Reach us during working hours';

  @override
  String get contactCantOpenTitle => 'Can\'t place the call on this device';

  @override
  String get contactCantOpenBody =>
      'Copy the number and call from your phone, or message us on WhatsApp.';

  @override
  String get contactCopyNumber => 'Copy number';

  @override
  String get helpWithThis => 'Need help with this?';

  @override
  String get helpCallCare => 'Call customer care';

  @override
  String helpWaAbout(String topic) {
    return 'Hello, I need help with $topic';
  }

  @override
  String helpOrderRef(String ref) {
    return 'order no. $ref';
  }

  @override
  String waHelloAbout(String topic) {
    return 'Hello, I\'m contacting you about: $topic';
  }

  @override
  String waJobOrder(String no) {
    return 'Job order $no';
  }

  @override
  String waPlate(String plate) {
    return 'Plate $plate';
  }

  @override
  String waUsedCarAbout(String title) {
    return 'Hello, I\'m interested in your listed car: $title';
  }

  @override
  String get contactFormSub => 'We reply by email or phone';

  @override
  String get contactBranchesShort => 'Branches';

  @override
  String get cmpSubmitShort => 'Send feedback or a complaint';

  @override
  String get cmpTrackShort => 'Follow up on your earlier feedback';

  @override
  String secLockSubtitle(String method) {
    return 'Unlock with $method to continue.';
  }

  @override
  String get secOtpFallback => 'Sign in with a verification code';

  @override
  String get wnTitle => 'What\'s new in this update';

  @override
  String get wnItemLockScreen =>
      'Follow your car in the workshop from the Lock Screen';

  @override
  String get wnItemFaceId => 'Sign in with Face ID, no password';

  @override
  String get wnItemApprove => 'Approve repairs and pay in the app';

  @override
  String get wnSkip => 'Skip';

  @override
  String get wnStart => 'Start';

  @override
  String get signUpFullName => 'Full name';

  @override
  String get signUpFullNameHint => 'e.g. Abdullah Alqahtani';

  @override
  String get signUpIdentityLabel => 'National ID or Iqama number';

  @override
  String get signUpIdentityHint => '10 digits';

  @override
  String get signUpTerms =>
      'By creating an account you agree to the terms and privacy policy.';

  @override
  String get signUpWithApple => 'Sign up with Apple';

  @override
  String get newsForYou => 'For you';

  @override
  String get newsMostRead => 'Most read';

  @override
  String get notifSettingsA11y => 'Notification settings';

  @override
  String get protTaxTint => 'VAT included · two hours at the branch';

  @override
  String get mhRowPeriodicSubLexus => 'On the Lexus schedule';

  @override
  String mhKmOverdue(Object km) {
    return '$km km overdue';
  }

  @override
  String get hmLive => 'Live';

  @override
  String hmWorkOrderNo(String no) {
    return 'Work order $no';
  }

  @override
  String hmCarNowIn(String car) {
    return '$car is now in';
  }

  @override
  String hmYourNamedCarNowIn(String car) {
    return 'Your $car is now at';
  }

  @override
  String get hmYourCarNowIn => 'Your car is now in';

  @override
  String get hmDetails => 'Details';

  @override
  String hmVisitOn(String date) {
    return 'Visit $date';
  }

  @override
  String hmCarsInWorkshop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cars in the workshop',
    );
    return '$_temp0';
  }

  @override
  String get hmSwipeToSwitch => 'Swipe to switch';

  @override
  String get hmStageNow0 => 'Reception';

  @override
  String get hmStageNow1 => 'Under repair';

  @override
  String get hmStageNow2 => 'Final check';

  @override
  String get hmStageNow3 => 'Ready for pickup';

  @override
  String get hmStageNow4 => 'Awaiting payment';

  @override
  String get hmCouponsSection => 'Exclusive coupons';

  @override
  String hmCodeCopied(String code) {
    return 'Code $code copied';
  }

  @override
  String hmCopyCode(String code) {
    return 'Copy code $code';
  }

  @override
  String get cpnsEmptyBodyRedeem =>
      'Coupons you receive from Hassan Jameel will appear here. Have a code? Enter it above.';

  @override
  String get cpnsYours => 'Your coupons';

  @override
  String get cpnsAddedNow => 'Just added';

  @override
  String get cpnsBrowseOffers => 'Browse offers';

  @override
  String get cpnsWhereToFind =>
      'You\'ll find codes in Hassan Jameel messages or on the offer cards on Home. The discount applies in the cart or at payment.';

  @override
  String partsCountInCat(Object cat, Object count) {
    return '$count parts in $cat';
  }

  @override
  String get calNew => 'New';

  @override
  String get calCurrent => 'Current';

  @override
  String get rsTitle => 'Reschedule';

  @override
  String get rsCurrent => 'Your current appointment';

  @override
  String rsPickTime(Object day) {
    return '$day · pick a time';
  }

  @override
  String get rsConfirm => 'Confirm the new time';

  @override
  String get rsCancel => 'Cancel booking';

  @override
  String rsCancelQ(Object when) {
    return 'Cancel the booking on $when?';
  }

  @override
  String get rsCancelSub => 'You can book again at any time.';

  @override
  String get rsKeep => 'Keep the booking';

  @override
  String get rsNoHours => 'No available times on this day.';

  @override
  String get rsDone => 'Your appointment was rescheduled successfully.';

  @override
  String get rsCancelled => 'Booking cancelled';

  @override
  String get rsFailed => 'Could not update the booking. Please try again.';

  @override
  String get rsSameDayNotAllowed =>
      'This service can\'t be moved to today — pick a day from tomorrow.';

  @override
  String get rsCancelFailed =>
      'Could not cancel the booking. Please try again.';

  @override
  String get evalLater => 'Later';

  @override
  String get evalLow => 'Not satisfied';

  @override
  String get evalHigh => 'Very satisfied';

  @override
  String get evalNext => 'Next';

  @override
  String evalStep(Object n, Object total) {
    return 'Question $n of $total';
  }

  @override
  String get hmBookWithOffer => 'Book with the offer';

  @override
  String get hmStartFinance => 'Start a finance request';

  @override
  String get hmSendRequest => 'Send request';

  @override
  String get hmSendRequestFin => 'Send the request';

  @override
  String get hmMeterKm => 'Odometer (km)';

  @override
  String get hmPrefDate => 'Preferred date';

  @override
  String get hmPrefTime => 'Preferred time';

  @override
  String get hmConsentHint =>
      'Accept the privacy policy at the bottom of the form to send your request';

  @override
  String get mbStepCarService => 'Car and service';

  @override
  String get mbStepWhen => 'Appointment';

  @override
  String get mbSecCar => 'Car';

  @override
  String get mbSecService => 'Service';

  @override
  String get mbOtherCar => 'Another car';

  @override
  String get mbNextWhen => 'Next: pick a time';

  @override
  String get mbNextCar => 'Next: car details';

  @override
  String get mbConfirm => 'Confirm booking';

  @override
  String get stSignOutBody =>
      'Your cars and orders stay saved in your account for when you sign in again.';

  @override
  String stLockTimeoutFooter(String method) {
    return 'When on, the app asks for $method whenever you come back after the set time.';
  }

  @override
  String get rsDoneTitle => 'Your appointment was moved';

  @override
  String get rsDoneBody =>
      'We moved your booking to the new time; everything else stays the same.';

  @override
  String get rsNewWhen => 'Your new appointment';

  @override
  String get ordGuestTitle => 'Sign in to follow your orders';

  @override
  String get ordGuestBody =>
      'Follow your car\'s service, purchase, finance and parts orders in one place.';

  @override
  String get ordGuestSignUp => 'Create an account';

  @override
  String get fwHelp => 'Help: contact us';

  @override
  String fwDownPct(String pct) {
    return 'Down payment $pct%';
  }

  @override
  String get fwChooseBank => 'Choose the bank';

  @override
  String get fwEditPayments => 'Edit payments';

  @override
  String get fwLowest => 'Lowest installment';

  @override
  String lmLowestAmong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lowest instalment across $count banks',
      one: 'With 1 bank',
    );
    return '$_temp0';
  }

  @override
  String lmWithBank(String bank) {
    return 'with $bank';
  }

  @override
  String lmTermMonths(int months) {
    return '$months months';
  }

  @override
  String lmDownPct(String pct) {
    return '$pct down';
  }

  @override
  String lmBalloonPct(String pct) {
    return '$pct final payment';
  }

  @override
  String get lmEstimateNote =>
      'Estimated instalment — the bank sets the final figure';

  @override
  String get lmInfoTitle => 'Expected monthly instalment';

  @override
  String get lmInfoHint => 'Instalment details';

  @override
  String get lmPerMonthShort => '/mo';

  @override
  String get lmPreferInstalments => 'Prefer instalments?';

  @override
  String lmBanksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count banks',
      one: '1 bank',
    );
    return '$_temp0';
  }

  @override
  String get lmLowestTotal => 'Lowest total cost';

  @override
  String lmOfferWith(String bank) {
    return 'with the $bank offer';
  }

  @override
  String get lmOfferSaves => 'Below the lowest regular bank instalment by';

  @override
  String lmOfferNotLowest(String bank) {
    return 'Lower instalment available with $bank:';
  }

  @override
  String get lmSortLowestMonthly => 'Lowest monthly';

  @override
  String get lmNoBankForCar => 'No bank finances this car right now';

  @override
  String get lmBaseTrim => 'Base trim';

  @override
  String fwBankTerms(String rate, String months) {
    return 'Fixed $rate · $months months';
  }

  @override
  String get fwEstimateNote =>
      'Estimated figures; the bank sets the final installment after approval.';

  @override
  String get fwAbsher => 'Fill in from Absher';

  @override
  String get fwCustType => 'Customer type';

  @override
  String get fwIndividual => 'Individual';

  @override
  String get fwCompany => 'Company';

  @override
  String get fwNameAr => 'Name in Arabic';

  @override
  String get fwNameEn => 'Name in English';

  @override
  String get fwNationalId => 'National ID number';

  @override
  String get fwGender => 'Gender';

  @override
  String get fwMale => 'Male';

  @override
  String get fwFemale => 'Female';

  @override
  String get fwCity => 'City';

  @override
  String get fwWhatsapp => 'Send me request updates on WhatsApp';

  @override
  String get fwJobTitle => 'Job title';

  @override
  String get fwNetSalary => 'Net monthly salary';

  @override
  String get fwQuestionsTitle => 'Four questions the bank asks';

  @override
  String get fwQSimah => 'Do you have arrears recorded with SIMAH?';

  @override
  String get fwQFines => 'Do you have unpaid traffic fines?';

  @override
  String get fwFinesAmount => 'Fines amount';

  @override
  String get fwQMortgage => 'Do you have a mortgage?';

  @override
  String get fwQOther => 'Do you have other financial obligations?';

  @override
  String get fwNo => 'No';

  @override
  String get fwYes => 'Yes';

  @override
  String get fwSalaryBank => 'Bank your salary is paid into';

  @override
  String get fwDocsTitle => 'Required documents';

  @override
  String get fwDocsHint =>
      'Optional for now; attaching them speeds up your request. A PDF or photo, up to 4 MB each.';

  @override
  String get fwDocGosi => 'GOSI certificate';

  @override
  String get fwDocStatement => 'Bank statement, last 3 months';

  @override
  String get fwAttach => 'Attach';

  @override
  String fwChangeDoc(String doc) {
    return 'Change $doc';
  }

  @override
  String fwAttachDoc(String doc) {
    return 'Attach $doc';
  }

  @override
  String get fwNote => 'Note for the finance advisor (optional)';

  @override
  String get fwNoteHint => 'e.g. I prefer a call after 4:00 pm';

  @override
  String get fwConsent =>
      'I agree to share my data with the bank to review the request';

  @override
  String fwAttachedCount(String n, String total) {
    return '$n of $total documents attached';
  }

  @override
  String get fwSend => 'Send the finance request';

  @override
  String get fwSentTitle => 'We sent your finance request';

  @override
  String fwSentRef(String ref) {
    return 'Request $ref · initial reply to follow';
  }

  @override
  String get fwSentNoRef => 'Initial reply to follow';

  @override
  String get fwWhatNext => 'What happens now?';

  @override
  String get fwT1 => 'You sent the request';

  @override
  String get fwToday => 'Today';

  @override
  String get fwT2 => 'Document review';

  @override
  String get fwT2s => 'A finance advisor reviews them';

  @override
  String get fwT3 => 'Initial approval';

  @override
  String get fwT3s => 'The bank sends it';

  @override
  String get fwT4 => 'Contract signing and delivery';

  @override
  String get fwT4s => 'We set the delivery date with you';

  @override
  String get fwTrack => 'Track your request';

  @override
  String get fwNameError => 'Enter your name';

  @override
  String get fwPhoneError => 'Enter a valid mobile number';

  @override
  String get fwIncomeError => 'Enter your net salary';

  @override
  String get frWaitingDoc => 'Waiting for a document';

  @override
  String get frInReview => 'In review';

  @override
  String frBankAsked(String doc) {
    return 'The bank asked for $doc.';
  }

  @override
  String frAttachDoc(String doc) {
    return 'Attach $doc';
  }

  @override
  String get frDocSent => 'We sent the document to the bank';

  @override
  String get frDocFailed => 'Couldn\'t upload the document. Please try again.';

  @override
  String get storeOnlineLoading => 'Loading cars';

  @override
  String get storeUpTo => 'Up to';

  @override
  String get storeActiveFilters => 'Active filters';

  @override
  String get storeOnlineNoResults => 'No cars match these filters';

  @override
  String get storeOnlineNoResultsBody =>
      'Widen the price range or pick another category.';

  @override
  String get storeFilterSearchLabel => 'Search';

  @override
  String get storeFilterSearchHint => 'Search for a model…';

  @override
  String get storeSearchTitle => 'Store search';

  @override
  String get storeSearchClear => 'Clear search';

  @override
  String get storeSearchPartsLoading => 'Searching parts…';

  @override
  String storeSearchNoResultsFor(String query) {
    return 'No results for “$query”';
  }

  @override
  String get storeSearchDidYouMean => 'Did you mean:';

  @override
  String get storeSearchBrowseInstead => 'Browse instead';

  @override
  String get storeSearchNoResults => 'No results';

  @override
  String get storeSearchNoResultsBody =>
      'Try another word: a car name, a part name or number, or a service like maintenance.';

  @override
  String get pickerSearchHint => 'Search the list';

  @override
  String get pickerNoMatch => 'No matches';

  @override
  String get calPickDate => 'Pick a date';

  @override
  String get calNote =>
      'The small number on each day is how many slots are left.';

  @override
  String get calPrevMonth => 'Previous month';

  @override
  String get calNextMonth => 'Next month';

  @override
  String get methodNeedsSignIn => 'Requires sign-in';

  @override
  String get reserveSignInTitle => 'Sign in first';

  @override
  String get reserveSignInBody =>
      'Sign in to finish the quick purchase. We’ll keep your choice and bring you back here.';

  @override
  String get reserveOtherMethods => 'Other ways to buy';

  @override
  String get methodsNotOnline =>
      'This car isn’t available to buy online right now. Request a callback and a sales advisor will help you.';

  @override
  String get methodsAcceptHint => 'Accept the terms to continue';

  @override
  String get formIdentityOrIqama => 'National ID or Iqama number';

  @override
  String get csFinanceFrom => 'From';

  @override
  String csFinanceBanks(Object count) {
    return '$count banks';
  }

  @override
  String get acRegisterCar => 'Register your car';

  @override
  String get acAliasHint => 'e.g. Family car';

  @override
  String get acAddCarDoneTitle => 'Your car was added';

  @override
  String acAddCarDoneBody(Object car) {
    return '$car is now in My cars. You can book its service and order its parts.';
  }

  @override
  String get acAddCarDoneBodyGeneric =>
      'Your car is now in My cars. You can book its service and order its parts.';

  @override
  String get acCompleteFields => 'Pick the year and the car.';

  @override
  String get alHelp =>
      'This name shows in My cars and on Home. Up to 40 characters.';

  @override
  String get alSave => 'Save';

  @override
  String get acMeterHelp =>
      'Branch readings are kept; we show the latest reading with its source.';

  @override
  String get acMeterSave => 'Save reading';

  @override
  String get acNextService => 'Next service';

  @override
  String acNextServiceKm(Object km) {
    return '$km km service';
  }

  @override
  String acKmLeft(Object km) {
    return '$km km left';
  }

  @override
  String acKmOverdue(Object km) {
    return '$km km overdue';
  }

  @override
  String get acMeterUpdate => 'Update';

  @override
  String get acMeterUpdateA11y => 'Update the odometer reading';

  @override
  String get acRenameA11y => 'Rename the car';

  @override
  String get myCarsCurrent => 'Current car';

  @override
  String get myCarsCard => 'Car card';

  @override
  String get myCarsBook => 'Book';

  @override
  String get myCarsSell => 'Sell your car';

  @override
  String get myCarsSellSub =>
      'Send its details and photos and we will contact you';

  @override
  String myCarsWarrantyUntil(String date) {
    return 'Until $date';
  }

  @override
  String myCarsNextLine(String service, String km) {
    return '$service · $km km left';
  }

  @override
  String get acNameCar => 'Name the car';

  @override
  String get acBookService => 'Book a service';

  @override
  String get signUpBarTitle => 'New account';

  @override
  String get forgotBarTitle => 'Recover access';

  @override
  String get forgotPhoneTitle => 'We\'ll send you a verification code';

  @override
  String get protDiffs => 'Differences';

  @override
  String get protInAllPackages => 'In every package';

  @override
  String protOnlyPackage(String name) {
    return '$name only';
  }

  @override
  String protAndPackages(String first, String last) {
    return '$first and $last';
  }

  @override
  String get sadadAmountRemaining => 'Remaining amount for your car';

  @override
  String get sadadAmountDeposit => 'Car deposit';

  @override
  String get sadadStep1 => 'Open your bank app and choose “SADAD”.';

  @override
  String get sadadStep2 => 'Enter the number and pay within 24 hours.';

  @override
  String get sadadStep3 => 'We confirm the payment and send you the invoice.';

  @override
  String get sadadCopied => 'Number copied';

  @override
  String get sadadCopy => 'Copy number';

  @override
  String get gatewayNote =>
      'The payment provider’s page is shown as is inside the app; we come back automatically when the payment completes.';

  @override
  String get gatewayMerchant => 'Hassan Jameel Motors';

  @override
  String get gatewayDepositPurpose => 'Reservation deposit';

  @override
  String get reserveDepositTitle => 'Pay the deposit';

  @override
  String get reserveDepositNote =>
      'Fully refundable if you cancel before signing the contract. The rest is paid after signing.';

  @override
  String get reserveContinueToPay => 'Continue to payment';

  @override
  String get depCarPrice => 'Car price incl. VAT';

  @override
  String get depRemaining => 'Remaining after signing';

  @override
  String get depNote =>
      'The deposit is deducted from the car price and fully refunded within 5 working days if you cancel before signing the contract.';

  @override
  String get depTermsPrefix => 'By paying you agree to the';

  @override
  String get depTermsLink => 'reservation terms';

  @override
  String get reservedTitle => 'Your car is reserved';

  @override
  String get reservedPaid => 'Deposit paid';

  @override
  String get reservedOrderNo => 'Order no.';

  @override
  String get reservedNext => 'To complete the purchase';

  @override
  String get reservedStep1 => 'Protection & tinting';

  @override
  String get reservedStep1Sub => 'Pick a package or skip this step';

  @override
  String get reservedStep2 => 'Contract & signing via Absher';

  @override
  String get reservedStep2Sub => 'E-signature with a code sent to your phone';

  @override
  String get reservedStep3 => 'Delivery appointment';

  @override
  String get reservedStep3Sub => 'Choose the day and time at the showroom';

  @override
  String get reservedStep4 => 'Pay the remainder';

  @override
  String get reservedStep4Sub => 'Before the delivery appointment';

  @override
  String get reservedLaterNote =>
      'You can continue now or later from “My orders”.';

  @override
  String get reservedLater => 'Later';

  @override
  String get callbackIntro =>
      'Leave your details and a sales advisor will call you during working hours.';

  @override
  String get formCarsCount => 'Number of cars';

  @override
  String get callbackFixErrors => 'Fix the highlighted fields to continue';

  @override
  String get callbackSubmit => 'Request the call';

  @override
  String get errPhone9 => 'The mobile number is 9 digits and starts with 5';

  @override
  String get hmCalcInstallment => 'Calculate your installment';

  @override
  String get hmCalcSub =>
      'Estimate the monthly payment from the down payment and term';

  @override
  String get hmFinanceAvailable => 'Financing is available on this offer';

  @override
  String get brHint => 'Pick a branch to open it in Maps.';

  @override
  String get brMaps => 'Maps';

  @override
  String get brAllContact => 'All ways to reach us';

  @override
  String get brLoadFailed => 'Couldn\'t load the branches.';

  @override
  String get brLoading => 'Loading branches';

  @override
  String get quoteFormLoading => 'Loading the form…';

  @override
  String get uploadSending => 'Uploading photos…';

  @override
  String uploadProgress(String percent) {
    return 'Uploading photos $percent%';
  }

  @override
  String get uploadCancel => 'Cancel';

  @override
  String get expiryTitle => 'Expiry dates';

  @override
  String get expiryCardTitle => 'Car reminders';

  @override
  String get expiryRegistration => 'Registration (Istimara)';

  @override
  String get expiryInsurance => 'Insurance';

  @override
  String get expiryInspection => 'Periodic inspection (Fahas)';

  @override
  String expiryDue(String item, String car, String date) {
    return '$item · $car: expires $date';
  }

  @override
  String expiryPast(String item, String car, String date) {
    return '$item · $car: expired $date';
  }

  @override
  String get expiryEdit => 'Edit dates';

  @override
  String get expiryNotSet => 'Not set';

  @override
  String get expiryClear => 'Clear';

  @override
  String get expirySave => 'Save';

  @override
  String expiryHint(String days) {
    return 'Saved on this phone only. We send you a notification $days days before each date.';
  }

  @override
  String get recallTag => 'Recall';

  @override
  String get recallTagScheduled => 'Scheduled';

  @override
  String recallTagScheduledOn(String date) {
    return 'Scheduled · $date';
  }

  @override
  String get recallTagHint => 'Opens the recall details and booking';

  @override
  String get recallSafety => 'Safety recall';

  @override
  String get recallService => 'Service campaign';

  @override
  String get recallFreeRepair => 'Free repair';

  @override
  String get recallStatusOpen => 'Open · not repaired yet';

  @override
  String recallStatusScheduled(String date) {
    return 'Repair booked for $date';
  }

  @override
  String get recallCampaignCode => 'Campaign code';

  @override
  String recallAnnounced(String date) {
    return 'Announced on $date';
  }

  @override
  String get recallRemedyPending =>
      'The fix isn\'t available yet. Book and the branch will contact you when it is.';

  @override
  String get recallBookFree => 'Book the free repair';

  @override
  String get recallBook => 'Book the repair';

  @override
  String get recallBookAgain => 'Book another time';

  @override
  String recallBannerSafety(String car) {
    return 'Safety recall on your $car';
  }

  @override
  String recallBannerNew(String car) {
    return 'New campaign for your $car';
  }

  @override
  String get recallDetails => 'Details';

  @override
  String get recallHide => 'Hide';

  @override
  String recallBookedToast(String date) {
    return 'Repair booked · $date';
  }

  @override
  String get notifKindRecall => 'Recall';

  @override
  String get notifActionBookRecall => 'Book the free repair';

  @override
  String get brRetry => 'Try again';

  @override
  String get cpcStepsTitle => 'Complete the purchase';

  @override
  String cpcProgress(Object name, Object step, Object total) {
    return 'Step $step of $total: $name';
  }

  @override
  String get cpcShortContract => 'Contract';

  @override
  String get cpcShortDelivery => 'Delivery';

  @override
  String get cpcShortPayment => 'Pay the remainder';

  @override
  String get cpcSignInTitle => 'Sign in to continue';

  @override
  String get cpcNotFoundTitle => 'We couldn’t find this reservation';

  @override
  String get buyCallDealer => 'Call us';

  @override
  String get cpcNoProtection => 'No protection';

  @override
  String get cpcNoProtectionSub => 'You can add it later from the store';

  @override
  String get cpcAfterDeposit => 'Remaining after the deposit';

  @override
  String get cpcAfterProtection => 'Remaining after protection';

  @override
  String get cpcNextContract => 'Next: contract';

  @override
  String get cpcLineCar => 'Car';

  @override
  String get cpcTotalVat => 'Total incl. VAT';

  @override
  String get cpcDepositPaid => 'Deposit paid';

  @override
  String get cpcRemaining => 'Remaining';

  @override
  String get cpcSignAbsherTitle => 'Sign via Absher';

  @override
  String get cpcSignByCode => 'Entering the code means you accept the contract';

  @override
  String get cpcPayNow => 'You pay now';

  @override
  String cpcDeliveryOn(Object when) {
    return 'Delivery $when';
  }

  @override
  String get cpcDoneTitle => 'Congratulations, the purchase is complete';

  @override
  String cpcDoneWhen(Object when) {
    return 'We hand over your car $when';
  }

  @override
  String get cpcTotalPaid => 'Total paid';

  @override
  String get cpcDoneNote =>
      'On delivery day, bring your national ID and we’ll walk you through your car’s features.';

  @override
  String pfPasswordIntro(int count) {
    return 'Choose a password of at least $count characters.';
  }

  @override
  String get pfOldPasswordLabel => 'Current password';

  @override
  String get pfOptional => '(optional)';

  @override
  String get pfOldPasswordHelper =>
      'Leave it empty if you only sign in with a verification code';

  @override
  String get pfContactIntro =>
      'Each field saves on its own. We use your mobile for verification codes and car alerts.';

  @override
  String get pfMobileLabel => 'Mobile number';

  @override
  String get pfSavePhone => 'Save mobile';

  @override
  String get pfSaveEmail => 'Save email';

  @override
  String get catSedan => 'Sedan';

  @override
  String get catSuv => 'SUV';

  @override
  String get catCoupe => 'Coupe';

  @override
  String get catCommercial => 'Commercial';

  @override
  String get catPickup => 'Pickup';

  @override
  String get catMpv => 'MPV';

  @override
  String get catHybrid => 'Hybrid';

  @override
  String get modelsOnRequest => 'On request';

  @override
  String get modelsInShowroom => 'In the showroom · request a quote';

  @override
  String get cpcDeliveryNote =>
      'Delivery takes about an hour. Bring your national ID.';

  @override
  String cpcDeliveryConfirmAt(Object when) {
    return 'Confirm delivery: $when';
  }

  @override
  String get finAbsherCardTitle => 'Fill in from Absher';

  @override
  String get finAbsherIntro =>
      'We fill in your name, ID number and mobile from Absher after verification.';

  @override
  String finAbsherOtpSent(Object phone) {
    return 'Enter the verification code Absher sent to $phone';
  }

  @override
  String get finAbsherEdit => 'Edit details';

  @override
  String get finAbsherBadOtp =>
      'The verification code is wrong. Check it and try again.';

  @override
  String get protTintWindowsTitle => 'Windows';

  @override
  String get protTintWindowsSub => 'Choose what to tint';

  @override
  String get authPasswordSubtitle => 'Enter your account password.';

  @override
  String get authSigningInAs => 'Signing in as';

  @override
  String get authChange => 'Change';

  @override
  String get forgotNewTitle => 'Choose a new password';

  @override
  String forgotNewSubtitle(int count) {
    return 'We verified your mobile. Choose a password of $count or more characters.';
  }

  @override
  String forgotStepOf(int step, int total, String name) {
    return 'Step $step of $total · $name';
  }

  @override
  String get loginPromptTitle => 'Sign in to continue';

  @override
  String get loginPromptBody =>
      'This service needs an account, so you can follow your bookings and orders in one place.';

  @override
  String get loginPromptSignUp => 'Create an account';

  @override
  String get stWidgetOnIphone => 'On iPhone';

  @override
  String get stWidgetOnAndroid => 'On Android';

  @override
  String get stGotIt => 'Got it';

  @override
  String get pfPhotoHint => 'Pinch to zoom · tap anywhere to close';

  @override
  String get pfPhotoLabel => 'Account photo';

  @override
  String modelTrimsCount(Object count) {
    return '$count trims';
  }

  @override
  String get modelPriceOnRequest => 'Price on request';

  @override
  String get modelInShowroom => 'Available in the showroom';

  @override
  String get cmpPhoto => 'Attached photo';

  @override
  String cmpPhotoOf(int index, int total) {
    return 'Attached photo · $index of $total';
  }

  @override
  String cpcResumeTitle(Object car) {
    return 'Complete buying $car';
  }

  @override
  String get cpcResumeSub => 'Deposit paid · next step: protection';

  @override
  String get pfGuestTitle => 'Welcome to Hassan Jameel';

  @override
  String get pfGuestBody =>
      'Sign in to follow your car in the workshop, keep your orders and coupons, and book faster.';

  @override
  String get pfGuestBookService => 'Book a service';

  @override
  String get pcPickupBranch => 'Pickup branch';

  @override
  String get pcCouponRow => 'Coupon';

  @override
  String pcCouponDiscount(Object code) {
    return 'Coupon discount $code';
  }

  @override
  String get pcBranchPickupLine => 'Branch pickup';

  @override
  String get pcEditContact => 'Edit contact details';

  @override
  String get mbPickDayFirst => 'Pick a day to see the free times.';

  @override
  String get hmPendingItem => 'An extra item awaits your approval';

  @override
  String get hmReadyToday => 'Ready today';

  @override
  String get hmReadyOn => 'Ready';

  @override
  String get hmReviewItem => 'Review the item';

  @override
  String cpnsActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active coupons',
      one: '1 active coupon',
    );
    return '$_temp0';
  }

  @override
  String get protScheduleTitle => 'Installation appointment';

  @override
  String get protChangePackage => 'Change package';

  @override
  String get protTimeTitle => 'Time';

  @override
  String get protConfirmSchedule => 'Confirm booking';

  @override
  String get protSpecThickness => 'Film thickness';

  @override
  String get protSpecInstall => 'Install time';

  @override
  String get csFullSpecs => 'Full specifications';

  @override
  String get csReserveCar => 'Buy now';

  @override
  String get cmpBoardTitle => 'Feedback or complaint';

  @override
  String get cmpBoardSub =>
      'Your feedback goes straight to the right team, and we reply.';

  @override
  String get cmpTypeLabel => 'Type';

  @override
  String get cmpWhatHappened => 'What happened?';

  @override
  String get cmpBodyHintShort => 'Write the details here';

  @override
  String get cmpAttachBoard => 'Attach a photo (optional)';

  @override
  String get cmpSendBoard => 'Send feedback';

  @override
  String get protWarrantyTwo => '2-year warranty';

  @override
  String get protZoneShortBumper => 'bumper';

  @override
  String get protZoneShortHandles => 'handles';

  @override
  String get protZoneShortSides => 'shoulders';

  @override
  String get protZoneAllGlass => 'all glass';

  @override
  String authOtpResendIn(String time) {
    return 'Resend in $time';
  }

  @override
  String get cmpPrevious => 'Your earlier feedback';

  @override
  String get pfNameLabel => 'Name';

  @override
  String get pfMobileShort => 'Mobile';

  @override
  String get pfAbsherVerified => 'Verified via Absher';

  @override
  String get pfAllDetails => 'All details';

  @override
  String get pfSaveChanges => 'Save changes';

  @override
  String get pfFullNameRequired => 'Enter your first and last name';

  @override
  String wnVersion(String version) {
    return 'Version $version';
  }

  @override
  String get wnItemLockScreenSub =>
      'The current stage and ready time, without opening the app.';

  @override
  String get wnItemFaceIdSub => 'Turn it on once in Settings.';

  @override
  String get wnItemApproveSub =>
      'Every extra item reaches you with its price before the work.';

  @override
  String get protYearsTwo => '2 years';

  @override
  String get authPanelTitle => 'Your car and all its services in one place';

  @override
  String get authPanelBody =>
      'Book service, follow your car in the workshop, and pay your bill from your phone.';

  @override
  String get hmNetSalary => 'Net monthly salary';

  @override
  String get hmMonthlyEstimate => 'Estimated monthly installment';

  @override
  String get hmCalcDisclaimer =>
      'Estimates only; the bank sets the final installment after approval.';

  @override
  String hmMonths(int n) {
    return '$n months';
  }

  @override
  String get pcSumLabel => 'Subtotal';

  @override
  String get pcTermsAgree => 'By paying you agree to the sale and return terms';

  @override
  String pcSavedCoupon(String amount) {
    return 'You saved $amount with the coupon';
  }

  @override
  String get cpcSignInSteps => 'After signing in you finish 4 steps';

  @override
  String mbLastServiceAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Last service $n months ago',
      one: 'Last service a month ago',
      zero: 'Last service this month',
    );
    return '$_temp0';
  }

  @override
  String get hmSalesCallback =>
      'A sales advisor will contact you to confirm availability and the final price.';

  @override
  String get partsWarranty => 'Warranty';

  @override
  String get partsWarrantyDealer => 'Dealer warranty';

  @override
  String get mbServiceType => 'Service type';

  @override
  String get mbConfirmWide => 'Confirm booking';

  @override
  String get hmSwitchCar => 'Switch car';

  @override
  String get mbDueNow => 'Due now';

  @override
  String get mbSubRepair =>
      'Describe the issue; the technician quotes before starting';

  @override
  String get mbSubInspect => 'A technician finds the cause before any repair';

  @override
  String get mbSubBody => 'Attach photos of the damage for a closer estimate';

  @override
  String mbIncludes(String name, String items) {
    return '$name includes: $items';
  }

  @override
  String get hmBookOther => 'Another time';

  @override
  String hmForCar(String car) {
    return 'For $car';
  }

  @override
  String get storeSubWide => 'Cars, parts, protection, service and finance';

  @override
  String get storeSearchHintWide => 'Search for a car, part or package';

  @override
  String get calOfferFromTomorrow => 'Offer bookings start tomorrow.';

  @override
  String get protSavingBundles => 'Saving bundles';

  @override
  String get protSingleServices => 'Single services';

  @override
  String get protAddons => 'Add-ons';

  @override
  String get stLockShort => 'App lock';

  @override
  String get stLockNotHere => 'Not available on this phone';

  @override
  String get mbAfterInspection => 'After inspection';

  @override
  String get homeLoading => 'Loading your home';

  @override
  String get homeNoCarTitle => 'Add your car to start';

  @override
  String get homeNoCarBody =>
      'With the VIN or a photo of the registration. Then we remind you of service and show the parts and offers that fit your car.';

  @override
  String get cpcDonePlace => 'Delivery location';

  @override
  String trlNowIn(String car) {
    return '$car is now in';
  }

  @override
  String trlLiveStage(int n, int total) {
    return 'Live · stage $n of $total';
  }

  @override
  String get trlToday => 'Today';

  @override
  String trlWorkOrderNo(String no) {
    return 'Work order $no';
  }

  @override
  String get trlStageReceivedShort => 'Received';

  @override
  String get trlStageReadyShort => 'Ready';

  @override
  String get trlStageDeliveredShort => 'Delivery';

  @override
  String get trlCall => 'Call';

  @override
  String get trlMessage => 'Message';

  @override
  String get trlDueNow => 'Due now';

  @override
  String get trlTotalVat => 'Total incl. VAT';

  @override
  String get trlPayNoWait => 'Pay now and pick up without waiting';

  @override
  String trlWithItemAfter(String item, String amount) {
    return 'With the $item after you approve: $amount';
  }

  @override
  String get trlPayApple => 'Pay with Apple Pay';

  @override
  String get wsdAwaitingApproval => 'Awaiting your approval';

  @override
  String get wsdReviewApprove => 'Review & approve';

  @override
  String get wsdRejectShort => 'Decline';

  @override
  String get wsdApproveShort => 'Approve';

  @override
  String get wsdLineInProgress => 'In progress';

  @override
  String wsdPendingCount(int n) {
    return '$n awaiting your approval';
  }

  @override
  String get foldCarNowIn => 'Your car is now at';

  @override
  String modelOffersFor(String name) {
    return 'Offers on the $name';
  }

  @override
  String modelOffersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers',
      one: '1 offer',
    );
    return '$_temp0';
  }

  @override
  String partsFitsOn(String car) {
    return 'Fits $car';
  }

  @override
  String get specsCompare => 'Compare';

  @override
  String get mbAddExtras => 'Add odometer reading or a note';

  @override
  String get fwStepPersonalFull => 'Your details';

  @override
  String get fwStepSend => 'Send and follow up';

  @override
  String get fwPrivacyNote =>
      'We send your details only to the chosen bank to review your request.';

  @override
  String get homeHello => 'Hello';

  @override
  String homeHelloName(String name) {
    return 'Hello $name';
  }

  @override
  String get homeNoCarYet => 'No car added yet';

  @override
  String get homeNoCarCars => 'Cars';

  @override
  String get homeNoCarParts => 'Spare parts';

  @override
  String get hmEmailHint => 'Add it if you like';

  @override
  String get hmAddLaterHint => 'Add it later';

  @override
  String get hmNoteHint => 'e.g. I prefer pick-up before noon';

  @override
  String get hmRequestNo => 'Request number';

  @override
  String get fwMonthlyObligations => 'Monthly obligations';

  @override
  String get shareCopied => 'Link copied';

  @override
  String get modelShare => 'Share';

  @override
  String hmOfferLine(String offer) {
    return 'Offer: $offer';
  }

  @override
  String get csVatOr => 'VAT incl. · or';

  @override
  String get csPerMonthEst => '/mo (estimate)';

  @override
  String get csTrim => 'Grade';

  @override
  String get cpcRailDeposit => 'Reservation & deposit';

  @override
  String get cpcRailProtection => 'Protection';

  @override
  String get cpcRailPayment => 'Payment';

  @override
  String get cpcRailReceive => 'Handover';

  @override
  String get cpcAmounts => 'Amounts';

  @override
  String get cpcLineProtection => 'Protection';

  @override
  String get cpcLineTotal => 'Total';

  @override
  String cpcOrderRef(String id) {
    return 'Order $id';
  }

  @override
  String get cpcViewPdf => 'View PDF';

  @override
  String get cpcSignSentTo =>
      'We sent the code to your Absher-registered mobile';

  @override
  String cpcReadyFrom(String date) {
    return 'Your car is ready for delivery from $date';
  }

  @override
  String cpcResendIn(String time) {
    return 'Resend in $time';
  }

  @override
  String get cpcSignFootnote =>
      'By signing you accept the contract terms. Next: the delivery appointment.';

  @override
  String get cpcSignFootnoteNext => 'Next: the delivery appointment.';

  @override
  String pfCouponsActive(int count) {
    return '$count active';
  }

  @override
  String get storePartsForCar => 'Parts for your car';

  @override
  String storePartsFitsCar(String car) {
    return 'Fits your $car';
  }

  @override
  String storeOnlineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cars available online',
      one: '1 car available online',
    );
    return '$_temp0';
  }

  @override
  String get homeOfferForCar => 'Offer for your car';

  @override
  String get pcPayHeading => 'Payment';

  @override
  String get pcAllCoupons => 'All coupons';

  @override
  String get pcCouponApplied => 'Applied';

  @override
  String get pcCouponLocked => 'Not active yet';

  @override
  String pcCouponAddToUnlock(String amount) {
    return 'Add parts worth $amount to activate it';
  }

  @override
  String pcCouponEnds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String get offTypeCarsChip => 'Cars';

  @override
  String get offTypeCarsSection => 'Car offers';

  @override
  String get offTypeCarsLabel => 'Cars';

  @override
  String get offTypeMaintChip => 'Maintenance';

  @override
  String get offTypeMaintSection => 'Maintenance offers';

  @override
  String get offTypeMaintLabel => 'Maintenance';

  @override
  String get offTypePartsChip => 'Parts';

  @override
  String get offTypePartsSection => 'Parts offers';

  @override
  String get offTypePartsLabel => 'Parts';

  @override
  String get storeSearchModel => 'Search models';

  @override
  String pcForCar(String car) {
    return 'For $car';
  }

  @override
  String cartPartsForCar(String car) {
    return 'Parts for your $car';
  }

  @override
  String get pdTitle => 'Your order is confirmed';

  @override
  String pdPaidVia(String amount, String method) {
    return 'You paid $amount via $method.';
  }

  @override
  String pdPaidViaEmail(String amount, String method) {
    return 'You paid $amount via $method, and we emailed you the invoice.';
  }

  @override
  String get pdPickup => 'Pickup';

  @override
  String get pdReadyAt => 'Ready for pickup';

  @override
  String get pdNotify => 'We\'ll notify you when your order is ready.';

  @override
  String get pdTrack => 'Track order';

  @override
  String get offlineBanner => 'No internet connection';

  @override
  String get offlineRetryShort => 'Retry';

  @override
  String offlineUpdatedAt(String when) {
    return 'Last updated $when';
  }

  @override
  String get linkNotFoundTitle => 'We couldn\'t find this page';

  @override
  String get linkNotFoundBody =>
      'The link may have changed, or what it points to is no longer available.';

  @override
  String get linkNotFoundHome => 'Back to home';

  @override
  String get linkItemGone => 'This is no longer available in the app';

  @override
  String get draftResumeTitle => 'Continue where you left off';

  @override
  String get draftResumeBody =>
      'We saved what you entered in this request on your phone.';

  @override
  String get draftResume => 'Continue';

  @override
  String get draftDiscard => 'Start over';

  @override
  String get offlineStoreTitle => 'Couldn\'t load the store';

  @override
  String get offlineHomeTitle => 'Couldn\'t load home';

  @override
  String get offlineBody =>
      'Check your internet connection and try again. Your cart and favourites are saved on your device.';

  @override
  String get ordGuestWhatTitle => 'What you can track here';

  @override
  String get ordGuestMaint => 'Maintenance';

  @override
  String get ordGuestMaintSub =>
      'Your car\'s workshop stages, extra items and the invoice';

  @override
  String get ordGuestBuy => 'Purchase';

  @override
  String get ordGuestBuySub =>
      'The deposit and the steps to complete your car purchase';

  @override
  String get ordGuestFin => 'Finance';

  @override
  String get ordGuestFinSub =>
      'Your request\'s status with the bank until it replies';

  @override
  String get ordGuestParts => 'Parts';

  @override
  String get ordGuestPartsSub => 'Spare-part orders and the pickup date';

  @override
  String get mbHaveAccount => 'Have an account?';

  @override
  String get mbHaveAccountBody =>
      'Sign in to pick from your saved cars and follow the service directly.';

  @override
  String get mbEnterCar => 'Enter your car details';

  @override
  String get mbMeterHint =>
      'We suggest the service that\'s due based on the model and odometer.';

  @override
  String get pcMyCoupons => 'All my coupons';

  @override
  String pcCouponOff(String code) {
    return '$code discount';
  }

  @override
  String pcSavedWith(String amount, String code) {
    return 'You saved $amount with $code';
  }

  @override
  String pcFitsCar(String car) {
    return 'Fits $car';
  }

  @override
  String get jcFree => 'Free';

  @override
  String get storeProtCatPackages => 'Protection packages';

  @override
  String get storeProtCatPackagesSub => 'Nano-ceramic for the body';

  @override
  String get storeProtCatTintSub => 'Cuts heat by up to 60%';

  @override
  String get storeProtCatPpf => 'PPF protection';

  @override
  String get storeProtCatPpfSub => 'Front end and mirrors';

  @override
  String get storeProtCatTint => 'Tint';

  @override
  String get storeProtVatIncluded => 'VAT included';

  @override
  String get storeProtViewAllSub => 'All packages and add-ons';

  @override
  String get protCarSheetNote =>
      'We show the packages and prices for the car you pick.';

  @override
  String get protPickCarFirst => 'Pick the car first';

  @override
  String get pdGenuine => 'Genuine part';

  @override
  String get pdVinVerified => 'Checked against your registered car\'s VIN';

  @override
  String get pdInstallTitle => 'Fit it at your service visit';

  @override
  String get pdInstallSub => 'The technician fits it at your next visit';

  @override
  String get pdInstallIncluded => 'Price includes fitting';

  @override
  String get pdOfferCaption => 'Offer on this part';

  @override
  String get pdOfferFreeInstall => 'Free fitting with the offer';

  @override
  String pdOfferDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left',
      one: '1 day left',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String get pcInstallLine => '+ Fitting at your service visit';

  @override
  String pdReadyFrom(String day, String time) {
    return '$day, from $time';
  }

  @override
  String get buyDoneInvoiceNotReady =>
      'The invoice isn\'t ready yet. We\'ll email it as soon as it\'s issued.';

  @override
  String get pmBrandMada => 'mada';

  @override
  String get pmBrandVisa => 'Visa';

  @override
  String get pmBrandMaster => 'Mastercard';

  @override
  String pmSavedCard(String brand) {
    return 'Saved: $brand ';
  }

  @override
  String get partsSortPopular => 'Most ordered';

  @override
  String cmpTlWith(String role) {
    return 'With the $role';
  }

  @override
  String get cmpBranchManager => 'branch manager';

  @override
  String cmpExpectedBy(String when) {
    return 'Expected by $when';
  }

  @override
  String cmpExpectedWithin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Expected within $n business days',
      one: 'Expected within 1 business day',
    );
    return '$_temp0';
  }

  @override
  String partsKitDue(String km) {
    return 'Due for the $km km service';
  }

  @override
  String get partsKitTitle => 'Genuine service kit';

  @override
  String get partsKitAdded => 'Kit added to your cart';

  @override
  String get partsKitInCart => 'In cart';

  @override
  String partsKitA11y(String title, String price, String before) {
    return '$title, $price SAR instead of $before';
  }

  @override
  String get partsCarOfferCaption => 'Offer on your car\'s parts';

  @override
  String partsCarOfferFits(String car) {
    return 'Covers $car';
  }

  @override
  String get partsCarOfferFreeInstall => 'Free fitting';

  @override
  String ofkPieces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parts',
      one: '1 part',
    );
    return '$_temp0';
  }

  @override
  String get ofkInKit => 'in the kit';

  @override
  String ofkPickupHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String get ofkForPickup => 'to pickup';

  @override
  String get ofkInsteadOf => 'instead of ';

  @override
  String get ofkCouponCode => 'Coupon code';

  @override
  String get ofkAutoApplied => 'Applied automatically in the cart';

  @override
  String get ofkBranches => 'Participating branches';

  @override
  String get ofkAfterDiscount => 'After discount';

  @override
  String get ofkShopKit => 'Shop the kit';

  @override
  String ofkCaption(String type, String days) {
    return '$type · $days';
  }

  @override
  String get ofDiscountWord => 'off';

  @override
  String get mbGuestDueTitle => 'Your car\'s due service';

  @override
  String get gcInWorkshop => 'In the workshop now';

  @override
  String gcReadyAt(String time) {
    return 'Ready $time';
  }

  @override
  String gcServiceIn(String km, String left) {
    return '$km km service in $left km';
  }

  @override
  String gcServiceOverdue(String km, String over) {
    return '$km km service, $over km overdue';
  }

  @override
  String hmCarReadyToday(String time) {
    return 'your car is ready today at $time';
  }

  @override
  String hmCarReadyOn(String day, String time) {
    return 'your car is ready $day at $time';
  }

  @override
  String jcReadyAtHour(String time) {
    return 'Ready at $time';
  }

  @override
  String dashLastInvoice(String title) {
    return 'Last invoice · $title';
  }

  @override
  String get dashLastInvoiceTitle => 'Last invoice';

  @override
  String get pfNewsToday => 'New today';

  @override
  String pcPickupTodayAfter(String time) {
    return 'Today after $time';
  }

  @override
  String pcPickupTomorrowAfter(String time) {
    return 'Tomorrow after $time';
  }

  @override
  String pcPickupFromReady(String branch, String when) {
    return 'Pickup at $branch · ready $when';
  }

  @override
  String get partsOnOrder => 'On order';

  @override
  String get partsPickupToday => 'pickup today';

  @override
  String partsWithinDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'within $n days',
      one: 'within 1 day',
    );
    return '$_temp0';
  }

  @override
  String homeTileKit(String km) {
    return '$km km kit';
  }

  @override
  String get homeTileInstead => 'instead of';

  @override
  String get mbDoneNote =>
      'We\'ll remind you a day before. On the day of your visit, follow your car in the app and on the lock screen.';

  @override
  String get partsInStockOnlyPhone => 'In stock only';

  @override
  String get offTypeFinanceChip => 'Finance';

  @override
  String get offTypeFinanceSection => 'Finance offers';

  @override
  String get offTypeFinanceLabel => 'Finance';

  @override
  String get offTypeProtectionChip => 'Protection';

  @override
  String get offTypeProtectionSection => 'Protection offers';

  @override
  String get offTypeProtectionPartsSection => 'Protection & parts';

  @override
  String get offFinanceAnnualRate => 'annual rate';

  @override
  String get offFinanceMaxMonths => 'months max';

  @override
  String offFinanceDownFrom(String pct) {
    return 'Down payment from $pct';
  }

  @override
  String get offFinanceMonthlyFrom => 'Monthly from';

  @override
  String offFinanceCarMonthlyFrom(String car) {
    return '$car monthly from';
  }

  @override
  String get jcRateVisit => 'Rate your visit';

  @override
  String get jcBackHome => 'Back to home';

  @override
  String jcPickupFrom(String branch) {
    return 'Pick up your car from $branch';
  }

  @override
  String dashWarrantyUntil(String year) {
    return 'Until $year';
  }

  @override
  String get dashWarranty => 'Warranty';

  @override
  String hmWarrantyEndsSoon(String date) {
    return 'Warranty ends $date · book a check before it ends';
  }

  @override
  String get mbNextService => 'Next: choose the service';

  @override
  String get partsGuestSignInHintKit =>
      'and we\'ll show the maintenance kit that\'s due';

  @override
  String get foldDirections => 'Directions';

  @override
  String get foldPrepay => 'Pay ahead';

  @override
  String foldReplyIn(int n) {
    return 'Replies within $n min';
  }

  @override
  String get dashActiveCoupon => 'Active coupon';

  @override
  String dashCouponEndsAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ends in $count days',
      one: 'Ends in 1 day',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String get dashInWorkshopShort => 'In the workshop';

  @override
  String get storeOffersTitle => 'Store offers';

  @override
  String get storeOffersSub => 'Limited-time car and service offers';

  @override
  String get hmServiceHistory => 'Service history';

  @override
  String get hmServiceHistorySub => 'Your past visits and invoices';

  @override
  String hmServiceHistoryKm(String km) {
    return 'at $km km';
  }

  @override
  String schedMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String schedWhicheverFirst(String km, String months) {
    return 'At $km km or $months, whichever comes first';
  }

  @override
  String get schedPassed => 'Past';

  @override
  String get schedReplacements => 'Replace';

  @override
  String get schedInspections => 'Inspect';

  @override
  String get schedOtherItems => 'Other items';

  @override
  String schedBookInterval(String km) {
    return 'Book the $km km package';
  }

  @override
  String get schedAddReading =>
      'Add your odometer reading to find your next service';

  @override
  String get schedAddReadingCta => 'Add reading';

  @override
  String schedGeneric(String brand) {
    return 'General $brand schedule';
  }

  @override
  String get schedIntervals => 'Service intervals';

  @override
  String get cpSearch => 'Search models';

  @override
  String get cpCurrent => 'Current models';

  @override
  String get cpOld => 'Previous models';

  @override
  String get cpNoMatch => 'No model matches your search';

  @override
  String get cpSedan => 'Sedans';

  @override
  String get cpSuv => 'SUVs';

  @override
  String get cpCoupe => 'Sports & coupes';

  @override
  String get cpMpv => 'Family (MPV)';

  @override
  String get cpCommercial => 'Commercial & pickups';

  @override
  String get cpOther => 'Other models';

  @override
  String get svcPlanTitle => 'Maintenance schedule';

  @override
  String get svcPlanOpenA11y => 'Opens the maintenance schedule';

  @override
  String get svcPlanLoadFailed => 'We couldn\'t load the maintenance schedule.';

  @override
  String svcPlanBook(String km) {
    return 'Book the $km km service';
  }

  @override
  String get svcPlanDueNow => 'Due now';

  @override
  String get svcPlanNeedsReading =>
      'Add your odometer reading to see how far you are from it.';

  @override
  String get svcPlanPastPlanTitle => 'You\'ve passed the published schedule';

  @override
  String get svcPlanPastPlanBody =>
      'Your car is past the last service in its published schedule. Book a visit and the branch will advise your next service.';

  @override
  String get svcPlanPastPlanShort => 'Past the published schedule';

  @override
  String get svcPlanPastPlanAdvise =>
      'The branch will advise your next service.';

  @override
  String get svcPlanNoPlan =>
      'There\'s no published maintenance schedule for this model yet. Book a visit and the branch will advise.';

  @override
  String svcPlanOverdueSentence(String km) {
    return '$km km overdue.';
  }

  @override
  String get svcPlanProgressA11y => 'Progress to the next service';

  @override
  String get svcPlanOdometerNone => 'No odometer reading yet';

  @override
  String svcPlanOdometerByBranch(String date) {
    return 'Recorded at your visit on $date';
  }

  @override
  String svcPlanOdometerByYou(String date) {
    return 'You entered it on $date';
  }

  @override
  String get svcPlanAddReading => 'Add reading';

  @override
  String get svcPlanBasisTitle => 'Work out my next service from';

  @override
  String get svcPlanBasisLast => 'My last service';

  @override
  String get svcPlanBasisOdo => 'My odometer';

  @override
  String svcPlanBasisLastHint(String km) {
    return 'The service after your last one with us ($km km).';
  }

  @override
  String svcPlanBasisOdoHint(String km) {
    return 'The first service at or after your odometer reading ($km km) that isn\'t done yet.';
  }

  @override
  String get svcPlanBasisNoLast =>
      'No periodic service with us on record yet, so it\'s worked out from your odometer.';

  @override
  String get svcPlanLastTitle => 'Last service with us';

  @override
  String get svcPlanLastNone => 'No periodic service with us on record yet.';

  @override
  String svcPlanLastAtKm(String km) {
    return 'at $km km';
  }

  @override
  String get svcPlanStepsTitle => 'Service schedule';

  @override
  String get svcPlanStepsSub => 'Every service in your car\'s plan, by mileage';

  @override
  String get svcPlanStepDone => 'Done with us';

  @override
  String svcPlanStepDoneWithUs(String date) {
    return 'Done with us · $date';
  }

  @override
  String get svcPlanStepPassed => 'Passed';

  @override
  String get svcPlanStepNotRecorded => 'Not on record with us';

  @override
  String get svcPlanStepNext => 'Next';

  @override
  String svcPlanStepIn(String km) {
    return 'In $km km';
  }

  @override
  String get partsGuestAllTrims => 'All trims';

  @override
  String get partsGuestTrimOptional => 'Trim (optional)';

  @override
  String get shLoadFailed => 'We couldn\'t load your service history.';

  @override
  String get shEmpty =>
      'No previous services with us on record for this car yet.';

  @override
  String shCount(String count) {
    return '$count visits';
  }

  @override
  String get shVisit => 'Service visit';

  @override
  String get shLatest => 'Latest';

  @override
  String get shSar => 'SAR';

  @override
  String svcPlanOdoFromService(String km) {
    return 'At last service $km km';
  }

  @override
  String svcPlanOdometerByService(String date) {
    return 'From your last service with us on $date';
  }

  @override
  String get galZoomHint => 'Pinch or double-tap to zoom';

  @override
  String get galPhotosTab => 'Photos';

  @override
  String get galColorsTab => 'Colours';

  @override
  String bioSignInWith(String method) {
    return 'Sign in with $method';
  }

  @override
  String bioContinueAs(String name) {
    return 'Continue as $name';
  }

  @override
  String get bioReason => 'Sign in to Hassan Jameel';

  @override
  String get bioOrCode => 'or sign in with a code';

  @override
  String get bioRevoked =>
      'Face ID / fingerprint sign-in is no longer set up on this phone. Sign in with the code, then turn it on again in Settings.';

  @override
  String get secSignInSetupFailed =>
      'The lock is on, but signing in with Face ID / fingerprint couldn\'t be set up. Try again later.';

  @override
  String get offersValidity => 'Offer period';

  @override
  String offersValidFromTo(String from, String to) {
    return '$from – $to';
  }

  @override
  String offersValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get offersImagesA11y => 'Offer images';

  @override
  String get carCardOfferChip => 'Offer';

  @override
  String get carCardOrFrom => 'or from';

  @override
  String get carCardPerMonth => '/mo';

  @override
  String get carOffersHeading => 'Offers on this car';

  @override
  String get carOfferSave => 'Save';

  @override
  String carOnlineStock(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Available online: $count cars',
      one: 'Available online: 1 car',
    );
    return '$_temp0';
  }

  @override
  String get carAboutModel => 'About the model';

  @override
  String get carFinanceIt => 'Finance';

  @override
  String get offersSaveWord => 'Save';

  @override
  String offersSavingA11y(String amount, int pct) {
    return 'Save $amount riyals, $pct percent';
  }

  @override
  String get offersCoversYourCar => 'Covers your car';

  @override
  String offersNotYourCar(String car, String range) {
    return 'Doesn\'t cover your car ($car) — covers $range';
  }

  @override
  String offersNotYourCarShort(String car) {
    return 'Doesn\'t cover your car ($car)';
  }

  @override
  String offersNotStarted(String date) {
    return 'The offer starts on $date';
  }

  @override
  String get offersPricesNoteHidden =>
      'Our advisor confirms the final price when we contact you.';

  @override
  String get offersPkgIncludes => 'Includes';

  @override
  String get ofkCouponFailed =>
      'The offer code couldn\'t be applied, so the total below has no offer discount.';

  @override
  String get ofkCartTotal => 'Cart total';

  @override
  String get ofkGoToCart => 'Continue to cart';

  @override
  String get ofkNoStacking =>
      'One coupon per order; it can’t be combined with another coupon.';

  @override
  String pcCouponRemoved(String code) {
    return 'Coupon $code was removed because the cart changed and it no longer applies.';
  }

  @override
  String get copiedGeneric => 'Copied';

  @override
  String copyLabel(String label) {
    return 'Copy $label';
  }

  @override
  String copiedLabel(String label) {
    return '$label copied';
  }

  @override
  String get cpyVin => 'VIN';

  @override
  String get cpyPlate => 'Plate number';

  @override
  String get cpyOrderNo => 'Order number';

  @override
  String get cpyRequestNo => 'Request number';

  @override
  String get cpyJobCardNo => 'Job card number';

  @override
  String get cpyBookingRef => 'Booking reference';

  @override
  String get cpySadadNo => 'SADAD number';

  @override
  String get cpyInvoiceNo => 'Invoice number';

  @override
  String get cpyTaxNo => 'Tax number';

  @override
  String get cpyPaymentRef => 'Payment reference';

  @override
  String get cpyFinanceReqNo => 'Finance request number';

  @override
  String get cpyTicketNo => 'Ticket number';

  @override
  String get cpyComplaintNo => 'Complaint number';

  @override
  String get cpyCouponCode => 'Code';

  @override
  String get cpyIban => 'IBAN';

  @override
  String get cpyPhone => 'Phone number';

  @override
  String get cpyReference => 'Reference number';

  @override
  String ofnMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more offers',
      one: '1 more offer',
    );
    return '$_temp0';
  }

  @override
  String get carBenefitsHeading => 'Benefits included with this car';

  @override
  String get carBenefitsOtherOffers => 'More offers on this car';

  @override
  String carBenefitsA11y(String list) {
    return 'Benefits: $list';
  }

  @override
  String get carBenefitWorth => 'Worth';

  @override
  String carBenefitFinanceRate(String rate) {
    return '$rate% financing';
  }

  @override
  String get carBenefitNoDownPayment => 'No down payment';

  @override
  String get carBenefitFreeMaintenance => 'Free maintenance';

  @override
  String carBenefitFreeMaintenanceFor(String span) {
    return 'Free maintenance for $span';
  }

  @override
  String carBenefitMaintenanceDiscount(String pct) {
    return '$pct% off maintenance';
  }

  @override
  String get carBenefitWarranty => 'Extended warranty';

  @override
  String carBenefitWarrantyFor(String span) {
    return 'Extended warranty for $span';
  }

  @override
  String carBenefitWarrantyPlainFor(String span) {
    return 'Warranty for $span';
  }

  @override
  String get carBenefitFreeProtection => 'Free protection';

  @override
  String get carBenefitFreeTint => 'Free tint';

  @override
  String carBenefitProtectionDiscount(String pct) {
    return '$pct% off protection';
  }

  @override
  String carBenefitYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String carBenefitMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String carBenefitVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
    );
    return '$_temp0';
  }

  @override
  String carBenefitKm(String km) {
    return '$km km';
  }

  @override
  String get cpColorInPrice => 'Included in the price';

  @override
  String cpColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colours',
      one: '1 colour',
    );
    return '$_temp0';
  }

  @override
  String cpModelPhotos(int count) {
    return 'Model photos · $count';
  }

  @override
  String get cpRealPhotos => 'This car\'s photos';

  @override
  String cpRealPhotosCount(int count) {
    return 'This car\'s photos · $count';
  }

  @override
  String get cpRealCaption => 'Photos of this exact car';

  @override
  String get cpStockNumber => 'Stock no.';

  @override
  String get cpRealEmptyTitle => 'This car\'s photos are coming soon';

  @override
  String get cpRealEmptyBody =>
      'The branch uploads photos of this exact car (by its VIN) before delivery. Until then you see the model photos.';

  @override
  String cpRealPhotoN(int index, int count) {
    return 'Photo $index of $count';
  }

  @override
  String cpRealViewerTitle(int index, int count) {
    return 'This car\'s photos · $index / $count';
  }

  @override
  String get cpRealViewerNote => 'A real photo of this car';

  @override
  String get cpRealSetsLabel => 'Choose the car and colour';

  @override
  String cpRealSetN(int index) {
    return 'Car $index';
  }

  @override
  String get cpAboutOpenModel => 'All model details';

  @override
  String get cpAboutEmpty => 'No description for this model yet.';

  @override
  String get cpShowroomOnly =>
      'In the showroom only for now — we confirm the price and availability when we call you.';

  @override
  String get cpNotOnline => 'Not available online yet';

  @override
  String get cpBuyNow => 'Buy now';

  @override
  String cpAvailableInColor(String color) {
    return 'Available in $color';
  }

  @override
  String cpAvailableAsTrim(String trim, String color) {
    return 'Available as $trim in $color';
  }

  @override
  String cpViewOnlineCars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View the $count cars available online',
      one: 'View the car available online',
    );
    return '$_temp0';
  }

  @override
  String get cpOnlineNoPrice =>
      'Available to buy online — its price shows in the checkout steps.';

  @override
  String get cpBuyOnlineSub => 'Available to buy online';

  @override
  String carBenefitInSalesOffer(String benefit, String offer) {
    return '$benefit with the «$offer» purchase offer';
  }

  @override
  String carBenefitWithPurchase(String benefit) {
    return '$benefit with the car purchase';
  }

  @override
  String get ksEngine => 'Engine';

  @override
  String get ksPower => 'Power (hp)';

  @override
  String get ksTorque => 'Torque';

  @override
  String get ksTransmission => 'Transmission';

  @override
  String get ksDrive => 'Drive';

  @override
  String get ksEconomy => 'Fuel economy';

  @override
  String get ksSeats => 'Seats';

  @override
  String get ksFuel => 'Fuel';

  @override
  String get specsCompareTrims => 'Compare trims';

  @override
  String get specsSearchHint => 'Search the specifications';

  @override
  String get specsNoMatch => 'No specification matches your search.';

  @override
  String get specsIncluded => 'Included';

  @override
  String get specsDiffOnly => 'Differences only';

  @override
  String get specsShowAll => 'All specifications';

  @override
  String get specsCompareNote =>
      'Only the specifications the trims\' data sends appear here.';

  @override
  String get specsNoDifference =>
      'The trims do not differ in the available specifications.';

  @override
  String specsRowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String ksCylinders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cylinders',
      one: '1 cylinder',
    );
    return '$_temp0';
  }

  @override
  String galPhotoOf(int index, int count) {
    return 'Photo $index of $count';
  }

  @override
  String galViewAll(int count) {
    return 'View all photos ($count)';
  }

  @override
  String get galAllPhotos => 'All photos';

  @override
  String get galGroupExterior => 'Exterior';

  @override
  String get galGroupInterior => 'Interior';

  @override
  String get galGroupDetails => 'Details';

  @override
  String carGeneralOffersHeading(int count) {
    return 'General finance and purchase offers ($count)';
  }

  @override
  String cpInterior(String name) {
    return 'Interior: $name';
  }

  @override
  String get cpDownPaymentFrom => 'Lowest finance down payment';

  @override
  String get cpReservationDeposit => 'Reservation deposit';

  @override
  String carPurchaseOffersHeading(int count) {
    return 'Purchase offers on this car ($count)';
  }

  @override
  String get cpMoreSpecs => 'Show specifications';

  @override
  String get clBudgetTitle => 'Your monthly budget';

  @override
  String clUpTo(String amount) {
    return 'Up to $amount';
  }

  @override
  String clUpToMonthly(String amount) {
    return 'up to $amount/month';
  }

  @override
  String get clAllBudgets => 'all budgets';

  @override
  String get clHasOffer => 'Has an offer';

  @override
  String get clOnline => 'Online';

  @override
  String clCars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cars',
      one: '1 car',
    );
    return '$_temp0';
  }

  @override
  String clRealChip(int count) {
    return 'Real photos · $count';
  }

  @override
  String get clSort => 'Sort';

  @override
  String get clSortTitle => 'Sort by';

  @override
  String get clSortBest => 'Best match';

  @override
  String get clSortPriceAsc => 'Price: low to high';

  @override
  String get clSortPriceDesc => 'Price: high to low';

  @override
  String get clSortMonthly => 'Monthly: low to high';

  @override
  String get clSortNewest => 'Model year: newest';

  @override
  String get clSortNote =>
      'Cars without a price or a monthly figure come last. The order applies at once.';

  @override
  String get hPendingPayTitle => 'Order awaiting payment';

  @override
  String get hPendingPayBody =>
      'You already have an unpaid order for this car. Complete its payment instead of starting a new order.';

  @override
  String get hPendingPayCta => 'Complete payment';

  @override
  String hCartRemoved(String car) {
    return '$car removed from your cart';
  }

  @override
  String get hWhatsNew => 'What\'s new';

  @override
  String get hSendFeedback => 'Send feedback';

  @override
  String get hFeedbackSubject => 'App feedback';

  @override
  String get hFeedbackIntro => 'Write your feedback here:';

  @override
  String get hShare => 'Share';

  @override
  String get hShareEstimate => 'Share estimate';

  @override
  String get hSignUpIdWhy =>
      'We use your ID number to verify you through Absher and create your account.';

  @override
  String hCartPriceChanged(String old) {
    return 'Price changed · was $old';
  }

  @override
  String get hCartUnavailable => 'No longer available online';

  @override
  String get mbCallBranch => 'Call the branch';

  @override
  String get trlVisitAbout => 'About this visit';

  @override
  String get trlOdometerIn => 'Odometer at check-in';

  @override
  String get trlYouReported => 'What you reported';

  @override
  String trlPaidSoFar(String amount) {
    return 'Paid so far $amount';
  }

  @override
  String get finReqDownPayment => 'Down payment';

  @override
  String get finReqTerm => 'Term';

  @override
  String get finReqTeamNote => 'Note from our finance team';

  @override
  String get cntFollowUs => 'Follow us';

  @override
  String paAvailableAt(String branch) {
    return 'In stock at $branch';
  }

  @override
  String paFewLeftAt(int count, String branch) {
    return 'Only $count left at $branch';
  }

  @override
  String paNotAtBranch(String branch) {
    return 'Not in stock at $branch';
  }

  @override
  String get paUnavailable => 'Not in stock at our branches right now';

  @override
  String paAvailableIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Available in $days days',
      one: 'Available in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get paOtherBranches => 'Other branches';

  @override
  String paDeliveryDays(int days, String city) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Delivered in $days days to $city',
      one: 'Delivered in 1 day to $city',
    );
    return '$_temp0';
  }

  @override
  String paDeliveryRange(int min, int max, String city) {
    return 'Delivered in $min–$max days to $city';
  }

  @override
  String paDeliveryHours(int hours, String city) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Delivered within $hours hours to $city',
      one: 'Delivered within 1 hour to $city',
    );
    return '$_temp0';
  }

  @override
  String paNoDeliveryTo(String city) {
    return 'No delivery estimate for $city yet';
  }

  @override
  String get paPickCity => 'Choose your city';

  @override
  String get paCityTitle => 'Delivery city';

  @override
  String get consentTitle => 'Help us improve the app';

  @override
  String get consentBody =>
      'We collect anonymous usage data (never your name or number) to improve the experience. You can change this in Settings.';

  @override
  String get consentAccept => 'Agree';

  @override
  String get consentDecline => 'No, thanks';

  @override
  String get stShareUsage => 'Share usage data';

  @override
  String get stShareUsageCaption => 'Anonymous, never your name or number';

  @override
  String get woAmountDue => 'Amount due';

  @override
  String get acStagePaymentShort => 'Payment';

  @override
  String get woStageProcessing => 'In progress';

  @override
  String get opPhaseAwaitingDocs => 'Awaiting documents';

  @override
  String get opPhaseCompleted => 'Completed';

  @override
  String get opUploadDocs => 'Upload documents';

  @override
  String get rcPreviewBadge => 'Preview';

  @override
  String get rcPreviewBadgeA11y =>
      'Preview mode is on: unpublished content is shown';

  @override
  String get rcPreviewExit => 'End preview';

  @override
  String get rcPreviewExitCaption => 'Show published content only';

  @override
  String get rcPreviewStarted => 'Preview started';

  @override
  String get rcPreviewInvalid => 'This preview link isn\'t valid';

  @override
  String get rcPopupClose => 'Close';

  @override
  String get rcNoticeDismiss => 'Hide notice';

  @override
  String get rcNoticeA11y => 'Notice';

  @override
  String get rcUpdateTitle => 'Update the app to continue';

  @override
  String get rcUpdateBody =>
      'A newer version of the app is needed to keep using its services.';

  @override
  String get rcUpdateNow => 'Update now';

  @override
  String get rcUpdateSoft => 'A newer version of the app is available';

  @override
  String get rcUpdateSoftAction => 'Update';

  @override
  String get rcUpdateSoftDismiss => 'Not now';

  @override
  String get rcStoreOpenFailed =>
      'Couldn\'t open the store. Update the app from the App Store or Google Play.';

  @override
  String get rcUnavailableTitle => 'This service is temporarily unavailable';

  @override
  String get rcUnavailableBody =>
      'You can keep using the rest of the app meanwhile.';

  @override
  String get rcUnavailableHome => 'Back to Home';

  @override
  String get rcSplashSkip => 'Skip';

  @override
  String get rcGreetingThanks => 'Thank you';

  @override
  String get rcOccasionLook => 'Occasion look';

  @override
  String get rcUsualLook => 'Back to my usual look';

  @override
  String get rcUsualLookDone => 'Back to your usual look';

  @override
  String get protPayTitle => 'Payment';

  @override
  String get protYourBooking => 'Your booking';

  @override
  String get protSumPackage => 'Package';

  @override
  String get protSumCar => 'Car';

  @override
  String get protSumWhen => 'Appointment';

  @override
  String get protSumEdit => 'Edit';

  @override
  String get mhWhatsIncluded => 'What does the package include?';

  @override
  String get mhCarSchedule => 'Your car\'s service plan';

  @override
  String mhNextKm(Object km) {
    return 'Next: $km km';
  }

  @override
  String get mhSelfAdded => 'Added by you';

  @override
  String mhOdoBranch(Object km) {
    return 'Last odometer reading $km km by the branch';
  }

  @override
  String mhOdoYours(Object km) {
    return 'Last odometer reading $km km from you';
  }

  @override
  String get mhUpdateIt => 'Update';

  @override
  String get mhBook => 'Book';

  @override
  String get mhNoPmTitle => 'We don\'t know its next service yet';

  @override
  String get mhNoPmBodyNeutral =>
      'Enter the odometer reading so the branch can set the service that is due and when.';

  @override
  String get mhNoPmBody =>
      'We have no service record for it. Enter the odometer reading so the branch can set the service that is due and when.';

  @override
  String get mhEnterReading => 'Enter the odometer reading';

  @override
  String get mhBookChooseSelf => 'Book a service and choose it yourself';

  @override
  String get mhWhyNoDate => 'Why is no date shown?';

  @override
  String get mhWhyNoDate1 =>
      'We don\'t show estimated kilometres or months: the next service comes from the branch record or from an odometer reading.';

  @override
  String get mhWhyNoDate2 =>
      'Need help? Our advisor will set the right service for you.';

  @override
  String get mhNoVisitsTitle => 'No visits recorded yet';

  @override
  String get mhNoVisitsBody =>
      'Your visits to Hassan Jameel branches will appear here.';

  @override
  String mhOdoKm(Object km) {
    return '$km km';
  }

  @override
  String get pcCartTitle => 'Parts cart';

  @override
  String pcCartFor(Object car) {
    return 'For $car · branch pickup';
  }

  @override
  String storeSearchAllN(Object n) {
    return 'All $n';
  }

  @override
  String storeSearchCarsN(Object n) {
    return 'Cars $n';
  }

  @override
  String storeSearchPartsN(Object n) {
    return 'Parts $n';
  }

  @override
  String storeSearchServicesN(Object n) {
    return 'Services $n';
  }

  @override
  String favSavedCount(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n saved cars',
      one: '1 saved car',
    );
    return '$_temp0';
  }

  @override
  String notifUnreadLine(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n unread',
      one: '1 unread',
    );
    return '$_temp0 · read when you open its page';
  }

  @override
  String get notifMarkAllRead => 'Mark all read';

  @override
  String cfCompareBanks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Compare $count banks',
      one: 'Calculate your instalment',
    );
    return '$_temp0';
  }

  @override
  String get cfBestBank => 'Best bank for you:';

  @override
  String cfRate(String rate) {
    return 'rate $rate';
  }

  @override
  String get cfTerm => 'Term';

  @override
  String cfYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get fbModeCalc => 'Calculate instalment';

  @override
  String get fbModeBudget => 'My monthly budget';

  @override
  String get fbQuestion => 'How much do you want to pay a month?';

  @override
  String get fbEstimate => 'estimate';

  @override
  String fbCarsWithin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cars within your budget',
      one: '1 car within your budget',
      zero: 'No cars within your budget',
    );
    return '$_temp0';
  }

  @override
  String get fbInStore => 'In the store';

  @override
  String get fbNote =>
      'The instalment is an estimate; the bank confirms it after your request.';

  @override
  String get lmCarPriceNote =>
      'Estimate from the car price and the bank\'s settings';

  @override
  String get cfNoPriceTitle => 'Calculate your monthly instalment';

  @override
  String cfNoPriceBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'This car is priced on request. Enter the price from your quote to estimate the instalment with $count banks.',
      one:
          'This car is priced on request. Enter the price from your quote to estimate the instalment.',
    );
    return '$_temp0';
  }

  @override
  String get cfNoPriceCta => 'Enter the price and calculate';

  @override
  String get fhCalcPriceLabel => 'Car price incl. VAT';

  @override
  String get fhCalcPriceHint => 'e.g. your quoted price';

  @override
  String get fhCalcPriceEmpty =>
      'Enter the car price to see each bank\'s monthly instalment.';

  @override
  String get offersDetailsNav => 'Offer details';

  @override
  String get docsTitle => 'Car documents and reminders';

  @override
  String docsEndsOn(String date) {
    return 'Ends $date · we remind you a month before';
  }

  @override
  String get docsAddHint => 'Add the expiry date and we\'ll remind you';

  @override
  String get docsAddInspection =>
      'Add the date · and book an inspection before it';

  @override
  String get docsReminderOn => 'Reminder ✓';

  @override
  String get docsAdd => 'Add';

  @override
  String get docsLocalNote =>
      'Dates are kept on this phone only and used for reminders.';

  @override
  String get offersOfferPrice => 'Offer price';

  @override
  String fhCalcMonthlyWith(String bank) {
    return 'Monthly with $bank';
  }

  @override
  String get ksUnitHp => 'hp';

  @override
  String get ksUnitSeats => 'seats';

  @override
  String get ksUnitKmL => 'km/L';

  @override
  String get finNoPricedCars =>
      'No cars with finance prices for this brand right now.';

  @override
  String finBankOfferFrom(String rate) {
    return 'Offers from $rate on selected cars';
  }

  @override
  String finOfferUntil(String date) {
    return 'until $date';
  }

  @override
  String finCarOfferRate(String rate) {
    return 'Offer $rate';
  }

  @override
  String listShowAllCount(int count) {
    return 'Show all ($count)';
  }

  @override
  String get listShowLess => 'Show less';

  @override
  String listShowMoreA11y(int count, String items) {
    return 'Show $count more: $items';
  }

  @override
  String storeOfferSlideA11y(int n, int total, String title) {
    return 'Offer $n of $total: $title';
  }

  @override
  String get bkMyBookings => 'My bookings';

  @override
  String get bkEntryTitle => 'Offer and service bookings';

  @override
  String get bkEntrySub => 'See the status of each booking';

  @override
  String bkEntryActive(int count) {
    return 'Active: $count';
  }

  @override
  String get bkFilterAll => 'All';

  @override
  String get bkFilterOffers => 'Offers';

  @override
  String get bkFilterMaint => 'Service';

  @override
  String get bkKindOffer => 'Offer booking';

  @override
  String get bkKindMaint => 'Service booking';

  @override
  String bkRef(String ref) {
    return 'Booking no. $ref';
  }

  @override
  String get bkRefLabel => 'Booking number';

  @override
  String get bkSlot => 'Appointment';

  @override
  String get bkBranch => 'Branch';

  @override
  String get bkCar => 'Car';

  @override
  String get bkRequestedOn => 'Requested';

  @override
  String get bkEmptyTitle => 'No bookings yet';

  @override
  String get bkEmptyBody =>
      'Offer and service bookings you send show here with their status.';

  @override
  String get bkBrowseOffers => 'Browse offers';

  @override
  String get bkDetailTitle => 'Booking details';

  @override
  String get bkProgress => 'Booking status';

  @override
  String get bkStageReceived => 'Received';

  @override
  String get bkStageContacted => 'We contacted you';

  @override
  String get bkStageConfirmed => 'Confirmed';

  @override
  String get bkStageVisited => 'Visit done';

  @override
  String get bkStageMissed => 'Missed appointment';

  @override
  String get bkStageCancelled => 'Cancelled';

  @override
  String get bkTimeline => 'Booking history';

  @override
  String get bkSmsSent => 'We sent you a message';

  @override
  String get bkCancel => 'Cancel booking';

  @override
  String get bkCancelTitle => 'Cancel this booking?';

  @override
  String get bkCancelBody => 'You can tell us why (optional).';

  @override
  String get bkCancelReasonHint => 'Reason (optional)';

  @override
  String get bkCancelKeep => 'Keep booking';

  @override
  String get bkCancelConfirm => 'Cancel booking';

  @override
  String get bkCancelDone => 'Booking cancelled';

  @override
  String get bkCancelFailed => 'Could not cancel the booking. Try again.';

  @override
  String get bkRebook => 'Book again';

  @override
  String get bkNotFoundTitle => 'Booking not found';

  @override
  String get bkNotFoundBody =>
      'It can take a few minutes to show. All your bookings are in My bookings.';

  @override
  String get bkOpenList => 'View my bookings';

  @override
  String get bkTrackThis => 'Track my booking';
}
