import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @onboardingTermsLead.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to the'**
  String get onboardingTermsLead;

  /// No description provided for @onboardingTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get onboardingTermsLink;

  /// No description provided for @cmpTrackOne.
  ///
  /// In en, this message translates to:
  /// **'Complaint status'**
  String get cmpTrackOne;

  /// No description provided for @cmpTicketLabel.
  ///
  /// In en, this message translates to:
  /// **'Ticket no.'**
  String get cmpTicketLabel;

  /// No description provided for @cmpTlReceived.
  ///
  /// In en, this message translates to:
  /// **'We received your note'**
  String get cmpTlReceived;

  /// No description provided for @cmpTlResolve.
  ///
  /// In en, this message translates to:
  /// **'Resolution and follow-up with you'**
  String get cmpTlResolve;

  /// No description provided for @cmpTlClose.
  ///
  /// In en, this message translates to:
  /// **'Closed and rated'**
  String get cmpTlClose;

  /// No description provided for @cmpBranchReply.
  ///
  /// In en, this message translates to:
  /// **'Branch reply'**
  String get cmpBranchReply;

  /// No description provided for @cmpReplyToBranch.
  ///
  /// In en, this message translates to:
  /// **'Reply to the branch'**
  String get cmpReplyToBranch;

  /// No description provided for @cmpOpenTicket.
  ///
  /// In en, this message translates to:
  /// **'Open ticket'**
  String get cmpOpenTicket;

  /// No description provided for @acFieldCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get acFieldCar;

  /// No description provided for @acFieldModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get acFieldModel;

  /// No description provided for @pfDelBeforeTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you delete your account'**
  String get pfDelBeforeTitle;

  /// No description provided for @pfDelPoint1.
  ///
  /// In en, this message translates to:
  /// **'Your cars\' service history stays with the branch for warranty purposes.'**
  String get pfDelPoint1;

  /// No description provided for @pfDelPoint2.
  ///
  /// In en, this message translates to:
  /// **'Your coupons and open requests are cancelled.'**
  String get pfDelPoint2;

  /// No description provided for @pfDelPoint3.
  ///
  /// In en, this message translates to:
  /// **'You can create a new account at any time.'**
  String get pfDelPoint3;

  /// No description provided for @pfDelRetention.
  ///
  /// In en, this message translates to:
  /// **'We delete your data within 30 days under the Personal Data Protection Law.'**
  String get pfDelRetention;

  /// No description provided for @pfDelConsent.
  ///
  /// In en, this message translates to:
  /// **'I understand that deleting the account is permanent and cannot be undone.'**
  String get pfDelConsent;

  /// No description provided for @pfDelForever.
  ///
  /// In en, this message translates to:
  /// **'Delete my account permanently'**
  String get pfDelForever;

  /// No description provided for @pfDelBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get pfDelBack;

  /// No description provided for @authSignInPhoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number and we\'ll send you a verification code.'**
  String get authSignInPhoneSubtitle;

  /// No description provided for @authSignInWithPassword.
  ///
  /// In en, this message translates to:
  /// **'Sign in with password'**
  String get authSignInWithPassword;

  /// No description provided for @authSignInWithCode.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get authSignInWithCode;

  /// No description provided for @authCreateAccountCta.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get authCreateAccountCta;

  /// No description provided for @finStepBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get finStepBank;

  /// No description provided for @finStepPersonal.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get finStepPersonal;

  /// No description provided for @finStepWork.
  ///
  /// In en, this message translates to:
  /// **'Work & income'**
  String get finStepWork;

  /// No description provided for @finStepDocs.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get finStepDocs;

  /// No description provided for @finNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next: {label}'**
  String finNextStep(String label);

  /// No description provided for @finStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}: {label}'**
  String finStepOf(int n, int total, String label);

  /// No description provided for @finEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'A preliminary estimate; the bank confirms the final installment after approval.'**
  String get finEstimateNote;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number or email to continue.'**
  String get authSignInSubtitle;

  /// No description provided for @authBrowseAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Browse as guest'**
  String get authBrowseAsGuest;

  /// No description provided for @authOtpChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change mobile number'**
  String get authOtpChangeNumber;

  /// No description provided for @authOtpVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get authOtpVerify;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Hassan Jameel'**
  String get appTitle;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get onboardingSignIn;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingTerms.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our Terms of Service'**
  String get onboardingTerms;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get authWelcomeBack;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to your account'**
  String get authLoginSubtitle;

  /// No description provided for @authEmailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email, phone or identity'**
  String get authEmailOrPhone;

  /// No description provided for @authEmailOrPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'05xxxxxxxx / you@example.com'**
  String get authEmailOrPhoneHint;

  /// No description provided for @authContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get authContinue;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get authForgotPassword;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authOr.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get authOr;

  /// No description provided for @authContinueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get authContinueAsGuest;

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccount;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authSignUp;

  /// No description provided for @authInvalidAccess.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email, phone, or identity number.'**
  String get authInvalidAccess;

  /// No description provided for @authRequiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get authRequiredField;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authInvalidEmail;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get authInvalidCredentials;

  /// No description provided for @authOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the verification code'**
  String get authOtpTitle;

  /// No description provided for @authOtpSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 4-digit code to'**
  String get authOtpSentTo;

  /// No description provided for @authOtpInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid verification code.'**
  String get authOtpInvalid;

  /// No description provided for @otpVerifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Verified successfully'**
  String get otpVerifiedTitle;

  /// No description provided for @otpValidFor.
  ///
  /// In en, this message translates to:
  /// **'Code valid for {time}'**
  String otpValidFor(String time);

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'The code has expired — request a new one.'**
  String get otpExpired;

  /// No description provided for @otpWrongRetry.
  ///
  /// In en, this message translates to:
  /// **'Wrong code. Enter it again exactly as it arrived in the message.'**
  String get otpWrongRetry;

  /// No description provided for @otpIncorrectTitle.
  ///
  /// In en, this message translates to:
  /// **'Incorrect code'**
  String get otpIncorrectTitle;

  /// No description provided for @otpIncorrectHint.
  ///
  /// In en, this message translates to:
  /// **'Check the code and tap to try again.'**
  String get otpIncorrectHint;

  /// No description provided for @otpVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get otpVerifying;

  /// No description provided for @otpVerifiedShort.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get otpVerifiedShort;

  /// No description provided for @otpCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'{count}-digit verification code'**
  String otpCodeLabel(int count);

  /// No description provided for @mediaModelPhotoMissing.
  ///
  /// In en, this message translates to:
  /// **'Model photo not available'**
  String get mediaModelPhotoMissing;

  /// No description provided for @authOtpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get authOtpResend;

  /// No description provided for @authBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get authBack;

  /// No description provided for @authDevOtpHint.
  ///
  /// In en, this message translates to:
  /// **'Dev OTP: {code}'**
  String authDevOtpHint(String code);

  /// No description provided for @absherTitle.
  ///
  /// In en, this message translates to:
  /// **'Register with Absher'**
  String get absherTitle;

  /// No description provided for @absherStep1.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 2 — complete Absher verification'**
  String get absherStep1;

  /// No description provided for @absherStep2.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 2 — confirm the Absher code'**
  String get absherStep2;

  /// No description provided for @absherLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get absherLanguage;

  /// No description provided for @absherArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get absherArabic;

  /// No description provided for @absherEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get absherEnglish;

  /// No description provided for @absherIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity number'**
  String get absherIdentity;

  /// No description provided for @absherMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get absherMobile;

  /// No description provided for @absherBirthdate.
  ///
  /// In en, this message translates to:
  /// **'Birth date'**
  String get absherBirthdate;

  /// No description provided for @absherBirthdateHint.
  ///
  /// In en, this message translates to:
  /// **'1995-05'**
  String get absherBirthdateHint;

  /// No description provided for @absherRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get absherRegister;

  /// No description provided for @absherOtpSent.
  ///
  /// In en, this message translates to:
  /// **'We sent an Absher verification code to your registered mobile.'**
  String get absherOtpSent;

  /// No description provided for @absherConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm OTP'**
  String get absherConfirm;

  /// No description provided for @absherInvalidIdentity.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid identity number.'**
  String get absherInvalidIdentity;

  /// No description provided for @absherInvalidMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile must be 9 digits (e.g. 5xxxxxxxx).'**
  String get absherInvalidMobile;

  /// No description provided for @absherInvalidBirthdate.
  ///
  /// In en, this message translates to:
  /// **'Birth date must be YYYY-MM (e.g. 1995-05).'**
  String get absherInvalidBirthdate;

  /// No description provided for @absherFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete Absher registration.'**
  String get absherFailed;

  /// No description provided for @absherOtpInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid or expired OTP.'**
  String get absherOtpInvalid;

  /// No description provided for @absherSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired, please try again.'**
  String get absherSessionExpired;

  /// No description provided for @absherHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I have an account — sign in'**
  String get absherHaveAccount;

  /// No description provided for @authSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get authSessionExpired;

  /// No description provided for @authRegisteredNotice.
  ///
  /// In en, this message translates to:
  /// **'Account created via Absher — sign in with your mobile number.'**
  String get authRegisteredNotice;

  /// No description provided for @authNotFoundNotice.
  ///
  /// In en, this message translates to:
  /// **'No account found for these details — create a new one.'**
  String get authNotFoundNotice;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotTitle;

  /// No description provided for @forgotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the mobile number registered with us. After verifying, you can set a new password or sign in with Face ID.'**
  String get forgotSubtitle;

  /// No description provided for @forgotPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get forgotPhone;

  /// No description provided for @forgotSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send the code'**
  String get forgotSendCode;

  /// No description provided for @forgotSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the code. Check the number.'**
  String get forgotSendFailed;

  /// No description provided for @forgotNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get forgotNewPassword;

  /// No description provided for @forgotConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get forgotConfirmPassword;

  /// No description provided for @forgotSave.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get forgotSave;

  /// No description provided for @forgotFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update password.'**
  String get forgotFailed;

  /// No description provided for @forgotDoneNotice.
  ///
  /// In en, this message translates to:
  /// **'Password updated — sign in.'**
  String get forgotDoneNotice;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get authPasswordsDontMatch;

  /// No description provided for @authInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Saudi phone number (05xxxxxxxx)'**
  String get authInvalidPhone;

  /// No description provided for @authNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet connection and try again.'**
  String get authNetworkError;

  /// No description provided for @authGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authGenericError;

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get homeWelcome;

  /// No description provided for @homeGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get homeGuest;

  /// No description provided for @homeOnlineStore.
  ///
  /// In en, this message translates to:
  /// **'Online Store'**
  String get homeOnlineStore;

  /// No description provided for @homeOnlineStoreSub.
  ///
  /// In en, this message translates to:
  /// **'Buy your car online with home delivery'**
  String get homeOnlineStoreSub;

  /// No description provided for @homeViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get homeViewAll;

  /// No description provided for @homeMeetTheModels.
  ///
  /// In en, this message translates to:
  /// **'Meet the models'**
  String get homeMeetTheModels;

  /// No description provided for @homeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeAll;

  /// No description provided for @homeProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection & Shading'**
  String get homeProtection;

  /// No description provided for @homeProtectionDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep the factory shine with advanced shading and protective coatings.'**
  String get homeProtectionDesc;

  /// No description provided for @homeSelectCar.
  ///
  /// In en, this message translates to:
  /// **'Select Car'**
  String get homeSelectCar;

  /// No description provided for @homeSelectModel.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get homeSelectModel;

  /// No description provided for @homeServiceType.
  ///
  /// In en, this message translates to:
  /// **'Service Type'**
  String get homeServiceType;

  /// No description provided for @homeCheckAvailability.
  ///
  /// In en, this message translates to:
  /// **'Check Availability'**
  String get homeCheckAvailability;

  /// No description provided for @homeSpareParts.
  ///
  /// In en, this message translates to:
  /// **'Genuine spare parts'**
  String get homeSpareParts;

  /// No description provided for @homeSparePartsSub.
  ///
  /// In en, this message translates to:
  /// **'Find parts compatible with your vehicle'**
  String get homeSparePartsSub;

  /// No description provided for @homeAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get homeAddToCart;

  /// No description provided for @homeUsedCars.
  ///
  /// In en, this message translates to:
  /// **'Trusted used cars'**
  String get homeUsedCars;

  /// No description provided for @homeUsedCarsSub.
  ///
  /// In en, this message translates to:
  /// **'Some inspected by Hassan Jameel'**
  String get homeUsedCarsSub;

  /// No description provided for @homeUsedCarsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cars listed yet — be the first to list yours.'**
  String get homeUsedCarsEmpty;

  /// No description provided for @homeListYourCar.
  ///
  /// In en, this message translates to:
  /// **'List your car'**
  String get homeListYourCar;

  /// No description provided for @homeInspected.
  ///
  /// In en, this message translates to:
  /// **'Inspected by Hassan Jameel'**
  String get homeInspected;

  /// No description provided for @homeMaintenanceSpecials.
  ///
  /// In en, this message translates to:
  /// **'Maintenance Specials'**
  String get homeMaintenanceSpecials;

  /// No description provided for @homeMaintenanceSpecialsSub.
  ///
  /// In en, this message translates to:
  /// **'Keep your car in peak condition'**
  String get homeMaintenanceSpecialsSub;

  /// No description provided for @homeVehicleOffers.
  ///
  /// In en, this message translates to:
  /// **'Drive home with an offer'**
  String get homeVehicleOffers;

  /// No description provided for @homeBuyNow.
  ///
  /// In en, this message translates to:
  /// **'Buy Now'**
  String get homeBuyNow;

  /// No description provided for @homeBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get homeBook;

  /// No description provided for @homeViewOffer.
  ///
  /// In en, this message translates to:
  /// **'View offer'**
  String get homeViewOffer;

  /// No description provided for @homeReserveNow.
  ///
  /// In en, this message translates to:
  /// **'Reserve Now'**
  String get homeReserveNow;

  /// No description provided for @homeDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Ends today} =1{1 day left} other{{count} days left}}'**
  String homeDaysLeft(int count);

  /// No description provided for @homeFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get homeFrom;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'SAR'**
  String get currency;

  /// No description provided for @homeContactForPrice.
  ///
  /// In en, this message translates to:
  /// **'Contact for price'**
  String get homeContactForPrice;

  /// No description provided for @homeComingSoonFeature.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get homeComingSoonFeature;

  /// No description provided for @homeErrorRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the page. Tap to retry.'**
  String get homeErrorRetry;

  /// No description provided for @stateErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get stateErrorTitle;

  /// No description provided for @stateErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get stateErrorBody;

  /// No description provided for @stateRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get stateRetry;

  /// No description provided for @stateLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more · Try again'**
  String get stateLoadMoreFailed;

  /// No description provided for @stateShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get stateShowAll;

  /// No description provided for @homeSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get homeSignOut;

  /// No description provided for @homeThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get homeThemeMode;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get settingsLanguage;

  /// No description provided for @brandToyota.
  ///
  /// In en, this message translates to:
  /// **'Toyota'**
  String get brandToyota;

  /// No description provided for @brandLexus.
  ///
  /// In en, this message translates to:
  /// **'Lexus'**
  String get brandLexus;

  /// No description provided for @storeModelsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} models available to buy now'**
  String storeModelsCount(int count);

  /// No description provided for @storeFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get storeFilters;

  /// No description provided for @storeSearchModelOrTrim.
  ///
  /// In en, this message translates to:
  /// **'Search a model or trim'**
  String get storeSearchModelOrTrim;

  /// No description provided for @storeOffersNow.
  ///
  /// In en, this message translates to:
  /// **'On offer now'**
  String get storeOffersNow;

  /// No description provided for @storeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search for a car'**
  String get storeSearch;

  /// No description provided for @osHeroGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}'**
  String osHeroGreeting(String name);

  /// No description provided for @osHeroGreetingGuest.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get osHeroGreetingGuest;

  /// No description provided for @osHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Find your perfect car'**
  String get osHeroTitle;

  /// No description provided for @storePriceUpTo.
  ///
  /// In en, this message translates to:
  /// **'Price up to'**
  String get storePriceUpTo;

  /// No description provided for @storeCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get storeCategories;

  /// No description provided for @storeColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get storeColor;

  /// No description provided for @storeAllColors.
  ///
  /// In en, this message translates to:
  /// **'All colors'**
  String get storeAllColors;

  /// No description provided for @storeClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get storeClearFilters;

  /// No description provided for @storeApplyFilters.
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get storeApplyFilters;

  /// No description provided for @storeNoResults.
  ///
  /// In en, this message translates to:
  /// **'No cars match your filters.'**
  String get storeNoResults;

  /// No description provided for @storeAvailableOnline.
  ///
  /// In en, this message translates to:
  /// **'Available online'**
  String get storeAvailableOnline;

  /// No description provided for @storeFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get storeFrom;

  /// No description provided for @carVatPlates.
  ///
  /// In en, this message translates to:
  /// **'Incl. 15% VAT and plates'**
  String get carVatPlates;

  /// No description provided for @storeVatNote.
  ///
  /// In en, this message translates to:
  /// **'Inclusive of 15% VAT, License plate and Registration fees'**
  String get storeVatNote;

  /// No description provided for @storeAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get storeAddToCart;

  /// No description provided for @cartAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get cartAdded;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cartTitle;

  /// No description provided for @cartMakePayment.
  ///
  /// In en, this message translates to:
  /// **'Make Payment'**
  String get cartMakePayment;

  /// No description provided for @cartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty — browse the online store.'**
  String get cartEmpty;

  /// No description provided for @cartBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse cars'**
  String get cartBrowse;

  /// No description provided for @cartTabVehicles.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get cartTabVehicles;

  /// No description provided for @cartTabParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get cartTabParts;

  /// No description provided for @favTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favTitle;

  /// No description provided for @favEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet — tap the heart on any car.'**
  String get favEmpty;

  /// No description provided for @favLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your saved cars. Check your connection and try again.'**
  String get favLoadFailed;

  /// No description provided for @favGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This car is no longer available'**
  String get favGoneTitle;

  /// No description provided for @favGoneRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get favGoneRemove;

  /// No description provided for @favGoneSimilar.
  ///
  /// In en, this message translates to:
  /// **'Similar cars available now'**
  String get favGoneSimilar;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @drawerSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get drawerSettings;

  /// No description provided for @sheetPickColor.
  ///
  /// In en, this message translates to:
  /// **'Pick a color'**
  String get sheetPickColor;

  /// No description provided for @sheetFinancingOptions.
  ///
  /// In en, this message translates to:
  /// **'Financing options'**
  String get sheetFinancingOptions;

  /// No description provided for @sheetPickBank.
  ///
  /// In en, this message translates to:
  /// **'Pick a bank'**
  String get sheetPickBank;

  /// No description provided for @sheetBanksCount.
  ///
  /// In en, this message translates to:
  /// **'{count} banks offer financing for this vehicle.'**
  String sheetBanksCount(int count);

  /// No description provided for @bankMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get bankMonthly;

  /// No description provided for @bankDown.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get bankDown;

  /// No description provided for @bankAdminFees.
  ///
  /// In en, this message translates to:
  /// **'Admin fees'**
  String get bankAdminFees;

  /// No description provided for @bankTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get bankTotal;

  /// No description provided for @bankMonths.
  ///
  /// In en, this message translates to:
  /// **'{count} MONTHS'**
  String bankMonths(int count);

  /// No description provided for @sheetHowToBuy.
  ///
  /// In en, this message translates to:
  /// **'How would you like to buy this car?'**
  String get sheetHowToBuy;

  /// No description provided for @sheetSelectYourCar.
  ///
  /// In en, this message translates to:
  /// **'Select your car'**
  String get sheetSelectYourCar;

  /// No description provided for @sheetLearnMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get sheetLearnMore;

  /// No description provided for @sheetNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get sheetNext;

  /// No description provided for @ghHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Your new car starts here'**
  String get ghHeroTitle;

  /// Guest home hero fallback subtitle: the ACTIVE brand only (Toyota app never names Lexus).
  ///
  /// In en, this message translates to:
  /// **'Discover {brand} vehicles and finance offers'**
  String ghHeroSubtitle(String brand);

  /// No description provided for @ghBrowseCars.
  ///
  /// In en, this message translates to:
  /// **'Browse Cars'**
  String get ghBrowseCars;

  /// No description provided for @ghCalcFinance.
  ///
  /// In en, this message translates to:
  /// **'Calculate Finance'**
  String get ghCalcFinance;

  /// No description provided for @ghQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get ghQuickActions;

  /// No description provided for @ghBookMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Book Service'**
  String get ghBookMaintenance;

  /// No description provided for @ghCarOffers.
  ///
  /// In en, this message translates to:
  /// **'Car Offers'**
  String get ghCarOffers;

  /// No description provided for @ghMaintOffers.
  ///
  /// In en, this message translates to:
  /// **'Service Offers'**
  String get ghMaintOffers;

  /// No description provided for @ghSpareParts.
  ///
  /// In en, this message translates to:
  /// **'Spare Parts'**
  String get ghSpareParts;

  /// No description provided for @ghBrowseByType.
  ///
  /// In en, this message translates to:
  /// **'Browse Cars'**
  String get ghBrowseByType;

  /// No description provided for @ghCarsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} cars'**
  String ghCarsCount(int count);

  /// No description provided for @ghFinanceOffers.
  ///
  /// In en, this message translates to:
  /// **'Finance Offers'**
  String get ghFinanceOffers;

  /// No description provided for @ghServices.
  ///
  /// In en, this message translates to:
  /// **'Hassan Jameel Services'**
  String get ghServices;

  /// No description provided for @ghSvcMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get ghSvcMaintenance;

  /// No description provided for @ghSvcProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection & Shading'**
  String get ghSvcProtection;

  /// No description provided for @ghSvcParts.
  ///
  /// In en, this message translates to:
  /// **'Spare Parts'**
  String get ghSvcParts;

  /// No description provided for @ghSvcFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get ghSvcFinance;

  /// No description provided for @ghLoginBenefit.
  ///
  /// In en, this message translates to:
  /// **'Sign in to track your car, bookings, invoices and your exclusive offers.'**
  String get ghLoginBenefit;

  /// No description provided for @ghLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'This service needs an account — sign in to track your bookings and orders.'**
  String get ghLoginRequired;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// No description provided for @tabGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get tabGallery;

  /// No description provided for @tabSpecs.
  ///
  /// In en, this message translates to:
  /// **'Specs'**
  String get tabSpecs;

  /// No description provided for @tabFeatures.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get tabFeatures;

  /// No description provided for @tabComparison.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get tabComparison;

  /// No description provided for @modelsPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get modelsPrice;

  /// No description provided for @modelsTrims.
  ///
  /// In en, this message translates to:
  /// **'Trims & Prices'**
  String get modelsTrims;

  /// No description provided for @modelsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data available for this model.'**
  String get modelsNoData;

  /// No description provided for @specYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get specYear;

  /// No description provided for @specHp.
  ///
  /// In en, this message translates to:
  /// **'Horsepower'**
  String get specHp;

  /// No description provided for @specFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get specFuel;

  /// No description provided for @specSeats.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get specSeats;

  /// No description provided for @specCylinders.
  ///
  /// In en, this message translates to:
  /// **'Cylinders'**
  String get specCylinders;

  /// No description provided for @methodReserveTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick purchase'**
  String get methodReserveTitle;

  /// No description provided for @methodReserveBadge.
  ///
  /// In en, this message translates to:
  /// **'Best choice'**
  String get methodReserveBadge;

  /// No description provided for @methodSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get methodSignIn;

  /// No description provided for @methodRefundable.
  ///
  /// In en, this message translates to:
  /// **'Refundable'**
  String get methodRefundable;

  /// No description provided for @methodFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get methodFree;

  /// No description provided for @methodReserveB1.
  ///
  /// In en, this message translates to:
  /// **'The fastest way to receive your car'**
  String get methodReserveB1;

  /// No description provided for @methodReserveB2.
  ///
  /// In en, this message translates to:
  /// **'Locks the price until you complete the purchase'**
  String get methodReserveB2;

  /// No description provided for @methodReserveB3.
  ///
  /// In en, this message translates to:
  /// **'The car is held for you for one working day'**
  String get methodReserveB3;

  /// No description provided for @methodFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply for finance'**
  String get methodFinanceTitle;

  /// No description provided for @methodFinanceB1.
  ///
  /// In en, this message translates to:
  /// **'Initial approval from the bank'**
  String get methodFinanceB1;

  /// No description provided for @methodFinanceB2.
  ///
  /// In en, this message translates to:
  /// **'A variety of options that fit your income'**
  String get methodFinanceB2;

  /// No description provided for @methodFinanceB3.
  ///
  /// In en, this message translates to:
  /// **'A finance team helps you step by step'**
  String get methodFinanceB3;

  /// No description provided for @methodContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a callback'**
  String get methodContactTitle;

  /// No description provided for @methodContactB1.
  ///
  /// In en, this message translates to:
  /// **'A sales advisor calls you during working hours'**
  String get methodContactB1;

  /// No description provided for @methodContactB2.
  ///
  /// In en, this message translates to:
  /// **'Walks you through the car and the best offers'**
  String get methodContactB2;

  /// No description provided for @sheetTerms.
  ///
  /// In en, this message translates to:
  /// **'I have read the terms & conditions and privacy policy.'**
  String get sheetTerms;

  /// No description provided for @sheetContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get sheetContinue;

  /// No description provided for @formApplicant.
  ///
  /// In en, this message translates to:
  /// **'Customer type'**
  String get formApplicant;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'required'**
  String get fieldRequired;

  /// No description provided for @fieldOptional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get fieldOptional;

  /// No description provided for @wzTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy this car'**
  String get wzTitle;

  /// No description provided for @wzStepCar.
  ///
  /// In en, this message translates to:
  /// **'Car and how to buy'**
  String get wzStepCar;

  /// No description provided for @wzStepDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get wzStepDetails;

  /// No description provided for @wzStepPay.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get wzStepPay;

  /// No description provided for @wzCash.
  ///
  /// In en, this message translates to:
  /// **'Cash with a deposit'**
  String get wzCash;

  /// No description provided for @wzFinance.
  ///
  /// In en, this message translates to:
  /// **'Bank finance'**
  String get wzFinance;

  /// No description provided for @wzCallback.
  ///
  /// In en, this message translates to:
  /// **'Request a call'**
  String get wzCallback;

  /// No description provided for @wzHowBuy.
  ///
  /// In en, this message translates to:
  /// **'How would you like to buy?'**
  String get wzHowBuy;

  /// No description provided for @wzYourData.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get wzYourData;

  /// No description provided for @wzYourDataSub.
  ///
  /// In en, this message translates to:
  /// **'From your account · used for the contract and Absher later'**
  String get wzYourDataSub;

  /// No description provided for @wzEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get wzEdit;

  /// No description provided for @wzReserveCta.
  ///
  /// In en, this message translates to:
  /// **'Buy with a deposit'**
  String get wzReserveCta;

  /// No description provided for @wzStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String wzStepOf(int n, int total);

  /// No description provided for @usTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage profiles'**
  String get usTitle;

  /// No description provided for @usProfileHeat.
  ///
  /// In en, this message translates to:
  /// **'High heat'**
  String get usProfileHeat;

  /// No description provided for @usProfileCoast.
  ///
  /// In en, this message translates to:
  /// **'Coastal areas'**
  String get usProfileCoast;

  /// No description provided for @usProfileHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get usProfileHybrid;

  /// No description provided for @usProfileLow.
  ///
  /// In en, this message translates to:
  /// **'Limited use'**
  String get usProfileLow;

  /// No description provided for @usProfileOffroad.
  ///
  /// In en, this message translates to:
  /// **'Desert and rough roads'**
  String get usProfileOffroad;

  /// No description provided for @usProfileSport.
  ///
  /// In en, this message translates to:
  /// **'Track driving'**
  String get usProfileSport;

  /// No description provided for @usProfileTow.
  ///
  /// In en, this message translates to:
  /// **'Towing and loads'**
  String get usProfileTow;

  /// No description provided for @usProfileFleet.
  ///
  /// In en, this message translates to:
  /// **'Fleets and long distances'**
  String get usProfileFleet;

  /// No description provided for @usShortHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat'**
  String get usShortHeat;

  /// No description provided for @usShortCoast.
  ///
  /// In en, this message translates to:
  /// **'Coast'**
  String get usShortCoast;

  /// No description provided for @usShortHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get usShortHybrid;

  /// No description provided for @usCareOffroad.
  ///
  /// In en, this message translates to:
  /// **'Desert-road care'**
  String get usCareOffroad;

  /// No description provided for @usCareSport.
  ///
  /// In en, this message translates to:
  /// **'Track care'**
  String get usCareSport;

  /// No description provided for @usCareCoast.
  ///
  /// In en, this message translates to:
  /// **'Coastal care'**
  String get usCareCoast;

  /// No description provided for @usSeasonOffroad.
  ///
  /// In en, this message translates to:
  /// **'Desert-trip season'**
  String get usSeasonOffroad;

  /// No description provided for @usSeasonSport.
  ///
  /// In en, this message translates to:
  /// **'Track season'**
  String get usSeasonSport;

  /// No description provided for @usSealOffroad.
  ///
  /// In en, this message translates to:
  /// **'Ready for desert trips'**
  String get usSealOffroad;

  /// No description provided for @usSealSport.
  ///
  /// In en, this message translates to:
  /// **'Ready for the track'**
  String get usSealSport;

  /// No description provided for @usSealHeat.
  ///
  /// In en, this message translates to:
  /// **'Ready for summer'**
  String get usSealHeat;

  /// No description provided for @usSealSeason.
  ///
  /// In en, this message translates to:
  /// **'Ready for the season'**
  String get usSealSeason;

  /// No description provided for @usActiveSection.
  ///
  /// In en, this message translates to:
  /// **'On for your car'**
  String get usActiveSection;

  /// No description provided for @usAvailableSection.
  ///
  /// In en, this message translates to:
  /// **'By how you drive'**
  String get usAvailableSection;

  /// No description provided for @usAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get usAdd;

  /// No description provided for @usLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get usLater;

  /// No description provided for @usUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get usUndo;

  /// No description provided for @usRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get usRetry;

  /// No description provided for @usStop.
  ///
  /// In en, this message translates to:
  /// **'Turn this profile off'**
  String get usStop;

  /// No description provided for @usAddTrackDay.
  ///
  /// In en, this message translates to:
  /// **'Add a track day'**
  String get usAddTrackDay;

  /// No description provided for @usShareCert.
  ///
  /// In en, this message translates to:
  /// **'Share the certificate'**
  String get usShareCert;

  /// No description provided for @usAddCarQ.
  ///
  /// In en, this message translates to:
  /// **'How do you mostly use your car?'**
  String get usAddCarQ;

  /// No description provided for @usDismissed.
  ///
  /// In en, this message translates to:
  /// **'We will not show this suggestion until next season'**
  String get usDismissed;

  /// No description provided for @usErrTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load your car\'s profiles'**
  String get usErrTitle;

  /// No description provided for @usErrBody.
  ///
  /// In en, this message translates to:
  /// **'Your current maintenance schedule has not changed, and reminders work as usual.'**
  String get usErrBody;

  /// No description provided for @usConsent.
  ///
  /// In en, this message translates to:
  /// **'Only turned on with your consent; you can turn it off any time from My cars.'**
  String get usConsent;

  /// No description provided for @usWhatChanges.
  ///
  /// In en, this message translates to:
  /// **'What changes in the maintenance schedule'**
  String get usWhatChanges;

  /// No description provided for @usSeasonChecks.
  ///
  /// In en, this message translates to:
  /// **'Season checks'**
  String get usSeasonChecks;

  /// No description provided for @usNearer.
  ///
  /// In en, this message translates to:
  /// **'Sooner'**
  String get usNearer;

  /// No description provided for @usFromTable.
  ///
  /// In en, this message translates to:
  /// **'From the service table'**
  String get usFromTable;

  /// No description provided for @usCertTitle.
  ///
  /// In en, this message translates to:
  /// **'Season certificate'**
  String get usCertTitle;

  /// No description provided for @usSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get usSchedule;

  /// No description provided for @usChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get usChange;

  /// No description provided for @usDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get usDetails;

  /// No description provided for @usSuggestedFor.
  ///
  /// In en, this message translates to:
  /// **'Suggested for your car'**
  String get usSuggestedFor;

  /// No description provided for @usReminders.
  ///
  /// In en, this message translates to:
  /// **'Season reminders'**
  String get usReminders;

  /// No description provided for @usRemindersSub.
  ///
  /// In en, this message translates to:
  /// **'Before and after the season, at most twice a season'**
  String get usRemindersSub;

  /// No description provided for @usBenefitTrip.
  ///
  /// In en, this message translates to:
  /// **'A reminder before and after the trip'**
  String get usBenefitTrip;

  /// No description provided for @usBenefitOffers.
  ///
  /// In en, this message translates to:
  /// **'Season offers for your car'**
  String get usBenefitOffers;

  /// No description provided for @usCertPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Shared as an image only: the results and the technician\'s photos, no link and no VIN'**
  String get usCertPrivacy;

  /// No description provided for @usFullReport.
  ///
  /// In en, this message translates to:
  /// **'Full report'**
  String get usFullReport;

  /// No description provided for @usTechPhotos.
  ///
  /// In en, this message translates to:
  /// **'Technician photos'**
  String get usTechPhotos;

  /// No description provided for @usOk.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get usOk;

  /// No description provided for @usWatch.
  ///
  /// In en, this message translates to:
  /// **'Being watched'**
  String get usWatch;

  /// No description provided for @usAutoTag.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get usAutoTag;

  /// No description provided for @usNextMaint.
  ///
  /// In en, this message translates to:
  /// **'Your next maintenance'**
  String get usNextMaint;

  /// No description provided for @usActivate.
  ///
  /// In en, this message translates to:
  /// **'Turn on {care}'**
  String usActivate(String care);

  /// No description provided for @usActivated.
  ///
  /// In en, this message translates to:
  /// **'{care} is on'**
  String usActivated(String care);

  /// No description provided for @usHomeHeadOffroad.
  ///
  /// In en, this message translates to:
  /// **'For desert trips: maintenance for your {car} by its driving conditions'**
  String usHomeHeadOffroad(String car);

  /// No description provided for @usHomeHeadSport.
  ///
  /// In en, this message translates to:
  /// **'For track days: maintenance for your {car} by its driving conditions'**
  String usHomeHeadSport(String car);

  /// No description provided for @usBasis.
  ///
  /// In en, this message translates to:
  /// **'By profile: {basis}'**
  String usBasis(String basis);

  /// No description provided for @usBenefitSchedule.
  ///
  /// In en, this message translates to:
  /// **'{brand} schedule for severe operating conditions'**
  String usBenefitSchedule(String brand);

  /// No description provided for @usAddCarStep.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 2 · Usage'**
  String get usAddCarStep;

  /// No description provided for @usAddCarHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one use or more so reminders and the schedule fit how you drive. You can change it later.'**
  String get usAddCarHint;

  /// No description provided for @usFitsModel.
  ///
  /// In en, this message translates to:
  /// **'Fits your model'**
  String get usFitsModel;

  /// No description provided for @usAutoLine.
  ///
  /// In en, this message translates to:
  /// **'Set automatically from your city and model, without location tracking.'**
  String get usAutoLine;

  /// No description provided for @usContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get usContinue;

  /// No description provided for @usSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get usSkip;

  /// No description provided for @usTechTitle.
  ///
  /// In en, this message translates to:
  /// **'The technician suggests'**
  String get usTechTitle;

  /// No description provided for @usTechPhotos2.
  ///
  /// In en, this message translates to:
  /// **'Technician photos'**
  String get usTechPhotos2;

  /// No description provided for @usBookDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Check booked'**
  String get usBookDoneTitle;

  /// No description provided for @usBookDoneBody.
  ///
  /// In en, this message translates to:
  /// **'The season check for this car is booked; the certificate follows the check.'**
  String get usBookDoneBody;

  /// No description provided for @usBookCheck.
  ///
  /// In en, this message translates to:
  /// **'Book the check'**
  String get usBookCheck;

  /// No description provided for @usGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Season checks'**
  String get usGuestTitle;

  /// No description provided for @usGuestNudge.
  ///
  /// In en, this message translates to:
  /// **'Sign in and we will remind you every season'**
  String get usGuestNudge;

  /// No description provided for @usSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get usSignIn;

  /// No description provided for @usFleetTitle.
  ///
  /// In en, this message translates to:
  /// **'Fleets and long distances'**
  String get usFleetTitle;

  /// No description provided for @usFleetOne.
  ///
  /// In en, this message translates to:
  /// **'One notification for the fleet'**
  String get usFleetOne;

  /// No description provided for @usFleetPending.
  ///
  /// In en, this message translates to:
  /// **'A branch suggestion awaiting your approval'**
  String get usFleetPending;

  /// No description provided for @usFleetApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get usFleetApprove;

  /// No description provided for @usSeasonFrom.
  ///
  /// In en, this message translates to:
  /// **'From the season-start notification · details filled in for you'**
  String get usSeasonFrom;

  /// No description provided for @usFleetApproved.
  ///
  /// In en, this message translates to:
  /// **'On automatically, approved by {name}'**
  String usFleetApproved(String name);

  /// No description provided for @usFleetDue.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 car due for a check} other{{n} cars due for a check}}'**
  String usFleetDue(int n);

  /// No description provided for @usFleetGroup.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 car} other{{n} cars}} · {due} due'**
  String usFleetGroup(int n, int due);

  /// No description provided for @wzPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get wzPickup;

  /// No description provided for @formName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get formName;

  /// No description provided for @formPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get formPhone;

  /// No description provided for @formEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get formEmail;

  /// No description provided for @formCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get formCity;

  /// No description provided for @formIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity number'**
  String get formIdentity;

  /// No description provided for @formCN.
  ///
  /// In en, this message translates to:
  /// **'Commercial registration (CN)'**
  String get formCN;

  /// No description provided for @formQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get formQuantity;

  /// No description provided for @formNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get formNote;

  /// No description provided for @formSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get formSend;

  /// No description provided for @formNameAr.
  ///
  /// In en, this message translates to:
  /// **'Full name (Arabic)'**
  String get formNameAr;

  /// No description provided for @formNameEn.
  ///
  /// In en, this message translates to:
  /// **'Full name (English)'**
  String get formNameEn;

  /// No description provided for @formGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get formGender;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @formWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Receive updates on WhatsApp'**
  String get formWhatsapp;

  /// No description provided for @stepPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get stepPersonal;

  /// No description provided for @stepWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get stepWork;

  /// No description provided for @stepDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get stepDocuments;

  /// No description provided for @formJob.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get formJob;

  /// No description provided for @formIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly income'**
  String get formIncome;

  /// No description provided for @formFirstPayment.
  ///
  /// In en, this message translates to:
  /// **'First payment (optional)'**
  String get formFirstPayment;

  /// No description provided for @formMonthlyAmount.
  ///
  /// In en, this message translates to:
  /// **'Preferred monthly installment (optional)'**
  String get formMonthlyAmount;

  /// No description provided for @formPeriod.
  ///
  /// In en, this message translates to:
  /// **'Finance period (months)'**
  String get formPeriod;

  /// No description provided for @formWorkType.
  ///
  /// In en, this message translates to:
  /// **'Work sector'**
  String get formWorkType;

  /// No description provided for @workPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get workPrivate;

  /// No description provided for @workGovernmental.
  ///
  /// In en, this message translates to:
  /// **'Governmental'**
  String get workGovernmental;

  /// No description provided for @formSalaryBank.
  ///
  /// In en, this message translates to:
  /// **'Salary bank'**
  String get formSalaryBank;

  /// No description provided for @financeQ1.
  ///
  /// In en, this message translates to:
  /// **'Are you registered in SIMAH?'**
  String get financeQ1;

  /// No description provided for @financeQ2.
  ///
  /// In en, this message translates to:
  /// **'Do you have traffic violations?'**
  String get financeQ2;

  /// No description provided for @financeQ3.
  ///
  /// In en, this message translates to:
  /// **'Do you have a real-estate loan?'**
  String get financeQ3;

  /// No description provided for @financeQ4.
  ///
  /// In en, this message translates to:
  /// **'Do you have other obligations?'**
  String get financeQ4;

  /// No description provided for @answerYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get answerYes;

  /// No description provided for @answerNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get answerNo;

  /// No description provided for @formViolationsAmount.
  ///
  /// In en, this message translates to:
  /// **'Violations amount'**
  String get formViolationsAmount;

  /// No description provided for @formObligationsAmount.
  ///
  /// In en, this message translates to:
  /// **'Monthly obligations amount'**
  String get formObligationsAmount;

  /// No description provided for @formFinanceBank.
  ///
  /// In en, this message translates to:
  /// **'Financing entity'**
  String get formFinanceBank;

  /// No description provided for @docIdentity.
  ///
  /// In en, this message translates to:
  /// **'National ID / CN'**
  String get docIdentity;

  /// No description provided for @docLicense.
  ///
  /// In en, this message translates to:
  /// **'Driving license'**
  String get docLicense;

  /// No description provided for @docInsurance.
  ///
  /// In en, this message translates to:
  /// **'GOSI certificate'**
  String get docInsurance;

  /// No description provided for @docAccount.
  ///
  /// In en, this message translates to:
  /// **'Bank statement'**
  String get docAccount;

  /// No description provided for @docSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary definition letter'**
  String get docSalary;

  /// No description provided for @docUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get docUpload;

  /// No description provided for @docReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get docReplace;

  /// No description provided for @errIdentity.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit number.'**
  String get errIdentity;

  /// No description provided for @errDocTooBig.
  ///
  /// In en, this message translates to:
  /// **'File is larger than 4MB.'**
  String get errDocTooBig;

  /// No description provided for @errAnswerAll.
  ///
  /// In en, this message translates to:
  /// **'Please answer all questions.'**
  String get errAnswerAll;

  /// No description provided for @formNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get formNext;

  /// No description provided for @successTitle.
  ///
  /// In en, this message translates to:
  /// **'Request received!'**
  String get successTitle;

  /// No description provided for @successReserve.
  ///
  /// In en, this message translates to:
  /// **'Your car is secured with the deposit — our team will contact you to complete the purchase.'**
  String get successReserve;

  /// No description provided for @successFinance.
  ///
  /// In en, this message translates to:
  /// **'Your finance request was received — a specialist will contact you shortly.'**
  String get successFinance;

  /// No description provided for @successContact.
  ///
  /// In en, this message translates to:
  /// **'Request received — a sales consultant will call you within work hours.'**
  String get successContact;

  /// No description provided for @successRef.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get successRef;

  /// No description provided for @successClose.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get successClose;

  /// No description provided for @reserveSignInFirst.
  ///
  /// In en, this message translates to:
  /// **'Sign in to complete a quick purchase.'**
  String get reserveSignInFirst;

  /// No description provided for @sheetDownPayment.
  ///
  /// In en, this message translates to:
  /// **'Down Payment'**
  String get sheetDownPayment;

  /// No description provided for @sheetAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Amount required'**
  String get sheetAmountRequired;

  /// No description provided for @offersTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offersTitle;

  /// No description provided for @offersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active offers right now.'**
  String get offersEmpty;

  /// No description provided for @offersView.
  ///
  /// In en, this message translates to:
  /// **'View offer'**
  String get offersView;

  /// No description provided for @offersEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get offersEnded;

  /// No description provided for @offersEndedOn.
  ///
  /// In en, this message translates to:
  /// **'Ended on {date}'**
  String offersEndedOn(String date);

  /// No description provided for @offersEndedNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'This offer ended on {date}'**
  String offersEndedNoticeTitle(String date);

  /// No description provided for @offersEndedNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'It can no longer be booked, and ended offers are not listed. You reached it from an earlier link or notification.'**
  String get offersEndedNoticeBody;

  /// No description provided for @offersEndedCta.
  ///
  /// In en, this message translates to:
  /// **'Offer ended'**
  String get offersEndedCta;

  /// No description provided for @offersDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get offersDay;

  /// No description provided for @offersHour.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get offersHour;

  /// No description provided for @offersMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get offersMin;

  /// No description provided for @offersSec.
  ///
  /// In en, this message translates to:
  /// **'Sec'**
  String get offersSec;

  /// No description provided for @offersPackages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get offersPackages;

  /// No description provided for @offersSupportedVehicles.
  ///
  /// In en, this message translates to:
  /// **'Choose a trim'**
  String get offersSupportedVehicles;

  /// No description provided for @offersTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get offersTerms;

  /// No description provided for @offersApplyFinance.
  ///
  /// In en, this message translates to:
  /// **'Apply for finance'**
  String get offersApplyFinance;

  /// No description provided for @offersBuyWithOffer.
  ///
  /// In en, this message translates to:
  /// **'Buy with this offer'**
  String get offersBuyWithOffer;

  /// No description provided for @offersRemindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me a day before it ends'**
  String get offersRemindMe;

  /// No description provided for @offersReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer ends tomorrow: {title}'**
  String offersReminderTitle(String title);

  /// No description provided for @offersReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is the last day. Take a look before it ends.'**
  String get offersReminderBody;

  /// No description provided for @rmdSet.
  ///
  /// In en, this message translates to:
  /// **'Reminder set'**
  String get rmdSet;

  /// No description provided for @rmdOnLabel.
  ///
  /// In en, this message translates to:
  /// **'We\'ll remind you · {date}'**
  String rmdOnLabel(String date);

  /// No description provided for @rmdCancelled.
  ///
  /// In en, this message translates to:
  /// **'Reminder cancelled'**
  String get rmdCancelled;

  /// No description provided for @rmdDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for the app. Turn them on in Settings to get reminders.'**
  String get rmdDenied;

  /// No description provided for @docsReminderMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'{item} for your {car} ends in a month'**
  String docsReminderMonthTitle(String item, String car);

  /// No description provided for @docsReminderSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'{item} for your {car} ends tomorrow'**
  String docsReminderSoonTitle(String item, String car);

  /// No description provided for @docsReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}. Renew it in time.'**
  String docsReminderBody(String date);

  /// No description provided for @offersReserve.
  ///
  /// In en, this message translates to:
  /// **'Reserve this offer'**
  String get offersReserve;

  /// No description provided for @offersRequest.
  ///
  /// In en, this message translates to:
  /// **'Request this offer'**
  String get offersRequest;

  /// No description provided for @offersRate.
  ///
  /// In en, this message translates to:
  /// **'Financing rate {rate}'**
  String offersRate(String rate);

  /// No description provided for @offersFinanceNavTitle.
  ///
  /// In en, this message translates to:
  /// **'{bank} finance offer'**
  String offersFinanceNavTitle(String bank);

  /// No description provided for @ordFinAtBank.
  ///
  /// In en, this message translates to:
  /// **'With the bank'**
  String get ordFinAtBank;

  /// No description provided for @ordFinAtBankSub.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you as soon as the bank replies'**
  String get ordFinAtBankSub;

  /// No description provided for @protDiffAllGlassTint.
  ///
  /// In en, this message translates to:
  /// **'Heat tint on all glass'**
  String get protDiffAllGlassTint;

  /// No description provided for @offersOldPriceA11y.
  ///
  /// In en, this message translates to:
  /// **'Price before the offer {price} SAR'**
  String offersOldPriceA11y(String price);

  /// No description provided for @carInShowroom.
  ///
  /// In en, this message translates to:
  /// **'In the showroom'**
  String get carInShowroom;

  /// No description provided for @hmSalesCallbackCar.
  ///
  /// In en, this message translates to:
  /// **'A sales advisor will contact you to confirm availability and the final price of the {car}.'**
  String hmSalesCallbackCar(String car);

  /// No description provided for @offersSentTrack.
  ///
  /// In en, this message translates to:
  /// **'Track my requests'**
  String get offersSentTrack;

  /// No description provided for @offersSentHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get offersSentHome;

  /// No description provided for @offersSentOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get offersSentOffer;

  /// No description provided for @offersSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Your request was received — our team will contact you shortly.'**
  String get offersSubmitted;

  /// No description provided for @offersSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong — please try again.'**
  String get offersSubmitFailed;

  /// No description provided for @offersVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get offersVehicle;

  /// No description provided for @offersPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get offersPackage;

  /// No description provided for @offersYear.
  ///
  /// In en, this message translates to:
  /// **'Manufacture year'**
  String get offersYear;

  /// No description provided for @offersMeter.
  ///
  /// In en, this message translates to:
  /// **'Meter reading'**
  String get offersMeter;

  /// No description provided for @offersVinOptional.
  ///
  /// In en, this message translates to:
  /// **'VIN (optional)'**
  String get offersVinOptional;

  /// No description provided for @offersIncome.
  ///
  /// In en, this message translates to:
  /// **'Net monthly income'**
  String get offersIncome;

  /// No description provided for @offersPeriod.
  ///
  /// In en, this message translates to:
  /// **'Finance period'**
  String get offersPeriod;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get commonSubmit;

  /// No description provided for @formFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get formFullName;

  /// No description provided for @formFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get formFirstName;

  /// No description provided for @formLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get formLastName;

  /// No description provided for @formEmailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get formEmailOptional;

  /// No description provided for @formNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get formNoteOptional;

  /// No description provided for @formCheckFields.
  ///
  /// In en, this message translates to:
  /// **'Please check the required fields.'**
  String get formCheckFields;

  /// No description provided for @finTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance your car'**
  String get finTitle;

  /// No description provided for @finSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a bank, set your budget, and get an instant monthly-payment estimate.'**
  String get finSubtitle;

  /// No description provided for @finModeMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get finModeMonthly;

  /// No description provided for @finModeModel.
  ///
  /// In en, this message translates to:
  /// **'By model'**
  String get finModeModel;

  /// No description provided for @finModeBudget.
  ///
  /// In en, this message translates to:
  /// **'By budget'**
  String get finModeBudget;

  /// No description provided for @finMonthlyPayment.
  ///
  /// In en, this message translates to:
  /// **'Monthly payment'**
  String get finMonthlyPayment;

  /// No description provided for @finPeriodMonths.
  ///
  /// In en, this message translates to:
  /// **'Period (months)'**
  String get finPeriodMonths;

  /// No description provided for @finFinalPayment.
  ///
  /// In en, this message translates to:
  /// **'Final payment'**
  String get finFinalPayment;

  /// No description provided for @finSar.
  ///
  /// In en, this message translates to:
  /// **'SAR'**
  String get finSar;

  /// No description provided for @finMo.
  ///
  /// In en, this message translates to:
  /// **'mo'**
  String get finMo;

  /// No description provided for @finMaxPrice.
  ///
  /// In en, this message translates to:
  /// **'Max price'**
  String get finMaxPrice;

  /// No description provided for @finRefine.
  ///
  /// In en, this message translates to:
  /// **'Refine'**
  String get finRefine;

  /// No description provided for @finNoCars.
  ///
  /// In en, this message translates to:
  /// **'No cars match these filters.'**
  String get finNoCars;

  /// No description provided for @finFromMonthly.
  ///
  /// In en, this message translates to:
  /// **'From {amount} / month'**
  String finFromMonthly(String amount);

  /// No description provided for @finApply.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get finApply;

  /// No description provided for @finEstMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly payment'**
  String get finEstMonthly;

  /// No description provided for @finEstAdvance.
  ///
  /// In en, this message translates to:
  /// **'Down payment'**
  String get finEstAdvance;

  /// No description provided for @finEstBalloon.
  ///
  /// In en, this message translates to:
  /// **'Final payment'**
  String get finEstBalloon;

  /// No description provided for @finEstTotal.
  ///
  /// In en, this message translates to:
  /// **'Total payable'**
  String get finEstTotal;

  /// No description provided for @finEstFees.
  ///
  /// In en, this message translates to:
  /// **'Admin fees (incl. VAT)'**
  String get finEstFees;

  /// No description provided for @finBuyingAs.
  ///
  /// In en, this message translates to:
  /// **'Buying as'**
  String get finBuyingAs;

  /// No description provided for @finCommercialReg.
  ///
  /// In en, this message translates to:
  /// **'Commercial register'**
  String get finCommercialReg;

  /// No description provided for @finAdvanceOptional.
  ///
  /// In en, this message translates to:
  /// **'Advance payment (optional)'**
  String get finAdvanceOptional;

  /// No description provided for @finCashPrice.
  ///
  /// In en, this message translates to:
  /// **'Cash price'**
  String get finCashPrice;

  /// No description provided for @finCalculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate finance'**
  String get finCalculate;

  /// No description provided for @finCalcSub.
  ///
  /// In en, this message translates to:
  /// **'Pick your car and compare every bank\'s monthly payment.'**
  String get finCalcSub;

  /// No description provided for @finBestOffer.
  ///
  /// In en, this message translates to:
  /// **'Best offers for you'**
  String get finBestOffer;

  /// No description provided for @finDownPct.
  ///
  /// In en, this message translates to:
  /// **'Down payment %'**
  String get finDownPct;

  /// No description provided for @finBankDefault.
  ///
  /// In en, this message translates to:
  /// **'Bank default'**
  String get finBankDefault;

  /// No description provided for @finPerMonth.
  ///
  /// In en, this message translates to:
  /// **'per month'**
  String get finPerMonth;

  /// No description provided for @partsTitle.
  ///
  /// In en, this message translates to:
  /// **'Genuine spare parts'**
  String get partsTitle;

  /// No description provided for @partsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find parts compatible with your vehicle.'**
  String get partsSubtitle;

  /// No description provided for @partsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or part number'**
  String get partsSearchHint;

  /// No description provided for @partsResults.
  ///
  /// In en, this message translates to:
  /// **'{count} parts'**
  String partsResults(int count);

  /// No description provided for @offerOnThisCar.
  ///
  /// In en, this message translates to:
  /// **'Offer on this car'**
  String get offerOnThisCar;

  /// No description provided for @offerEndsInDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Ends today} =1{Ends in 1 day} other{Ends in {days} days}}'**
  String offerEndsInDays(int days);

  /// No description provided for @storeAllServices.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get storeAllServices;

  /// No description provided for @partsMyCarOnly.
  ///
  /// In en, this message translates to:
  /// **'Parts for {car} only'**
  String partsMyCarOnly(String car);

  /// No description provided for @partsInStockOnly.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get partsInStockOnly;

  /// No description provided for @partsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No parts found — try a different search.'**
  String get partsEmpty;

  /// No description provided for @partsSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load parts. Check your connection and try again.'**
  String get partsSearchFailed;

  /// No description provided for @partsClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get partsClearFilters;

  /// No description provided for @partsAskAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Ask a parts advisor'**
  String get partsAskAdvisor;

  /// No description provided for @partsAskAdvisorText.
  ///
  /// In en, this message translates to:
  /// **'Hello, I\'m looking for a spare part I couldn\'t find in the app.'**
  String get partsAskAdvisorText;

  /// No description provided for @partsAskAdvisorAbout.
  ///
  /// In en, this message translates to:
  /// **'Hello, I\'m looking for a spare part I couldn\'t find in the app: {topic}'**
  String partsAskAdvisorAbout(String topic);

  /// No description provided for @partsCouponCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check the code. Check your connection and try again.'**
  String get partsCouponCheckFailed;

  /// No description provided for @partsSortPriceDesc.
  ///
  /// In en, this message translates to:
  /// **'Price: high → low'**
  String get partsSortPriceDesc;

  /// No description provided for @partsSortPriceAsc.
  ///
  /// In en, this message translates to:
  /// **'Price: low → high'**
  String get partsSortPriceAsc;

  /// No description provided for @partsDiscountPct.
  ///
  /// In en, this message translates to:
  /// **'{pct}% off'**
  String partsDiscountPct(int pct);

  /// No description provided for @partsSortNo.
  ///
  /// In en, this message translates to:
  /// **'Part number'**
  String get partsSortNo;

  /// No description provided for @partsInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get partsInStock;

  /// No description provided for @partsOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'On order'**
  String get partsOutOfStock;

  /// No description provided for @partsDetailHint.
  ///
  /// In en, this message translates to:
  /// **'Genuine part with dealer warranty. Add it to your cart and pick it up at a Hassan Jameel branch.'**
  String get partsDetailHint;

  /// No description provided for @protTitle.
  ///
  /// In en, this message translates to:
  /// **'Protection & shading'**
  String get protTitle;

  /// No description provided for @protSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your car to load the available packages.'**
  String get protSubtitle;

  /// No description provided for @protPickToStart.
  ///
  /// In en, this message translates to:
  /// **'Pick your vehicle to start'**
  String get protPickToStart;

  /// No description provided for @protNoPackages.
  ///
  /// In en, this message translates to:
  /// **'No packages available for this model yet.'**
  String get protNoPackages;

  /// No description provided for @protVehicleType.
  ///
  /// In en, this message translates to:
  /// **'Vehicle type'**
  String get protVehicleType;

  /// No description provided for @protTierSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get protTierSilver;

  /// No description provided for @protTierGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get protTierGold;

  /// No description provided for @protTierPlatinum.
  ///
  /// In en, this message translates to:
  /// **'Platinum'**
  String get protTierPlatinum;

  /// No description provided for @protTierDiamond.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get protTierDiamond;

  /// No description provided for @protBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Book this package'**
  String get protBookTitle;

  /// No description provided for @protBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get protBranch;

  /// No description provided for @protPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get protPickDate;

  /// No description provided for @protNoHours.
  ///
  /// In en, this message translates to:
  /// **'No available hours on this day — pick another date.'**
  String get protNoHours;

  /// No description provided for @hoursLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the times for this day.'**
  String get hoursLoadFailed;

  /// No description provided for @hoursLoadFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load times · Try again'**
  String get hoursLoadFailedRetry;

  /// No description provided for @protBooked.
  ///
  /// In en, this message translates to:
  /// **'Your booking was received — our service team will contact you to confirm.'**
  String get protBooked;

  /// No description provided for @protConfirmBooking.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get protConfirmBooking;

  /// No description provided for @acGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get acGoodMorning;

  /// No description provided for @acGoodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get acGoodAfternoon;

  /// No description provided for @acGoodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get acGoodEvening;

  /// No description provided for @acGreetingSub.
  ///
  /// In en, this message translates to:
  /// **'Your vehicles are ready for your next journey.'**
  String get acGreetingSub;

  /// No description provided for @acCarInService.
  ///
  /// In en, this message translates to:
  /// **'Your car is in service'**
  String get acCarInService;

  /// No description provided for @acCarReady.
  ///
  /// In en, this message translates to:
  /// **'Your car is ready for pickup'**
  String get acCarReady;

  /// No description provided for @acStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get acStageReceived;

  /// No description provided for @acStageInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get acStageInProgress;

  /// No description provided for @acStageQuality.
  ///
  /// In en, this message translates to:
  /// **'Final check'**
  String get acStageQuality;

  /// No description provided for @acStageReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get acStageReady;

  /// No description provided for @acStagePayment.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get acStagePayment;

  /// No description provided for @acAmountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get acAmountDue;

  /// No description provided for @acSadad.
  ///
  /// In en, this message translates to:
  /// **'Sadad no.'**
  String get acSadad;

  /// No description provided for @acUpcomingBooking.
  ///
  /// In en, this message translates to:
  /// **'Upcoming service appointment'**
  String get acUpcomingBooking;

  /// No description provided for @acCarDetails.
  ///
  /// In en, this message translates to:
  /// **'Car details'**
  String get acCarDetails;

  /// No description provided for @acNoCarsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your car and follow everything about it'**
  String get acNoCarsTitle;

  /// No description provided for @acNoCarsSub.
  ///
  /// In en, this message translates to:
  /// **'Maintenance, bookings, invoices and offers made for your car — all in one place.'**
  String get acNoCarsSub;

  /// No description provided for @acMyGarage.
  ///
  /// In en, this message translates to:
  /// **'My garage'**
  String get acMyGarage;

  /// No description provided for @acAddCarShort.
  ///
  /// In en, this message translates to:
  /// **'Add car'**
  String get acAddCarShort;

  /// No description provided for @acAddCarTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your car'**
  String get acAddCarTitle;

  /// No description provided for @acAddCarSub.
  ///
  /// In en, this message translates to:
  /// **'Own a car? Register it with its VIN. Looking for one? Browse the store.'**
  String get acAddCarSub;

  /// No description provided for @acHaveCar.
  ///
  /// In en, this message translates to:
  /// **'I have a car, register it'**
  String get acHaveCar;

  /// No description provided for @acNoCar.
  ///
  /// In en, this message translates to:
  /// **'I don\'t have a car, browse cars'**
  String get acNoCar;

  /// No description provided for @acAddCarCta.
  ///
  /// In en, this message translates to:
  /// **'Add my car'**
  String get acAddCarCta;

  /// No description provided for @acAddCarDone.
  ///
  /// In en, this message translates to:
  /// **'Your car was added to your garage.'**
  String get acAddCarDone;

  /// No description provided for @acVin.
  ///
  /// In en, this message translates to:
  /// **'VIN (chassis number)'**
  String get acVin;

  /// No description provided for @acVinHelp.
  ///
  /// In en, this message translates to:
  /// **'17 characters, on the registration card'**
  String get acVinHelp;

  /// No description provided for @acPlateOptional.
  ///
  /// In en, this message translates to:
  /// **'Plate no. (optional)'**
  String get acPlateOptional;

  /// No description provided for @acAliasOptional.
  ///
  /// In en, this message translates to:
  /// **'Car name (optional)'**
  String get acAliasOptional;

  /// No description provided for @acDuplicateVin.
  ///
  /// In en, this message translates to:
  /// **'This VIN is already in your garage.'**
  String get acDuplicateVin;

  /// No description provided for @acInvalidVin.
  ///
  /// In en, this message translates to:
  /// **'Complete the VIN: it must be 17 characters.'**
  String get acInvalidVin;

  /// No description provided for @acUpdateMeter.
  ///
  /// In en, this message translates to:
  /// **'Update odometer'**
  String get acUpdateMeter;

  /// No description provided for @acCurrentKm.
  ///
  /// In en, this message translates to:
  /// **'Current reading'**
  String get acCurrentKm;

  /// No description provided for @acInvalidReading.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid reading.'**
  String get acInvalidReading;

  /// No description provided for @acLowerReading.
  ///
  /// In en, this message translates to:
  /// **'The reading can\'t be lower than the last recorded one, {latest} km.'**
  String acLowerReading(String latest);

  /// No description provided for @acLastBranchReading.
  ///
  /// In en, this message translates to:
  /// **'Last documented reading: {km} km'**
  String acLastBranchReading(String km);

  /// No description provided for @acChipReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get acChipReady;

  /// No description provided for @acNextShort.
  ///
  /// In en, this message translates to:
  /// **'Next service {km} km'**
  String acNextShort(String km);

  /// No description provided for @acNextPm.
  ///
  /// In en, this message translates to:
  /// **'Next maintenance at {next} km — about {remaining} km to go'**
  String acNextPm(String next, String remaining);

  /// No description provided for @acPmOverdue.
  ///
  /// In en, this message translates to:
  /// **'Your {next} km service is due'**
  String acPmOverdue(String next);

  /// No description provided for @acPmNeedsReading.
  ///
  /// In en, this message translates to:
  /// **'Enter your odometer reading to find the right maintenance'**
  String get acPmNeedsReading;

  /// No description provided for @acPmNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No maintenance plan is available for this model yet.'**
  String get acPmNoPlan;

  /// No description provided for @acOdometerLine.
  ///
  /// In en, this message translates to:
  /// **'Odometer: {km} km ({source})'**
  String acOdometerLine(String km, String source);

  /// No description provided for @acSourceBranch.
  ///
  /// In en, this message translates to:
  /// **'branch documented'**
  String get acSourceBranch;

  /// No description provided for @acSourceCustomer.
  ///
  /// In en, this message translates to:
  /// **'your entry'**
  String get acSourceCustomer;

  /// No description provided for @acBuyCar.
  ///
  /// In en, this message translates to:
  /// **'Buy a car'**
  String get acBuyCar;

  /// No description provided for @acMyOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get acMyOrders;

  /// No description provided for @acAllServices.
  ///
  /// In en, this message translates to:
  /// **'All services'**
  String get acAllServices;

  /// No description provided for @acJourneys.
  ///
  /// In en, this message translates to:
  /// **'Your journeys'**
  String get acJourneys;

  /// No description provided for @acJourneyService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get acJourneyService;

  /// No description provided for @acJourneyBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get acJourneyBooking;

  /// No description provided for @acJourneyOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get acJourneyOrder;

  /// No description provided for @acJourneyFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance request'**
  String get acJourneyFinance;

  /// No description provided for @acActionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Action needed'**
  String get acActionNeeded;

  /// No description provided for @acOrderTracking.
  ///
  /// In en, this message translates to:
  /// **'Order tracking'**
  String get acOrderTracking;

  /// No description provided for @acNoTracking.
  ///
  /// In en, this message translates to:
  /// **'No tracking updates yet.'**
  String get acNoTracking;

  /// No description provided for @acOffersForYou.
  ///
  /// In en, this message translates to:
  /// **'Offers picked for you'**
  String get acOffersForYou;

  /// No description provided for @acTabForYou.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get acTabForYou;

  /// No description provided for @acVinLabel.
  ///
  /// In en, this message translates to:
  /// **'VIN'**
  String get acVinLabel;

  /// No description provided for @acPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get acPlate;

  /// No description provided for @acModelCode.
  ///
  /// In en, this message translates to:
  /// **'Model code'**
  String get acModelCode;

  /// No description provided for @acLastMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Last maintenance'**
  String get acLastMaintenance;

  /// No description provided for @acMeter.
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get acMeter;

  /// No description provided for @mbTitle.
  ///
  /// In en, this message translates to:
  /// **'Book a service'**
  String get mbTitle;

  /// No description provided for @mbService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get mbService;

  /// No description provided for @mbPackage.
  ///
  /// In en, this message translates to:
  /// **'Maintenance package'**
  String get mbPackage;

  /// No description provided for @notifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifTitle;

  /// No description provided for @notifClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get notifClear;

  /// No description provided for @notifEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notifEmpty;

  /// No description provided for @notifLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your notifications. Check your connection and try again.'**
  String get notifLoadFailed;

  /// No description provided for @newsTitle.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get newsTitle;

  /// No description provided for @newsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Latest launches, events and announcements.'**
  String get newsSubtitle;

  /// No description provided for @newsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No news yet.'**
  String get newsEmpty;

  /// No description provided for @newsReadTime.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 min read} other{{n} min read}}'**
  String newsReadTime(int n);

  /// No description provided for @newsTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get newsTextSize;

  /// No description provided for @newsNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String newsNext(String title);

  /// No description provided for @newsLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get newsLatest;

  /// No description provided for @contactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contactTitle;

  /// No description provided for @contactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a branch and send us a message — our team will reach out.'**
  String get contactSubtitle;

  /// No description provided for @contactOpenMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get contactOpenMaps;

  /// No description provided for @contactFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a message'**
  String get contactFormTitle;

  /// No description provided for @contactSent.
  ///
  /// In en, this message translates to:
  /// **'Your message was received — our team will contact you.'**
  String get contactSent;

  /// No description provided for @contactSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get contactSubject;

  /// No description provided for @contactMessage.
  ///
  /// In en, this message translates to:
  /// **'Your message'**
  String get contactMessage;

  /// No description provided for @contactBranches.
  ///
  /// In en, this message translates to:
  /// **'Our branches'**
  String get contactBranches;

  /// No description provided for @finReqTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance requests'**
  String get finReqTitle;

  /// No description provided for @finReqEmpty.
  ///
  /// In en, this message translates to:
  /// **'No finance requests yet.'**
  String get finReqEmpty;

  /// No description provided for @finReqReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get finReqReason;

  /// No description provided for @finReqTimeline.
  ///
  /// In en, this message translates to:
  /// **'Follow-up log'**
  String get finReqTimeline;

  /// No description provided for @finStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get finStageReceived;

  /// No description provided for @finStageContacting.
  ///
  /// In en, this message translates to:
  /// **'Contacting you'**
  String get finStageContacting;

  /// No description provided for @finStageSentToBank.
  ///
  /// In en, this message translates to:
  /// **'Sent to bank'**
  String get finStageSentToBank;

  /// No description provided for @finStageApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get finStageApproved;

  /// No description provided for @finStageRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get finStageRejected;

  /// No description provided for @trackTitle.
  ///
  /// In en, this message translates to:
  /// **'Service tracking'**
  String get trackTitle;

  /// No description provided for @trackLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get trackLive;

  /// No description provided for @trackReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get trackReconnecting;

  /// No description provided for @trackEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cars in the workshop right now — when your car is checked in, you\'ll follow it live here.'**
  String get trackEmpty;

  /// No description provided for @acAllServicesSub.
  ///
  /// In en, this message translates to:
  /// **'Everything Hassan Jameel offers, one tap away.'**
  String get acAllServicesSub;

  /// No description provided for @offersForMyCar.
  ///
  /// In en, this message translates to:
  /// **'For my car'**
  String get offersForMyCar;

  /// No description provided for @offersAnotherCar.
  ///
  /// In en, this message translates to:
  /// **'Another car'**
  String get offersAnotherCar;

  /// No description provided for @mbStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 3'**
  String mbStepOf(int step);

  /// No description provided for @mbStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Choose the service'**
  String get mbStep1Title;

  /// No description provided for @mbStep1Sub.
  ///
  /// In en, this message translates to:
  /// **'What does your car need?'**
  String get mbStep1Sub;

  /// No description provided for @mbStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Vehicle details'**
  String get mbStep2Title;

  /// No description provided for @mbStep2Sub.
  ///
  /// In en, this message translates to:
  /// **'Book for one of your cars or another vehicle.'**
  String get mbStep2Sub;

  /// No description provided for @mbStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Slot & contact details'**
  String get mbStep3Title;

  /// No description provided for @mbStep3Sub.
  ///
  /// In en, this message translates to:
  /// **'Pick the day and time, and confirm your details.'**
  String get mbStep3Sub;

  /// No description provided for @mbForMyCar.
  ///
  /// In en, this message translates to:
  /// **'One of my cars'**
  String get mbForMyCar;

  /// No description provided for @mbForAnotherCar.
  ///
  /// In en, this message translates to:
  /// **'Another vehicle'**
  String get mbForAnotherCar;

  /// No description provided for @mbVinAuto.
  ///
  /// In en, this message translates to:
  /// **'filled automatically'**
  String get mbVinAuto;

  /// No description provided for @mbNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get mbNext;

  /// No description provided for @mbBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get mbBack;

  /// No description provided for @mbBadgeSecure.
  ///
  /// In en, this message translates to:
  /// **'Secure booking'**
  String get mbBadgeSecure;

  /// No description provided for @mbBadgeWarranty.
  ///
  /// In en, this message translates to:
  /// **'12-month warranty'**
  String get mbBadgeWarranty;

  /// No description provided for @mbBadgeFreeCancel.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation'**
  String get mbBadgeFreeCancel;

  /// No description provided for @calSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get calSun;

  /// No description provided for @calMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get calMon;

  /// No description provided for @calTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get calTue;

  /// No description provided for @calWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get calWed;

  /// No description provided for @calThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get calThu;

  /// No description provided for @calFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get calFri;

  /// No description provided for @calSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get calSat;

  /// No description provided for @calAvailable.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get calAvailable;

  /// No description provided for @calSlotsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 slot} other{{count} slots}}'**
  String calSlotsCount(int count);

  /// No description provided for @calFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get calFull;

  /// No description provided for @calHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get calHoliday;

  /// No description provided for @calUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get calUnavailable;

  /// No description provided for @mbSubService.
  ///
  /// In en, this message translates to:
  /// **'Sub-service'**
  String get mbSubService;

  /// No description provided for @protBasePrice.
  ///
  /// In en, this message translates to:
  /// **'Base price'**
  String get protBasePrice;

  /// No description provided for @protVat.
  ///
  /// In en, this message translates to:
  /// **'VAT (15%)'**
  String get protVat;

  /// No description provided for @protTotal.
  ///
  /// In en, this message translates to:
  /// **'Total price'**
  String get protTotal;

  /// No description provided for @protReservePay.
  ///
  /// In en, this message translates to:
  /// **'Reserve & pay securely'**
  String get protReservePay;

  /// No description provided for @protMyCars.
  ///
  /// In en, this message translates to:
  /// **'My cars'**
  String get protMyCars;

  /// No description provided for @payMethodTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get payMethodTitle;

  /// No description provided for @payTinting.
  ///
  /// In en, this message translates to:
  /// **'Tinting grade'**
  String get payTinting;

  /// No description provided for @payConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm & proceed to payment'**
  String get payConfirm;

  /// No description provided for @paySuccess.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed — your reservation is booked.'**
  String get paySuccess;

  /// No description provided for @payFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment was not completed — you can try again.'**
  String get payFailed;

  /// No description provided for @payStartFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start the payment, and nothing was charged. Please try again.'**
  String get payStartFailed;

  /// No description provided for @payOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'This package is not available at the branch right now, and nothing was charged. Please choose another package or try again later.'**
  String get payOutOfStock;

  /// No description provided for @reserveNotOnline.
  ///
  /// In en, this message translates to:
  /// **'This car is not available for online reservation right now. Please contact us or pick another car.'**
  String get reserveNotOnline;

  /// No description provided for @payPending.
  ///
  /// In en, this message translates to:
  /// **'We received your payment and are confirming it. Please don\'t pay again — it will show as paid once it is confirmed.'**
  String get payPending;

  /// No description provided for @paySadad.
  ///
  /// In en, this message translates to:
  /// **'Pay via Sadad with this number:'**
  String get paySadad;

  /// No description provided for @payGatewayTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure payment'**
  String get payGatewayTitle;

  /// No description provided for @protVinLabel.
  ///
  /// In en, this message translates to:
  /// **'Chassis number (VIN)'**
  String get protVinLabel;

  /// No description provided for @protVinHelper.
  ///
  /// In en, this message translates to:
  /// **'Needed to create your order. You can find it on the registration card.'**
  String get protVinHelper;

  /// No description provided for @protVinError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 17-character VIN.'**
  String get protVinError;

  /// No description provided for @payMyfatoorahTag.
  ///
  /// In en, this message translates to:
  /// **'Card / Apple Pay / STC Pay'**
  String get payMyfatoorahTag;

  /// No description provided for @payTabbyTag.
  ///
  /// In en, this message translates to:
  /// **'Split in 4 — no interest'**
  String get payTabbyTag;

  /// No description provided for @payTamaraTag.
  ///
  /// In en, this message translates to:
  /// **'Split up to 12 — sharia-compliant'**
  String get payTamaraTag;

  /// No description provided for @homeProtForCar.
  ///
  /// In en, this message translates to:
  /// **'Protection packages for your car'**
  String get homeProtForCar;

  /// No description provided for @offersForYourCar.
  ///
  /// In en, this message translates to:
  /// **'For your car'**
  String get offersForYourCar;

  /// No description provided for @offersPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get offersPickTime;

  /// No description provided for @profileAccount.
  ///
  /// In en, this message translates to:
  /// **'Profile & Account'**
  String get profileAccount;

  /// No description provided for @profileVehiclesSub.
  ///
  /// In en, this message translates to:
  /// **'Your garage and car details'**
  String get profileVehiclesSub;

  /// No description provided for @profileOrdersSub.
  ///
  /// In en, this message translates to:
  /// **'Track your orders and services'**
  String get profileOrdersSub;

  /// No description provided for @profileFinanceSub.
  ///
  /// In en, this message translates to:
  /// **'Follow your finance applications'**
  String get profileFinanceSub;

  /// No description provided for @profileFavoritesSub.
  ///
  /// In en, this message translates to:
  /// **'Your saved cars'**
  String get profileFavoritesSub;

  /// No description provided for @profileNotifSub.
  ///
  /// In en, this message translates to:
  /// **'Your notifications inbox'**
  String get profileNotifSub;

  /// No description provided for @profileContactSub.
  ///
  /// In en, this message translates to:
  /// **'Branches and support'**
  String get profileContactSub;

  /// No description provided for @profilePrefs.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get profilePrefs;

  /// No description provided for @profileDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get profileDarkMode;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get profileOn;

  /// No description provided for @profileOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get profileOff;

  /// No description provided for @profilePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal data'**
  String get profilePersonal;

  /// No description provided for @acActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get acActiveBadge;

  /// No description provided for @svcProtectionSub.
  ///
  /// In en, this message translates to:
  /// **'Premium window film and body protection.'**
  String get svcProtectionSub;

  /// No description provided for @svcFinanceSub.
  ///
  /// In en, this message translates to:
  /// **'Flexible plans for your next upgrade.'**
  String get svcFinanceSub;

  /// No description provided for @svcOffersSub.
  ///
  /// In en, this message translates to:
  /// **'Latest vehicle and maintenance offers.'**
  String get svcOffersSub;

  /// No description provided for @svcStoreSub.
  ///
  /// In en, this message translates to:
  /// **'Order your car online in simple steps.'**
  String get svcStoreSub;

  /// No description provided for @svcModelsSub.
  ///
  /// In en, this message translates to:
  /// **'Explore every model and trim.'**
  String get svcModelsSub;

  /// No description provided for @svcFavoritesSub.
  ///
  /// In en, this message translates to:
  /// **'Vehicles you liked, in one place.'**
  String get svcFavoritesSub;

  /// No description provided for @svcFinReqSub.
  ///
  /// In en, this message translates to:
  /// **'Track the status of your finance requests.'**
  String get svcFinReqSub;

  /// No description provided for @svcNewsSub.
  ///
  /// In en, this message translates to:
  /// **'The latest Hassan Jameel news.'**
  String get svcNewsSub;

  /// No description provided for @svcContactSub.
  ///
  /// In en, this message translates to:
  /// **'Our branches and ways to reach us.'**
  String get svcContactSub;

  /// No description provided for @svcTrackingSub.
  ///
  /// In en, this message translates to:
  /// **'Follow your car in the workshop, live.'**
  String get svcTrackingSub;

  /// No description provided for @protPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get protPopular;

  /// No description provided for @protSelectPackage.
  ///
  /// In en, this message translates to:
  /// **'Select Package'**
  String get protSelectPackage;

  /// No description provided for @offersClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim offer now'**
  String get offersClaim;

  /// No description provided for @protChoose.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get protChoose;

  /// No description provided for @protWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why choose our services?'**
  String get protWhyTitle;

  /// No description provided for @protWhyUv.
  ///
  /// In en, this message translates to:
  /// **'UV Protection'**
  String get protWhyUv;

  /// No description provided for @protWhyUvSub.
  ///
  /// In en, this message translates to:
  /// **'Shields against sun rays.'**
  String get protWhyUvSub;

  /// No description provided for @protWhyWater.
  ///
  /// In en, this message translates to:
  /// **'Water Repellent'**
  String get protWhyWater;

  /// No description provided for @protWhyWaterSub.
  ///
  /// In en, this message translates to:
  /// **'Hydrophobic nano technology.'**
  String get protWhyWaterSub;

  /// No description provided for @protWhyInstall.
  ///
  /// In en, this message translates to:
  /// **'Expert Installation'**
  String get protWhyInstall;

  /// No description provided for @protWhyInstallSub.
  ///
  /// In en, this message translates to:
  /// **'By certified technicians.'**
  String get protWhyInstallSub;

  /// No description provided for @protWhyWarranty.
  ///
  /// In en, this message translates to:
  /// **'Guaranteed Quality'**
  String get protWhyWarranty;

  /// No description provided for @protWhyWarrantySub.
  ///
  /// In en, this message translates to:
  /// **'Warranty on all services.'**
  String get protWhyWarrantySub;

  /// No description provided for @protBookNow.
  ///
  /// In en, this message translates to:
  /// **'Book appointment now'**
  String get protBookNow;

  /// No description provided for @protSelectedCar.
  ///
  /// In en, this message translates to:
  /// **'Selected car'**
  String get protSelectedCar;

  /// No description provided for @protPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate number'**
  String get protPlate;

  /// No description provided for @protOtherModel.
  ///
  /// In en, this message translates to:
  /// **'Choose another model'**
  String get protOtherModel;

  /// No description provided for @contactCallNow.
  ///
  /// In en, this message translates to:
  /// **'Call now'**
  String get contactCallNow;

  /// No description provided for @partsSortRelevance.
  ///
  /// In en, this message translates to:
  /// **'Best match'**
  String get partsSortRelevance;

  /// No description provided for @jdStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get jdStatus;

  /// No description provided for @jdReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get jdReference;

  /// No description provided for @jdDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get jdDate;

  /// No description provided for @jdTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get jdTotal;

  /// No description provided for @jdPayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get jdPayNow;

  /// No description provided for @jdDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get jdDetailsTitle;

  /// No description provided for @pcTitle.
  ///
  /// In en, this message translates to:
  /// **'Parts Cart'**
  String get pcTitle;

  /// No description provided for @pcEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get pcEmpty;

  /// No description provided for @pcSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get pcSummary;

  /// No description provided for @pcCoupon.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get pcCoupon;

  /// No description provided for @pcApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get pcApply;

  /// No description provided for @pcCouponInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid code'**
  String get pcCouponInvalid;

  /// No description provided for @pcSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get pcSubtotal;

  /// No description provided for @pcDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get pcDiscount;

  /// No description provided for @pcVat.
  ///
  /// In en, this message translates to:
  /// **'VAT (15%)'**
  String get pcVat;

  /// No description provided for @pcTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get pcTotal;

  /// No description provided for @pcCheckout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get pcCheckout;

  /// No description provided for @pcContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue shopping'**
  String get pcContinue;

  /// No description provided for @pcRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get pcRemove;

  /// No description provided for @pcStockMax.
  ///
  /// In en, this message translates to:
  /// **'{n} available now'**
  String pcStockMax(int n);

  /// No description provided for @pcStockRestLater.
  ///
  /// In en, this message translates to:
  /// **'{n} available now · the rest in {days, plural, =1{1 day} other{{days} days}}'**
  String pcStockRestLater(int n, int days);

  /// No description provided for @pcAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get pcAddToCart;

  /// No description provided for @pcInCart.
  ///
  /// In en, this message translates to:
  /// **'In cart'**
  String get pcInCart;

  /// No description provided for @pcQty.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get pcQty;

  /// No description provided for @pcCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout & Payment'**
  String get pcCheckoutTitle;

  /// No description provided for @pcPickup.
  ///
  /// In en, this message translates to:
  /// **'Branch pickup'**
  String get pcPickup;

  /// No description provided for @pcPickupMethod.
  ///
  /// In en, this message translates to:
  /// **'Pickup method'**
  String get pcPickupMethod;

  /// No description provided for @pcChooseBranch.
  ///
  /// In en, this message translates to:
  /// **'Choose branch'**
  String get pcChooseBranch;

  /// No description provided for @pcContact.
  ///
  /// In en, this message translates to:
  /// **'Contact details'**
  String get pcContact;

  /// No description provided for @pcPayMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get pcPayMethod;

  /// No description provided for @pcOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get pcOrder;

  /// No description provided for @pcPayMyfatoorah.
  ///
  /// In en, this message translates to:
  /// **'Card — MyFatoorah'**
  String get pcPayMyfatoorah;

  /// No description provided for @pcPayTabby.
  ///
  /// In en, this message translates to:
  /// **'Tabby — split in 4'**
  String get pcPayTabby;

  /// No description provided for @pcPayTamara.
  ///
  /// In en, this message translates to:
  /// **'Tamara — up to 12 installments'**
  String get pcPayTamara;

  /// No description provided for @pcPaySadad.
  ///
  /// In en, this message translates to:
  /// **'Sadad'**
  String get pcPaySadad;

  /// No description provided for @pcSadadTitle.
  ///
  /// In en, this message translates to:
  /// **'Sadad number'**
  String get pcSadadTitle;

  /// No description provided for @pcSadadHint.
  ///
  /// In en, this message translates to:
  /// **'Pay via Sadad using this number.'**
  String get pcSadadHint;

  /// No description provided for @pcSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your order was placed successfully!'**
  String get pcSuccess;

  /// No description provided for @pcOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Order no.'**
  String get pcOrderNo;

  /// No description provided for @pcPayFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment was not completed. Please try again.'**
  String get pcPayFailed;

  /// No description provided for @pcAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get pcAdded;

  /// No description provided for @pcViewCart.
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get pcViewCart;

  /// No description provided for @ucTitle.
  ///
  /// In en, this message translates to:
  /// **'Used cars'**
  String get ucTitle;

  /// No description provided for @ucSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cars listed by their owners, some inspected at Hassan Jameel for your peace of mind.'**
  String get ucSubtitle;

  /// No description provided for @ucFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ucFilterAll;

  /// No description provided for @ucFilterInspected.
  ///
  /// In en, this message translates to:
  /// **'Inspected'**
  String get ucFilterInspected;

  /// No description provided for @ucFilterUnder80k.
  ///
  /// In en, this message translates to:
  /// **'Under 80k km'**
  String get ucFilterUnder80k;

  /// No description provided for @ucFilter2022.
  ///
  /// In en, this message translates to:
  /// **'2022 & newer'**
  String get ucFilter2022;

  /// No description provided for @ucFilterNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No cars match this filter.'**
  String get ucFilterNoMatch;

  /// No description provided for @ucSellCta.
  ///
  /// In en, this message translates to:
  /// **'List your car'**
  String get ucSellCta;

  /// No description provided for @ucEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cars listed right now.'**
  String get ucEmpty;

  /// No description provided for @ucLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the used cars.'**
  String get ucLoadFailed;

  /// No description provided for @ucDetailLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this car\'s details.'**
  String get ucDetailLoadFailed;

  /// No description provided for @ucCarNotFound.
  ///
  /// In en, this message translates to:
  /// **'This car is no longer listed. It may have been sold.'**
  String get ucCarNotFound;

  /// No description provided for @ucInspected.
  ///
  /// In en, this message translates to:
  /// **'Inspected by Hassan Jameel'**
  String get ucInspected;

  /// No description provided for @ucPriceOnContact.
  ///
  /// In en, this message translates to:
  /// **'Price on contact'**
  String get ucPriceOnContact;

  /// No description provided for @ucKm.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get ucKm;

  /// No description provided for @ucWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Contact to buy via WhatsApp'**
  String get ucWhatsapp;

  /// No description provided for @ucCarInfo.
  ///
  /// In en, this message translates to:
  /// **'Car information'**
  String get ucCarInfo;

  /// No description provided for @ucInspectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Full car inspection'**
  String get ucInspectionTitle;

  /// No description provided for @ucInspectionSub.
  ///
  /// In en, this message translates to:
  /// **'A thorough check of every part of the car at Hassan Jameel.'**
  String get ucInspectionSub;

  /// No description provided for @ucSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get ucSafety;

  /// No description provided for @ucComfort.
  ///
  /// In en, this message translates to:
  /// **'Comfort'**
  String get ucComfort;

  /// No description provided for @ucTech.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get ucTech;

  /// No description provided for @ucExterior.
  ///
  /// In en, this message translates to:
  /// **'Exterior'**
  String get ucExterior;

  /// No description provided for @ucYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get ucYear;

  /// No description provided for @ucMileage.
  ///
  /// In en, this message translates to:
  /// **'Mileage'**
  String get ucMileage;

  /// No description provided for @ucFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get ucFuel;

  /// No description provided for @ucGearbox.
  ///
  /// In en, this message translates to:
  /// **'Gearbox'**
  String get ucGearbox;

  /// No description provided for @ucDrive.
  ///
  /// In en, this message translates to:
  /// **'Drive'**
  String get ucDrive;

  /// No description provided for @ucCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get ucCondition;

  /// No description provided for @ucSeats.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get ucSeats;

  /// No description provided for @ucDoors.
  ///
  /// In en, this message translates to:
  /// **'Doors'**
  String get ucDoors;

  /// No description provided for @ucExtColor.
  ///
  /// In en, this message translates to:
  /// **'Exterior color'**
  String get ucExtColor;

  /// No description provided for @ucIntColor.
  ///
  /// In en, this message translates to:
  /// **'Interior color'**
  String get ucIntColor;

  /// No description provided for @ucOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get ucOrigin;

  /// No description provided for @ucLicenseDuration.
  ///
  /// In en, this message translates to:
  /// **'License duration'**
  String get ucLicenseDuration;

  /// No description provided for @ucNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get ucNotes;

  /// No description provided for @ucAddTitle.
  ///
  /// In en, this message translates to:
  /// **'List your used car'**
  String get ucAddTitle;

  /// No description provided for @ucStepOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get ucStepOwner;

  /// No description provided for @ucStepCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get ucStepCar;

  /// No description provided for @ucStepSpecs.
  ///
  /// In en, this message translates to:
  /// **'Specifications'**
  String get ucStepSpecs;

  /// No description provided for @ucStepLicense.
  ///
  /// In en, this message translates to:
  /// **'License & notes'**
  String get ucStepLicense;

  /// No description provided for @ucStepPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get ucStepPhotos;

  /// No description provided for @ucStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get ucStepReview;

  /// No description provided for @ucBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get ucBrand;

  /// No description provided for @ucCarName.
  ///
  /// In en, this message translates to:
  /// **'Car name'**
  String get ucCarName;

  /// No description provided for @ucModelName.
  ///
  /// In en, this message translates to:
  /// **'Model / trim'**
  String get ucModelName;

  /// No description provided for @ucBodyType.
  ///
  /// In en, this message translates to:
  /// **'Body type'**
  String get ucBodyType;

  /// No description provided for @ucPrice.
  ///
  /// In en, this message translates to:
  /// **'Price (optional)'**
  String get ucPrice;

  /// No description provided for @ucChassis.
  ///
  /// In en, this message translates to:
  /// **'Chassis number (VIN)'**
  String get ucChassis;

  /// No description provided for @ucLicenseNo.
  ///
  /// In en, this message translates to:
  /// **'Plate / license number'**
  String get ucLicenseNo;

  /// No description provided for @ucLicenseExpiry.
  ///
  /// In en, this message translates to:
  /// **'License expiry'**
  String get ucLicenseExpiry;

  /// Unit after the licence duration number (Sell4: «3 سنوات»).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{year} other{years}}'**
  String ucLicenseYearsUnit(int count);

  /// No description provided for @ucReqInspection.
  ///
  /// In en, this message translates to:
  /// **'Request a Hassan Jameel inspection'**
  String get ucReqInspection;

  /// No description provided for @ucAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add car photos'**
  String get ucAddPhotos;

  /// No description provided for @ucSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get ucSubmit;

  /// No description provided for @ucSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Request received! We will review the details and contact you on approval.'**
  String get ucSubmitted;

  /// No description provided for @ucRefNo.
  ///
  /// In en, this message translates to:
  /// **'Request no. {ref}'**
  String ucRefNo(String ref);

  /// No description provided for @ucInspOk.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get ucInspOk;

  /// No description provided for @ucInspIssues.
  ///
  /// In en, this message translates to:
  /// **'{count} notes'**
  String ucInspIssues(int count);

  /// No description provided for @ucInspectedAt.
  ///
  /// In en, this message translates to:
  /// **'Inspected at Hassan Jameel'**
  String get ucInspectedAt;

  /// No description provided for @ucInspectedShort.
  ///
  /// In en, this message translates to:
  /// **'Inspected'**
  String get ucInspectedShort;

  /// No description provided for @ucDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Car details'**
  String get ucDetailTitle;

  /// No description provided for @ucContactNote.
  ///
  /// In en, this message translates to:
  /// **'The seller replies to you directly. We suggest viewing the car at a Hassan Jameel branch.'**
  String get ucContactNote;

  /// No description provided for @ucFeatures.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get ucFeatures;

  /// No description provided for @ucSellerNotes.
  ///
  /// In en, this message translates to:
  /// **'Seller notes:'**
  String get ucSellerNotes;

  /// No description provided for @ucStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total} · {name}'**
  String ucStepOf(int step, int total, String name);

  /// No description provided for @ucIntroOwner.
  ///
  /// In en, this message translates to:
  /// **'We review your details and contact you before your car is published.'**
  String get ucIntroOwner;

  /// No description provided for @ucMileageKm.
  ///
  /// In en, this message translates to:
  /// **'Mileage (km)'**
  String get ucMileageKm;

  /// No description provided for @ucPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to show “Price on contact”.'**
  String get ucPriceHint;

  /// No description provided for @ucNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get ucNotesOptional;

  /// No description provided for @ucReqInspectionSub.
  ///
  /// In en, this message translates to:
  /// **'Your car gets an “Inspected” badge after the inspection'**
  String get ucReqInspectionSub;

  /// No description provided for @ucIntroPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add clear photos from every side. Good photos attract buyers faster.'**
  String get ucIntroPhotos;

  /// No description provided for @ucPhotosAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} photos added'**
  String ucPhotosAdded(int count);

  /// No description provided for @ucIntroReview.
  ///
  /// In en, this message translates to:
  /// **'Review the details before sending. You can go back to any step with “Back”.'**
  String get ucIntroReview;

  /// No description provided for @ucInspectionRow.
  ///
  /// In en, this message translates to:
  /// **'Hassan Jameel inspection'**
  String get ucInspectionRow;

  /// No description provided for @ucRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get ucRequested;

  /// No description provided for @ucNotRequested.
  ///
  /// In en, this message translates to:
  /// **'Not requested'**
  String get ucNotRequested;

  /// No description provided for @ucConsent.
  ///
  /// In en, this message translates to:
  /// **'By sending, you agree that Hassan Jameel reviews your car details before publishing.'**
  String get ucConsent;

  /// No description provided for @ucSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Request received'**
  String get ucSentTitle;

  /// No description provided for @ucSentBody.
  ///
  /// In en, this message translates to:
  /// **'We will review the details of {car} and contact you on your mobile once approved.'**
  String ucSentBody(String car);

  /// No description provided for @ucSentBodyGeneric.
  ///
  /// In en, this message translates to:
  /// **'We will review your car details and contact you on your mobile once approved.'**
  String get ucSentBodyGeneric;

  /// No description provided for @ucPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get ucPickDate;

  /// No description provided for @ucRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get ucRemovePhoto;

  /// No description provided for @favFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get favFrom;

  /// No description provided for @favAvailableNow.
  ///
  /// In en, this message translates to:
  /// **'Available now'**
  String get favAvailableNow;

  /// No description provided for @trkHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Order tracking'**
  String get trkHubTitle;

  /// No description provided for @trkAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get trkAll;

  /// No description provided for @trkKindMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get trkKindMaintenance;

  /// No description provided for @trkKindProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection & shading'**
  String get trkKindProtection;

  /// No description provided for @trkKindOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get trkKindOrders;

  /// No description provided for @trkHubEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to track yet.'**
  String get trkHubEmpty;

  /// No description provided for @trkStageBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get trkStageBooked;

  /// No description provided for @trkStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get trkStageReceived;

  /// No description provided for @trkStageAgreement.
  ///
  /// In en, this message translates to:
  /// **'Agreement'**
  String get trkStageAgreement;

  /// No description provided for @trkStageInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get trkStageInProgress;

  /// No description provided for @trkStageQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality check'**
  String get trkStageQuality;

  /// No description provided for @trkStageReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get trkStageReady;

  /// No description provided for @trkStageDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get trkStageDelivered;

  /// No description provided for @trkAgreementTitle.
  ///
  /// In en, this message translates to:
  /// **'Your approval is needed'**
  String get trkAgreementTitle;

  /// No description provided for @trkAgreementBody.
  ///
  /// In en, this message translates to:
  /// **'Review and sign the repair agreement so the workshop can start.'**
  String get trkAgreementBody;

  /// No description provided for @trkAgreementCta.
  ///
  /// In en, this message translates to:
  /// **'Review agreement'**
  String get trkAgreementCta;

  /// No description provided for @trkEta.
  ///
  /// In en, this message translates to:
  /// **'Expected ready'**
  String get trkEta;

  /// No description provided for @trkCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get trkCanceled;

  /// No description provided for @trkRateTitle.
  ///
  /// In en, this message translates to:
  /// **'How did we do?'**
  String get trkRateTitle;

  /// No description provided for @trkRateBody.
  ///
  /// In en, this message translates to:
  /// **'Your car is delivered. Rate the service — it takes a minute.'**
  String get trkRateBody;

  /// No description provided for @trkRateCta.
  ///
  /// In en, this message translates to:
  /// **'Rate the service'**
  String get trkRateCta;

  /// No description provided for @evalTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate your visit'**
  String get evalTitle;

  /// No description provided for @evalNote.
  ///
  /// In en, this message translates to:
  /// **'Would you like to add a note? (optional)'**
  String get evalNote;

  /// No description provided for @evalNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. The advisor was very helpful'**
  String get evalNoteHint;

  /// No description provided for @evalTellUs.
  ///
  /// In en, this message translates to:
  /// **'Tell us more'**
  String get evalTellUs;

  /// No description provided for @evalSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get evalSubmit;

  /// No description provided for @evalMissingAnswers.
  ///
  /// In en, this message translates to:
  /// **'Please answer all required questions.'**
  String get evalMissingAnswers;

  /// No description provided for @evalThanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you!'**
  String get evalThanksTitle;

  /// No description provided for @evalThanksBody.
  ///
  /// In en, this message translates to:
  /// **'Your evaluation has been recorded. We value your feedback.'**
  String get evalThanksBody;

  /// No description provided for @evalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Evaluation unavailable'**
  String get evalUnavailable;

  /// No description provided for @evalUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'This evaluation link is no longer valid.'**
  String get evalUnavailableBody;

  /// No description provided for @mbuyType.
  ///
  /// In en, this message translates to:
  /// **'Purchase type'**
  String get mbuyType;

  /// No description provided for @mbuyOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get mbuyOnline;

  /// No description provided for @mbuyOrder.
  ///
  /// In en, this message translates to:
  /// **'Purchase order'**
  String get mbuyOrder;

  /// No description provided for @mbuyFastReserve.
  ///
  /// In en, this message translates to:
  /// **'Quick purchase'**
  String get mbuyFastReserve;

  /// No description provided for @mbuyCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get mbuyCash;

  /// No description provided for @mbuyDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery method'**
  String get mbuyDelivery;

  /// No description provided for @mbuyBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch pickup'**
  String get mbuyBranch;

  /// No description provided for @mbuyAddress.
  ///
  /// In en, this message translates to:
  /// **'Deliver to address'**
  String get mbuyAddress;

  /// No description provided for @mbuyAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Write the delivery address'**
  String get mbuyAddressHint;

  /// No description provided for @mbuySwipe.
  ///
  /// In en, this message translates to:
  /// **'Swipe to complete'**
  String get mbuySwipe;

  /// No description provided for @mbuySelect.
  ///
  /// In en, this message translates to:
  /// **'Select...'**
  String get mbuySelect;

  /// No description provided for @onboardingHello.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get onboardingHello;

  /// No description provided for @modelsAvailableTrims.
  ///
  /// In en, this message translates to:
  /// **'Available trims'**
  String get modelsAvailableTrims;

  /// No description provided for @modelsChooseTrim.
  ///
  /// In en, this message translates to:
  /// **'Choose trim'**
  String get modelsChooseTrim;

  /// No description provided for @modelsChosen.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get modelsChosen;

  /// No description provided for @modelsDiffsOnly.
  ///
  /// In en, this message translates to:
  /// **'Show differences only'**
  String get modelsDiffsOnly;

  /// No description provided for @modelsCompareHint.
  ///
  /// In en, this message translates to:
  /// **'Pick two trims to compare side by side'**
  String get modelsCompareHint;

  /// No description provided for @modelsColorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Available colors'**
  String get modelsColorsTitle;

  /// No description provided for @modelsSpecsFor.
  ///
  /// In en, this message translates to:
  /// **'Trim specifications'**
  String get modelsSpecsFor;

  /// No description provided for @pfTitle.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get pfTitle;

  /// No description provided for @pfMyData.
  ///
  /// In en, this message translates to:
  /// **'My data'**
  String get pfMyData;

  /// No description provided for @pfMyCars.
  ///
  /// In en, this message translates to:
  /// **'My cars'**
  String get pfMyCars;

  /// No description provided for @pfMyOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get pfMyOrders;

  /// No description provided for @pfMyBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get pfMyBookings;

  /// No description provided for @pfFinanceRequests.
  ///
  /// In en, this message translates to:
  /// **'Finance requests'**
  String get pfFinanceRequests;

  /// No description provided for @pfFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get pfFavorites;

  /// No description provided for @pfNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get pfNotifications;

  /// No description provided for @pfContactData.
  ///
  /// In en, this message translates to:
  /// **'Contact details'**
  String get pfContactData;

  /// No description provided for @pfPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get pfPassword;

  /// No description provided for @pfDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get pfDeleteAccount;

  /// No description provided for @pfSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get pfSave;

  /// No description provided for @pfSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved successfully'**
  String get pfSaved;

  /// No description provided for @pfSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Some data could not be saved'**
  String get pfSaveFailed;

  /// No description provided for @pfNameAr.
  ///
  /// In en, this message translates to:
  /// **'Name (Arabic)'**
  String get pfNameAr;

  /// No description provided for @pfNameEn.
  ///
  /// In en, this message translates to:
  /// **'Name (English)'**
  String get pfNameEn;

  /// No description provided for @pfFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get pfFirstName;

  /// No description provided for @pfMiddleName.
  ///
  /// In en, this message translates to:
  /// **'Middle name'**
  String get pfMiddleName;

  /// No description provided for @pfLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get pfLastName;

  /// No description provided for @pfGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get pfGender;

  /// No description provided for @pfCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get pfCountry;

  /// No description provided for @pfCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get pfCity;

  /// No description provided for @pfAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get pfAddress;

  /// No description provided for @pfIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity number'**
  String get pfIdentity;

  /// No description provided for @pfCr.
  ///
  /// In en, this message translates to:
  /// **'Commercial registration'**
  String get pfCr;

  /// No description provided for @pfAccountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get pfAccountType;

  /// No description provided for @pfPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get pfPhone;

  /// No description provided for @pfEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get pfEmail;

  /// No description provided for @pfPhoneExists.
  ///
  /// In en, this message translates to:
  /// **'This mobile number is already used by another account'**
  String get pfPhoneExists;

  /// No description provided for @pfEmailExists.
  ///
  /// In en, this message translates to:
  /// **'Email already in use'**
  String get pfEmailExists;

  /// No description provided for @pfIdentityExists.
  ///
  /// In en, this message translates to:
  /// **'Identity number already in use'**
  String get pfIdentityExists;

  /// No description provided for @pfOldPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get pfOldPassword;

  /// No description provided for @pfNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get pfNewPassword;

  /// No description provided for @pfConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get pfConfirmPassword;

  /// No description provided for @pfPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get pfPasswordMismatch;

  /// No description provided for @pfPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get pfPasswordShort;

  /// No description provided for @pfWrongOldPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password is incorrect'**
  String get pfWrongOldPassword;

  /// No description provided for @pfChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get pfChangePassword;

  /// No description provided for @pfDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'Your account will be deactivated and your data hidden from the app. This cannot be undone from the app.'**
  String get pfDeleteWarning;

  /// No description provided for @pfDeleteConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Type \"DELETE\" to confirm'**
  String get pfDeleteConfirmHint;

  /// No description provided for @pfDeleteWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get pfDeleteWord;

  /// No description provided for @pfSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get pfSignedInAs;

  /// No description provided for @pfChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get pfChangePhoto;

  /// No description provided for @pfViewPhoto.
  ///
  /// In en, this message translates to:
  /// **'View photo'**
  String get pfViewPhoto;

  /// No description provided for @pfPhotoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Photo updated'**
  String get pfPhotoUpdated;

  /// No description provided for @pfPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the photo — try again.'**
  String get pfPhotoFailed;

  /// No description provided for @pfGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get pfGuest;

  /// No description provided for @pfSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get pfSignIn;

  /// No description provided for @pfNoNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get pfNoNotifications;

  /// No description provided for @pfNoFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get pfNoFavorites;

  /// No description provided for @cmpTitle.
  ///
  /// In en, this message translates to:
  /// **'Complaints'**
  String get cmpTitle;

  /// No description provided for @cmpSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit a complaint'**
  String get cmpSubmit;

  /// No description provided for @cmpSubmitSub.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened and our team will follow up step by step'**
  String get cmpSubmitSub;

  /// No description provided for @cmpTrack.
  ///
  /// In en, this message translates to:
  /// **'Track complaints'**
  String get cmpTrack;

  /// No description provided for @cmpTrackSub.
  ///
  /// In en, this message translates to:
  /// **'Follow your complaints and our team\'s replies step by step'**
  String get cmpTrackSub;

  /// No description provided for @cmpType.
  ///
  /// In en, this message translates to:
  /// **'Complaint type'**
  String get cmpType;

  /// No description provided for @cmpTypeSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get cmpTypeSales;

  /// No description provided for @cmpTypeParts.
  ///
  /// In en, this message translates to:
  /// **'Spare parts'**
  String get cmpTypeParts;

  /// No description provided for @cmpTypeMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get cmpTypeMaintenance;

  /// No description provided for @cmpTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cmpTypeOther;

  /// No description provided for @cmpName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cmpName;

  /// No description provided for @cmpPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get cmpPhone;

  /// No description provided for @cmpEmail.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get cmpEmail;

  /// No description provided for @cmpSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject (optional)'**
  String get cmpSubject;

  /// No description provided for @cmpBody.
  ///
  /// In en, this message translates to:
  /// **'Complaint details'**
  String get cmpBody;

  /// No description provided for @cmpBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us exactly what happened…'**
  String get cmpBodyHint;

  /// No description provided for @cmpAttach.
  ///
  /// In en, this message translates to:
  /// **'Attached photos (optional)'**
  String get cmpAttach;

  /// No description provided for @cmpAttachHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 6 photos (max 4 MB each)'**
  String get cmpAttachHint;

  /// No description provided for @cmpConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to the privacy policy and processing of my personal data'**
  String get cmpConsent;

  /// No description provided for @cmpSend.
  ///
  /// In en, this message translates to:
  /// **'Submit complaint'**
  String get cmpSend;

  /// No description provided for @cmpSent.
  ///
  /// In en, this message translates to:
  /// **'Your complaint was received'**
  String get cmpSent;

  /// No description provided for @cmpRef.
  ///
  /// In en, this message translates to:
  /// **'Complaint number'**
  String get cmpRef;

  /// No description provided for @cmpStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Complaint received'**
  String get cmpStageReceived;

  /// No description provided for @cmpStageUpdated.
  ///
  /// In en, this message translates to:
  /// **'Update / reply'**
  String get cmpStageUpdated;

  /// No description provided for @cmpStageSolved.
  ///
  /// In en, this message translates to:
  /// **'Solved'**
  String get cmpStageSolved;

  /// No description provided for @cmpStatusNew.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get cmpStatusNew;

  /// No description provided for @cmpStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'New reply'**
  String get cmpStatusUpdated;

  /// No description provided for @cmpStatusSolved.
  ///
  /// In en, this message translates to:
  /// **'Solved'**
  String get cmpStatusSolved;

  /// No description provided for @cmpConversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get cmpConversation;

  /// No description provided for @cmpYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get cmpYou;

  /// No description provided for @cmpStaff.
  ///
  /// In en, this message translates to:
  /// **'Customer care team'**
  String get cmpStaff;

  /// No description provided for @cmpReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write your reply…'**
  String get cmpReplyHint;

  /// No description provided for @cmpReplySend.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get cmpReplySend;

  /// No description provided for @cmpEmpty.
  ///
  /// In en, this message translates to:
  /// **'No complaints yet'**
  String get cmpEmpty;

  /// No description provided for @cmpBodyText.
  ///
  /// In en, this message translates to:
  /// **'Complaint text'**
  String get cmpBodyText;

  /// No description provided for @finReqSub.
  ///
  /// In en, this message translates to:
  /// **'Own your car with financing offers you can\'t miss'**
  String get finReqSub;

  /// No description provided for @finAbsher.
  ///
  /// In en, this message translates to:
  /// **'Autofill from Absher'**
  String get finAbsher;

  /// No description provided for @finAbsherOtp.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get finAbsherOtp;

  /// No description provided for @finAbsherId.
  ///
  /// In en, this message translates to:
  /// **'Identity number'**
  String get finAbsherId;

  /// No description provided for @finAbsherMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get finAbsherMobile;

  /// No description provided for @finAbsherBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth (month and year)'**
  String get finAbsherBirth;

  /// No description provided for @finAbsherSend.
  ///
  /// In en, this message translates to:
  /// **'Send the verification code'**
  String get finAbsherSend;

  /// No description provided for @finAbsherConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get finAbsherConfirm;

  /// No description provided for @finAbsherFilled.
  ///
  /// In en, this message translates to:
  /// **'Details filled from Absher'**
  String get finAbsherFilled;

  /// No description provided for @finDocs.
  ///
  /// In en, this message translates to:
  /// **'Required documents'**
  String get finDocs;

  /// No description provided for @finDocsHint.
  ///
  /// In en, this message translates to:
  /// **'Optional for now — attach them to speed up your request, or our team will collect them'**
  String get finDocsHint;

  /// No description provided for @finWorkSector.
  ///
  /// In en, this message translates to:
  /// **'Employer type'**
  String get finWorkSector;

  /// No description provided for @finGov.
  ///
  /// In en, this message translates to:
  /// **'Governmental'**
  String get finGov;

  /// No description provided for @finPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private sector'**
  String get finPrivate;

  /// No description provided for @finIdDoc.
  ///
  /// In en, this message translates to:
  /// **'National ID'**
  String get finIdDoc;

  /// No description provided for @finLicenseDoc.
  ///
  /// In en, this message translates to:
  /// **'Driving license'**
  String get finLicenseDoc;

  /// No description provided for @finSalaryDoc.
  ///
  /// In en, this message translates to:
  /// **'Salary letter'**
  String get finSalaryDoc;

  /// No description provided for @finInsuranceDoc.
  ///
  /// In en, this message translates to:
  /// **'GOSI printout'**
  String get finInsuranceDoc;

  /// No description provided for @finStatementDoc.
  ///
  /// In en, this message translates to:
  /// **'Bank statement'**
  String get finStatementDoc;

  /// No description provided for @finUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get finUpload;

  /// No description provided for @finUploaded.
  ///
  /// In en, this message translates to:
  /// **'Attached'**
  String get finUploaded;

  /// No description provided for @finPickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file (image or PDF)'**
  String get finPickFile;

  /// No description provided for @finFileTooBig.
  ///
  /// In en, this message translates to:
  /// **'Max 4 MB'**
  String get finFileTooBig;

  /// No description provided for @docTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get docTakePhoto;

  /// No description provided for @docFromPhotos.
  ///
  /// In en, this message translates to:
  /// **'Choose from photos'**
  String get docFromPhotos;

  /// No description provided for @docFromFiles.
  ///
  /// In en, this message translates to:
  /// **'File (PDF or image)'**
  String get docFromFiles;

  /// No description provided for @docTooBigTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'The file is over 4 MB. Take a photo of the document or pick it from your photos and it will be resized automatically.'**
  String get docTooBigTakePhoto;

  /// No description provided for @docPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera or photos. Check the permissions in Settings.'**
  String get docPickFailed;

  /// No description provided for @finIncome.
  ///
  /// In en, this message translates to:
  /// **'Net monthly income'**
  String get finIncome;

  /// No description provided for @finFirstPayOptional.
  ///
  /// In en, this message translates to:
  /// **'Down payment (optional)'**
  String get finFirstPayOptional;

  /// No description provided for @finLastPay.
  ///
  /// In en, this message translates to:
  /// **'Final payment'**
  String get finLastPay;

  /// No description provided for @finMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly installment'**
  String get finMonthly;

  /// No description provided for @finFinalPrice.
  ///
  /// In en, this message translates to:
  /// **'Final price'**
  String get finFinalPrice;

  /// No description provided for @finPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance period'**
  String get finPeriodTitle;

  /// No description provided for @finMonths.
  ///
  /// In en, this message translates to:
  /// **'months'**
  String get finMonths;

  /// No description provided for @finNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get finNotes;

  /// No description provided for @finFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get finFullName;

  /// No description provided for @finSendReq.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get finSendReq;

  /// No description provided for @finReqSent.
  ///
  /// In en, this message translates to:
  /// **'Your request was received'**
  String get finReqSent;

  /// No description provided for @finReqRef.
  ///
  /// In en, this message translates to:
  /// **'Request number'**
  String get finReqRef;

  /// No description provided for @finTrackCta.
  ///
  /// In en, this message translates to:
  /// **'Track request'**
  String get finTrackCta;

  /// No description provided for @finBankRate.
  ///
  /// In en, this message translates to:
  /// **'Financing entity'**
  String get finBankRate;

  /// No description provided for @finIncomeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your net income'**
  String get finIncomeRequired;

  /// No description provided for @trkKindFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get trkKindFinance;

  /// No description provided for @acJobCard.
  ///
  /// In en, this message translates to:
  /// **'Job card'**
  String get acJobCard;

  /// No description provided for @acTabMyCars.
  ///
  /// In en, this message translates to:
  /// **'My cars'**
  String get acTabMyCars;

  /// No description provided for @acStoreToyota.
  ///
  /// In en, this message translates to:
  /// **'Toyota Store'**
  String get acStoreToyota;

  /// No description provided for @acStoreLexus.
  ///
  /// In en, this message translates to:
  /// **'Lexus Store'**
  String get acStoreLexus;

  /// No description provided for @acKm.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get acKm;

  /// No description provided for @acQuickTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick services'**
  String get acQuickTitle;

  /// No description provided for @cpnExclusive.
  ///
  /// In en, this message translates to:
  /// **'Exclusive offer'**
  String get cpnExclusive;

  /// No description provided for @cpnCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get cpnCopied;

  /// No description provided for @cpnRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cpnRemove;

  /// No description provided for @cpnCouponDiscount.
  ///
  /// In en, this message translates to:
  /// **'Coupon discount'**
  String get cpnCouponDiscount;

  /// No description provided for @svcPartsSub.
  ///
  /// In en, this message translates to:
  /// **'Genuine parts for your car — branch pickup'**
  String get svcPartsSub;

  /// No description provided for @mhTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance services'**
  String get mhTitle;

  /// No description provided for @mhHeroBadge.
  ///
  /// In en, this message translates to:
  /// **'Maintenance Center'**
  String get mhHeroBadge;

  /// No description provided for @mhHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Book your maintenance'**
  String get mhHeroTitle;

  /// No description provided for @mhHeroAccent.
  ///
  /// In en, this message translates to:
  /// **'in 10 seconds'**
  String get mhHeroAccent;

  /// No description provided for @mhHeroSub.
  ///
  /// In en, this message translates to:
  /// **'Certified maintenance center with 60+ years of experience. Original parts and factory-certified technicians.'**
  String get mhHeroSub;

  /// No description provided for @mhBadgeCertified.
  ///
  /// In en, this message translates to:
  /// **'Officially certified'**
  String get mhBadgeCertified;

  /// No description provided for @mhBadgeSaso.
  ///
  /// In en, this message translates to:
  /// **'SASO certified'**
  String get mhBadgeSaso;

  /// No description provided for @mhReserveNow.
  ///
  /// In en, this message translates to:
  /// **'Reserve now'**
  String get mhReserveNow;

  /// No description provided for @mhPeriodic.
  ///
  /// In en, this message translates to:
  /// **'Periodic schedule'**
  String get mhPeriodic;

  /// No description provided for @mhYears.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get mhYears;

  /// No description provided for @mhCars.
  ///
  /// In en, this message translates to:
  /// **'Cars served'**
  String get mhCars;

  /// No description provided for @mhSatisfaction.
  ///
  /// In en, this message translates to:
  /// **'Satisfaction'**
  String get mhSatisfaction;

  /// No description provided for @mhBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get mhBranches;

  /// No description provided for @mhJourney.
  ///
  /// In en, this message translates to:
  /// **'Your maintenance journey'**
  String get mhJourney;

  /// No description provided for @mhJourneySub.
  ///
  /// In en, this message translates to:
  /// **'Four simple steps from booking to handover.'**
  String get mhJourneySub;

  /// No description provided for @mhStep1.
  ///
  /// In en, this message translates to:
  /// **'Book appointment'**
  String get mhStep1;

  /// No description provided for @mhStep1Sub.
  ///
  /// In en, this message translates to:
  /// **'Choose the service and time that suits you'**
  String get mhStep1Sub;

  /// No description provided for @mhStep2.
  ///
  /// In en, this message translates to:
  /// **'Car inspection'**
  String get mhStep2;

  /// No description provided for @mhStep2Sub.
  ///
  /// In en, this message translates to:
  /// **'Our experts perform a precise comprehensive check'**
  String get mhStep2Sub;

  /// No description provided for @mhStep3.
  ///
  /// In en, this message translates to:
  /// **'Execution'**
  String get mhStep3;

  /// No description provided for @mhStep3Sub.
  ///
  /// In en, this message translates to:
  /// **'Maintenance completed with the highest quality standards'**
  String get mhStep3Sub;

  /// No description provided for @mhStep4.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get mhStep4;

  /// No description provided for @mhStep4Sub.
  ///
  /// In en, this message translates to:
  /// **'Receive your car ready and in best condition'**
  String get mhStep4Sub;

  /// No description provided for @mhOffers.
  ///
  /// In en, this message translates to:
  /// **'Maintenance offers'**
  String get mhOffers;

  /// No description provided for @mhWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why choose Hassan Jameel?'**
  String get mhWhyTitle;

  /// No description provided for @mhWhySub.
  ///
  /// In en, this message translates to:
  /// **'Numbers and facts that speak for themselves.'**
  String get mhWhySub;

  /// No description provided for @mhFeatures.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get mhFeatures;

  /// No description provided for @mhUs.
  ///
  /// In en, this message translates to:
  /// **'Us'**
  String get mhUs;

  /// No description provided for @mhOthers.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get mhOthers;

  /// No description provided for @mhRowParts.
  ///
  /// In en, this message translates to:
  /// **'100% original parts'**
  String get mhRowParts;

  /// No description provided for @mhRowDiag.
  ///
  /// In en, this message translates to:
  /// **'Factory-certified diagnostics'**
  String get mhRowDiag;

  /// No description provided for @mhRowTeam.
  ///
  /// In en, this message translates to:
  /// **'Specialized team'**
  String get mhRowTeam;

  /// No description provided for @mhRowReport.
  ///
  /// In en, this message translates to:
  /// **'Digital technical report with photos'**
  String get mhRowReport;

  /// No description provided for @mhRowTech.
  ///
  /// In en, this message translates to:
  /// **'Factory-certified technicians'**
  String get mhRowTech;

  /// No description provided for @mhFeedback.
  ///
  /// In en, this message translates to:
  /// **'Guest feedback'**
  String get mhFeedback;

  /// No description provided for @mhVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get mhVerified;

  /// No description provided for @mhPeriodicTitle.
  ///
  /// In en, this message translates to:
  /// **'Periodic maintenance schedule'**
  String get mhPeriodicTitle;

  /// No description provided for @mhPeriodicSub.
  ///
  /// In en, this message translates to:
  /// **'Pick a mileage to see its scheduled tasks.'**
  String get mhPeriodicSub;

  /// No description provided for @mhPeriodicEmpty.
  ///
  /// In en, this message translates to:
  /// **'No periodic data available.'**
  String get mhPeriodicEmpty;

  /// No description provided for @mhImportant.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get mhImportant;

  /// No description provided for @mhReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to book?'**
  String get mhReady;

  /// No description provided for @mhReadySub.
  ///
  /// In en, this message translates to:
  /// **'Reserve your slot in seconds and drive away with confidence.'**
  String get mhReadySub;

  /// No description provided for @mhBookService.
  ///
  /// In en, this message translates to:
  /// **'Book a service'**
  String get mhBookService;

  /// No description provided for @mhWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Talk on WhatsApp'**
  String get mhWhatsApp;

  /// No description provided for @alNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get alNickname;

  /// No description provided for @alRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get alRename;

  /// No description provided for @alSaved.
  ///
  /// In en, this message translates to:
  /// **'Name saved'**
  String get alSaved;

  /// No description provided for @contactPopTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer service'**
  String get contactPopTitle;

  /// No description provided for @contactPopOnline.
  ///
  /// In en, this message translates to:
  /// **'Online now'**
  String get contactPopOnline;

  /// No description provided for @contactPopWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp chat'**
  String get contactPopWhatsApp;

  /// No description provided for @contactPopCall.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get contactPopCall;

  /// No description provided for @osOrderDetails.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get osOrderDetails;

  /// No description provided for @osInclVat.
  ///
  /// In en, this message translates to:
  /// **'Including value added tax'**
  String get osInclVat;

  /// No description provided for @osExteriorColor.
  ///
  /// In en, this message translates to:
  /// **'Exterior color'**
  String get osExteriorColor;

  /// No description provided for @osInnerColor.
  ///
  /// In en, this message translates to:
  /// **'Inner color'**
  String get osInnerColor;

  /// No description provided for @osTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get osTotal;

  /// No description provided for @osAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Amount required to be paid'**
  String get osAmountRequired;

  /// No description provided for @osHowYouPay.
  ///
  /// In en, this message translates to:
  /// **'How you pay'**
  String get osHowYouPay;

  /// No description provided for @osPayHint.
  ///
  /// In en, this message translates to:
  /// **'The down payment is paid by Visa or Mada; the remaining amount via SADAD.'**
  String get osPayHint;

  /// No description provided for @formPayConfirm.
  ///
  /// In en, this message translates to:
  /// **'Pay & confirm'**
  String get formPayConfirm;

  /// No description provided for @reserveWillPay.
  ///
  /// In en, this message translates to:
  /// **'You will pay now'**
  String get reserveWillPay;

  /// No description provided for @linkTerms.
  ///
  /// In en, this message translates to:
  /// **'terms & conditions'**
  String get linkTerms;

  /// No description provided for @linkPrivacy.
  ///
  /// In en, this message translates to:
  /// **'privacy policy'**
  String get linkPrivacy;

  /// No description provided for @termsPrefix.
  ///
  /// In en, this message translates to:
  /// **'I have read the '**
  String get termsPrefix;

  /// No description provided for @termsJoin.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get termsJoin;

  /// No description provided for @termsSuffix.
  ///
  /// In en, this message translates to:
  /// **' and agree to them.'**
  String get termsSuffix;

  /// No description provided for @finReqLearnTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance requirements & documents'**
  String get finReqLearnTitle;

  /// No description provided for @finReqLearnMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get finReqLearnMore;

  /// No description provided for @finReqDialogReqs.
  ///
  /// In en, this message translates to:
  /// **'Finance requirements'**
  String get finReqDialogReqs;

  /// No description provided for @finReqDialogDocs.
  ///
  /// In en, this message translates to:
  /// **'Required documents'**
  String get finReqDialogDocs;

  /// No description provided for @finReqSaudi.
  ///
  /// In en, this message translates to:
  /// **'Saudi'**
  String get finReqSaudi;

  /// No description provided for @finReqResident.
  ///
  /// In en, this message translates to:
  /// **'Resident'**
  String get finReqResident;

  /// No description provided for @finReqAge.
  ///
  /// In en, this message translates to:
  /// **'Applicant aged 21 or over'**
  String get finReqAge;

  /// No description provided for @finReqWorkDuration.
  ///
  /// In en, this message translates to:
  /// **'At least 95 days in your current job'**
  String get finReqWorkDuration;

  /// No description provided for @finReqSalarySaudi.
  ///
  /// In en, this message translates to:
  /// **'Salary from SAR 3,000'**
  String get finReqSalarySaudi;

  /// No description provided for @finReqSalaryResident.
  ///
  /// In en, this message translates to:
  /// **'Salary from SAR 5,000'**
  String get finReqSalaryResident;

  /// No description provided for @finReqDoc1.
  ///
  /// In en, this message translates to:
  /// **'Valid national ID'**
  String get finReqDoc1;

  /// No description provided for @finReqDoc2.
  ///
  /// In en, this message translates to:
  /// **'Valid driving license'**
  String get finReqDoc2;

  /// No description provided for @finReqDoc3.
  ///
  /// In en, this message translates to:
  /// **'GOSI print, no older than 10 days'**
  String get finReqDoc3;

  /// No description provided for @finReqDoc4.
  ///
  /// In en, this message translates to:
  /// **'Salary certificate attested by the Chamber of Commerce, no older than 2 months'**
  String get finReqDoc4;

  /// No description provided for @finReqDoc5.
  ///
  /// In en, this message translates to:
  /// **'Bank statement for the last 3 months'**
  String get finReqDoc5;

  /// No description provided for @cpcTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your purchase'**
  String get cpcTitle;

  /// No description provided for @cpcDepositBanner.
  ///
  /// In en, this message translates to:
  /// **'Your deposit is received and your car is reserved. Continue the purchase steps below.'**
  String get cpcDepositBanner;

  /// No description provided for @cpcYourCar.
  ///
  /// In en, this message translates to:
  /// **'Your car'**
  String get cpcYourCar;

  /// No description provided for @cpcStepProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection & Shading'**
  String get cpcStepProtection;

  /// No description provided for @cpcStepContract.
  ///
  /// In en, this message translates to:
  /// **'Contract & signature'**
  String get cpcStepContract;

  /// No description provided for @cpcStepDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery scheduling'**
  String get cpcStepDelivery;

  /// No description provided for @cpcStepPayment.
  ///
  /// In en, this message translates to:
  /// **'Remaining payment'**
  String get cpcStepPayment;

  /// No description provided for @cpcProtectionHint.
  ///
  /// In en, this message translates to:
  /// **'We fit it before delivery; its price is added to the remaining amount.'**
  String get cpcProtectionHint;

  /// No description provided for @cpcNoPackages.
  ///
  /// In en, this message translates to:
  /// **'No protection packages are available for this vehicle. You can continue without adding any.'**
  String get cpcNoPackages;

  /// No description provided for @cpcNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'None selected'**
  String get cpcNoneSelected;

  /// No description provided for @cpcSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String cpcSelectedCount(int count);

  /// No description provided for @cpcByChoice.
  ///
  /// In en, this message translates to:
  /// **'By selection'**
  String get cpcByChoice;

  /// No description provided for @cpcConfirmSelection.
  ///
  /// In en, this message translates to:
  /// **'Confirm selection'**
  String get cpcConfirmSelection;

  /// No description provided for @cpcContinueWithout.
  ///
  /// In en, this message translates to:
  /// **'Continue without adding'**
  String get cpcContinueWithout;

  /// No description provided for @cpcLockedStep.
  ///
  /// In en, this message translates to:
  /// **'This step is coming soon in the app — our team will contact you to complete it.'**
  String get cpcLockedStep;

  /// No description provided for @cpcNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find the car reservation for this link.'**
  String get cpcNotFound;

  /// No description provided for @cpcResumeBanner.
  ///
  /// In en, this message translates to:
  /// **'Continue your car purchase'**
  String get cpcResumeBanner;

  /// No description provided for @cpcSelectionDone.
  ///
  /// In en, this message translates to:
  /// **'Your selection is noted — the next steps will be completed with our team.'**
  String get cpcSelectionDone;

  /// No description provided for @cpcCompletePurchase.
  ///
  /// In en, this message translates to:
  /// **'Complete purchase'**
  String get cpcCompletePurchase;

  /// No description provided for @cpcBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get cpcBack;

  /// No description provided for @cpcSignInFirst.
  ///
  /// In en, this message translates to:
  /// **'Sign in to follow the steps of your car purchase.'**
  String get cpcSignInFirst;

  /// No description provided for @cpcContractTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales contract'**
  String get cpcContractTitle;

  /// No description provided for @cpcAddons.
  ///
  /// In en, this message translates to:
  /// **'Add-ons:'**
  String get cpcAddons;

  /// No description provided for @cpcContractPreparing.
  ///
  /// In en, this message translates to:
  /// **'Creating your sales order and preparing the contract, please don\'t close this screen…'**
  String get cpcContractPreparing;

  /// No description provided for @cpcContractFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the sales order.'**
  String get cpcContractFailed;

  /// No description provided for @cpcContractReady.
  ///
  /// In en, this message translates to:
  /// **'Your sales contract is ready.'**
  String get cpcContractReady;

  /// No description provided for @cpcViewContract.
  ///
  /// In en, this message translates to:
  /// **'Read the contract (PDF)'**
  String get cpcViewContract;

  /// No description provided for @cpcAgreeContract.
  ///
  /// In en, this message translates to:
  /// **'I agree to the terms & conditions of the sales contract.'**
  String get cpcAgreeContract;

  /// No description provided for @cpcAgreeFirst.
  ///
  /// In en, this message translates to:
  /// **'Please agree to the terms first.'**
  String get cpcAgreeFirst;

  /// No description provided for @cpcNoIdentity.
  ///
  /// In en, this message translates to:
  /// **'Your account has no valid identity number.'**
  String get cpcNoIdentity;

  /// No description provided for @cpcSignAbsher.
  ///
  /// In en, this message translates to:
  /// **'Sign with Absher'**
  String get cpcSignAbsher;

  /// No description provided for @cpcSignOtpHint.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification code to the phone registered in Absher'**
  String get cpcSignOtpHint;

  /// No description provided for @cpcSignConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign the contract'**
  String get cpcSignConfirm;

  /// No description provided for @cpcSignResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get cpcSignResend;

  /// No description provided for @cpcSignSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the verification code, try again.'**
  String get cpcSignSendFailed;

  /// No description provided for @cpcSignInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid verification code.'**
  String get cpcSignInvalidOtp;

  /// No description provided for @cpcTestModeSign.
  ///
  /// In en, this message translates to:
  /// **'Test mode: signing without Absher.'**
  String get cpcTestModeSign;

  /// No description provided for @cpcSignTest.
  ///
  /// In en, this message translates to:
  /// **'Sign contract (test)'**
  String get cpcSignTest;

  /// No description provided for @cpcAlreadySigned.
  ///
  /// In en, this message translates to:
  /// **'The contract is signed.'**
  String get cpcAlreadySigned;

  /// No description provided for @cpcContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get cpcContinue;

  /// No description provided for @cpcDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a date and time to receive your car.'**
  String get cpcDeliveryHint;

  /// No description provided for @cpcDeliveryLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading delivery scheduling…'**
  String get cpcDeliveryLoading;

  /// No description provided for @cpcDeliveryNotReady.
  ///
  /// In en, this message translates to:
  /// **'Delivery scheduling will open once your order is confirmed. You can continue to payment now and schedule delivery later.'**
  String get cpcDeliveryNotReady;

  /// No description provided for @cpcDeliveryDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get cpcDeliveryDate;

  /// No description provided for @cpcDeliveryTimes.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get cpcDeliveryTimes;

  /// No description provided for @cpcDeliveryNoSlots.
  ///
  /// In en, this message translates to:
  /// **'No available times on this day. Try another date.'**
  String get cpcDeliveryNoSlots;

  /// No description provided for @cpcDeliveryBooked.
  ///
  /// In en, this message translates to:
  /// **'Delivery slot booked'**
  String get cpcDeliveryBooked;

  /// No description provided for @cpcDeliveryBookFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t book the slot, try again.'**
  String get cpcDeliveryBookFailed;

  /// No description provided for @cpcDeliveryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm slot'**
  String get cpcDeliveryConfirm;

  /// No description provided for @cpcDeliveryLater.
  ///
  /// In en, this message translates to:
  /// **'Schedule later'**
  String get cpcDeliveryLater;

  /// No description provided for @cpcContinuePayment.
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get cpcContinuePayment;

  /// No description provided for @cpcPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay the remaining amount'**
  String get cpcPayTitle;

  /// No description provided for @cpcPayCar.
  ///
  /// In en, this message translates to:
  /// **'Car price (incl. VAT)'**
  String get cpcPayCar;

  /// No description provided for @cpcPayAddons.
  ///
  /// In en, this message translates to:
  /// **'Add-ons (protection & shading)'**
  String get cpcPayAddons;

  /// No description provided for @cpcPayDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit paid'**
  String get cpcPayDeposit;

  /// No description provided for @cpcPayRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining amount'**
  String get cpcPayRemaining;

  /// No description provided for @cpcPayProceed.
  ///
  /// In en, this message translates to:
  /// **'Proceed to payment'**
  String get cpcPayProceed;

  /// No description provided for @cpcSadadOpenBank.
  ///
  /// In en, this message translates to:
  /// **'Open your bank app → SADAD and enter the number to pay.'**
  String get cpcSadadOpenBank;

  /// No description provided for @cpcPayDone.
  ///
  /// In en, this message translates to:
  /// **'Your car purchase is complete'**
  String get cpcPayDone;

  /// No description provided for @cpcPayProcessing.
  ///
  /// In en, this message translates to:
  /// **'Payment is being processed'**
  String get cpcPayProcessing;

  /// No description provided for @cpcPayThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for choosing Hassan Jameel. Your delivery details will follow shortly.'**
  String get cpcPayThanks;

  /// No description provided for @cpcPayConfirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming your payment…'**
  String get cpcPayConfirming;

  /// No description provided for @cpcTestModePay.
  ///
  /// In en, this message translates to:
  /// **'Test mode: payment is marked complete without going to the gateway.'**
  String get cpcTestModePay;

  /// No description provided for @cpcPayTest.
  ///
  /// In en, this message translates to:
  /// **'Complete purchase (test)'**
  String get cpcPayTest;

  /// No description provided for @cpcTestPaid.
  ///
  /// In en, this message translates to:
  /// **'Purchase completed (test mode)'**
  String get cpcTestPaid;

  /// No description provided for @cpcTestPaidHint.
  ///
  /// In en, this message translates to:
  /// **'All steps passed successfully without a real charge.'**
  String get cpcTestPaidHint;

  /// No description provided for @offersFinancingBy.
  ///
  /// In en, this message translates to:
  /// **'Financing by'**
  String get offersFinancingBy;

  /// No description provided for @offersRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Finance rate'**
  String get offersRateLabel;

  /// No description provided for @offersDefaultMonths.
  ///
  /// In en, this message translates to:
  /// **'months, default term'**
  String get offersDefaultMonths;

  /// No description provided for @offersMaxMonths.
  ///
  /// In en, this message translates to:
  /// **'months, maximum'**
  String get offersMaxMonths;

  /// No description provided for @pfDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Warning: this will permanently delete your account and hide all your data — it cannot be undone from the app.'**
  String get pfDeleteNote;

  /// No description provided for @pfDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get pfDeleteDialogTitle;

  /// No description provided for @pfDeleteDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? Your data will be hidden from the app and this cannot be undone.'**
  String get pfDeleteDialogBody;

  /// No description provided for @pfCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get pfCancel;

  /// No description provided for @osGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get osGrade;

  /// No description provided for @osModelYear.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get osModelYear;

  /// No description provided for @osVehicleSpecs.
  ///
  /// In en, this message translates to:
  /// **'Vehicle specifications'**
  String get osVehicleSpecs;

  /// No description provided for @secFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint'**
  String get secFingerprint;

  /// No description provided for @secDevicePasscode.
  ///
  /// In en, this message translates to:
  /// **'device passcode'**
  String get secDevicePasscode;

  /// No description provided for @secLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App locked'**
  String get secLockTitle;

  /// No description provided for @secUnlockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Hassan Jameel'**
  String get secUnlockReason;

  /// No description provided for @secUnlockWith.
  ///
  /// In en, this message translates to:
  /// **'Unlock with {method}'**
  String secUnlockWith(String method);

  /// No description provided for @secEnableReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to turn on the lock'**
  String get secEnableReason;

  /// No description provided for @secPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Use {method} next time'**
  String secPromptTitle(String method);

  /// No description provided for @secPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app with a glance or a touch instead of a code. Your data stays on this phone.'**
  String get secPromptBody;

  /// No description provided for @secPromptEnable.
  ///
  /// In en, this message translates to:
  /// **'Use {method}'**
  String secPromptEnable(String method);

  /// No description provided for @secPromptLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get secPromptLater;

  /// No description provided for @pushPrimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Know the moment your car is ready'**
  String get pushPrimerTitle;

  /// No description provided for @pushPrimerBody.
  ///
  /// In en, this message translates to:
  /// **'Service reminders, your car\'s workshop stage and invoices. Offers only if you turn them on.'**
  String get pushPrimerBody;

  /// No description provided for @pushPrimerAllow.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get pushPrimerAllow;

  /// No description provided for @wdNextService.
  ///
  /// In en, this message translates to:
  /// **'Next service'**
  String get wdNextService;

  /// No description provided for @wdKmLeft.
  ///
  /// In en, this message translates to:
  /// **'km left'**
  String get wdKmLeft;

  /// No description provided for @wdOverdue.
  ///
  /// In en, this message translates to:
  /// **'Service overdue'**
  String get wdOverdue;

  /// No description provided for @wdNeedsReading.
  ///
  /// In en, this message translates to:
  /// **'Update your odometer'**
  String get wdNeedsReading;

  /// No description provided for @wdInWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Your car is in the workshop'**
  String get wdInWorkshop;

  /// No description provided for @wdReadyToPay.
  ///
  /// In en, this message translates to:
  /// **'Invoice ready to pay'**
  String get wdReadyToPay;

  /// No description provided for @woReadyForPickup.
  ///
  /// In en, this message translates to:
  /// **'The car is ready for pickup'**
  String get woReadyForPickup;

  /// No description provided for @woPayAtPickup.
  ///
  /// In en, this message translates to:
  /// **'Pay now and pick it up straight away, or pay at pickup.'**
  String get woPayAtPickup;

  /// No description provided for @wdBookService.
  ///
  /// In en, this message translates to:
  /// **'Book service'**
  String get wdBookService;

  /// No description provided for @wdSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your car'**
  String get wdSignIn;

  /// No description provided for @wdNoCar.
  ///
  /// In en, this message translates to:
  /// **'Add your car'**
  String get wdNoCar;

  /// No description provided for @wdUpcomingBooking.
  ///
  /// In en, this message translates to:
  /// **'Your next visit'**
  String get wdUpcomingBooking;

  /// No description provided for @wdStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get wdStageReceived;

  /// No description provided for @wdStageInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get wdStageInProgress;

  /// No description provided for @wdStageQualityCheck.
  ///
  /// In en, this message translates to:
  /// **'Final check'**
  String get wdStageQualityCheck;

  /// No description provided for @wdStageReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get wdStageReady;

  /// No description provided for @wdStagePayment.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get wdStagePayment;

  /// No description provided for @stAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get stAccount;

  /// No description provided for @stAccountDetails.
  ///
  /// In en, this message translates to:
  /// **'My details and cars'**
  String get stAccountDetails;

  /// No description provided for @stSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security and privacy'**
  String get stSecurity;

  /// No description provided for @stSecurityFooter.
  ///
  /// In en, this message translates to:
  /// **'When on, the app asks for you whenever you come back after the set time.'**
  String get stSecurityFooter;

  /// No description provided for @stLockWith.
  ///
  /// In en, this message translates to:
  /// **'Lock with {method}'**
  String stLockWith(String method);

  /// No description provided for @stLockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'App lock (not available on this phone)'**
  String get stLockUnavailable;

  /// No description provided for @stLockAfter.
  ///
  /// In en, this message translates to:
  /// **'Require unlock'**
  String get stLockAfter;

  /// No description provided for @stLockImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get stLockImmediately;

  /// No description provided for @stLockAfterMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{After 1 minute} other{After {count} minutes}}'**
  String stLockAfterMinutes(int count);

  /// No description provided for @stPrivacyShield.
  ///
  /// In en, this message translates to:
  /// **'Hide content in the app switcher'**
  String get stPrivacyShield;

  /// No description provided for @stNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get stNotifications;

  /// No description provided for @stNotifFooter.
  ///
  /// In en, this message translates to:
  /// **'Safety and recall notices always reach you.'**
  String get stNotifFooter;

  /// No description provided for @stNotifSystemOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off on this phone'**
  String get stNotifSystemOff;

  /// No description provided for @stTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get stTurnOn;

  /// No description provided for @stNotifService.
  ///
  /// In en, this message translates to:
  /// **'Service and my car'**
  String get stNotifService;

  /// No description provided for @stNotifPayments.
  ///
  /// In en, this message translates to:
  /// **'Approvals and payments'**
  String get stNotifPayments;

  /// No description provided for @stNotifOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders and finance'**
  String get stNotifOrders;

  /// No description provided for @stNotifMarketing.
  ///
  /// In en, this message translates to:
  /// **'Offers and news'**
  String get stNotifMarketing;

  /// No description provided for @stLiveActivity.
  ///
  /// In en, this message translates to:
  /// **'Live tracking on the Lock Screen'**
  String get stLiveActivity;

  /// No description provided for @stLiveProgress.
  ///
  /// In en, this message translates to:
  /// **'Follow my car in notifications'**
  String get stLiveProgress;

  /// No description provided for @stAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance and language'**
  String get stAppearance;

  /// No description provided for @stTheme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get stTheme;

  /// No description provided for @stThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get stThemeSystem;

  /// No description provided for @stThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get stThemeLight;

  /// No description provided for @stThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get stThemeDark;

  /// No description provided for @stLangSystem.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get stLangSystem;

  /// No description provided for @stLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get stLanguage;

  /// No description provided for @stFeedback.
  ///
  /// In en, this message translates to:
  /// **'Touch'**
  String get stFeedback;

  /// No description provided for @stHaptics.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get stHaptics;

  /// No description provided for @stHapticsFooter.
  ///
  /// In en, this message translates to:
  /// **'A short tap confirms adding to cart, paying and booking.'**
  String get stHapticsFooter;

  /// No description provided for @stWidgets.
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get stWidgets;

  /// No description provided for @stAddWidget.
  ///
  /// In en, this message translates to:
  /// **'Add your car widget'**
  String get stAddWidget;

  /// No description provided for @stWidgetIntro.
  ///
  /// In en, this message translates to:
  /// **'The widget shows your car, the next service and your car\'s workshop stage without opening the app.'**
  String get stWidgetIntro;

  /// No description provided for @stWidgetIos1.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold an empty area of your Home Screen until the apps jiggle.'**
  String get stWidgetIos1;

  /// No description provided for @stWidgetIos2.
  ///
  /// In en, this message translates to:
  /// **'Tap Edit, then Add Widget.'**
  String get stWidgetIos2;

  /// No description provided for @stWidgetIos3.
  ///
  /// In en, this message translates to:
  /// **'Search for Hassan Jameel and pick a size.'**
  String get stWidgetIos3;

  /// No description provided for @stWidgetIos4.
  ///
  /// In en, this message translates to:
  /// **'You can add it to the Lock Screen too, and it shows up in CarPlay automatically.'**
  String get stWidgetIos4;

  /// No description provided for @stWidgetAndroid1.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold an empty area of your Home screen.'**
  String get stWidgetAndroid1;

  /// No description provided for @stWidgetAndroid2.
  ///
  /// In en, this message translates to:
  /// **'Tap Widgets, then Hassan Jameel.'**
  String get stWidgetAndroid2;

  /// No description provided for @stWidgetAndroid3.
  ///
  /// In en, this message translates to:
  /// **'Drag the widget where you want it.'**
  String get stWidgetAndroid3;

  /// No description provided for @stPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy and data'**
  String get stPrivacy;

  /// No description provided for @stPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get stPrivacyPolicy;

  /// No description provided for @stClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear temporary data'**
  String get stClearCache;

  /// No description provided for @stCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Temporary data cleared'**
  String get stCacheCleared;

  /// No description provided for @stDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get stDeleteAccount;

  /// No description provided for @stAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get stAbout;

  /// No description provided for @stRateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate the app'**
  String get stRateApp;

  /// No description provided for @stContactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get stContactUs;

  /// No description provided for @stTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get stTerms;

  /// No description provided for @stOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get stOpenSourceLicenses;

  /// No description provided for @stVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get stVersion;

  /// No description provided for @stSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this phone?'**
  String get stSignOutConfirm;

  /// No description provided for @storeTitle.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get storeTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navOnlineCars.
  ///
  /// In en, this message translates to:
  /// **'Online cars'**
  String get navOnlineCars;

  /// No description provided for @navSectionStore.
  ///
  /// In en, this message translates to:
  /// **'Store sections'**
  String get navSectionStore;

  /// No description provided for @navSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navSectionAccount;

  /// No description provided for @navTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get navTools;

  /// No description provided for @navSearchApp.
  ///
  /// In en, this message translates to:
  /// **'Search the app'**
  String get navSearchApp;

  /// No description provided for @navSections.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get navSections;

  /// No description provided for @navCtxNotifKinds.
  ///
  /// In en, this message translates to:
  /// **'Notification types'**
  String get navCtxNotifKinds;

  /// No description provided for @navCtxOrdersFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter orders'**
  String get navCtxOrdersFilter;

  /// No description provided for @navCollapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get navCollapseSidebar;

  /// No description provided for @navExpandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get navExpandSidebar;

  /// No description provided for @storeSub.
  ///
  /// In en, this message translates to:
  /// **'Cars, maintenance, protection and parts'**
  String get storeSub;

  /// No description provided for @storeSvcCars.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get storeSvcCars;

  /// No description provided for @storeSvcProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get storeSvcProtection;

  /// No description provided for @storeSvcMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get storeSvcMaintenance;

  /// No description provided for @storeSvcUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get storeSvcUsed;

  /// No description provided for @storeSvcFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get storeSvcFinance;

  /// No description provided for @storeSvcParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get storeSvcParts;

  /// No description provided for @partsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get partsCategories;

  /// No description provided for @pfMyCarsOrders.
  ///
  /// In en, this message translates to:
  /// **'My cars & orders'**
  String get pfMyCarsOrders;

  /// No description provided for @pfHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get pfHelp;

  /// No description provided for @modelRequestQuote.
  ///
  /// In en, this message translates to:
  /// **'Request a quote'**
  String get modelRequestQuote;

  /// No description provided for @acPmTitle.
  ///
  /// In en, this message translates to:
  /// **'{km} km service'**
  String acPmTitle(String km);

  /// No description provided for @acPmLeft.
  ///
  /// In en, this message translates to:
  /// **'{km} km left'**
  String acPmLeft(String km);

  /// No description provided for @acLastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit {date}'**
  String acLastVisit(String date);

  /// No description provided for @pfEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get pfEdit;

  /// No description provided for @trkTabActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get trkTabActive;

  /// No description provided for @trkTabDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get trkTabDone;

  /// No description provided for @trkFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance request · {bank}'**
  String trkFinanceTitle(String bank);

  /// No description provided for @acAddCarQuick.
  ///
  /// In en, this message translates to:
  /// **'Add a car in seconds'**
  String get acAddCarQuick;

  /// No description provided for @acAddCarCardSub.
  ///
  /// In en, this message translates to:
  /// **'Photograph the registration card or enter the VIN, and we fetch the details and service history automatically.'**
  String get acAddCarCardSub;

  /// No description provided for @acAddCarCardCta.
  ///
  /// In en, this message translates to:
  /// **'Scan registration'**
  String get acAddCarCardCta;

  /// No description provided for @mbChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get mbChange;

  /// No description provided for @mbSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'This time was just booked. Please pick another time.'**
  String get mbSlotTaken;

  /// No description provided for @bookingHourNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'That time isn\'t available for this service. Pick an earlier time or another day.'**
  String get bookingHourNotAllowed;

  /// No description provided for @mbStepOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String mbStepOfTotal(int step, int total);

  /// No description provided for @mbTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get mbTime;

  /// No description provided for @finAbsherSub.
  ///
  /// In en, this message translates to:
  /// **'Name, ID number and mobile'**
  String get finAbsherSub;

  /// No description provided for @finReqNo.
  ///
  /// In en, this message translates to:
  /// **'Request no. {id}'**
  String finReqNo(String id);

  /// No description provided for @notifToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notifToday;

  /// No description provided for @notifThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get notifThisWeek;

  /// No description provided for @notifEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get notifEarlier;

  /// No description provided for @stNavStyle.
  ///
  /// In en, this message translates to:
  /// **'Navigation bar'**
  String get stNavStyle;

  /// No description provided for @stGlass.
  ///
  /// In en, this message translates to:
  /// **'Liquid glass'**
  String get stGlass;

  /// No description provided for @stClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get stClassic;

  /// No description provided for @stGlassHint.
  ///
  /// In en, this message translates to:
  /// **'Liquid glass is the default; it switches to classic automatically when Increase Contrast is on.'**
  String get stGlassHint;

  /// No description provided for @storeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a car, part or package'**
  String get storeSearchHint;

  /// No description provided for @storeSearchCars.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get storeSearchCars;

  /// No description provided for @storeSearchParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get storeSearchParts;

  /// No description provided for @storeSearchServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get storeSearchServices;

  /// No description provided for @storeSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No results — try another word.'**
  String get storeSearchEmpty;

  /// No description provided for @storeBuyOnline.
  ///
  /// In en, this message translates to:
  /// **'Buy online'**
  String get storeBuyOnline;

  /// No description provided for @storeBuyOnlineSub.
  ///
  /// In en, this message translates to:
  /// **'Ready cars, clear prices'**
  String get storeBuyOnlineSub;

  /// No description provided for @storeProtectionSub.
  ///
  /// In en, this message translates to:
  /// **'Fitted at the branch, by appointment'**
  String get storeProtectionSub;

  /// No description provided for @storePartsSub.
  ///
  /// In en, this message translates to:
  /// **'Genuine and guaranteed'**
  String get storePartsSub;

  /// No description provided for @modelsAll.
  ///
  /// In en, this message translates to:
  /// **'All models'**
  String get modelsAll;

  /// No description provided for @modelsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} models'**
  String modelsCount(int count);

  /// No description provided for @a11yBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get a11yBranches;

  /// No description provided for @a11yRemoveFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get a11yRemoveFavorite;

  /// No description provided for @a11yIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get a11yIncrease;

  /// No description provided for @a11yDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get a11yDecrease;

  /// No description provided for @a11yShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get a11yShowPassword;

  /// No description provided for @a11yHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get a11yHidePassword;

  /// No description provided for @dashInWorkshop.
  ///
  /// In en, this message translates to:
  /// **'In the workshop now'**
  String get dashInWorkshop;

  /// No description provided for @dashModelYear.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get dashModelYear;

  /// No description provided for @dashFullTracking.
  ///
  /// In en, this message translates to:
  /// **'Full tracking'**
  String get dashFullTracking;

  /// No description provided for @dashContactSub.
  ///
  /// In en, this message translates to:
  /// **'Your branch and advisor'**
  String get dashContactSub;

  /// No description provided for @dashMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get dashMessage;

  /// No description provided for @ghReadyOnline.
  ///
  /// In en, this message translates to:
  /// **'Ready to buy online'**
  String get ghReadyOnline;

  /// No description provided for @ghRegisterAddCar.
  ///
  /// In en, this message translates to:
  /// **'Sign up and add your car'**
  String get ghRegisterAddCar;

  /// No description provided for @ghRegisterAddCarSub.
  ///
  /// In en, this message translates to:
  /// **'Service reminders, live workshop tracking and offers for your car.'**
  String get ghRegisterAddCarSub;

  /// No description provided for @storeAllModels.
  ///
  /// In en, this message translates to:
  /// **'All models'**
  String get storeAllModels;

  /// No description provided for @storeNoOnlineCars.
  ///
  /// In en, this message translates to:
  /// **'No online cars right now'**
  String get storeNoOnlineCars;

  /// No description provided for @storeNoOnlineCarsBody.
  ///
  /// In en, this message translates to:
  /// **'Browse all models or used cars.'**
  String get storeNoOnlineCarsBody;

  /// No description provided for @storeNoModels.
  ///
  /// In en, this message translates to:
  /// **'No models to show right now'**
  String get storeNoModels;

  /// No description provided for @storeFromShort.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get storeFromShort;

  /// No description provided for @storeOfferEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Store offer'**
  String get storeOfferEyebrow;

  /// No description provided for @storeOfferDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Ends today} =1{1 day left} other{{count} days left}}'**
  String storeOfferDaysLeft(int count);

  /// No description provided for @storePartsMine.
  ///
  /// In en, this message translates to:
  /// **'Genuine parts for your car'**
  String get storePartsMine;

  /// No description provided for @storePartsMineSub.
  ///
  /// In en, this message translates to:
  /// **'Matched to your car\'s model and year'**
  String get storePartsMineSub;

  /// No description provided for @storePartsOther.
  ///
  /// In en, this message translates to:
  /// **'Another car?'**
  String get storePartsOther;

  /// No description provided for @storePartsOtherSub.
  ///
  /// In en, this message translates to:
  /// **'Choose the model and year to see matching parts'**
  String get storePartsOtherSub;

  /// No description provided for @storePartsSubFit.
  ///
  /// In en, this message translates to:
  /// **'Genuine and matched to your car'**
  String get storePartsSubFit;

  /// No description provided for @storeProtectionSubLong.
  ///
  /// In en, this message translates to:
  /// **'Fitted at the branch at a time you choose'**
  String get storeProtectionSubLong;

  /// No description provided for @storeUsedCars.
  ///
  /// In en, this message translates to:
  /// **'Used cars'**
  String get storeUsedCars;

  /// No description provided for @pmTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get pmTitle;

  /// No description provided for @pmSecure.
  ///
  /// In en, this message translates to:
  /// **'Secure payment via MyFatoorah'**
  String get pmSecure;

  /// No description provided for @pmApplePay.
  ///
  /// In en, this message translates to:
  /// **'Apple Pay'**
  String get pmApplePay;

  /// No description provided for @pmApplePaySub.
  ///
  /// In en, this message translates to:
  /// **'With a touch of Face ID'**
  String get pmApplePaySub;

  /// No description provided for @pmCard.
  ///
  /// In en, this message translates to:
  /// **'mada or credit card'**
  String get pmCard;

  /// No description provided for @pmCardSub.
  ///
  /// In en, this message translates to:
  /// **'mada, Visa or Mastercard'**
  String get pmCardSub;

  /// No description provided for @pmStcPay.
  ///
  /// In en, this message translates to:
  /// **'STC Pay'**
  String get pmStcPay;

  /// No description provided for @pmStcPaySub.
  ///
  /// In en, this message translates to:
  /// **'From your wallet with your mobile number'**
  String get pmStcPaySub;

  /// No description provided for @pmBnpl.
  ///
  /// In en, this message translates to:
  /// **'Split it, interest-free'**
  String get pmBnpl;

  /// No description provided for @pmBnplSub.
  ///
  /// In en, this message translates to:
  /// **'4 payments × {amount} with Tabby · or 3 with Tamara'**
  String pmBnplSub(String amount);

  /// No description provided for @pmSadad.
  ///
  /// In en, this message translates to:
  /// **'SADAD'**
  String get pmSadad;

  /// No description provided for @pmSadadSub.
  ///
  /// In en, this message translates to:
  /// **'A bill number you pay from your bank app within 24 hours'**
  String get pmSadadSub;

  /// No description provided for @pmUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available here'**
  String get pmUnavailable;

  /// No description provided for @pmWhyDeposit.
  ///
  /// In en, this message translates to:
  /// **'The car deposit is paid at once to secure your reservation'**
  String get pmWhyDeposit;

  /// No description provided for @pmWhyCar.
  ///
  /// In en, this message translates to:
  /// **'To pay for the car in instalments, request bank financing'**
  String get pmWhyCar;

  /// No description provided for @pmWhyNoPath.
  ///
  /// In en, this message translates to:
  /// **'Not supported for this order yet'**
  String get pmWhyNoPath;

  /// No description provided for @pmWhyBnplPaused.
  ///
  /// In en, this message translates to:
  /// **'Instalments are paused for this order'**
  String get pmWhyBnplPaused;

  /// No description provided for @pmTabbyChip.
  ///
  /// In en, this message translates to:
  /// **'Tabby · 4 payments'**
  String get pmTabbyChip;

  /// No description provided for @pmTamaraChip.
  ///
  /// In en, this message translates to:
  /// **'Tamara · 3 payments'**
  String get pmTamaraChip;

  /// No description provided for @pmCtaCard.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} by card'**
  String pmCtaCard(String amount);

  /// No description provided for @pmCtaStcPay.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} with STC Pay'**
  String pmCtaStcPay(String amount);

  /// No description provided for @pmCtaTabby.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} with Tabby'**
  String pmCtaTabby(String amount);

  /// No description provided for @pmCtaTamara.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} with Tamara'**
  String pmCtaTamara(String amount);

  /// No description provided for @pmCtaSadad.
  ///
  /// In en, this message translates to:
  /// **'Issue a SADAD number for {amount}'**
  String pmCtaSadad(String amount);

  /// No description provided for @pmApplePayButton.
  ///
  /// In en, this message translates to:
  /// **'Pay with'**
  String get pmApplePayButton;

  /// No description provided for @pmApplePayButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Pay with Apple Pay'**
  String get pmApplePayButtonLabel;

  /// No description provided for @pmTotalVat.
  ///
  /// In en, this message translates to:
  /// **'Total incl. VAT'**
  String get pmTotalVat;

  /// No description provided for @pmStripTitle.
  ///
  /// In en, this message translates to:
  /// **'Accepted payment methods'**
  String get pmStripTitle;

  /// No description provided for @pmStripBnplNote.
  ///
  /// In en, this message translates to:
  /// **'Interest-free instalments are not available here · {why}'**
  String pmStripBnplNote(String why);

  /// No description provided for @pmScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get pmScreenTitle;

  /// No description provided for @pmScreenIntro.
  ///
  /// In en, this message translates to:
  /// **'Pay the way that suits you. Every payment is secure and encrypted through MyFatoorah, and we issue a tax invoice once you pay.'**
  String get pmScreenIntro;

  /// No description provided for @pmHowApplePay.
  ///
  /// In en, this message translates to:
  /// **'With Face ID from your device wallet'**
  String get pmHowApplePay;

  /// No description provided for @pmHowCard.
  ///
  /// In en, this message translates to:
  /// **'Save your card for next time'**
  String get pmHowCard;

  /// No description provided for @pmHowBnpl.
  ///
  /// In en, this message translates to:
  /// **'4 payments with Tabby or 3 with Tamara'**
  String get pmHowBnpl;

  /// No description provided for @pmWhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where each method works'**
  String get pmWhereTitle;

  /// No description provided for @pmColParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get pmColParts;

  /// No description provided for @pmColService.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get pmColService;

  /// No description provided for @pmColDeposit.
  ///
  /// In en, this message translates to:
  /// **'Car deposit'**
  String get pmColDeposit;

  /// No description provided for @pmColCar.
  ///
  /// In en, this message translates to:
  /// **'Car balance'**
  String get pmColCar;

  /// No description provided for @pmAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get pmAvailable;

  /// No description provided for @pmNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get pmNotAvailable;

  /// No description provided for @pmScreenNote.
  ///
  /// In en, this message translates to:
  /// **'The car deposit is paid at once to secure your reservation. To pay for the car itself in instalments, request financing from a bank through the app.'**
  String get pmScreenNote;

  /// No description provided for @pmFinanceCta.
  ///
  /// In en, this message translates to:
  /// **'Request financing for your car'**
  String get pmFinanceCta;

  /// No description provided for @pmDepositToday.
  ///
  /// In en, this message translates to:
  /// **'Deposit today'**
  String get pmDepositToday;

  /// No description provided for @pmPayNow.
  ///
  /// In en, this message translates to:
  /// **'You pay now'**
  String get pmPayNow;

  /// No description provided for @trkEmptyActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No current orders'**
  String get trkEmptyActiveTitle;

  /// No description provided for @trkEmptyActiveBody.
  ///
  /// In en, this message translates to:
  /// **'When you book a service, order parts or apply for finance, you can follow it here step by step.'**
  String get trkEmptyActiveBody;

  /// No description provided for @trkEmptyBook.
  ///
  /// In en, this message translates to:
  /// **'Book a service'**
  String get trkEmptyBook;

  /// No description provided for @trkEmptyShowDone.
  ///
  /// In en, this message translates to:
  /// **'View completed orders'**
  String get trkEmptyShowDone;

  /// No description provided for @trkEmptyDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No completed orders'**
  String get trkEmptyDoneTitle;

  /// No description provided for @trkEmptyDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your orders appear here once they are complete.'**
  String get trkEmptyDoneBody;

  /// No description provided for @todayWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'Work order {no}'**
  String todayWorkOrder(String no);

  /// No description provided for @hmPartsForMyCar.
  ///
  /// In en, this message translates to:
  /// **'Parts for my car'**
  String get hmPartsForMyCar;

  /// No description provided for @protPkgDetails.
  ///
  /// In en, this message translates to:
  /// **'Package details'**
  String get protPkgDetails;

  /// No description provided for @protPickInstallTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a fitting time'**
  String get protPickInstallTime;

  /// No description provided for @pfEditMyData.
  ///
  /// In en, this message translates to:
  /// **'Edit my details'**
  String get pfEditMyData;

  /// No description provided for @pfBranchesContact.
  ///
  /// In en, this message translates to:
  /// **'Branches & contact'**
  String get pfBranchesContact;

  /// No description provided for @pfComplaints.
  ///
  /// In en, this message translates to:
  /// **'Complaints & feedback'**
  String get pfComplaints;

  /// No description provided for @pfCarsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No cars} =1{1 car} other{{count} cars}}'**
  String pfCarsCount(int count);

  /// No description provided for @pfNewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String pfNewCount(int count);

  /// No description provided for @mhNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance notes & details'**
  String get mhNotesTitle;

  /// No description provided for @mhJourneyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your service journey'**
  String get mhJourneyTitle;

  /// No description provided for @mhJourney1.
  ///
  /// In en, this message translates to:
  /// **'Book your visit'**
  String get mhJourney1;

  /// No description provided for @mhJourney1Sub.
  ///
  /// In en, this message translates to:
  /// **'Pick the service and a time that suits you'**
  String get mhJourney1Sub;

  /// No description provided for @mhJourney2.
  ///
  /// In en, this message translates to:
  /// **'We inspect your car'**
  String get mhJourney2;

  /// No description provided for @mhJourney2Sub.
  ///
  /// In en, this message translates to:
  /// **'Our technicians check it carefully and thoroughly'**
  String get mhJourney2Sub;

  /// No description provided for @mhJourney3.
  ///
  /// In en, this message translates to:
  /// **'We service it'**
  String get mhJourney3;

  /// No description provided for @mhJourney3Sub.
  ///
  /// In en, this message translates to:
  /// **'With genuine parts — we ask before any extra item'**
  String get mhJourney3Sub;

  /// No description provided for @mhJourney4.
  ///
  /// In en, this message translates to:
  /// **'Collect your car'**
  String get mhJourney4;

  /// No description provided for @mhJourney4Sub.
  ///
  /// In en, this message translates to:
  /// **'Pay in the app and pick it up ready'**
  String get mhJourney4Sub;

  /// No description provided for @notifFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notifFilterAll;

  /// No description provided for @notifFilterService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get notifFilterService;

  /// No description provided for @notifFilterPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get notifFilterPayments;

  /// No description provided for @notifFilterOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get notifFilterOrders;

  /// No description provided for @notifFilterOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get notifFilterOffers;

  /// No description provided for @notifFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this category.'**
  String get notifFilterEmpty;

  /// No description provided for @notifActionTrackCar.
  ///
  /// In en, this message translates to:
  /// **'Track the car'**
  String get notifActionTrackCar;

  /// No description provided for @notifActionViewBooking.
  ///
  /// In en, this message translates to:
  /// **'View booking'**
  String get notifActionViewBooking;

  /// No description provided for @notifActionViewOffer.
  ///
  /// In en, this message translates to:
  /// **'View offer'**
  String get notifActionViewOffer;

  /// No description provided for @notifActionViewInvoice.
  ///
  /// In en, this message translates to:
  /// **'View invoice'**
  String get notifActionViewInvoice;

  /// No description provided for @notifActionViewReply.
  ///
  /// In en, this message translates to:
  /// **'View reply'**
  String get notifActionViewReply;

  /// No description provided for @notifActionRateVisit.
  ///
  /// In en, this message translates to:
  /// **'Rate the visit'**
  String get notifActionRateVisit;

  /// No description provided for @notifActionViewModel.
  ///
  /// In en, this message translates to:
  /// **'Discover it'**
  String get notifActionViewModel;

  /// No description provided for @notifKindApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting your decision'**
  String get notifKindApproval;

  /// No description provided for @notifKindCarStatus.
  ///
  /// In en, this message translates to:
  /// **'Car status'**
  String get notifKindCarStatus;

  /// No description provided for @notifKindCarReceived.
  ///
  /// In en, this message translates to:
  /// **'Car received'**
  String get notifKindCarReceived;

  /// No description provided for @notifKindReply.
  ///
  /// In en, this message translates to:
  /// **'Reply to your feedback'**
  String get notifKindReply;

  /// No description provided for @notifKindBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get notifKindBooking;

  /// No description provided for @notifKindRating.
  ///
  /// In en, this message translates to:
  /// **'Visit rating'**
  String get notifKindRating;

  /// No description provided for @notifKindOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get notifKindOffer;

  /// No description provided for @notifKindPayment.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get notifKindPayment;

  /// No description provided for @notifKindLaunch.
  ///
  /// In en, this message translates to:
  /// **'New arrival'**
  String get notifKindLaunch;

  /// No description provided for @notifKindGreeting.
  ///
  /// In en, this message translates to:
  /// **'Greetings'**
  String get notifKindGreeting;

  /// No description provided for @notifKindGeneral.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notifKindGeneral;

  /// No description provided for @notifDetailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select a notification to see its details'**
  String get notifDetailEmpty;

  /// No description provided for @notifDetailRef.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get notifDetailRef;

  /// No description provided for @finReqNew.
  ///
  /// In en, this message translates to:
  /// **'Apply for new finance'**
  String get finReqNew;

  /// No description provided for @finReqEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick your car and bank, and we follow your request with you step by step until the bank replies.'**
  String get finReqEmptyBody;

  /// No description provided for @finReqStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}: {stage}'**
  String finReqStepOf(int n, int total, String stage);

  /// No description provided for @csHowToBuy.
  ///
  /// In en, this message translates to:
  /// **'How would you like to buy?'**
  String get csHowToBuy;

  /// No description provided for @csPurchaseMethod.
  ///
  /// In en, this message translates to:
  /// **'Purchase method'**
  String get csPurchaseMethod;

  /// No description provided for @csCashTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash with deposit'**
  String get csCashTitle;

  /// No description provided for @csDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get csDeposit;

  /// No description provided for @csRefundable.
  ///
  /// In en, this message translates to:
  /// **'fully refundable'**
  String get csRefundable;

  /// No description provided for @csFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get csFinanceTitle;

  /// No description provided for @csFinanceSub.
  ///
  /// In en, this message translates to:
  /// **'Offers from {count} banks'**
  String csFinanceSub(int count);

  /// No description provided for @csFinanceSubNoBanks.
  ///
  /// In en, this message translates to:
  /// **'Get a preliminary approval'**
  String get csFinanceSubNoBanks;

  /// No description provided for @csCallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a call'**
  String get csCallbackTitle;

  /// No description provided for @csCallbackSub.
  ///
  /// In en, this message translates to:
  /// **'An advisor calls you'**
  String get csCallbackSub;

  /// No description provided for @csReserveCta.
  ///
  /// In en, this message translates to:
  /// **'Buy it'**
  String get csReserveCta;

  /// No description provided for @csFinanceCta.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get csFinanceCta;

  /// No description provided for @csCallbackCta.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get csCallbackCta;

  /// No description provided for @csNextReserve.
  ///
  /// In en, this message translates to:
  /// **'Buy it now'**
  String get csNextReserve;

  /// No description provided for @csNextFinance.
  ///
  /// In en, this message translates to:
  /// **'Start finance request'**
  String get csNextFinance;

  /// No description provided for @csNextCallback.
  ///
  /// In en, this message translates to:
  /// **'Request a call'**
  String get csNextCallback;

  /// No description provided for @ccEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No cars in your cart'**
  String get ccEmptyTitle;

  /// No description provided for @ccEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a car in the store, buy it with a refundable deposit, and follow the purchase steps in My orders.'**
  String get ccEmptyBody;

  /// No description provided for @ccBrowseCars.
  ///
  /// In en, this message translates to:
  /// **'Browse cars'**
  String get ccBrowseCars;

  /// No description provided for @ccTrackReserved.
  ///
  /// In en, this message translates to:
  /// **'Bought a car? Track it in My orders'**
  String get ccTrackReserved;

  /// No description provided for @csDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'We received your request'**
  String get csDoneTitle;

  /// No description provided for @csDoneContact.
  ///
  /// In en, this message translates to:
  /// **'Our advisor calls you during working hours'**
  String get csDoneContact;

  /// No description provided for @csDoneRef.
  ///
  /// In en, this message translates to:
  /// **'Request number'**
  String get csDoneRef;

  /// No description provided for @qsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your quote request is in'**
  String get qsTitle;

  /// No description provided for @qsBody.
  ///
  /// In en, this message translates to:
  /// **'A sales advisor will call you during working hours with the price and availability.'**
  String get qsBody;

  /// No description provided for @qsModelYear.
  ///
  /// In en, this message translates to:
  /// **'{year} model'**
  String qsModelYear(String year);

  /// No description provided for @qsBackToModels.
  ///
  /// In en, this message translates to:
  /// **'Back to the models'**
  String get qsBackToModels;

  /// No description provided for @csDoneFinanceHint.
  ///
  /// In en, this message translates to:
  /// **'Want to start now? You can submit the full finance request in the app.'**
  String get csDoneFinanceHint;

  /// No description provided for @csBackToStore.
  ///
  /// In en, this message translates to:
  /// **'Back to the store'**
  String get csBackToStore;

  /// No description provided for @csApplyFinance.
  ///
  /// In en, this message translates to:
  /// **'Apply for finance'**
  String get csApplyFinance;

  /// No description provided for @csReserveTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete the purchase'**
  String get csReserveTitle;

  /// No description provided for @partsGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your car'**
  String get partsGuestTitle;

  /// No description provided for @partsGuestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll show only the parts that fit it.'**
  String get partsGuestSubtitle;

  /// No description provided for @partsGuestModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get partsGuestModel;

  /// No description provided for @partsGuestYear.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get partsGuestYear;

  /// No description provided for @partsGuestTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get partsGuestTrim;

  /// No description provided for @partsGuestNoMatch.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find a parts code for this model and year. Browse all parts or search by part number.'**
  String get partsGuestNoMatch;

  /// No description provided for @partsGuestSearchByNo.
  ///
  /// In en, this message translates to:
  /// **'Know the part number? Search with it'**
  String get partsGuestSearchByNo;

  /// No description provided for @partsGuestSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in and we\'ll pick your car'**
  String get partsGuestSignIn;

  /// No description provided for @partsGuestSignInHint.
  ///
  /// In en, this message translates to:
  /// **'And see the parts that fit your registered car'**
  String get partsGuestSignInHint;

  /// No description provided for @partsGuestShow.
  ///
  /// In en, this message translates to:
  /// **'Show parts for {car}'**
  String partsGuestShow(String car);

  /// No description provided for @partsGuestPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose your car\'s model'**
  String get partsGuestPickFirst;

  /// No description provided for @partsGuestBrowseAll.
  ///
  /// In en, this message translates to:
  /// **'Browse all parts'**
  String get partsGuestBrowseAll;

  /// No description provided for @partsGuestChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get partsGuestChange;

  /// No description provided for @offersForAnotherCar.
  ///
  /// In en, this message translates to:
  /// **'Another car'**
  String get offersForAnotherCar;

  /// No description provided for @offersCoveredByOffer.
  ///
  /// In en, this message translates to:
  /// **'Covered by the offer'**
  String get offersCoveredByOffer;

  /// No description provided for @finApplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance request'**
  String get finApplyTitle;

  /// No description provided for @finSelectedBank.
  ///
  /// In en, this message translates to:
  /// **'Selected bank'**
  String get finSelectedBank;

  /// No description provided for @finChangeBank.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get finChangeBank;

  /// No description provided for @finEstimateLine.
  ///
  /// In en, this message translates to:
  /// **'Estimated {amount} a month · rate {rate}'**
  String finEstimateLine(String amount, String rate);

  /// No description provided for @finPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get finPrevious;

  /// No description provided for @finStepDone.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get finStepDone;

  /// No description provided for @signUpOneStepTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account in one step'**
  String get signUpOneStepTitle;

  /// No description provided for @signUpOneStepSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We need your mobile, ID number and birth date to verify you with Absher. You can add your car later.'**
  String get signUpOneStepSubtitle;

  /// No description provided for @signUpCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the verification code'**
  String get signUpCodeTitle;

  /// No description provided for @signUpSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send verification code'**
  String get signUpSendCode;

  /// No description provided for @iaOffersForCar.
  ///
  /// In en, this message translates to:
  /// **'Offers for your car'**
  String get iaOffersForCar;

  /// No description provided for @iaAllOffers.
  ///
  /// In en, this message translates to:
  /// **'All offers'**
  String get iaAllOffers;

  /// No description provided for @iaStoreCarsSub.
  ///
  /// In en, this message translates to:
  /// **'Buy online at a clear price, or browse every model'**
  String get iaStoreCarsSub;

  /// No description provided for @iaSegOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get iaSegOnline;

  /// No description provided for @iaSegOnlineCount.
  ///
  /// In en, this message translates to:
  /// **'Online · {count}'**
  String iaSegOnlineCount(int count);

  /// No description provided for @iaSegUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get iaSegUsed;

  /// No description provided for @iaStoreMaintSub.
  ///
  /// In en, this message translates to:
  /// **'Book a visit or pick a package'**
  String get iaStoreMaintSub;

  /// No description provided for @iaBookMaint.
  ///
  /// In en, this message translates to:
  /// **'Book a service visit'**
  String get iaBookMaint;

  /// No description provided for @iaBookMaintSub.
  ///
  /// In en, this message translates to:
  /// **'Pick the branch and time that suit you'**
  String get iaBookMaintSub;

  /// No description provided for @iaMaintPackages.
  ///
  /// In en, this message translates to:
  /// **'Periodic service packages'**
  String get iaMaintPackages;

  /// No description provided for @iaMaintPackagesSub.
  ///
  /// In en, this message translates to:
  /// **'A fixed price per mileage'**
  String get iaMaintPackagesSub;

  /// No description provided for @iaStoreOffers.
  ///
  /// In en, this message translates to:
  /// **'Store offers'**
  String get iaStoreOffers;

  /// No description provided for @iaGuestCarTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your car and track its service'**
  String get iaGuestCarTitle;

  /// No description provided for @iaGuestCarBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in for service reminders and live workshop tracking'**
  String get iaGuestCarBody;

  /// No description provided for @iaOrdAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get iaOrdAll;

  /// No description provided for @iaOrdAllCount.
  ///
  /// In en, this message translates to:
  /// **'All · {count}'**
  String iaOrdAllCount(int count);

  /// No description provided for @iaOrdMaint.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get iaOrdMaint;

  /// No description provided for @iaOrdPurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get iaOrdPurchase;

  /// No description provided for @iaOrdFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get iaOrdFinance;

  /// No description provided for @iaOrdParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get iaOrdParts;

  /// No description provided for @iaJumpTo.
  ///
  /// In en, this message translates to:
  /// **'Jump to {section}'**
  String iaJumpTo(String section);

  /// No description provided for @iaOrdersSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to follow your orders'**
  String get iaOrdersSignInTitle;

  /// No description provided for @iaOrdersSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Track your car\'s service, purchases and finance requests in one place.'**
  String get iaOrdersSignInBody;

  /// No description provided for @iaSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get iaSignIn;

  /// No description provided for @protZoneBumper.
  ///
  /// In en, this message translates to:
  /// **'Front bumper'**
  String get protZoneBumper;

  /// No description provided for @protZoneHood.
  ///
  /// In en, this message translates to:
  /// **'Hood'**
  String get protZoneHood;

  /// No description provided for @protZoneMirrors.
  ///
  /// In en, this message translates to:
  /// **'Mirrors'**
  String get protZoneMirrors;

  /// No description provided for @protZoneWindshield.
  ///
  /// In en, this message translates to:
  /// **'Windshield'**
  String get protZoneWindshield;

  /// No description provided for @protZoneSideWindows.
  ///
  /// In en, this message translates to:
  /// **'Side windows'**
  String get protZoneSideWindows;

  /// No description provided for @protZoneRearGlass.
  ///
  /// In en, this message translates to:
  /// **'Rear glass'**
  String get protZoneRearGlass;

  /// No description provided for @protZoneHandles.
  ///
  /// In en, this message translates to:
  /// **'Door handles'**
  String get protZoneHandles;

  /// No description provided for @protZoneSides.
  ///
  /// In en, this message translates to:
  /// **'Shoulders and sides'**
  String get protZoneSides;

  /// No description provided for @protZoneWheels.
  ///
  /// In en, this message translates to:
  /// **'Wheels'**
  String get protZoneWheels;

  /// No description provided for @protZoneRoof.
  ///
  /// In en, this message translates to:
  /// **'Roof'**
  String get protZoneRoof;

  /// No description provided for @protZoneTrunk.
  ///
  /// In en, this message translates to:
  /// **'Trunk'**
  String get protZoneTrunk;

  /// No description provided for @protLegendOn.
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get protLegendOn;

  /// No description provided for @protLegendOff.
  ///
  /// In en, this message translates to:
  /// **'Not covered'**
  String get protLegendOff;

  /// No description provided for @protCoversParts.
  ///
  /// In en, this message translates to:
  /// **'Protects {count} parts'**
  String protCoversParts(int count);

  /// No description provided for @protFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get protFullBody;

  /// No description provided for @protWarrantyYears.
  ///
  /// In en, this message translates to:
  /// **'{years}-year warranty'**
  String protWarrantyYears(int years);

  /// No description provided for @protCoverageOf.
  ///
  /// In en, this message translates to:
  /// **'{name} coverage'**
  String protCoverageOf(String name);

  /// No description provided for @protPartsProtected.
  ///
  /// In en, this message translates to:
  /// **'parts protected'**
  String get protPartsProtected;

  /// No description provided for @protCarProtects.
  ///
  /// In en, this message translates to:
  /// **'{name} protects: {zones}'**
  String protCarProtects(String name, String zones);

  /// No description provided for @protCarNotCovered.
  ///
  /// In en, this message translates to:
  /// **'Not covered: {zones}'**
  String protCarNotCovered(String zones);

  /// No description provided for @protChooseLevel.
  ///
  /// In en, this message translates to:
  /// **'Choose a protection level'**
  String get protChooseLevel;

  /// No description provided for @protCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare packages'**
  String get protCompare;

  /// No description provided for @protAllIncluded.
  ///
  /// In en, this message translates to:
  /// **'Everything included'**
  String get protAllIncluded;

  /// No description provided for @protTaxInstall.
  ///
  /// In en, this message translates to:
  /// **'VAT included · fitted in one day'**
  String get protTaxInstall;

  /// No description provided for @protTaxBranchInstall.
  ///
  /// In en, this message translates to:
  /// **'VAT included · fitted at the branch'**
  String get protTaxBranchInstall;

  /// No description provided for @protFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get protFrom;

  /// No description provided for @protForYourCar.
  ///
  /// In en, this message translates to:
  /// **'For your car'**
  String get protForYourCar;

  /// No description provided for @protTintOnly.
  ///
  /// In en, this message translates to:
  /// **'Heat tint only'**
  String get protTintOnly;

  /// No description provided for @protTintOnlySub.
  ///
  /// In en, this message translates to:
  /// **'Pick a shade and preview it first'**
  String get protTintOnlySub;

  /// No description provided for @protInstallSub.
  ///
  /// In en, this message translates to:
  /// **'Fitted at the branch at a time you choose'**
  String get protInstallSub;

  /// No description provided for @protVatNote.
  ///
  /// In en, this message translates to:
  /// **'Prices include 15% VAT; the price shown is the price you pay.'**
  String get protVatNote;

  /// No description provided for @protTintSub.
  ///
  /// In en, this message translates to:
  /// **'See the shade before it\'s fitted'**
  String get protTintSub;

  /// No description provided for @protTintTitle.
  ///
  /// In en, this message translates to:
  /// **'Heat tint'**
  String get protTintTitle;

  /// No description provided for @protTintWith.
  ///
  /// In en, this message translates to:
  /// **'With tint {pct}%'**
  String protTintWith(int pct);

  /// No description provided for @protTintWithout.
  ///
  /// In en, this message translates to:
  /// **'No tint'**
  String get protTintWithout;

  /// No description provided for @protTintDarkness.
  ///
  /// In en, this message translates to:
  /// **'Darkness'**
  String get protTintDarkness;

  /// No description provided for @protTintVltNote.
  ///
  /// In en, this message translates to:
  /// **'% = light that passes through'**
  String get protTintVltNote;

  /// No description provided for @protTintLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get protTintLight;

  /// No description provided for @protTintMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get protTintMedium;

  /// No description provided for @protTintDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get protTintDark;

  /// No description provided for @protTintDarkest.
  ///
  /// In en, this message translates to:
  /// **'Darkest'**
  String get protTintDarkest;

  /// No description provided for @protTintClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get protTintClear;

  /// No description provided for @protTintVeryDark.
  ///
  /// In en, this message translates to:
  /// **'Very dark'**
  String get protTintVeryDark;

  /// No description provided for @protTintChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a tint grade'**
  String get protTintChoose;

  /// No description provided for @protTintApproxNote.
  ///
  /// In en, this message translates to:
  /// **'Percentages are approximate and vary by film type'**
  String get protTintApproxNote;

  /// No description provided for @protTintRear.
  ///
  /// In en, this message translates to:
  /// **'Rear windows and back glass'**
  String get protTintRear;

  /// No description provided for @protTintRearSub.
  ///
  /// In en, this message translates to:
  /// **'At the chosen shade'**
  String get protTintRearSub;

  /// No description provided for @protTintFrontSides.
  ///
  /// In en, this message translates to:
  /// **'Front side windows'**
  String get protTintFrontSides;

  /// No description provided for @protTintFrontSidesSub.
  ///
  /// In en, this message translates to:
  /// **'Clear heat film only'**
  String get protTintFrontSidesSub;

  /// No description provided for @protTintWindshield.
  ///
  /// In en, this message translates to:
  /// **'Windshield strip'**
  String get protTintWindshield;

  /// No description provided for @protTintWindshieldSub.
  ///
  /// In en, this message translates to:
  /// **'Clear top strip'**
  String get protTintWindshieldSub;

  /// No description provided for @protTintShaded.
  ///
  /// In en, this message translates to:
  /// **'Tinted'**
  String get protTintShaded;

  /// No description provided for @protTintNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get protTintNone;

  /// No description provided for @protTintShowBefore.
  ///
  /// In en, this message translates to:
  /// **'Show without tint'**
  String get protTintShowBefore;

  /// No description provided for @protTintShowAfter.
  ///
  /// In en, this message translates to:
  /// **'Show with tint'**
  String get protTintShowAfter;

  /// No description provided for @protTintSplit.
  ///
  /// In en, this message translates to:
  /// **'Comparison divider'**
  String get protTintSplit;

  /// No description provided for @protTintPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'Approximate preview; the final shade is chosen at the branch.'**
  String get protTintPreviewNote;

  /// No description provided for @protTintNoService.
  ///
  /// In en, this message translates to:
  /// **'No tint service is available for this model yet.'**
  String get protTintNoService;

  /// No description provided for @protTintSelected.
  ///
  /// In en, this message translates to:
  /// **'Tinted:'**
  String get protTintSelected;

  /// No description provided for @protSpecWarranty.
  ///
  /// In en, this message translates to:
  /// **'Warranty'**
  String get protSpecWarranty;

  /// No description provided for @protSpecParts.
  ///
  /// In en, this message translates to:
  /// **'Protected parts'**
  String get protSpecParts;

  /// No description provided for @protSpecYears.
  ///
  /// In en, this message translates to:
  /// **'{years} years'**
  String protSpecYears(int years);

  /// No description provided for @protWarrantyCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Written warranty'**
  String get protWarrantyCardTitle;

  /// No description provided for @protWarrantyCardBody.
  ///
  /// In en, this message translates to:
  /// **'Up to {years} years of warranty as the package states; the certificate comes with your car.'**
  String protWarrantyCardBody(int years);

  /// No description provided for @protDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Installation day'**
  String get protDayTitle;

  /// No description provided for @protDayStep1.
  ///
  /// In en, this message translates to:
  /// **'Drop-off at the branch'**
  String get protDayStep1;

  /// No description provided for @protDayStep2.
  ///
  /// In en, this message translates to:
  /// **'Wash and surface prep'**
  String get protDayStep2;

  /// No description provided for @protDayStep3.
  ///
  /// In en, this message translates to:
  /// **'Film and coating install'**
  String get protDayStep3;

  /// No description provided for @protDayStep4.
  ///
  /// In en, this message translates to:
  /// **'Quality check and handover'**
  String get protDayStep4;

  /// No description provided for @protOnCar.
  ///
  /// In en, this message translates to:
  /// **'On {car}'**
  String protOnCar(String car);

  /// No description provided for @protHeroWith.
  ///
  /// In en, this message translates to:
  /// **'With the coating: water beads off and light scratches heal'**
  String get protHeroWith;

  /// No description provided for @protHeroWithout.
  ///
  /// In en, this message translates to:
  /// **'Unprotected'**
  String get protHeroWithout;

  /// No description provided for @protIncludedTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s included'**
  String get protIncludedTitle;

  /// No description provided for @mxPaying.
  ///
  /// In en, this message translates to:
  /// **'Paying…'**
  String get mxPaying;

  /// No description provided for @mxPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get mxPaid;

  /// No description provided for @mxReminderAdded.
  ///
  /// In en, this message translates to:
  /// **'Reminder added'**
  String get mxReminderAdded;

  /// No description provided for @mxReminderAddedSub.
  ///
  /// In en, this message translates to:
  /// **'We will remind you before your visit'**
  String get mxReminderAddedSub;

  /// No description provided for @mxSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get mxSkip;

  /// No description provided for @mxBookingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Appointment confirmed'**
  String get mxBookingConfirmed;

  /// Tabletop fold glance: current workshop stage out of all stages
  ///
  /// In en, this message translates to:
  /// **'Stage {n} of {total}'**
  String foldStageOf(int n, int total);

  /// No description provided for @hmOdoLast.
  ///
  /// In en, this message translates to:
  /// **'Last reading {km} km'**
  String hmOdoLast(Object km);

  /// No description provided for @hmOdoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update odometer'**
  String get hmOdoUpdate;

  /// No description provided for @hmPmLeftSentence.
  ///
  /// In en, this message translates to:
  /// **'{km} km left.'**
  String hmPmLeftSentence(Object km);

  /// No description provided for @partsMatchedFor.
  ///
  /// In en, this message translates to:
  /// **'Parts matched to'**
  String get partsMatchedFor;

  /// No description provided for @partsMatchedForMyCar.
  ///
  /// In en, this message translates to:
  /// **'Parts that fit your car'**
  String get partsMatchedForMyCar;

  /// No description provided for @partsPaneHint.
  ///
  /// In en, this message translates to:
  /// **'Picking a part opens its details in this pane; back returns you to the list.'**
  String get partsPaneHint;

  /// No description provided for @partsMatchedA11y.
  ///
  /// In en, this message translates to:
  /// **'Parts matched to {car}, change car'**
  String partsMatchedA11y(Object car);

  /// No description provided for @partsMatchedChip.
  ///
  /// In en, this message translates to:
  /// **'Fits {car}'**
  String partsMatchedChip(Object car);

  /// No description provided for @partsCountForCar.
  ///
  /// In en, this message translates to:
  /// **'{count} parts for your car'**
  String partsCountForCar(Object count);

  /// No description provided for @partsInCartOne.
  ///
  /// In en, this message translates to:
  /// **'In your cart: {name} × {qty}'**
  String partsInCartOne(Object name, Object qty);

  /// No description provided for @partsInCartMany.
  ///
  /// In en, this message translates to:
  /// **'In your cart: {count} parts'**
  String partsInCartMany(Object count);

  /// No description provided for @reservePrefilled.
  ///
  /// In en, this message translates to:
  /// **'We filled this in from your account — you can edit it.'**
  String get reservePrefilled;

  /// No description provided for @modelNotifyOnline.
  ///
  /// In en, this message translates to:
  /// **'Notify me when it’s available online'**
  String get modelNotifyOnline;

  /// No description provided for @modelNotifyOnlineSub.
  ///
  /// In en, this message translates to:
  /// **'We’ll send you a notification when it can be bought'**
  String get modelNotifyOnlineSub;

  /// No description provided for @csDoneCallOn.
  ///
  /// In en, this message translates to:
  /// **'We’ll call you on'**
  String get csDoneCallOn;

  /// No description provided for @buyDoneInvoice.
  ///
  /// In en, this message translates to:
  /// **'Tax invoice (PDF)'**
  String get buyDoneInvoice;

  /// No description provided for @buyDoneCalendar.
  ///
  /// In en, this message translates to:
  /// **'Add the appointment to your calendar'**
  String get buyDoneCalendar;

  /// No description provided for @buyDoneDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions to the branch'**
  String get buyDoneDirections;

  /// No description provided for @buyDoneViewOrder.
  ///
  /// In en, this message translates to:
  /// **'View order'**
  String get buyDoneViewOrder;

  /// No description provided for @buyDoneHome.
  ///
  /// In en, this message translates to:
  /// **'Go to home'**
  String get buyDoneHome;

  /// No description provided for @buyDoneCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Collect your car'**
  String get buyDoneCalendarTitle;

  /// No description provided for @cartShopParts.
  ///
  /// In en, this message translates to:
  /// **'Shop spare parts'**
  String get cartShopParts;

  /// No description provided for @cartEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add parts that fit your car, or choose your next car from the store.'**
  String get cartEmptyBody;

  /// No description provided for @cartEmptyBodyCar.
  ///
  /// In en, this message translates to:
  /// **'Add parts that fit your {forCar}, or choose your next car from the store.'**
  String cartEmptyBodyCar(String forCar);

  /// No description provided for @protDiffFront.
  ///
  /// In en, this message translates to:
  /// **'Front stone-chip protection'**
  String get protDiffFront;

  /// No description provided for @protDiffParts.
  ///
  /// In en, this message translates to:
  /// **'{name} {count} parts'**
  String protDiffParts(String name, String count);

  /// No description provided for @mbDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get mbDoneTitle;

  /// No description provided for @mbAddToCalendar.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get mbAddToCalendar;

  /// No description provided for @mbDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions to the branch'**
  String get mbDirections;

  /// No description provided for @mbChangeOrCancel.
  ///
  /// In en, this message translates to:
  /// **'Change or cancel the appointment'**
  String get mbChangeOrCancel;

  /// No description provided for @mbBrandDealer.
  ///
  /// In en, this message translates to:
  /// **'Hassan Jameel'**
  String get mbBrandDealer;

  /// No description provided for @mbOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the app'**
  String get mbOpenFailed;

  /// No description provided for @jcPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment received, thank you'**
  String get jcPaidTitle;

  /// No description provided for @jcOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Work order {no}'**
  String jcOrderNo(Object no);

  /// No description provided for @refBookingNo.
  ///
  /// In en, this message translates to:
  /// **'Booking {no}'**
  String refBookingNo(Object no);

  /// No description provided for @refReceptionNo.
  ///
  /// In en, this message translates to:
  /// **'Reception {no}'**
  String refReceptionNo(Object no);

  /// No description provided for @jcPickupTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick up your car at the branch'**
  String get jcPickupTitle;

  /// No description provided for @jcPickupSub.
  ///
  /// In en, this message translates to:
  /// **'No need to visit the cashier'**
  String get jcPickupSub;

  /// No description provided for @jcTaxInvoice.
  ///
  /// In en, this message translates to:
  /// **'Tax invoice'**
  String get jcTaxInvoice;

  /// No description provided for @fhSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compare bank offers, apply in the app, and get an initial reply.'**
  String get fhSubtitle;

  /// No description provided for @fhFixedRate.
  ///
  /// In en, this message translates to:
  /// **'Fixed {rate} a year'**
  String fhFixedRate(String rate);

  /// No description provided for @fhAllCars.
  ///
  /// In en, this message translates to:
  /// **'All cars'**
  String get fhAllCars;

  /// No description provided for @fhUnderMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly under'**
  String get fhUnderMonthly;

  /// No description provided for @fhHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get fhHybrid;

  /// No description provided for @fhRowTerms.
  ///
  /// In en, this message translates to:
  /// **'{pct}% down · {months} months'**
  String fhRowTerms(String pct, String months);

  /// No description provided for @fhPerMonth.
  ///
  /// In en, this message translates to:
  /// **'per month'**
  String get fhPerMonth;

  /// No description provided for @fhStart.
  ///
  /// In en, this message translates to:
  /// **'Start finance application'**
  String get fhStart;

  /// No description provided for @fhCallMeTitle.
  ///
  /// In en, this message translates to:
  /// **'Prefer that we call you?'**
  String get fhCallMeTitle;

  /// No description provided for @fhCallMeBody.
  ///
  /// In en, this message translates to:
  /// **'A finance advisor helps you choose a bank'**
  String get fhCallMeBody;

  /// No description provided for @fhClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get fhClose;

  /// No description provided for @fhCalcTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculate your installment'**
  String get fhCalcTitle;

  /// No description provided for @fhCalcMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly installment'**
  String get fhCalcMonthly;

  /// No description provided for @fhCalcTerms.
  ///
  /// In en, this message translates to:
  /// **'{months} months · fixed {rate} with {bank}'**
  String fhCalcTerms(String months, String rate, String bank);

  /// No description provided for @fhCalcDown.
  ///
  /// In en, this message translates to:
  /// **'Down payment'**
  String get fhCalcDown;

  /// No description provided for @fhCalcPeriod.
  ///
  /// In en, this message translates to:
  /// **'Term in months'**
  String get fhCalcPeriod;

  /// No description provided for @fhCalcFixedMargin.
  ///
  /// In en, this message translates to:
  /// **'Fixed margin {rate}'**
  String fhCalcFixedMargin(String rate);

  /// No description provided for @fhStartWithBank.
  ///
  /// In en, this message translates to:
  /// **'Apply for finance with {bank}'**
  String fhStartWithBank(String bank);

  /// No description provided for @fhCalcBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get fhCalcBank;

  /// No description provided for @fhCalcLast.
  ///
  /// In en, this message translates to:
  /// **'Final payment'**
  String get fhCalcLast;

  /// No description provided for @fhCalcNote.
  ///
  /// In en, this message translates to:
  /// **'An initial estimate; the bank sets the final installment after approval.'**
  String get fhCalcNote;

  /// No description provided for @fhCalcAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Prefer an advisor to call you?'**
  String get fhCalcAdvisor;

  /// No description provided for @fhLeadTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a call'**
  String get fhLeadTitle;

  /// No description provided for @fhLeadHeading.
  ///
  /// In en, this message translates to:
  /// **'A finance advisor will call you'**
  String get fhLeadHeading;

  /// No description provided for @fhLeadBody.
  ///
  /// In en, this message translates to:
  /// **'Leave your number and the advisor will help you choose the right bank and installment. No documents needed now.'**
  String get fhLeadBody;

  /// No description provided for @fhLeadCarTerms.
  ///
  /// In en, this message translates to:
  /// **'{bank} · {months} months'**
  String fhLeadCarTerms(String bank, String months);

  /// No description provided for @fhLeadEstimate.
  ///
  /// In en, this message translates to:
  /// **'per month (estimate)'**
  String get fhLeadEstimate;

  /// No description provided for @fhLeadName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fhLeadName;

  /// No description provided for @fhLeadPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get fhLeadPhone;

  /// No description provided for @fhLeadTime.
  ///
  /// In en, this message translates to:
  /// **'Best time to call'**
  String get fhLeadTime;

  /// No description provided for @fhLeadMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get fhLeadMorning;

  /// No description provided for @fhLeadEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get fhLeadEvening;

  /// No description provided for @fhLeadReady.
  ///
  /// In en, this message translates to:
  /// **'Ready now?'**
  String get fhLeadReady;

  /// No description provided for @fhLeadFull.
  ///
  /// In en, this message translates to:
  /// **'Submit the full finance application'**
  String get fhLeadFull;

  /// No description provided for @fhLeadSubmit.
  ///
  /// In en, this message translates to:
  /// **'Request the call'**
  String get fhLeadSubmit;

  /// No description provided for @fhLeadSentTitle.
  ///
  /// In en, this message translates to:
  /// **'We received your request'**
  String get fhLeadSentTitle;

  /// No description provided for @fhLeadSentBody.
  ///
  /// In en, this message translates to:
  /// **'A finance advisor will call you at the time you chose.'**
  String get fhLeadSentBody;

  /// No description provided for @fhLeadNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get fhLeadNameError;

  /// No description provided for @fhLeadPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number starting with 5'**
  String get fhLeadPhoneError;

  /// No description provided for @fhLeadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the request. Please try again.'**
  String get fhLeadFailed;

  /// No description provided for @cpnsTitle.
  ///
  /// In en, this message translates to:
  /// **'My coupons'**
  String get cpnsTitle;

  /// No description provided for @cpnsOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get cpnsOff;

  /// No description provided for @cpnsUse.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get cpnsUse;

  /// No description provided for @cpnsUseLabel.
  ///
  /// In en, this message translates to:
  /// **'Use coupon {code}'**
  String cpnsUseLabel(String code);

  /// No description provided for @cpnsCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get cpnsCodeLabel;

  /// No description provided for @cpnsCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get cpnsCodeHint;

  /// No description provided for @cpnsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get cpnsApply;

  /// No description provided for @cpnsApplied.
  ///
  /// In en, this message translates to:
  /// **'Coupon {code} added to your coupons'**
  String cpnsApplied(String code);

  /// No description provided for @cpnsInvalid.
  ///
  /// In en, this message translates to:
  /// **'This code is invalid or has expired. Check it and try again.'**
  String get cpnsInvalid;

  /// No description provided for @cpnsExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Expires today} =1{Expires in 1 day} other{Expires in {count} days}}'**
  String cpnsExpiresIn(int count);

  /// No description provided for @cpnsForVehicle.
  ///
  /// In en, this message translates to:
  /// **'for your {name}'**
  String cpnsForVehicle(String name);

  /// No description provided for @cpnsMinOrder.
  ///
  /// In en, this message translates to:
  /// **'On orders over'**
  String get cpnsMinOrder;

  /// No description provided for @cpnsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No coupons yet'**
  String get cpnsEmptyTitle;

  /// No description provided for @cpnsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Coupons you receive from Hassan Jameel will appear here.'**
  String get cpnsEmptyBody;

  /// No description provided for @cpnsCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied'**
  String cpnsCopied(String code);

  /// No description provided for @cpnsErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your coupons'**
  String get cpnsErrorTitle;

  /// No description provided for @cpnsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cpnsRetry;

  /// No description provided for @cpnsRemindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me before it ends'**
  String get cpnsRemindMe;

  /// No description provided for @cpnsReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Your coupon ends tomorrow: {name}'**
  String cpnsReminderTitle(String name);

  /// No description provided for @pcFromBranch.
  ///
  /// In en, this message translates to:
  /// **'From the branch'**
  String get pcFromBranch;

  /// No description provided for @pcPickupFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get pcPickupFree;

  /// No description provided for @pcDelivery.
  ///
  /// In en, this message translates to:
  /// **'Home delivery'**
  String get pcDelivery;

  /// No description provided for @pcDeliveryByAddress.
  ///
  /// In en, this message translates to:
  /// **'Fee depends on address'**
  String get pcDeliveryByAddress;

  /// No description provided for @pcCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get pcCity;

  /// No description provided for @pcAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get pcAddress;

  /// No description provided for @pcGetQuote.
  ///
  /// In en, this message translates to:
  /// **'Get the delivery fee'**
  String get pcGetQuote;

  /// No description provided for @pcDeliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee'**
  String get pcDeliveryFee;

  /// No description provided for @pcDeliveryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Delivery isn\'t available to this address yet'**
  String get pcDeliveryUnavailable;

  /// No description provided for @mhForYourCar.
  ///
  /// In en, this message translates to:
  /// **'For your'**
  String get mhForYourCar;

  /// No description provided for @mhDueService.
  ///
  /// In en, this message translates to:
  /// **'{km} km service'**
  String mhDueService(Object km);

  /// No description provided for @mhKmLeft.
  ///
  /// In en, this message translates to:
  /// **'{km} km left'**
  String mhKmLeft(Object km);

  /// No description provided for @mhPackageItems.
  ///
  /// In en, this message translates to:
  /// **'Package items'**
  String get mhPackageItems;

  /// No description provided for @mhRowPeriodic.
  ///
  /// In en, this message translates to:
  /// **'Periodic maintenance'**
  String get mhRowPeriodic;

  /// No description provided for @mhRowPeriodicSub.
  ///
  /// In en, this message translates to:
  /// **'On the Toyota schedule'**
  String get mhRowPeriodicSub;

  /// No description provided for @mhRowRepair.
  ///
  /// In en, this message translates to:
  /// **'Inspection and repair'**
  String get mhRowRepair;

  /// No description provided for @mhRowRepairSub.
  ///
  /// In en, this message translates to:
  /// **'A noise, a dashboard warning or a leak'**
  String get mhRowRepairSub;

  /// No description provided for @mhRowPickup.
  ///
  /// In en, this message translates to:
  /// **'Car pickup and delivery'**
  String get mhRowPickup;

  /// No description provided for @mhRowPickupSub.
  ///
  /// In en, this message translates to:
  /// **'Within Al Khobar and Dammam'**
  String get mhRowPickupSub;

  /// No description provided for @mhRowCurrentVisit.
  ///
  /// In en, this message translates to:
  /// **'Your current visit'**
  String get mhRowCurrentVisit;

  /// No description provided for @stLockRequired.
  ///
  /// In en, this message translates to:
  /// **'Asked again: {when}'**
  String stLockRequired(String when);

  /// No description provided for @pfFavCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved'**
  String pfFavCount(int count);

  /// No description provided for @pfCoupons.
  ///
  /// In en, this message translates to:
  /// **'My coupons'**
  String get pfCoupons;

  /// No description provided for @trlTitle.
  ///
  /// In en, this message translates to:
  /// **'Car tracking'**
  String get trlTitle;

  /// No description provided for @trlOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Work order {no}'**
  String trlOrderNo(String no);

  /// No description provided for @trlUpdatedNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get trlUpdatedNow;

  /// No description provided for @trlUpdatedMins.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Updated a minute ago} other{Updated {n} minutes ago}}'**
  String trlUpdatedMins(int n);

  /// No description provided for @trlStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get trlStageReceived;

  /// No description provided for @trlStageInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get trlStageInProgress;

  /// No description provided for @trlStageFinalCheck.
  ///
  /// In en, this message translates to:
  /// **'Final check'**
  String get trlStageFinalCheck;

  /// No description provided for @trlStageReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get trlStageReady;

  /// No description provided for @trlStagePayPickup.
  ///
  /// In en, this message translates to:
  /// **'Payment and pickup'**
  String get trlStagePayPickup;

  /// No description provided for @trlNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get trlNow;

  /// No description provided for @trlExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected {time}'**
  String trlExpected(String time);

  /// No description provided for @trlDueSoFar.
  ///
  /// In en, this message translates to:
  /// **'Due so far'**
  String get trlDueSoFar;

  /// No description provided for @trlVatIncluded.
  ///
  /// In en, this message translates to:
  /// **'VAT included'**
  String get trlVatIncluded;

  /// No description provided for @trlItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 item} other{{n} items}}'**
  String trlItemsCount(int n);

  /// No description provided for @trlAdvisorRole.
  ///
  /// In en, this message translates to:
  /// **'{name}, service advisor'**
  String trlAdvisorRole(String name);

  /// No description provided for @trlAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Service advisor'**
  String get trlAdvisor;

  /// No description provided for @trlAdvisorContactBranch.
  ///
  /// In en, this message translates to:
  /// **'Contact the branch'**
  String get trlAdvisorContactBranch;

  /// No description provided for @trlAdvisorReplies.
  ///
  /// In en, this message translates to:
  /// **'Usually replies within {n} minutes'**
  String trlAdvisorReplies(int n);

  /// No description provided for @trlCallAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Call the advisor'**
  String get trlCallAdvisor;

  /// No description provided for @trlWhatsAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Message the advisor on WhatsApp'**
  String get trlWhatsAdvisor;

  /// No description provided for @trlNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this work order. It may be complete or closed.'**
  String get trlNotFound;

  /// No description provided for @trlLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your car\'s status.'**
  String get trlLoadError;

  /// No description provided for @trlStageNow.
  ///
  /// In en, this message translates to:
  /// **'{stage} now'**
  String trlStageNow(String stage);

  /// No description provided for @trlReadyAt.
  ///
  /// In en, this message translates to:
  /// **'Ready {time}'**
  String trlReadyAt(String time);

  /// No description provided for @wsdAwaiting.
  ///
  /// In en, this message translates to:
  /// **'Awaiting your decision'**
  String get wsdAwaiting;

  /// No description provided for @wsdSuggested.
  ///
  /// In en, this message translates to:
  /// **'The technician suggests: {text}'**
  String wsdSuggested(String text);

  /// No description provided for @wsdKeepsEta.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t change the ready time'**
  String get wsdKeepsEta;

  /// No description provided for @wsdReview.
  ///
  /// In en, this message translates to:
  /// **'Review and decide'**
  String get wsdReview;

  /// No description provided for @wsdSheetLabel.
  ///
  /// In en, this message translates to:
  /// **'Extra item awaiting your decision'**
  String get wsdSheetLabel;

  /// No description provided for @wsdLinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Work order items'**
  String get wsdLinesTitle;

  /// No description provided for @wsdLineDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get wsdLineDone;

  /// No description provided for @wsdLineApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get wsdLineApproved;

  /// No description provided for @wsdLineRejected.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get wsdLineRejected;

  /// No description provided for @wsdFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get wsdFree;

  /// No description provided for @wsdTotalIfApproved.
  ///
  /// In en, this message translates to:
  /// **'Total if you approve'**
  String get wsdTotalIfApproved;

  /// No description provided for @wsdTotalIfRejected.
  ///
  /// In en, this message translates to:
  /// **'Total if you decline'**
  String get wsdTotalIfRejected;

  /// No description provided for @wsdFootnote.
  ///
  /// In en, this message translates to:
  /// **'The technician won\'t start this item without your approval, and the ready time stays the same.'**
  String get wsdFootnote;

  /// No description provided for @wsdReject.
  ///
  /// In en, this message translates to:
  /// **'Decline item'**
  String get wsdReject;

  /// No description provided for @wsdApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve · {amount}'**
  String wsdApprove(String amount);

  /// No description provided for @wsdClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get wsdClose;

  /// No description provided for @wsdCarSeg.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get wsdCarSeg;

  /// No description provided for @wsdPhoto.
  ///
  /// In en, this message translates to:
  /// **'Technician\'s photo of the item'**
  String get wsdPhoto;

  /// No description provided for @wsdApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'You approved replacing the {text}'**
  String wsdApprovedTitle(String text);

  /// No description provided for @wsdApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'We added it to the work order. The ready time is still {time}.'**
  String wsdApprovedBody(String time);

  /// No description provided for @wsdApprovedBodyNoEta.
  ///
  /// In en, this message translates to:
  /// **'We added it to the work order. The ready time hasn\'t changed.'**
  String get wsdApprovedBodyNoEta;

  /// No description provided for @wsdRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'We won\'t replace the {text} this time'**
  String wsdRejectedTitle(String text);

  /// No description provided for @wsdRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'We saved the technician\'s note in your car\'s file and will remind you on your next visit.'**
  String get wsdRejectedBody;

  /// No description provided for @wsdUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get wsdUndo;

  /// No description provided for @wsdVatLine.
  ///
  /// In en, this message translates to:
  /// **'Includes 15% VAT'**
  String get wsdVatLine;

  /// No description provided for @wsdDueVat.
  ///
  /// In en, this message translates to:
  /// **'Amount due · VAT included'**
  String get wsdDueVat;

  /// No description provided for @wsdPayHint.
  ///
  /// In en, this message translates to:
  /// **'Pay now and pick up your car without waiting'**
  String get wsdPayHint;

  /// No description provided for @wsdReviewPay.
  ///
  /// In en, this message translates to:
  /// **'Review the invoice and pay {amount}'**
  String wsdReviewPay(String amount);

  /// No description provided for @wsdPay.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String wsdPay(String amount);

  /// No description provided for @wsdError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your decision. Please try again.'**
  String get wsdError;

  /// No description provided for @wsdConflict.
  ///
  /// In en, this message translates to:
  /// **'The technician has already started this item, so the decision can\'t change now.'**
  String get wsdConflict;

  /// No description provided for @pkgTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance packages'**
  String get pkgTitle;

  /// No description provided for @pkgForCar.
  ///
  /// In en, this message translates to:
  /// **'For your car'**
  String get pkgForCar;

  /// No description provided for @pkgChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get pkgChange;

  /// No description provided for @pkgMileage.
  ///
  /// In en, this message translates to:
  /// **'Mileage'**
  String get pkgMileage;

  /// No description provided for @pkgPackageKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km package'**
  String pkgPackageKm(String km);

  /// No description provided for @pkgDueForCar.
  ///
  /// In en, this message translates to:
  /// **'Due for your car'**
  String get pkgDueForCar;

  /// No description provided for @pkgTierGroup.
  ///
  /// In en, this message translates to:
  /// **'Package level'**
  String get pkgTierGroup;

  /// No description provided for @pkgPricesNote.
  ///
  /// In en, this message translates to:
  /// **'Prices include VAT; the price shown is the price you pay.'**
  String get pkgPricesNote;

  /// No description provided for @pkgBookTier.
  ///
  /// In en, this message translates to:
  /// **'Book the {tier} package · {amount}'**
  String pkgBookTier(String tier, String amount);

  /// No description provided for @pkgBook.
  ///
  /// In en, this message translates to:
  /// **'Book a service appointment'**
  String get pkgBook;

  /// No description provided for @pkgPickCar.
  ///
  /// In en, this message translates to:
  /// **'Choose your car'**
  String get pkgPickCar;

  /// No description provided for @pkgReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get pkgReplace;

  /// No description provided for @pkgInspect.
  ///
  /// In en, this message translates to:
  /// **'Inspect'**
  String get pkgInspect;

  /// No description provided for @contactCallCenter.
  ///
  /// In en, this message translates to:
  /// **'Call our customer centre'**
  String get contactCallCenter;

  /// No description provided for @contactCallHours.
  ///
  /// In en, this message translates to:
  /// **'During working hours'**
  String get contactCallHours;

  /// No description provided for @contactWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get contactWhatsApp;

  /// No description provided for @contactWhatsAppSub.
  ///
  /// In en, this message translates to:
  /// **'Reach us during working hours'**
  String get contactWhatsAppSub;

  /// No description provided for @contactCantOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t place the call on this device'**
  String get contactCantOpenTitle;

  /// No description provided for @contactCantOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Copy the number and call from your phone, or message us on WhatsApp.'**
  String get contactCantOpenBody;

  /// No description provided for @contactCopyNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get contactCopyNumber;

  /// No description provided for @helpWithThis.
  ///
  /// In en, this message translates to:
  /// **'Need help with this?'**
  String get helpWithThis;

  /// No description provided for @helpCallCare.
  ///
  /// In en, this message translates to:
  /// **'Call customer care'**
  String get helpCallCare;

  /// No description provided for @helpWaAbout.
  ///
  /// In en, this message translates to:
  /// **'Hello, I need help with {topic}'**
  String helpWaAbout(String topic);

  /// No description provided for @helpOrderRef.
  ///
  /// In en, this message translates to:
  /// **'order no. {ref}'**
  String helpOrderRef(String ref);

  /// No description provided for @waHelloAbout.
  ///
  /// In en, this message translates to:
  /// **'Hello, I\'m contacting you about: {topic}'**
  String waHelloAbout(String topic);

  /// No description provided for @waJobOrder.
  ///
  /// In en, this message translates to:
  /// **'Job order {no}'**
  String waJobOrder(String no);

  /// No description provided for @waPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate {plate}'**
  String waPlate(String plate);

  /// No description provided for @waUsedCarAbout.
  ///
  /// In en, this message translates to:
  /// **'Hello, I\'m interested in your listed car: {title}'**
  String waUsedCarAbout(String title);

  /// No description provided for @contactFormSub.
  ///
  /// In en, this message translates to:
  /// **'We reply by email or phone'**
  String get contactFormSub;

  /// No description provided for @contactBranchesShort.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get contactBranchesShort;

  /// No description provided for @cmpSubmitShort.
  ///
  /// In en, this message translates to:
  /// **'Send feedback or a complaint'**
  String get cmpSubmitShort;

  /// No description provided for @cmpTrackShort.
  ///
  /// In en, this message translates to:
  /// **'Follow up on your earlier feedback'**
  String get cmpTrackShort;

  /// No description provided for @secLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with {method} to continue.'**
  String secLockSubtitle(String method);

  /// No description provided for @secOtpFallback.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a verification code'**
  String get secOtpFallback;

  /// No description provided for @wnTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new in this update'**
  String get wnTitle;

  /// No description provided for @wnItemLockScreen.
  ///
  /// In en, this message translates to:
  /// **'Follow your car in the workshop from the Lock Screen'**
  String get wnItemLockScreen;

  /// No description provided for @wnItemFaceId.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Face ID, no password'**
  String get wnItemFaceId;

  /// No description provided for @wnItemApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve repairs and pay in the app'**
  String get wnItemApprove;

  /// No description provided for @wnSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get wnSkip;

  /// No description provided for @wnStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get wnStart;

  /// No description provided for @signUpFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get signUpFullName;

  /// No description provided for @signUpFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Abdullah Alqahtani'**
  String get signUpFullNameHint;

  /// No description provided for @signUpIdentityLabel.
  ///
  /// In en, this message translates to:
  /// **'National ID or Iqama number'**
  String get signUpIdentityLabel;

  /// No description provided for @signUpIdentityHint.
  ///
  /// In en, this message translates to:
  /// **'10 digits'**
  String get signUpIdentityHint;

  /// No description provided for @signUpTerms.
  ///
  /// In en, this message translates to:
  /// **'By creating an account you agree to the terms and privacy policy.'**
  String get signUpTerms;

  /// No description provided for @signUpWithApple.
  ///
  /// In en, this message translates to:
  /// **'Sign up with Apple'**
  String get signUpWithApple;

  /// No description provided for @newsForYou.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get newsForYou;

  /// No description provided for @newsMostRead.
  ///
  /// In en, this message translates to:
  /// **'Most read'**
  String get newsMostRead;

  /// No description provided for @notifSettingsA11y.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notifSettingsA11y;

  /// No description provided for @protTaxTint.
  ///
  /// In en, this message translates to:
  /// **'VAT included · two hours at the branch'**
  String get protTaxTint;

  /// No description provided for @mhRowPeriodicSubLexus.
  ///
  /// In en, this message translates to:
  /// **'On the Lexus schedule'**
  String get mhRowPeriodicSubLexus;

  /// No description provided for @mhKmOverdue.
  ///
  /// In en, this message translates to:
  /// **'{km} km overdue'**
  String mhKmOverdue(Object km);

  /// No description provided for @hmLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get hmLive;

  /// No description provided for @hmWorkOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Work order {no}'**
  String hmWorkOrderNo(String no);

  /// No description provided for @hmCarNowIn.
  ///
  /// In en, this message translates to:
  /// **'{car} is now in'**
  String hmCarNowIn(String car);

  /// No description provided for @hmYourNamedCarNowIn.
  ///
  /// In en, this message translates to:
  /// **'Your {car} is now at'**
  String hmYourNamedCarNowIn(String car);

  /// No description provided for @hmYourCarNowIn.
  ///
  /// In en, this message translates to:
  /// **'Your car is now in'**
  String get hmYourCarNowIn;

  /// No description provided for @hmDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get hmDetails;

  /// No description provided for @hmVisitOn.
  ///
  /// In en, this message translates to:
  /// **'Visit {date}'**
  String hmVisitOn(String date);

  /// No description provided for @hmCarsInWorkshop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} cars in the workshop}}'**
  String hmCarsInWorkshop(int count);

  /// No description provided for @hmSwipeToSwitch.
  ///
  /// In en, this message translates to:
  /// **'Swipe to switch'**
  String get hmSwipeToSwitch;

  /// No description provided for @hmStageNow0.
  ///
  /// In en, this message translates to:
  /// **'Reception'**
  String get hmStageNow0;

  /// No description provided for @hmStageNow1.
  ///
  /// In en, this message translates to:
  /// **'Under repair'**
  String get hmStageNow1;

  /// No description provided for @hmStageNow2.
  ///
  /// In en, this message translates to:
  /// **'Final check'**
  String get hmStageNow2;

  /// No description provided for @hmStageNow3.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get hmStageNow3;

  /// No description provided for @hmStageNow4.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get hmStageNow4;

  /// No description provided for @hmCouponsSection.
  ///
  /// In en, this message translates to:
  /// **'Exclusive coupons'**
  String get hmCouponsSection;

  /// No description provided for @hmCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied'**
  String hmCodeCopied(String code);

  /// No description provided for @hmCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code {code}'**
  String hmCopyCode(String code);

  /// No description provided for @cpnsEmptyBodyRedeem.
  ///
  /// In en, this message translates to:
  /// **'Coupons you receive from Hassan Jameel will appear here. Have a code? Enter it above.'**
  String get cpnsEmptyBodyRedeem;

  /// No description provided for @cpnsYours.
  ///
  /// In en, this message translates to:
  /// **'Your coupons'**
  String get cpnsYours;

  /// No description provided for @cpnsAddedNow.
  ///
  /// In en, this message translates to:
  /// **'Just added'**
  String get cpnsAddedNow;

  /// No description provided for @cpnsBrowseOffers.
  ///
  /// In en, this message translates to:
  /// **'Browse offers'**
  String get cpnsBrowseOffers;

  /// No description provided for @cpnsWhereToFind.
  ///
  /// In en, this message translates to:
  /// **'You\'ll find codes in Hassan Jameel messages or on the offer cards on Home. The discount applies in the cart or at payment.'**
  String get cpnsWhereToFind;

  /// No description provided for @partsCountInCat.
  ///
  /// In en, this message translates to:
  /// **'{count} parts in {cat}'**
  String partsCountInCat(Object cat, Object count);

  /// No description provided for @calNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get calNew;

  /// No description provided for @calCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get calCurrent;

  /// No description provided for @rsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get rsTitle;

  /// No description provided for @rsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Your current appointment'**
  String get rsCurrent;

  /// No description provided for @rsPickTime.
  ///
  /// In en, this message translates to:
  /// **'{day} · pick a time'**
  String rsPickTime(Object day);

  /// No description provided for @rsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm the new time'**
  String get rsConfirm;

  /// No description provided for @rsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get rsCancel;

  /// No description provided for @rsCancelQ.
  ///
  /// In en, this message translates to:
  /// **'Cancel the booking on {when}?'**
  String rsCancelQ(Object when);

  /// No description provided for @rsCancelSub.
  ///
  /// In en, this message translates to:
  /// **'You can book again at any time.'**
  String get rsCancelSub;

  /// No description provided for @rsKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep the booking'**
  String get rsKeep;

  /// No description provided for @rsNoHours.
  ///
  /// In en, this message translates to:
  /// **'No available times on this day.'**
  String get rsNoHours;

  /// No description provided for @rsDone.
  ///
  /// In en, this message translates to:
  /// **'Your appointment was rescheduled successfully.'**
  String get rsDone;

  /// No description provided for @rsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get rsCancelled;

  /// No description provided for @rsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the booking. Please try again.'**
  String get rsFailed;

  /// No description provided for @rsSameDayNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This service can\'t be moved to today — pick a day from tomorrow.'**
  String get rsSameDayNotAllowed;

  /// No description provided for @rsCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel the booking. Please try again.'**
  String get rsCancelFailed;

  /// No description provided for @evalLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get evalLater;

  /// No description provided for @evalLow.
  ///
  /// In en, this message translates to:
  /// **'Not satisfied'**
  String get evalLow;

  /// No description provided for @evalHigh.
  ///
  /// In en, this message translates to:
  /// **'Very satisfied'**
  String get evalHigh;

  /// No description provided for @evalNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get evalNext;

  /// No description provided for @evalStep.
  ///
  /// In en, this message translates to:
  /// **'Question {n} of {total}'**
  String evalStep(Object n, Object total);

  /// No description provided for @hmBookWithOffer.
  ///
  /// In en, this message translates to:
  /// **'Book with the offer'**
  String get hmBookWithOffer;

  /// No description provided for @hmStartFinance.
  ///
  /// In en, this message translates to:
  /// **'Start a finance request'**
  String get hmStartFinance;

  /// No description provided for @hmSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get hmSendRequest;

  /// No description provided for @hmSendRequestFin.
  ///
  /// In en, this message translates to:
  /// **'Send the request'**
  String get hmSendRequestFin;

  /// No description provided for @hmMeterKm.
  ///
  /// In en, this message translates to:
  /// **'Odometer (km)'**
  String get hmMeterKm;

  /// No description provided for @hmPrefDate.
  ///
  /// In en, this message translates to:
  /// **'Preferred date'**
  String get hmPrefDate;

  /// No description provided for @hmPrefTime.
  ///
  /// In en, this message translates to:
  /// **'Preferred time'**
  String get hmPrefTime;

  /// No description provided for @hmConsentHint.
  ///
  /// In en, this message translates to:
  /// **'Accept the privacy policy at the bottom of the form to send your request'**
  String get hmConsentHint;

  /// No description provided for @mbStepCarService.
  ///
  /// In en, this message translates to:
  /// **'Car and service'**
  String get mbStepCarService;

  /// No description provided for @mbStepWhen.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get mbStepWhen;

  /// No description provided for @mbSecCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get mbSecCar;

  /// No description provided for @mbSecService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get mbSecService;

  /// No description provided for @mbOtherCar.
  ///
  /// In en, this message translates to:
  /// **'Another car'**
  String get mbOtherCar;

  /// No description provided for @mbNextWhen.
  ///
  /// In en, this message translates to:
  /// **'Next: pick a time'**
  String get mbNextWhen;

  /// No description provided for @mbNextCar.
  ///
  /// In en, this message translates to:
  /// **'Next: car details'**
  String get mbNextCar;

  /// No description provided for @mbConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get mbConfirm;

  /// No description provided for @stSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your cars and orders stay saved in your account for when you sign in again.'**
  String get stSignOutBody;

  /// No description provided for @stLockTimeoutFooter.
  ///
  /// In en, this message translates to:
  /// **'When on, the app asks for {method} whenever you come back after the set time.'**
  String stLockTimeoutFooter(String method);

  /// No description provided for @rsDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your appointment was moved'**
  String get rsDoneTitle;

  /// No description provided for @rsDoneBody.
  ///
  /// In en, this message translates to:
  /// **'We moved your booking to the new time; everything else stays the same.'**
  String get rsDoneBody;

  /// No description provided for @rsNewWhen.
  ///
  /// In en, this message translates to:
  /// **'Your new appointment'**
  String get rsNewWhen;

  /// No description provided for @ordGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to follow your orders'**
  String get ordGuestTitle;

  /// No description provided for @ordGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Follow your car\'s service, purchase, finance and parts orders in one place.'**
  String get ordGuestBody;

  /// No description provided for @ordGuestSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get ordGuestSignUp;

  /// No description provided for @fwHelp.
  ///
  /// In en, this message translates to:
  /// **'Help: contact us'**
  String get fwHelp;

  /// No description provided for @fwDownPct.
  ///
  /// In en, this message translates to:
  /// **'Down payment {pct}%'**
  String fwDownPct(String pct);

  /// No description provided for @fwChooseBank.
  ///
  /// In en, this message translates to:
  /// **'Choose the bank'**
  String get fwChooseBank;

  /// No description provided for @fwEditPayments.
  ///
  /// In en, this message translates to:
  /// **'Edit payments'**
  String get fwEditPayments;

  /// No description provided for @fwLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest installment'**
  String get fwLowest;

  /// No description provided for @lmLowestAmong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{With 1 bank} other{Lowest instalment across {count} banks}}'**
  String lmLowestAmong(int count);

  /// No description provided for @lmWithBank.
  ///
  /// In en, this message translates to:
  /// **'with {bank}'**
  String lmWithBank(String bank);

  /// No description provided for @lmTermMonths.
  ///
  /// In en, this message translates to:
  /// **'{months} months'**
  String lmTermMonths(int months);

  /// No description provided for @lmDownPct.
  ///
  /// In en, this message translates to:
  /// **'{pct} down'**
  String lmDownPct(String pct);

  /// No description provided for @lmBalloonPct.
  ///
  /// In en, this message translates to:
  /// **'{pct} final payment'**
  String lmBalloonPct(String pct);

  /// No description provided for @lmEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated instalment — the bank sets the final figure'**
  String get lmEstimateNote;

  /// No description provided for @lmInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Expected monthly instalment'**
  String get lmInfoTitle;

  /// No description provided for @lmInfoHint.
  ///
  /// In en, this message translates to:
  /// **'Instalment details'**
  String get lmInfoHint;

  /// No description provided for @lmPerMonthShort.
  ///
  /// In en, this message translates to:
  /// **'/mo'**
  String get lmPerMonthShort;

  /// No description provided for @lmPreferInstalments.
  ///
  /// In en, this message translates to:
  /// **'Prefer instalments?'**
  String get lmPreferInstalments;

  /// No description provided for @lmBanksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bank} other{{count} banks}}'**
  String lmBanksCount(int count);

  /// No description provided for @lmLowestTotal.
  ///
  /// In en, this message translates to:
  /// **'Lowest total cost'**
  String get lmLowestTotal;

  /// No description provided for @lmOfferWith.
  ///
  /// In en, this message translates to:
  /// **'with the {bank} offer'**
  String lmOfferWith(String bank);

  /// No description provided for @lmOfferSaves.
  ///
  /// In en, this message translates to:
  /// **'Below the lowest regular bank instalment by'**
  String get lmOfferSaves;

  /// No description provided for @lmOfferNotLowest.
  ///
  /// In en, this message translates to:
  /// **'Lower instalment available with {bank}:'**
  String lmOfferNotLowest(String bank);

  /// No description provided for @lmSortLowestMonthly.
  ///
  /// In en, this message translates to:
  /// **'Lowest monthly'**
  String get lmSortLowestMonthly;

  /// No description provided for @lmNoBankForCar.
  ///
  /// In en, this message translates to:
  /// **'No bank finances this car right now'**
  String get lmNoBankForCar;

  /// No description provided for @lmBaseTrim.
  ///
  /// In en, this message translates to:
  /// **'Base trim'**
  String get lmBaseTrim;

  /// No description provided for @fwBankTerms.
  ///
  /// In en, this message translates to:
  /// **'Fixed {rate} · {months} months'**
  String fwBankTerms(String rate, String months);

  /// No description provided for @fwEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated figures; the bank sets the final installment after approval.'**
  String get fwEstimateNote;

  /// No description provided for @fwAbsher.
  ///
  /// In en, this message translates to:
  /// **'Fill in from Absher'**
  String get fwAbsher;

  /// No description provided for @fwCustType.
  ///
  /// In en, this message translates to:
  /// **'Customer type'**
  String get fwCustType;

  /// No description provided for @fwIndividual.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get fwIndividual;

  /// No description provided for @fwCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get fwCompany;

  /// No description provided for @fwNameAr.
  ///
  /// In en, this message translates to:
  /// **'Name in Arabic'**
  String get fwNameAr;

  /// No description provided for @fwNameEn.
  ///
  /// In en, this message translates to:
  /// **'Name in English'**
  String get fwNameEn;

  /// No description provided for @fwNationalId.
  ///
  /// In en, this message translates to:
  /// **'National ID number'**
  String get fwNationalId;

  /// No description provided for @fwGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get fwGender;

  /// No description provided for @fwMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get fwMale;

  /// No description provided for @fwFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get fwFemale;

  /// No description provided for @fwCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get fwCity;

  /// No description provided for @fwWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Send me request updates on WhatsApp'**
  String get fwWhatsapp;

  /// No description provided for @fwJobTitle.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get fwJobTitle;

  /// No description provided for @fwNetSalary.
  ///
  /// In en, this message translates to:
  /// **'Net monthly salary'**
  String get fwNetSalary;

  /// No description provided for @fwQuestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Four questions the bank asks'**
  String get fwQuestionsTitle;

  /// No description provided for @fwQSimah.
  ///
  /// In en, this message translates to:
  /// **'Do you have arrears recorded with SIMAH?'**
  String get fwQSimah;

  /// No description provided for @fwQFines.
  ///
  /// In en, this message translates to:
  /// **'Do you have unpaid traffic fines?'**
  String get fwQFines;

  /// No description provided for @fwFinesAmount.
  ///
  /// In en, this message translates to:
  /// **'Fines amount'**
  String get fwFinesAmount;

  /// No description provided for @fwQMortgage.
  ///
  /// In en, this message translates to:
  /// **'Do you have a mortgage?'**
  String get fwQMortgage;

  /// No description provided for @fwQOther.
  ///
  /// In en, this message translates to:
  /// **'Do you have other financial obligations?'**
  String get fwQOther;

  /// No description provided for @fwNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get fwNo;

  /// No description provided for @fwYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get fwYes;

  /// No description provided for @fwSalaryBank.
  ///
  /// In en, this message translates to:
  /// **'Bank your salary is paid into'**
  String get fwSalaryBank;

  /// No description provided for @fwDocsTitle.
  ///
  /// In en, this message translates to:
  /// **'Required documents'**
  String get fwDocsTitle;

  /// No description provided for @fwDocsHint.
  ///
  /// In en, this message translates to:
  /// **'Optional for now; attaching them speeds up your request. A PDF or photo, up to 4 MB each.'**
  String get fwDocsHint;

  /// No description provided for @fwDocGosi.
  ///
  /// In en, this message translates to:
  /// **'GOSI certificate'**
  String get fwDocGosi;

  /// No description provided for @fwDocStatement.
  ///
  /// In en, this message translates to:
  /// **'Bank statement, last 3 months'**
  String get fwDocStatement;

  /// No description provided for @fwAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get fwAttach;

  /// No description provided for @fwChangeDoc.
  ///
  /// In en, this message translates to:
  /// **'Change {doc}'**
  String fwChangeDoc(String doc);

  /// No description provided for @fwAttachDoc.
  ///
  /// In en, this message translates to:
  /// **'Attach {doc}'**
  String fwAttachDoc(String doc);

  /// No description provided for @fwNote.
  ///
  /// In en, this message translates to:
  /// **'Note for the finance advisor (optional)'**
  String get fwNote;

  /// No description provided for @fwNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. I prefer a call after 4:00 pm'**
  String get fwNoteHint;

  /// No description provided for @fwConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to share my data with the bank to review the request'**
  String get fwConsent;

  /// No description provided for @fwAttachedCount.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} documents attached'**
  String fwAttachedCount(String n, String total);

  /// No description provided for @fwSend.
  ///
  /// In en, this message translates to:
  /// **'Send the finance request'**
  String get fwSend;

  /// No description provided for @fwSentTitle.
  ///
  /// In en, this message translates to:
  /// **'We sent your finance request'**
  String get fwSentTitle;

  /// No description provided for @fwSentRef.
  ///
  /// In en, this message translates to:
  /// **'Request {ref} · initial reply to follow'**
  String fwSentRef(String ref);

  /// No description provided for @fwSentNoRef.
  ///
  /// In en, this message translates to:
  /// **'Initial reply to follow'**
  String get fwSentNoRef;

  /// No description provided for @fwWhatNext.
  ///
  /// In en, this message translates to:
  /// **'What happens now?'**
  String get fwWhatNext;

  /// No description provided for @fwT1.
  ///
  /// In en, this message translates to:
  /// **'You sent the request'**
  String get fwT1;

  /// No description provided for @fwToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get fwToday;

  /// No description provided for @fwT2.
  ///
  /// In en, this message translates to:
  /// **'Document review'**
  String get fwT2;

  /// No description provided for @fwT2s.
  ///
  /// In en, this message translates to:
  /// **'A finance advisor reviews them'**
  String get fwT2s;

  /// No description provided for @fwT3.
  ///
  /// In en, this message translates to:
  /// **'Initial approval'**
  String get fwT3;

  /// No description provided for @fwT3s.
  ///
  /// In en, this message translates to:
  /// **'The bank sends it'**
  String get fwT3s;

  /// No description provided for @fwT4.
  ///
  /// In en, this message translates to:
  /// **'Contract signing and delivery'**
  String get fwT4;

  /// No description provided for @fwT4s.
  ///
  /// In en, this message translates to:
  /// **'We set the delivery date with you'**
  String get fwT4s;

  /// No description provided for @fwTrack.
  ///
  /// In en, this message translates to:
  /// **'Track your request'**
  String get fwTrack;

  /// No description provided for @fwNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get fwNameError;

  /// No description provided for @fwPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number'**
  String get fwPhoneError;

  /// No description provided for @fwIncomeError.
  ///
  /// In en, this message translates to:
  /// **'Enter your net salary'**
  String get fwIncomeError;

  /// No description provided for @frWaitingDoc.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a document'**
  String get frWaitingDoc;

  /// No description provided for @frInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get frInReview;

  /// No description provided for @frBankAsked.
  ///
  /// In en, this message translates to:
  /// **'The bank asked for {doc}.'**
  String frBankAsked(String doc);

  /// No description provided for @frAttachDoc.
  ///
  /// In en, this message translates to:
  /// **'Attach {doc}'**
  String frAttachDoc(String doc);

  /// No description provided for @frDocSent.
  ///
  /// In en, this message translates to:
  /// **'We sent the document to the bank'**
  String get frDocSent;

  /// No description provided for @frDocFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t upload the document. Please try again.'**
  String get frDocFailed;

  /// No description provided for @storeOnlineLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading cars'**
  String get storeOnlineLoading;

  /// No description provided for @storeUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to'**
  String get storeUpTo;

  /// No description provided for @storeActiveFilters.
  ///
  /// In en, this message translates to:
  /// **'Active filters'**
  String get storeActiveFilters;

  /// No description provided for @storeOnlineNoResults.
  ///
  /// In en, this message translates to:
  /// **'No cars match these filters'**
  String get storeOnlineNoResults;

  /// No description provided for @storeOnlineNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Widen the price range or pick another category.'**
  String get storeOnlineNoResultsBody;

  /// No description provided for @storeFilterSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get storeFilterSearchLabel;

  /// No description provided for @storeFilterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a model…'**
  String get storeFilterSearchHint;

  /// No description provided for @storeSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Store search'**
  String get storeSearchTitle;

  /// No description provided for @storeSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get storeSearchClear;

  /// No description provided for @storeSearchPartsLoading.
  ///
  /// In en, this message translates to:
  /// **'Searching parts…'**
  String get storeSearchPartsLoading;

  /// No description provided for @storeSearchNoResultsFor.
  ///
  /// In en, this message translates to:
  /// **'No results for “{query}”'**
  String storeSearchNoResultsFor(String query);

  /// No description provided for @storeSearchDidYouMean.
  ///
  /// In en, this message translates to:
  /// **'Did you mean:'**
  String get storeSearchDidYouMean;

  /// No description provided for @storeSearchBrowseInstead.
  ///
  /// In en, this message translates to:
  /// **'Browse instead'**
  String get storeSearchBrowseInstead;

  /// No description provided for @storeSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get storeSearchNoResults;

  /// No description provided for @storeSearchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try another word: a car name, a part name or number, or a service like maintenance.'**
  String get storeSearchNoResultsBody;

  /// No description provided for @pickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the list'**
  String get pickerSearchHint;

  /// No description provided for @pickerNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get pickerNoMatch;

  /// No description provided for @calPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get calPickDate;

  /// No description provided for @calNote.
  ///
  /// In en, this message translates to:
  /// **'The small number on each day is how many slots are left.'**
  String get calNote;

  /// No description provided for @calPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calPrevMonth;

  /// No description provided for @calNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calNextMonth;

  /// No description provided for @methodNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Requires sign-in'**
  String get methodNeedsSignIn;

  /// No description provided for @reserveSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in first'**
  String get reserveSignInTitle;

  /// No description provided for @reserveSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to finish the quick purchase. We’ll keep your choice and bring you back here.'**
  String get reserveSignInBody;

  /// No description provided for @reserveOtherMethods.
  ///
  /// In en, this message translates to:
  /// **'Other ways to buy'**
  String get reserveOtherMethods;

  /// No description provided for @methodsNotOnline.
  ///
  /// In en, this message translates to:
  /// **'This car isn’t available to buy online right now. Request a callback and a sales advisor will help you.'**
  String get methodsNotOnline;

  /// No description provided for @methodsAcceptHint.
  ///
  /// In en, this message translates to:
  /// **'Accept the terms to continue'**
  String get methodsAcceptHint;

  /// No description provided for @formIdentityOrIqama.
  ///
  /// In en, this message translates to:
  /// **'National ID or Iqama number'**
  String get formIdentityOrIqama;

  /// No description provided for @csFinanceFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get csFinanceFrom;

  /// No description provided for @csFinanceBanks.
  ///
  /// In en, this message translates to:
  /// **'{count} banks'**
  String csFinanceBanks(Object count);

  /// No description provided for @acRegisterCar.
  ///
  /// In en, this message translates to:
  /// **'Register your car'**
  String get acRegisterCar;

  /// No description provided for @acAliasHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Family car'**
  String get acAliasHint;

  /// No description provided for @acAddCarDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your car was added'**
  String get acAddCarDoneTitle;

  /// No description provided for @acAddCarDoneBody.
  ///
  /// In en, this message translates to:
  /// **'{car} is now in My cars. You can book its service and order its parts.'**
  String acAddCarDoneBody(Object car);

  /// No description provided for @acAddCarDoneBodyGeneric.
  ///
  /// In en, this message translates to:
  /// **'Your car is now in My cars. You can book its service and order its parts.'**
  String get acAddCarDoneBodyGeneric;

  /// No description provided for @acCompleteFields.
  ///
  /// In en, this message translates to:
  /// **'Pick the year and the car.'**
  String get acCompleteFields;

  /// No description provided for @alHelp.
  ///
  /// In en, this message translates to:
  /// **'This name shows in My cars and on Home. Up to 40 characters.'**
  String get alHelp;

  /// No description provided for @alSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get alSave;

  /// No description provided for @acMeterHelp.
  ///
  /// In en, this message translates to:
  /// **'Branch readings are kept; we show the latest reading with its source.'**
  String get acMeterHelp;

  /// No description provided for @acMeterSave.
  ///
  /// In en, this message translates to:
  /// **'Save reading'**
  String get acMeterSave;

  /// No description provided for @acNextService.
  ///
  /// In en, this message translates to:
  /// **'Next service'**
  String get acNextService;

  /// No description provided for @acNextServiceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km service'**
  String acNextServiceKm(Object km);

  /// No description provided for @acKmLeft.
  ///
  /// In en, this message translates to:
  /// **'{km} km left'**
  String acKmLeft(Object km);

  /// No description provided for @acKmOverdue.
  ///
  /// In en, this message translates to:
  /// **'{km} km overdue'**
  String acKmOverdue(Object km);

  /// No description provided for @acMeterUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get acMeterUpdate;

  /// No description provided for @acMeterUpdateA11y.
  ///
  /// In en, this message translates to:
  /// **'Update the odometer reading'**
  String get acMeterUpdateA11y;

  /// No description provided for @acRenameA11y.
  ///
  /// In en, this message translates to:
  /// **'Rename the car'**
  String get acRenameA11y;

  /// No description provided for @myCarsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current car'**
  String get myCarsCurrent;

  /// No description provided for @myCarsCard.
  ///
  /// In en, this message translates to:
  /// **'Car card'**
  String get myCarsCard;

  /// No description provided for @myCarsBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get myCarsBook;

  /// No description provided for @myCarsSell.
  ///
  /// In en, this message translates to:
  /// **'Sell your car'**
  String get myCarsSell;

  /// No description provided for @myCarsSellSub.
  ///
  /// In en, this message translates to:
  /// **'Send its details and photos and we will contact you'**
  String get myCarsSellSub;

  /// No description provided for @myCarsWarrantyUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String myCarsWarrantyUntil(String date);

  /// No description provided for @myCarsNextLine.
  ///
  /// In en, this message translates to:
  /// **'{service} · {km} km left'**
  String myCarsNextLine(String service, String km);

  /// No description provided for @acNameCar.
  ///
  /// In en, this message translates to:
  /// **'Name the car'**
  String get acNameCar;

  /// No description provided for @acBookService.
  ///
  /// In en, this message translates to:
  /// **'Book a service'**
  String get acBookService;

  /// No description provided for @signUpBarTitle.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get signUpBarTitle;

  /// No description provided for @forgotBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Recover access'**
  String get forgotBarTitle;

  /// No description provided for @forgotPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send you a verification code'**
  String get forgotPhoneTitle;

  /// No description provided for @protDiffs.
  ///
  /// In en, this message translates to:
  /// **'Differences'**
  String get protDiffs;

  /// No description provided for @protInAllPackages.
  ///
  /// In en, this message translates to:
  /// **'In every package'**
  String get protInAllPackages;

  /// No description provided for @protOnlyPackage.
  ///
  /// In en, this message translates to:
  /// **'{name} only'**
  String protOnlyPackage(String name);

  /// No description provided for @protAndPackages.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String protAndPackages(String first, String last);

  /// No description provided for @sadadAmountRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining amount for your car'**
  String get sadadAmountRemaining;

  /// No description provided for @sadadAmountDeposit.
  ///
  /// In en, this message translates to:
  /// **'Car deposit'**
  String get sadadAmountDeposit;

  /// No description provided for @sadadStep1.
  ///
  /// In en, this message translates to:
  /// **'Open your bank app and choose “SADAD”.'**
  String get sadadStep1;

  /// No description provided for @sadadStep2.
  ///
  /// In en, this message translates to:
  /// **'Enter the number and pay within 24 hours.'**
  String get sadadStep2;

  /// No description provided for @sadadStep3.
  ///
  /// In en, this message translates to:
  /// **'We confirm the payment and send you the invoice.'**
  String get sadadStep3;

  /// No description provided for @sadadCopied.
  ///
  /// In en, this message translates to:
  /// **'Number copied'**
  String get sadadCopied;

  /// No description provided for @sadadCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get sadadCopy;

  /// No description provided for @gatewayNote.
  ///
  /// In en, this message translates to:
  /// **'The payment provider’s page is shown as is inside the app; we come back automatically when the payment completes.'**
  String get gatewayNote;

  /// No description provided for @gatewayMerchant.
  ///
  /// In en, this message translates to:
  /// **'Hassan Jameel Motors'**
  String get gatewayMerchant;

  /// No description provided for @gatewayDepositPurpose.
  ///
  /// In en, this message translates to:
  /// **'Reservation deposit'**
  String get gatewayDepositPurpose;

  /// No description provided for @reserveDepositTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay the deposit'**
  String get reserveDepositTitle;

  /// No description provided for @reserveDepositNote.
  ///
  /// In en, this message translates to:
  /// **'Fully refundable if you cancel before signing the contract. The rest is paid after signing.'**
  String get reserveDepositNote;

  /// No description provided for @reserveContinueToPay.
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get reserveContinueToPay;

  /// No description provided for @depCarPrice.
  ///
  /// In en, this message translates to:
  /// **'Car price incl. VAT'**
  String get depCarPrice;

  /// No description provided for @depRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining after signing'**
  String get depRemaining;

  /// No description provided for @depNote.
  ///
  /// In en, this message translates to:
  /// **'The deposit is deducted from the car price and fully refunded within 5 working days if you cancel before signing the contract.'**
  String get depNote;

  /// No description provided for @depTermsPrefix.
  ///
  /// In en, this message translates to:
  /// **'By paying you agree to the'**
  String get depTermsPrefix;

  /// No description provided for @depTermsLink.
  ///
  /// In en, this message translates to:
  /// **'reservation terms'**
  String get depTermsLink;

  /// No description provided for @reservedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your car is reserved'**
  String get reservedTitle;

  /// No description provided for @reservedPaid.
  ///
  /// In en, this message translates to:
  /// **'Deposit paid'**
  String get reservedPaid;

  /// No description provided for @reservedOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Order no.'**
  String get reservedOrderNo;

  /// No description provided for @reservedNext.
  ///
  /// In en, this message translates to:
  /// **'To complete the purchase'**
  String get reservedNext;

  /// No description provided for @reservedStep1.
  ///
  /// In en, this message translates to:
  /// **'Protection & tinting'**
  String get reservedStep1;

  /// No description provided for @reservedStep1Sub.
  ///
  /// In en, this message translates to:
  /// **'Pick a package or skip this step'**
  String get reservedStep1Sub;

  /// No description provided for @reservedStep2.
  ///
  /// In en, this message translates to:
  /// **'Contract & signing via Absher'**
  String get reservedStep2;

  /// No description provided for @reservedStep2Sub.
  ///
  /// In en, this message translates to:
  /// **'E-signature with a code sent to your phone'**
  String get reservedStep2Sub;

  /// No description provided for @reservedStep3.
  ///
  /// In en, this message translates to:
  /// **'Delivery appointment'**
  String get reservedStep3;

  /// No description provided for @reservedStep3Sub.
  ///
  /// In en, this message translates to:
  /// **'Choose the day and time at the showroom'**
  String get reservedStep3Sub;

  /// No description provided for @reservedStep4.
  ///
  /// In en, this message translates to:
  /// **'Pay the remainder'**
  String get reservedStep4;

  /// No description provided for @reservedStep4Sub.
  ///
  /// In en, this message translates to:
  /// **'Before the delivery appointment'**
  String get reservedStep4Sub;

  /// No description provided for @reservedLaterNote.
  ///
  /// In en, this message translates to:
  /// **'You can continue now or later from “My orders”.'**
  String get reservedLaterNote;

  /// No description provided for @reservedLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get reservedLater;

  /// No description provided for @callbackIntro.
  ///
  /// In en, this message translates to:
  /// **'Leave your details and a sales advisor will call you during working hours.'**
  String get callbackIntro;

  /// No description provided for @formCarsCount.
  ///
  /// In en, this message translates to:
  /// **'Number of cars'**
  String get formCarsCount;

  /// No description provided for @callbackFixErrors.
  ///
  /// In en, this message translates to:
  /// **'Fix the highlighted fields to continue'**
  String get callbackFixErrors;

  /// No description provided for @callbackSubmit.
  ///
  /// In en, this message translates to:
  /// **'Request the call'**
  String get callbackSubmit;

  /// No description provided for @errPhone9.
  ///
  /// In en, this message translates to:
  /// **'The mobile number is 9 digits and starts with 5'**
  String get errPhone9;

  /// No description provided for @hmCalcInstallment.
  ///
  /// In en, this message translates to:
  /// **'Calculate your installment'**
  String get hmCalcInstallment;

  /// No description provided for @hmCalcSub.
  ///
  /// In en, this message translates to:
  /// **'Estimate the monthly payment from the down payment and term'**
  String get hmCalcSub;

  /// No description provided for @hmFinanceAvailable.
  ///
  /// In en, this message translates to:
  /// **'Financing is available on this offer'**
  String get hmFinanceAvailable;

  /// No description provided for @brHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a branch to open it in Maps.'**
  String get brHint;

  /// No description provided for @brMaps.
  ///
  /// In en, this message translates to:
  /// **'Maps'**
  String get brMaps;

  /// No description provided for @brAllContact.
  ///
  /// In en, this message translates to:
  /// **'All ways to reach us'**
  String get brAllContact;

  /// No description provided for @brLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the branches.'**
  String get brLoadFailed;

  /// No description provided for @brLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading branches'**
  String get brLoading;

  /// No description provided for @quoteFormLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the form…'**
  String get quoteFormLoading;

  /// No description provided for @uploadSending.
  ///
  /// In en, this message translates to:
  /// **'Uploading photos…'**
  String get uploadSending;

  /// No description provided for @uploadProgress.
  ///
  /// In en, this message translates to:
  /// **'Uploading photos {percent}%'**
  String uploadProgress(String percent);

  /// No description provided for @uploadCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get uploadCancel;

  /// No description provided for @expiryTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry dates'**
  String get expiryTitle;

  /// No description provided for @expiryCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Car reminders'**
  String get expiryCardTitle;

  /// No description provided for @expiryRegistration.
  ///
  /// In en, this message translates to:
  /// **'Registration (Istimara)'**
  String get expiryRegistration;

  /// No description provided for @expiryInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get expiryInsurance;

  /// No description provided for @expiryInspection.
  ///
  /// In en, this message translates to:
  /// **'Periodic inspection (Fahas)'**
  String get expiryInspection;

  /// No description provided for @expiryDue.
  ///
  /// In en, this message translates to:
  /// **'{item} · {car}: expires {date}'**
  String expiryDue(String item, String car, String date);

  /// No description provided for @expiryPast.
  ///
  /// In en, this message translates to:
  /// **'{item} · {car}: expired {date}'**
  String expiryPast(String item, String car, String date);

  /// No description provided for @expiryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit dates'**
  String get expiryEdit;

  /// No description provided for @expiryNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get expiryNotSet;

  /// No description provided for @expiryClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get expiryClear;

  /// No description provided for @expirySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get expirySave;

  /// No description provided for @expiryHint.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone only. We send you a notification {days} days before each date.'**
  String expiryHint(String days);

  /// No description provided for @recallTag.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get recallTag;

  /// No description provided for @recallTagScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get recallTagScheduled;

  /// No description provided for @recallTagScheduledOn.
  ///
  /// In en, this message translates to:
  /// **'Scheduled · {date}'**
  String recallTagScheduledOn(String date);

  /// No description provided for @recallTagHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the recall details and booking'**
  String get recallTagHint;

  /// No description provided for @recallSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety recall'**
  String get recallSafety;

  /// No description provided for @recallService.
  ///
  /// In en, this message translates to:
  /// **'Service campaign'**
  String get recallService;

  /// No description provided for @recallFreeRepair.
  ///
  /// In en, this message translates to:
  /// **'Free repair'**
  String get recallFreeRepair;

  /// No description provided for @recallStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open · not repaired yet'**
  String get recallStatusOpen;

  /// No description provided for @recallStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Repair booked for {date}'**
  String recallStatusScheduled(String date);

  /// No description provided for @recallCampaignCode.
  ///
  /// In en, this message translates to:
  /// **'Campaign code'**
  String get recallCampaignCode;

  /// No description provided for @recallAnnounced.
  ///
  /// In en, this message translates to:
  /// **'Announced on {date}'**
  String recallAnnounced(String date);

  /// No description provided for @recallRemedyPending.
  ///
  /// In en, this message translates to:
  /// **'The fix isn\'t available yet. Book and the branch will contact you when it is.'**
  String get recallRemedyPending;

  /// No description provided for @recallBookFree.
  ///
  /// In en, this message translates to:
  /// **'Book the free repair'**
  String get recallBookFree;

  /// No description provided for @recallBook.
  ///
  /// In en, this message translates to:
  /// **'Book the repair'**
  String get recallBook;

  /// No description provided for @recallBookAgain.
  ///
  /// In en, this message translates to:
  /// **'Book another time'**
  String get recallBookAgain;

  /// No description provided for @recallBannerSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety recall on your {car}'**
  String recallBannerSafety(String car);

  /// No description provided for @recallBannerNew.
  ///
  /// In en, this message translates to:
  /// **'New campaign for your {car}'**
  String recallBannerNew(String car);

  /// No description provided for @recallDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get recallDetails;

  /// No description provided for @recallHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get recallHide;

  /// No description provided for @recallBookedToast.
  ///
  /// In en, this message translates to:
  /// **'Repair booked · {date}'**
  String recallBookedToast(String date);

  /// No description provided for @notifKindRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get notifKindRecall;

  /// No description provided for @notifActionBookRecall.
  ///
  /// In en, this message translates to:
  /// **'Book the free repair'**
  String get notifActionBookRecall;

  /// No description provided for @brRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get brRetry;

  /// No description provided for @cpcStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete the purchase'**
  String get cpcStepsTitle;

  /// No description provided for @cpcProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}: {name}'**
  String cpcProgress(Object name, Object step, Object total);

  /// No description provided for @cpcShortContract.
  ///
  /// In en, this message translates to:
  /// **'Contract'**
  String get cpcShortContract;

  /// No description provided for @cpcShortDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get cpcShortDelivery;

  /// No description provided for @cpcShortPayment.
  ///
  /// In en, this message translates to:
  /// **'Pay the remainder'**
  String get cpcShortPayment;

  /// No description provided for @cpcSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get cpcSignInTitle;

  /// No description provided for @cpcNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t find this reservation'**
  String get cpcNotFoundTitle;

  /// No description provided for @buyCallDealer.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get buyCallDealer;

  /// No description provided for @cpcNoProtection.
  ///
  /// In en, this message translates to:
  /// **'No protection'**
  String get cpcNoProtection;

  /// No description provided for @cpcNoProtectionSub.
  ///
  /// In en, this message translates to:
  /// **'You can add it later from the store'**
  String get cpcNoProtectionSub;

  /// No description provided for @cpcAfterDeposit.
  ///
  /// In en, this message translates to:
  /// **'Remaining after the deposit'**
  String get cpcAfterDeposit;

  /// No description provided for @cpcAfterProtection.
  ///
  /// In en, this message translates to:
  /// **'Remaining after protection'**
  String get cpcAfterProtection;

  /// No description provided for @cpcNextContract.
  ///
  /// In en, this message translates to:
  /// **'Next: contract'**
  String get cpcNextContract;

  /// No description provided for @cpcLineCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get cpcLineCar;

  /// No description provided for @cpcTotalVat.
  ///
  /// In en, this message translates to:
  /// **'Total incl. VAT'**
  String get cpcTotalVat;

  /// No description provided for @cpcDepositPaid.
  ///
  /// In en, this message translates to:
  /// **'Deposit paid'**
  String get cpcDepositPaid;

  /// No description provided for @cpcRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get cpcRemaining;

  /// No description provided for @cpcSignAbsherTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign via Absher'**
  String get cpcSignAbsherTitle;

  /// No description provided for @cpcSignByCode.
  ///
  /// In en, this message translates to:
  /// **'Entering the code means you accept the contract'**
  String get cpcSignByCode;

  /// No description provided for @cpcPayNow.
  ///
  /// In en, this message translates to:
  /// **'You pay now'**
  String get cpcPayNow;

  /// No description provided for @cpcDeliveryOn.
  ///
  /// In en, this message translates to:
  /// **'Delivery {when}'**
  String cpcDeliveryOn(Object when);

  /// No description provided for @cpcDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Congratulations, the purchase is complete'**
  String get cpcDoneTitle;

  /// No description provided for @cpcDoneWhen.
  ///
  /// In en, this message translates to:
  /// **'We hand over your car {when}'**
  String cpcDoneWhen(Object when);

  /// No description provided for @cpcTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get cpcTotalPaid;

  /// No description provided for @cpcDoneNote.
  ///
  /// In en, this message translates to:
  /// **'On delivery day, bring your national ID and we’ll walk you through your car’s features.'**
  String get cpcDoneNote;

  /// No description provided for @pfPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose a password of at least {count} characters.'**
  String pfPasswordIntro(int count);

  /// No description provided for @pfOldPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get pfOldPasswordLabel;

  /// No description provided for @pfOptional.
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get pfOptional;

  /// No description provided for @pfOldPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty if you only sign in with a verification code'**
  String get pfOldPasswordHelper;

  /// No description provided for @pfContactIntro.
  ///
  /// In en, this message translates to:
  /// **'Each field saves on its own. We use your mobile for verification codes and car alerts.'**
  String get pfContactIntro;

  /// No description provided for @pfMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get pfMobileLabel;

  /// No description provided for @pfSavePhone.
  ///
  /// In en, this message translates to:
  /// **'Save mobile'**
  String get pfSavePhone;

  /// No description provided for @pfSaveEmail.
  ///
  /// In en, this message translates to:
  /// **'Save email'**
  String get pfSaveEmail;

  /// No description provided for @catSedan.
  ///
  /// In en, this message translates to:
  /// **'Sedan'**
  String get catSedan;

  /// No description provided for @catSuv.
  ///
  /// In en, this message translates to:
  /// **'SUV'**
  String get catSuv;

  /// No description provided for @catCoupe.
  ///
  /// In en, this message translates to:
  /// **'Coupe'**
  String get catCoupe;

  /// No description provided for @catCommercial.
  ///
  /// In en, this message translates to:
  /// **'Commercial'**
  String get catCommercial;

  /// No description provided for @catPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get catPickup;

  /// No description provided for @catMpv.
  ///
  /// In en, this message translates to:
  /// **'MPV'**
  String get catMpv;

  /// No description provided for @catHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get catHybrid;

  /// No description provided for @modelsOnRequest.
  ///
  /// In en, this message translates to:
  /// **'On request'**
  String get modelsOnRequest;

  /// No description provided for @modelsInShowroom.
  ///
  /// In en, this message translates to:
  /// **'In the showroom · request a quote'**
  String get modelsInShowroom;

  /// No description provided for @cpcDeliveryNote.
  ///
  /// In en, this message translates to:
  /// **'Delivery takes about an hour. Bring your national ID.'**
  String get cpcDeliveryNote;

  /// No description provided for @cpcDeliveryConfirmAt.
  ///
  /// In en, this message translates to:
  /// **'Confirm delivery: {when}'**
  String cpcDeliveryConfirmAt(Object when);

  /// No description provided for @finAbsherCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill in from Absher'**
  String get finAbsherCardTitle;

  /// No description provided for @finAbsherIntro.
  ///
  /// In en, this message translates to:
  /// **'We fill in your name, ID number and mobile from Absher after verification.'**
  String get finAbsherIntro;

  /// No description provided for @finAbsherOtpSent.
  ///
  /// In en, this message translates to:
  /// **'Enter the verification code Absher sent to {phone}'**
  String finAbsherOtpSent(Object phone);

  /// No description provided for @finAbsherEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get finAbsherEdit;

  /// No description provided for @finAbsherBadOtp.
  ///
  /// In en, this message translates to:
  /// **'The verification code is wrong. Check it and try again.'**
  String get finAbsherBadOtp;

  /// No description provided for @protTintWindowsTitle.
  ///
  /// In en, this message translates to:
  /// **'Windows'**
  String get protTintWindowsTitle;

  /// No description provided for @protTintWindowsSub.
  ///
  /// In en, this message translates to:
  /// **'Choose what to tint'**
  String get protTintWindowsSub;

  /// No description provided for @authPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your account password.'**
  String get authPasswordSubtitle;

  /// No description provided for @authSigningInAs.
  ///
  /// In en, this message translates to:
  /// **'Signing in as'**
  String get authSigningInAs;

  /// No description provided for @authChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get authChange;

  /// No description provided for @forgotNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get forgotNewTitle;

  /// No description provided for @forgotNewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We verified your mobile. Choose a password of {count} or more characters.'**
  String forgotNewSubtitle(int count);

  /// No description provided for @forgotStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total} · {name}'**
  String forgotStepOf(int step, int total, String name);

  /// No description provided for @loginPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get loginPromptTitle;

  /// No description provided for @loginPromptBody.
  ///
  /// In en, this message translates to:
  /// **'This service needs an account, so you can follow your bookings and orders in one place.'**
  String get loginPromptBody;

  /// No description provided for @loginPromptSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get loginPromptSignUp;

  /// No description provided for @stWidgetOnIphone.
  ///
  /// In en, this message translates to:
  /// **'On iPhone'**
  String get stWidgetOnIphone;

  /// No description provided for @stWidgetOnAndroid.
  ///
  /// In en, this message translates to:
  /// **'On Android'**
  String get stWidgetOnAndroid;

  /// No description provided for @stGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get stGotIt;

  /// No description provided for @pfPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom · tap anywhere to close'**
  String get pfPhotoHint;

  /// No description provided for @pfPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Account photo'**
  String get pfPhotoLabel;

  /// No description provided for @modelTrimsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} trims'**
  String modelTrimsCount(Object count);

  /// No description provided for @modelPriceOnRequest.
  ///
  /// In en, this message translates to:
  /// **'Price on request'**
  String get modelPriceOnRequest;

  /// No description provided for @modelInShowroom.
  ///
  /// In en, this message translates to:
  /// **'Available in the showroom'**
  String get modelInShowroom;

  /// No description provided for @cmpPhoto.
  ///
  /// In en, this message translates to:
  /// **'Attached photo'**
  String get cmpPhoto;

  /// No description provided for @cmpPhotoOf.
  ///
  /// In en, this message translates to:
  /// **'Attached photo · {index} of {total}'**
  String cmpPhotoOf(int index, int total);

  /// No description provided for @cpcResumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete buying {car}'**
  String cpcResumeTitle(Object car);

  /// No description provided for @cpcResumeSub.
  ///
  /// In en, this message translates to:
  /// **'Deposit paid · next step: protection'**
  String get cpcResumeSub;

  /// No description provided for @pfGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Hassan Jameel'**
  String get pfGuestTitle;

  /// No description provided for @pfGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to follow your car in the workshop, keep your orders and coupons, and book faster.'**
  String get pfGuestBody;

  /// No description provided for @pfGuestBookService.
  ///
  /// In en, this message translates to:
  /// **'Book a service'**
  String get pfGuestBookService;

  /// No description provided for @pcPickupBranch.
  ///
  /// In en, this message translates to:
  /// **'Pickup branch'**
  String get pcPickupBranch;

  /// No description provided for @pcCouponRow.
  ///
  /// In en, this message translates to:
  /// **'Coupon'**
  String get pcCouponRow;

  /// No description provided for @pcCouponDiscount.
  ///
  /// In en, this message translates to:
  /// **'Coupon discount {code}'**
  String pcCouponDiscount(Object code);

  /// No description provided for @pcBranchPickupLine.
  ///
  /// In en, this message translates to:
  /// **'Branch pickup'**
  String get pcBranchPickupLine;

  /// No description provided for @pcEditContact.
  ///
  /// In en, this message translates to:
  /// **'Edit contact details'**
  String get pcEditContact;

  /// No description provided for @mbPickDayFirst.
  ///
  /// In en, this message translates to:
  /// **'Pick a day to see the free times.'**
  String get mbPickDayFirst;

  /// No description provided for @hmPendingItem.
  ///
  /// In en, this message translates to:
  /// **'An extra item awaits your approval'**
  String get hmPendingItem;

  /// No description provided for @hmReadyToday.
  ///
  /// In en, this message translates to:
  /// **'Ready today'**
  String get hmReadyToday;

  /// No description provided for @hmReadyOn.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get hmReadyOn;

  /// No description provided for @hmReviewItem.
  ///
  /// In en, this message translates to:
  /// **'Review the item'**
  String get hmReviewItem;

  /// No description provided for @cpnsActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active coupon} other{{count} active coupons}}'**
  String cpnsActiveCount(int count);

  /// No description provided for @protScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Installation appointment'**
  String get protScheduleTitle;

  /// No description provided for @protChangePackage.
  ///
  /// In en, this message translates to:
  /// **'Change package'**
  String get protChangePackage;

  /// No description provided for @protTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get protTimeTitle;

  /// No description provided for @protConfirmSchedule.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get protConfirmSchedule;

  /// No description provided for @protSpecThickness.
  ///
  /// In en, this message translates to:
  /// **'Film thickness'**
  String get protSpecThickness;

  /// No description provided for @protSpecInstall.
  ///
  /// In en, this message translates to:
  /// **'Install time'**
  String get protSpecInstall;

  /// No description provided for @csFullSpecs.
  ///
  /// In en, this message translates to:
  /// **'Full specifications'**
  String get csFullSpecs;

  /// No description provided for @csReserveCar.
  ///
  /// In en, this message translates to:
  /// **'Buy now'**
  String get csReserveCar;

  /// No description provided for @cmpBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Feedback or complaint'**
  String get cmpBoardTitle;

  /// No description provided for @cmpBoardSub.
  ///
  /// In en, this message translates to:
  /// **'Your feedback goes straight to the right team, and we reply.'**
  String get cmpBoardSub;

  /// No description provided for @cmpTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get cmpTypeLabel;

  /// No description provided for @cmpWhatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get cmpWhatHappened;

  /// No description provided for @cmpBodyHintShort.
  ///
  /// In en, this message translates to:
  /// **'Write the details here'**
  String get cmpBodyHintShort;

  /// No description provided for @cmpAttachBoard.
  ///
  /// In en, this message translates to:
  /// **'Attach a photo (optional)'**
  String get cmpAttachBoard;

  /// No description provided for @cmpSendBoard.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get cmpSendBoard;

  /// No description provided for @protWarrantyTwo.
  ///
  /// In en, this message translates to:
  /// **'2-year warranty'**
  String get protWarrantyTwo;

  /// No description provided for @protZoneShortBumper.
  ///
  /// In en, this message translates to:
  /// **'bumper'**
  String get protZoneShortBumper;

  /// No description provided for @protZoneShortHandles.
  ///
  /// In en, this message translates to:
  /// **'handles'**
  String get protZoneShortHandles;

  /// No description provided for @protZoneShortSides.
  ///
  /// In en, this message translates to:
  /// **'shoulders'**
  String get protZoneShortSides;

  /// No description provided for @protZoneAllGlass.
  ///
  /// In en, this message translates to:
  /// **'all glass'**
  String get protZoneAllGlass;

  /// No description provided for @authOtpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {time}'**
  String authOtpResendIn(String time);

  /// No description provided for @cmpPrevious.
  ///
  /// In en, this message translates to:
  /// **'Your earlier feedback'**
  String get cmpPrevious;

  /// No description provided for @pfNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get pfNameLabel;

  /// No description provided for @pfMobileShort.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get pfMobileShort;

  /// No description provided for @pfAbsherVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified via Absher'**
  String get pfAbsherVerified;

  /// No description provided for @pfAllDetails.
  ///
  /// In en, this message translates to:
  /// **'All details'**
  String get pfAllDetails;

  /// No description provided for @pfSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get pfSaveChanges;

  /// No description provided for @pfFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your first and last name'**
  String get pfFullNameRequired;

  /// No description provided for @wnVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String wnVersion(String version);

  /// No description provided for @wnItemLockScreenSub.
  ///
  /// In en, this message translates to:
  /// **'The current stage and ready time, without opening the app.'**
  String get wnItemLockScreenSub;

  /// No description provided for @wnItemFaceIdSub.
  ///
  /// In en, this message translates to:
  /// **'Turn it on once in Settings.'**
  String get wnItemFaceIdSub;

  /// No description provided for @wnItemApproveSub.
  ///
  /// In en, this message translates to:
  /// **'Every extra item reaches you with its price before the work.'**
  String get wnItemApproveSub;

  /// No description provided for @protYearsTwo.
  ///
  /// In en, this message translates to:
  /// **'2 years'**
  String get protYearsTwo;

  /// No description provided for @authPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Your car and all its services in one place'**
  String get authPanelTitle;

  /// No description provided for @authPanelBody.
  ///
  /// In en, this message translates to:
  /// **'Book service, follow your car in the workshop, and pay your bill from your phone.'**
  String get authPanelBody;

  /// No description provided for @hmNetSalary.
  ///
  /// In en, this message translates to:
  /// **'Net monthly salary'**
  String get hmNetSalary;

  /// No description provided for @hmMonthlyEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated monthly installment'**
  String get hmMonthlyEstimate;

  /// No description provided for @hmCalcDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Estimates only; the bank sets the final installment after approval.'**
  String get hmCalcDisclaimer;

  /// No description provided for @hmMonths.
  ///
  /// In en, this message translates to:
  /// **'{n} months'**
  String hmMonths(int n);

  /// No description provided for @pcSumLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get pcSumLabel;

  /// No description provided for @pcTermsAgree.
  ///
  /// In en, this message translates to:
  /// **'By paying you agree to the sale and return terms'**
  String get pcTermsAgree;

  /// No description provided for @pcSavedCoupon.
  ///
  /// In en, this message translates to:
  /// **'You saved {amount} with the coupon'**
  String pcSavedCoupon(String amount);

  /// No description provided for @cpcSignInSteps.
  ///
  /// In en, this message translates to:
  /// **'After signing in you finish 4 steps'**
  String get cpcSignInSteps;

  /// No description provided for @mbLastServiceAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Last service this month} =1{Last service a month ago} other{Last service {n} months ago}}'**
  String mbLastServiceAgo(int n);

  /// No description provided for @hmSalesCallback.
  ///
  /// In en, this message translates to:
  /// **'A sales advisor will contact you to confirm availability and the final price.'**
  String get hmSalesCallback;

  /// No description provided for @partsWarranty.
  ///
  /// In en, this message translates to:
  /// **'Warranty'**
  String get partsWarranty;

  /// No description provided for @partsWarrantyDealer.
  ///
  /// In en, this message translates to:
  /// **'Dealer warranty'**
  String get partsWarrantyDealer;

  /// No description provided for @mbServiceType.
  ///
  /// In en, this message translates to:
  /// **'Service type'**
  String get mbServiceType;

  /// No description provided for @mbConfirmWide.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get mbConfirmWide;

  /// No description provided for @hmSwitchCar.
  ///
  /// In en, this message translates to:
  /// **'Switch car'**
  String get hmSwitchCar;

  /// No description provided for @mbDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get mbDueNow;

  /// No description provided for @mbSubRepair.
  ///
  /// In en, this message translates to:
  /// **'Describe the issue; the technician quotes before starting'**
  String get mbSubRepair;

  /// No description provided for @mbSubInspect.
  ///
  /// In en, this message translates to:
  /// **'A technician finds the cause before any repair'**
  String get mbSubInspect;

  /// No description provided for @mbSubBody.
  ///
  /// In en, this message translates to:
  /// **'Attach photos of the damage for a closer estimate'**
  String get mbSubBody;

  /// No description provided for @mbIncludes.
  ///
  /// In en, this message translates to:
  /// **'{name} includes: {items}'**
  String mbIncludes(String name, String items);

  /// No description provided for @hmBookOther.
  ///
  /// In en, this message translates to:
  /// **'Another time'**
  String get hmBookOther;

  /// No description provided for @hmForCar.
  ///
  /// In en, this message translates to:
  /// **'For {car}'**
  String hmForCar(String car);

  /// No description provided for @storeSubWide.
  ///
  /// In en, this message translates to:
  /// **'Cars, parts, protection, service and finance'**
  String get storeSubWide;

  /// No description provided for @storeSearchHintWide.
  ///
  /// In en, this message translates to:
  /// **'Search for a car, part or package'**
  String get storeSearchHintWide;

  /// No description provided for @calOfferFromTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Offer bookings start tomorrow.'**
  String get calOfferFromTomorrow;

  /// No description provided for @protSavingBundles.
  ///
  /// In en, this message translates to:
  /// **'Saving bundles'**
  String get protSavingBundles;

  /// No description provided for @protSingleServices.
  ///
  /// In en, this message translates to:
  /// **'Single services'**
  String get protSingleServices;

  /// No description provided for @protAddons.
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get protAddons;

  /// No description provided for @stLockShort.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get stLockShort;

  /// No description provided for @stLockNotHere.
  ///
  /// In en, this message translates to:
  /// **'Not available on this phone'**
  String get stLockNotHere;

  /// No description provided for @mbAfterInspection.
  ///
  /// In en, this message translates to:
  /// **'After inspection'**
  String get mbAfterInspection;

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your home'**
  String get homeLoading;

  /// No description provided for @homeNoCarTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your car to start'**
  String get homeNoCarTitle;

  /// No description provided for @homeNoCarBody.
  ///
  /// In en, this message translates to:
  /// **'With the VIN or a photo of the registration. Then we remind you of service and show the parts and offers that fit your car.'**
  String get homeNoCarBody;

  /// No description provided for @cpcDonePlace.
  ///
  /// In en, this message translates to:
  /// **'Delivery location'**
  String get cpcDonePlace;

  /// No description provided for @trlNowIn.
  ///
  /// In en, this message translates to:
  /// **'{car} is now in'**
  String trlNowIn(String car);

  /// No description provided for @trlLiveStage.
  ///
  /// In en, this message translates to:
  /// **'Live · stage {n} of {total}'**
  String trlLiveStage(int n, int total);

  /// No description provided for @trlToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get trlToday;

  /// No description provided for @trlWorkOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Work order {no}'**
  String trlWorkOrderNo(String no);

  /// No description provided for @trlStageReceivedShort.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get trlStageReceivedShort;

  /// No description provided for @trlStageReadyShort.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get trlStageReadyShort;

  /// No description provided for @trlStageDeliveredShort.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get trlStageDeliveredShort;

  /// No description provided for @trlCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get trlCall;

  /// No description provided for @trlMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get trlMessage;

  /// No description provided for @trlDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get trlDueNow;

  /// No description provided for @trlTotalVat.
  ///
  /// In en, this message translates to:
  /// **'Total incl. VAT'**
  String get trlTotalVat;

  /// No description provided for @trlPayNoWait.
  ///
  /// In en, this message translates to:
  /// **'Pay now and pick up without waiting'**
  String get trlPayNoWait;

  /// No description provided for @trlWithItemAfter.
  ///
  /// In en, this message translates to:
  /// **'With the {item} after you approve: {amount}'**
  String trlWithItemAfter(String item, String amount);

  /// No description provided for @trlPayApple.
  ///
  /// In en, this message translates to:
  /// **'Pay with Apple Pay'**
  String get trlPayApple;

  /// No description provided for @wsdAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting your approval'**
  String get wsdAwaitingApproval;

  /// No description provided for @wsdReviewApprove.
  ///
  /// In en, this message translates to:
  /// **'Review & approve'**
  String get wsdReviewApprove;

  /// No description provided for @wsdRejectShort.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get wsdRejectShort;

  /// No description provided for @wsdApproveShort.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get wsdApproveShort;

  /// No description provided for @wsdLineInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get wsdLineInProgress;

  /// No description provided for @wsdPendingCount.
  ///
  /// In en, this message translates to:
  /// **'{n} awaiting your approval'**
  String wsdPendingCount(int n);

  /// No description provided for @foldCarNowIn.
  ///
  /// In en, this message translates to:
  /// **'Your car is now at'**
  String get foldCarNowIn;

  /// No description provided for @modelOffersFor.
  ///
  /// In en, this message translates to:
  /// **'Offers on the {name}'**
  String modelOffersFor(String name);

  /// No description provided for @modelOffersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 offer} other{{count} offers}}'**
  String modelOffersCount(int count);

  /// No description provided for @partsFitsOn.
  ///
  /// In en, this message translates to:
  /// **'Fits {car}'**
  String partsFitsOn(String car);

  /// No description provided for @specsCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get specsCompare;

  /// No description provided for @mbAddExtras.
  ///
  /// In en, this message translates to:
  /// **'Add odometer reading or a note'**
  String get mbAddExtras;

  /// No description provided for @fwStepPersonalFull.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get fwStepPersonalFull;

  /// No description provided for @fwStepSend.
  ///
  /// In en, this message translates to:
  /// **'Send and follow up'**
  String get fwStepSend;

  /// No description provided for @fwPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'We send your details only to the chosen bank to review your request.'**
  String get fwPrivacyNote;

  /// No description provided for @homeHello.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeHello;

  /// No description provided for @homeHelloName.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}'**
  String homeHelloName(String name);

  /// No description provided for @homeNoCarYet.
  ///
  /// In en, this message translates to:
  /// **'No car added yet'**
  String get homeNoCarYet;

  /// No description provided for @homeNoCarCars.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get homeNoCarCars;

  /// No description provided for @homeNoCarParts.
  ///
  /// In en, this message translates to:
  /// **'Spare parts'**
  String get homeNoCarParts;

  /// No description provided for @hmEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Add it if you like'**
  String get hmEmailHint;

  /// No description provided for @hmAddLaterHint.
  ///
  /// In en, this message translates to:
  /// **'Add it later'**
  String get hmAddLaterHint;

  /// No description provided for @hmNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. I prefer pick-up before noon'**
  String get hmNoteHint;

  /// No description provided for @hmRequestNo.
  ///
  /// In en, this message translates to:
  /// **'Request number'**
  String get hmRequestNo;

  /// No description provided for @fwMonthlyObligations.
  ///
  /// In en, this message translates to:
  /// **'Monthly obligations'**
  String get fwMonthlyObligations;

  /// No description provided for @shareCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get shareCopied;

  /// No description provided for @modelShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get modelShare;

  /// No description provided for @hmOfferLine.
  ///
  /// In en, this message translates to:
  /// **'Offer: {offer}'**
  String hmOfferLine(String offer);

  /// No description provided for @csVatOr.
  ///
  /// In en, this message translates to:
  /// **'VAT incl. · or'**
  String get csVatOr;

  /// No description provided for @csPerMonthEst.
  ///
  /// In en, this message translates to:
  /// **'/mo (estimate)'**
  String get csPerMonthEst;

  /// No description provided for @csTrim.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get csTrim;

  /// No description provided for @cpcRailDeposit.
  ///
  /// In en, this message translates to:
  /// **'Reservation & deposit'**
  String get cpcRailDeposit;

  /// No description provided for @cpcRailProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get cpcRailProtection;

  /// No description provided for @cpcRailPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get cpcRailPayment;

  /// No description provided for @cpcRailReceive.
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get cpcRailReceive;

  /// No description provided for @cpcAmounts.
  ///
  /// In en, this message translates to:
  /// **'Amounts'**
  String get cpcAmounts;

  /// No description provided for @cpcLineProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get cpcLineProtection;

  /// No description provided for @cpcLineTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cpcLineTotal;

  /// No description provided for @cpcOrderRef.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String cpcOrderRef(String id);

  /// No description provided for @cpcViewPdf.
  ///
  /// In en, this message translates to:
  /// **'View PDF'**
  String get cpcViewPdf;

  /// No description provided for @cpcSignSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent the code to your Absher-registered mobile'**
  String get cpcSignSentTo;

  /// No description provided for @cpcReadyFrom.
  ///
  /// In en, this message translates to:
  /// **'Your car is ready for delivery from {date}'**
  String cpcReadyFrom(String date);

  /// No description provided for @cpcResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {time}'**
  String cpcResendIn(String time);

  /// No description provided for @cpcSignFootnote.
  ///
  /// In en, this message translates to:
  /// **'By signing you accept the contract terms. Next: the delivery appointment.'**
  String get cpcSignFootnote;

  /// No description provided for @cpcSignFootnoteNext.
  ///
  /// In en, this message translates to:
  /// **'Next: the delivery appointment.'**
  String get cpcSignFootnoteNext;

  /// No description provided for @pfCouponsActive.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String pfCouponsActive(int count);

  /// No description provided for @storePartsForCar.
  ///
  /// In en, this message translates to:
  /// **'Parts for your car'**
  String get storePartsForCar;

  /// No description provided for @storePartsFitsCar.
  ///
  /// In en, this message translates to:
  /// **'Fits your {car}'**
  String storePartsFitsCar(String car);

  /// No description provided for @storeOnlineCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 car available online} other{{count} cars available online}}'**
  String storeOnlineCount(int count);

  /// No description provided for @homeOfferForCar.
  ///
  /// In en, this message translates to:
  /// **'Offer for your car'**
  String get homeOfferForCar;

  /// No description provided for @pcPayHeading.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get pcPayHeading;

  /// No description provided for @pcAllCoupons.
  ///
  /// In en, this message translates to:
  /// **'All coupons'**
  String get pcAllCoupons;

  /// No description provided for @pcCouponApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get pcCouponApplied;

  /// No description provided for @pcCouponLocked.
  ///
  /// In en, this message translates to:
  /// **'Not active yet'**
  String get pcCouponLocked;

  /// No description provided for @pcCouponAddToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Add parts worth {amount} to activate it'**
  String pcCouponAddToUnlock(String amount);

  /// No description provided for @pcCouponEnds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Ends today} =1{1 day left} other{{count} days left}}'**
  String pcCouponEnds(int count);

  /// No description provided for @offTypeCarsChip.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get offTypeCarsChip;

  /// No description provided for @offTypeCarsSection.
  ///
  /// In en, this message translates to:
  /// **'Car offers'**
  String get offTypeCarsSection;

  /// No description provided for @offTypeCarsLabel.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get offTypeCarsLabel;

  /// No description provided for @offTypeMaintChip.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get offTypeMaintChip;

  /// No description provided for @offTypeMaintSection.
  ///
  /// In en, this message translates to:
  /// **'Maintenance offers'**
  String get offTypeMaintSection;

  /// No description provided for @offTypeMaintLabel.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get offTypeMaintLabel;

  /// No description provided for @offTypePartsChip.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get offTypePartsChip;

  /// No description provided for @offTypePartsSection.
  ///
  /// In en, this message translates to:
  /// **'Parts offers'**
  String get offTypePartsSection;

  /// No description provided for @offTypePartsLabel.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get offTypePartsLabel;

  /// No description provided for @storeSearchModel.
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get storeSearchModel;

  /// No description provided for @pcForCar.
  ///
  /// In en, this message translates to:
  /// **'For {car}'**
  String pcForCar(String car);

  /// No description provided for @cartPartsForCar.
  ///
  /// In en, this message translates to:
  /// **'Parts for your {car}'**
  String cartPartsForCar(String car);

  /// No description provided for @pdTitle.
  ///
  /// In en, this message translates to:
  /// **'Your order is confirmed'**
  String get pdTitle;

  /// No description provided for @pdPaidVia.
  ///
  /// In en, this message translates to:
  /// **'You paid {amount} via {method}.'**
  String pdPaidVia(String amount, String method);

  /// No description provided for @pdPaidViaEmail.
  ///
  /// In en, this message translates to:
  /// **'You paid {amount} via {method}, and we emailed you the invoice.'**
  String pdPaidViaEmail(String amount, String method);

  /// No description provided for @pdPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pdPickup;

  /// No description provided for @pdReadyAt.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get pdReadyAt;

  /// No description provided for @pdNotify.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you when your order is ready.'**
  String get pdNotify;

  /// No description provided for @pdTrack.
  ///
  /// In en, this message translates to:
  /// **'Track order'**
  String get pdTrack;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get offlineBanner;

  /// No description provided for @offlineRetryShort.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get offlineRetryShort;

  /// No description provided for @offlineUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Last updated {when}'**
  String offlineUpdatedAt(String when);

  /// No description provided for @linkNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this page'**
  String get linkNotFoundTitle;

  /// No description provided for @linkNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'The link may have changed, or what it points to is no longer available.'**
  String get linkNotFoundBody;

  /// No description provided for @linkNotFoundHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get linkNotFoundHome;

  /// No description provided for @linkItemGone.
  ///
  /// In en, this message translates to:
  /// **'This is no longer available in the app'**
  String get linkItemGone;

  /// No description provided for @draftResumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue where you left off'**
  String get draftResumeTitle;

  /// No description provided for @draftResumeBody.
  ///
  /// In en, this message translates to:
  /// **'We saved what you entered in this request on your phone.'**
  String get draftResumeBody;

  /// No description provided for @draftResume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get draftResume;

  /// No description provided for @draftDiscard.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get draftDiscard;

  /// No description provided for @offlineStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the store'**
  String get offlineStoreTitle;

  /// No description provided for @offlineHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load home'**
  String get offlineHomeTitle;

  /// No description provided for @offlineBody.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again. Your cart and favourites are saved on your device.'**
  String get offlineBody;

  /// No description provided for @ordGuestWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What you can track here'**
  String get ordGuestWhatTitle;

  /// No description provided for @ordGuestMaint.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get ordGuestMaint;

  /// No description provided for @ordGuestMaintSub.
  ///
  /// In en, this message translates to:
  /// **'Your car\'s workshop stages, extra items and the invoice'**
  String get ordGuestMaintSub;

  /// No description provided for @ordGuestBuy.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get ordGuestBuy;

  /// No description provided for @ordGuestBuySub.
  ///
  /// In en, this message translates to:
  /// **'The deposit and the steps to complete your car purchase'**
  String get ordGuestBuySub;

  /// No description provided for @ordGuestFin.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get ordGuestFin;

  /// No description provided for @ordGuestFinSub.
  ///
  /// In en, this message translates to:
  /// **'Your request\'s status with the bank until it replies'**
  String get ordGuestFinSub;

  /// No description provided for @ordGuestParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get ordGuestParts;

  /// No description provided for @ordGuestPartsSub.
  ///
  /// In en, this message translates to:
  /// **'Spare-part orders and the pickup date'**
  String get ordGuestPartsSub;

  /// No description provided for @mbHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Have an account?'**
  String get mbHaveAccount;

  /// No description provided for @mbHaveAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to pick from your saved cars and follow the service directly.'**
  String get mbHaveAccountBody;

  /// No description provided for @mbEnterCar.
  ///
  /// In en, this message translates to:
  /// **'Enter your car details'**
  String get mbEnterCar;

  /// No description provided for @mbMeterHint.
  ///
  /// In en, this message translates to:
  /// **'We suggest the service that\'s due based on the model and odometer.'**
  String get mbMeterHint;

  /// No description provided for @pcMyCoupons.
  ///
  /// In en, this message translates to:
  /// **'All my coupons'**
  String get pcMyCoupons;

  /// No description provided for @pcCouponOff.
  ///
  /// In en, this message translates to:
  /// **'{code} discount'**
  String pcCouponOff(String code);

  /// No description provided for @pcSavedWith.
  ///
  /// In en, this message translates to:
  /// **'You saved {amount} with {code}'**
  String pcSavedWith(String amount, String code);

  /// No description provided for @pcFitsCar.
  ///
  /// In en, this message translates to:
  /// **'Fits {car}'**
  String pcFitsCar(String car);

  /// No description provided for @jcFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get jcFree;

  /// No description provided for @storeProtCatPackages.
  ///
  /// In en, this message translates to:
  /// **'Protection packages'**
  String get storeProtCatPackages;

  /// No description provided for @storeProtCatPackagesSub.
  ///
  /// In en, this message translates to:
  /// **'Nano-ceramic for the body'**
  String get storeProtCatPackagesSub;

  /// No description provided for @storeProtCatTintSub.
  ///
  /// In en, this message translates to:
  /// **'Cuts heat by up to 60%'**
  String get storeProtCatTintSub;

  /// No description provided for @storeProtCatPpf.
  ///
  /// In en, this message translates to:
  /// **'PPF protection'**
  String get storeProtCatPpf;

  /// No description provided for @storeProtCatPpfSub.
  ///
  /// In en, this message translates to:
  /// **'Front end and mirrors'**
  String get storeProtCatPpfSub;

  /// No description provided for @storeProtCatTint.
  ///
  /// In en, this message translates to:
  /// **'Tint'**
  String get storeProtCatTint;

  /// No description provided for @storeProtVatIncluded.
  ///
  /// In en, this message translates to:
  /// **'VAT included'**
  String get storeProtVatIncluded;

  /// No description provided for @storeProtViewAllSub.
  ///
  /// In en, this message translates to:
  /// **'All packages and add-ons'**
  String get storeProtViewAllSub;

  /// No description provided for @protCarSheetNote.
  ///
  /// In en, this message translates to:
  /// **'We show the packages and prices for the car you pick.'**
  String get protCarSheetNote;

  /// No description provided for @protPickCarFirst.
  ///
  /// In en, this message translates to:
  /// **'Pick the car first'**
  String get protPickCarFirst;

  /// No description provided for @pdGenuine.
  ///
  /// In en, this message translates to:
  /// **'Genuine part'**
  String get pdGenuine;

  /// No description provided for @pdVinVerified.
  ///
  /// In en, this message translates to:
  /// **'Checked against your registered car\'s VIN'**
  String get pdVinVerified;

  /// No description provided for @pdInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'Fit it at your service visit'**
  String get pdInstallTitle;

  /// No description provided for @pdInstallSub.
  ///
  /// In en, this message translates to:
  /// **'The technician fits it at your next visit'**
  String get pdInstallSub;

  /// No description provided for @pdInstallIncluded.
  ///
  /// In en, this message translates to:
  /// **'Price includes fitting'**
  String get pdInstallIncluded;

  /// No description provided for @pdOfferCaption.
  ///
  /// In en, this message translates to:
  /// **'Offer on this part'**
  String get pdOfferCaption;

  /// No description provided for @pdOfferFreeInstall.
  ///
  /// In en, this message translates to:
  /// **'Free fitting with the offer'**
  String get pdOfferFreeInstall;

  /// No description provided for @pdOfferDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Ends today} =1{1 day left} other{{n} days left}}'**
  String pdOfferDaysLeft(int n);

  /// No description provided for @pcInstallLine.
  ///
  /// In en, this message translates to:
  /// **'+ Fitting at your service visit'**
  String get pcInstallLine;

  /// No description provided for @pdReadyFrom.
  ///
  /// In en, this message translates to:
  /// **'{day}, from {time}'**
  String pdReadyFrom(String day, String time);

  /// No description provided for @buyDoneInvoiceNotReady.
  ///
  /// In en, this message translates to:
  /// **'The invoice isn\'t ready yet. We\'ll email it as soon as it\'s issued.'**
  String get buyDoneInvoiceNotReady;

  /// No description provided for @pmBrandMada.
  ///
  /// In en, this message translates to:
  /// **'mada'**
  String get pmBrandMada;

  /// No description provided for @pmBrandVisa.
  ///
  /// In en, this message translates to:
  /// **'Visa'**
  String get pmBrandVisa;

  /// No description provided for @pmBrandMaster.
  ///
  /// In en, this message translates to:
  /// **'Mastercard'**
  String get pmBrandMaster;

  /// No description provided for @pmSavedCard.
  ///
  /// In en, this message translates to:
  /// **'Saved: {brand} '**
  String pmSavedCard(String brand);

  /// No description provided for @partsSortPopular.
  ///
  /// In en, this message translates to:
  /// **'Most ordered'**
  String get partsSortPopular;

  /// No description provided for @cmpTlWith.
  ///
  /// In en, this message translates to:
  /// **'With the {role}'**
  String cmpTlWith(String role);

  /// No description provided for @cmpBranchManager.
  ///
  /// In en, this message translates to:
  /// **'branch manager'**
  String get cmpBranchManager;

  /// No description provided for @cmpExpectedBy.
  ///
  /// In en, this message translates to:
  /// **'Expected by {when}'**
  String cmpExpectedBy(String when);

  /// No description provided for @cmpExpectedWithin.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Expected within 1 business day} other{Expected within {n} business days}}'**
  String cmpExpectedWithin(int n);

  /// No description provided for @partsKitDue.
  ///
  /// In en, this message translates to:
  /// **'Due for the {km} km service'**
  String partsKitDue(String km);

  /// No description provided for @partsKitTitle.
  ///
  /// In en, this message translates to:
  /// **'Genuine service kit'**
  String get partsKitTitle;

  /// No description provided for @partsKitAdded.
  ///
  /// In en, this message translates to:
  /// **'Kit added to your cart'**
  String get partsKitAdded;

  /// No description provided for @partsKitInCart.
  ///
  /// In en, this message translates to:
  /// **'In cart'**
  String get partsKitInCart;

  /// No description provided for @partsKitA11y.
  ///
  /// In en, this message translates to:
  /// **'{title}, {price} SAR instead of {before}'**
  String partsKitA11y(String title, String price, String before);

  /// No description provided for @partsCarOfferCaption.
  ///
  /// In en, this message translates to:
  /// **'Offer on your car\'s parts'**
  String get partsCarOfferCaption;

  /// No description provided for @partsCarOfferFits.
  ///
  /// In en, this message translates to:
  /// **'Covers {car}'**
  String partsCarOfferFits(String car);

  /// No description provided for @partsCarOfferFreeInstall.
  ///
  /// In en, this message translates to:
  /// **'Free fitting'**
  String get partsCarOfferFreeInstall;

  /// No description provided for @ofkPieces.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 part} other{{n} parts}}'**
  String ofkPieces(int n);

  /// No description provided for @ofkInKit.
  ///
  /// In en, this message translates to:
  /// **'in the kit'**
  String get ofkInKit;

  /// No description provided for @ofkPickupHours.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 hour} other{{n} hours}}'**
  String ofkPickupHours(int n);

  /// No description provided for @ofkForPickup.
  ///
  /// In en, this message translates to:
  /// **'to pickup'**
  String get ofkForPickup;

  /// No description provided for @ofkInsteadOf.
  ///
  /// In en, this message translates to:
  /// **'instead of '**
  String get ofkInsteadOf;

  /// No description provided for @ofkCouponCode.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get ofkCouponCode;

  /// No description provided for @ofkAutoApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied automatically in the cart'**
  String get ofkAutoApplied;

  /// No description provided for @ofkBranches.
  ///
  /// In en, this message translates to:
  /// **'Participating branches'**
  String get ofkBranches;

  /// No description provided for @ofkAfterDiscount.
  ///
  /// In en, this message translates to:
  /// **'After discount'**
  String get ofkAfterDiscount;

  /// No description provided for @ofkShopKit.
  ///
  /// In en, this message translates to:
  /// **'Shop the kit'**
  String get ofkShopKit;

  /// No description provided for @ofkCaption.
  ///
  /// In en, this message translates to:
  /// **'{type} · {days}'**
  String ofkCaption(String type, String days);

  /// No description provided for @ofDiscountWord.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get ofDiscountWord;

  /// No description provided for @mbGuestDueTitle.
  ///
  /// In en, this message translates to:
  /// **'Your car\'s due service'**
  String get mbGuestDueTitle;

  /// No description provided for @gcInWorkshop.
  ///
  /// In en, this message translates to:
  /// **'In the workshop now'**
  String get gcInWorkshop;

  /// No description provided for @gcReadyAt.
  ///
  /// In en, this message translates to:
  /// **'Ready {time}'**
  String gcReadyAt(String time);

  /// No description provided for @gcServiceIn.
  ///
  /// In en, this message translates to:
  /// **'{km} km service in {left} km'**
  String gcServiceIn(String km, String left);

  /// No description provided for @gcServiceOverdue.
  ///
  /// In en, this message translates to:
  /// **'{km} km service, {over} km overdue'**
  String gcServiceOverdue(String km, String over);

  /// No description provided for @hmCarReadyToday.
  ///
  /// In en, this message translates to:
  /// **'your car is ready today at {time}'**
  String hmCarReadyToday(String time);

  /// No description provided for @hmCarReadyOn.
  ///
  /// In en, this message translates to:
  /// **'your car is ready {day} at {time}'**
  String hmCarReadyOn(String day, String time);

  /// No description provided for @jcReadyAtHour.
  ///
  /// In en, this message translates to:
  /// **'Ready at {time}'**
  String jcReadyAtHour(String time);

  /// No description provided for @dashLastInvoice.
  ///
  /// In en, this message translates to:
  /// **'Last invoice · {title}'**
  String dashLastInvoice(String title);

  /// No description provided for @dashLastInvoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Last invoice'**
  String get dashLastInvoiceTitle;

  /// No description provided for @pfNewsToday.
  ///
  /// In en, this message translates to:
  /// **'New today'**
  String get pfNewsToday;

  /// No description provided for @pcPickupTodayAfter.
  ///
  /// In en, this message translates to:
  /// **'Today after {time}'**
  String pcPickupTodayAfter(String time);

  /// No description provided for @pcPickupTomorrowAfter.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow after {time}'**
  String pcPickupTomorrowAfter(String time);

  /// No description provided for @pcPickupFromReady.
  ///
  /// In en, this message translates to:
  /// **'Pickup at {branch} · ready {when}'**
  String pcPickupFromReady(String branch, String when);

  /// No description provided for @partsOnOrder.
  ///
  /// In en, this message translates to:
  /// **'On order'**
  String get partsOnOrder;

  /// No description provided for @partsPickupToday.
  ///
  /// In en, this message translates to:
  /// **'pickup today'**
  String get partsPickupToday;

  /// No description provided for @partsWithinDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{within 1 day} other{within {n} days}}'**
  String partsWithinDays(int n);

  /// No description provided for @homeTileKit.
  ///
  /// In en, this message translates to:
  /// **'{km} km kit'**
  String homeTileKit(String km);

  /// No description provided for @homeTileInstead.
  ///
  /// In en, this message translates to:
  /// **'instead of'**
  String get homeTileInstead;

  /// No description provided for @mbDoneNote.
  ///
  /// In en, this message translates to:
  /// **'We\'ll remind you a day before. On the day of your visit, follow your car in the app and on the lock screen.'**
  String get mbDoneNote;

  /// No description provided for @partsInStockOnlyPhone.
  ///
  /// In en, this message translates to:
  /// **'In stock only'**
  String get partsInStockOnlyPhone;

  /// No description provided for @offTypeFinanceChip.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get offTypeFinanceChip;

  /// No description provided for @offTypeFinanceSection.
  ///
  /// In en, this message translates to:
  /// **'Finance offers'**
  String get offTypeFinanceSection;

  /// No description provided for @offTypeFinanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get offTypeFinanceLabel;

  /// No description provided for @offTypeProtectionChip.
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get offTypeProtectionChip;

  /// No description provided for @offTypeProtectionSection.
  ///
  /// In en, this message translates to:
  /// **'Protection offers'**
  String get offTypeProtectionSection;

  /// No description provided for @offTypeProtectionPartsSection.
  ///
  /// In en, this message translates to:
  /// **'Protection & parts'**
  String get offTypeProtectionPartsSection;

  /// No description provided for @offFinanceAnnualRate.
  ///
  /// In en, this message translates to:
  /// **'annual rate'**
  String get offFinanceAnnualRate;

  /// No description provided for @offFinanceMaxMonths.
  ///
  /// In en, this message translates to:
  /// **'months max'**
  String get offFinanceMaxMonths;

  /// No description provided for @offFinanceDownFrom.
  ///
  /// In en, this message translates to:
  /// **'Down payment from {pct}'**
  String offFinanceDownFrom(String pct);

  /// No description provided for @offFinanceMonthlyFrom.
  ///
  /// In en, this message translates to:
  /// **'Monthly from'**
  String get offFinanceMonthlyFrom;

  /// No description provided for @offFinanceCarMonthlyFrom.
  ///
  /// In en, this message translates to:
  /// **'{car} monthly from'**
  String offFinanceCarMonthlyFrom(String car);

  /// No description provided for @jcRateVisit.
  ///
  /// In en, this message translates to:
  /// **'Rate your visit'**
  String get jcRateVisit;

  /// No description provided for @jcBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get jcBackHome;

  /// No description provided for @jcPickupFrom.
  ///
  /// In en, this message translates to:
  /// **'Pick up your car from {branch}'**
  String jcPickupFrom(String branch);

  /// No description provided for @dashWarrantyUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {year}'**
  String dashWarrantyUntil(String year);

  /// No description provided for @dashWarranty.
  ///
  /// In en, this message translates to:
  /// **'Warranty'**
  String get dashWarranty;

  /// No description provided for @hmWarrantyEndsSoon.
  ///
  /// In en, this message translates to:
  /// **'Warranty ends {date} · book a check before it ends'**
  String hmWarrantyEndsSoon(String date);

  /// No description provided for @mbNextService.
  ///
  /// In en, this message translates to:
  /// **'Next: choose the service'**
  String get mbNextService;

  /// No description provided for @partsGuestSignInHintKit.
  ///
  /// In en, this message translates to:
  /// **'and we\'ll show the maintenance kit that\'s due'**
  String get partsGuestSignInHintKit;

  /// No description provided for @foldDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get foldDirections;

  /// No description provided for @foldPrepay.
  ///
  /// In en, this message translates to:
  /// **'Pay ahead'**
  String get foldPrepay;

  /// No description provided for @foldReplyIn.
  ///
  /// In en, this message translates to:
  /// **'Replies within {n} min'**
  String foldReplyIn(int n);

  /// No description provided for @dashActiveCoupon.
  ///
  /// In en, this message translates to:
  /// **'Active coupon'**
  String get dashActiveCoupon;

  /// No description provided for @dashCouponEndsAfter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Ends today} =1{Ends in 1 day} other{Ends in {count} days}}'**
  String dashCouponEndsAfter(int count);

  /// No description provided for @dashInWorkshopShort.
  ///
  /// In en, this message translates to:
  /// **'In the workshop'**
  String get dashInWorkshopShort;

  /// No description provided for @storeOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Store offers'**
  String get storeOffersTitle;

  /// No description provided for @storeOffersSub.
  ///
  /// In en, this message translates to:
  /// **'Limited-time car and service offers'**
  String get storeOffersSub;

  /// No description provided for @hmServiceHistory.
  ///
  /// In en, this message translates to:
  /// **'Service history'**
  String get hmServiceHistory;

  /// No description provided for @hmServiceHistorySub.
  ///
  /// In en, this message translates to:
  /// **'Your past visits and invoices'**
  String get hmServiceHistorySub;

  /// No description provided for @hmServiceHistoryKm.
  ///
  /// In en, this message translates to:
  /// **'at {km} km'**
  String hmServiceHistoryKm(String km);

  /// No description provided for @schedMonths.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{1 month} other{{months} months}}'**
  String schedMonths(int months);

  /// No description provided for @schedWhicheverFirst.
  ///
  /// In en, this message translates to:
  /// **'At {km} km or {months}, whichever comes first'**
  String schedWhicheverFirst(String km, String months);

  /// No description provided for @schedPassed.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get schedPassed;

  /// No description provided for @schedReplacements.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get schedReplacements;

  /// No description provided for @schedInspections.
  ///
  /// In en, this message translates to:
  /// **'Inspect'**
  String get schedInspections;

  /// No description provided for @schedOtherItems.
  ///
  /// In en, this message translates to:
  /// **'Other items'**
  String get schedOtherItems;

  /// No description provided for @schedBookInterval.
  ///
  /// In en, this message translates to:
  /// **'Book the {km} km package'**
  String schedBookInterval(String km);

  /// No description provided for @schedAddReading.
  ///
  /// In en, this message translates to:
  /// **'Add your odometer reading to find your next service'**
  String get schedAddReading;

  /// No description provided for @schedAddReadingCta.
  ///
  /// In en, this message translates to:
  /// **'Add reading'**
  String get schedAddReadingCta;

  /// No description provided for @schedGeneric.
  ///
  /// In en, this message translates to:
  /// **'General {brand} schedule'**
  String schedGeneric(String brand);

  /// No description provided for @schedIntervals.
  ///
  /// In en, this message translates to:
  /// **'Service intervals'**
  String get schedIntervals;

  /// No description provided for @cpSearch.
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get cpSearch;

  /// No description provided for @cpCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current models'**
  String get cpCurrent;

  /// No description provided for @cpOld.
  ///
  /// In en, this message translates to:
  /// **'Previous models'**
  String get cpOld;

  /// No description provided for @cpNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No model matches your search'**
  String get cpNoMatch;

  /// No description provided for @cpSedan.
  ///
  /// In en, this message translates to:
  /// **'Sedans'**
  String get cpSedan;

  /// No description provided for @cpSuv.
  ///
  /// In en, this message translates to:
  /// **'SUVs'**
  String get cpSuv;

  /// No description provided for @cpCoupe.
  ///
  /// In en, this message translates to:
  /// **'Sports & coupes'**
  String get cpCoupe;

  /// No description provided for @cpMpv.
  ///
  /// In en, this message translates to:
  /// **'Family (MPV)'**
  String get cpMpv;

  /// No description provided for @cpCommercial.
  ///
  /// In en, this message translates to:
  /// **'Commercial & pickups'**
  String get cpCommercial;

  /// No description provided for @cpOther.
  ///
  /// In en, this message translates to:
  /// **'Other models'**
  String get cpOther;

  /// No description provided for @svcPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance schedule'**
  String get svcPlanTitle;

  /// No description provided for @svcPlanOpenA11y.
  ///
  /// In en, this message translates to:
  /// **'Opens the maintenance schedule'**
  String get svcPlanOpenA11y;

  /// No description provided for @svcPlanLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the maintenance schedule.'**
  String get svcPlanLoadFailed;

  /// No description provided for @svcPlanBook.
  ///
  /// In en, this message translates to:
  /// **'Book the {km} km service'**
  String svcPlanBook(String km);

  /// No description provided for @svcPlanDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get svcPlanDueNow;

  /// No description provided for @svcPlanNeedsReading.
  ///
  /// In en, this message translates to:
  /// **'Add your odometer reading to see how far you are from it.'**
  String get svcPlanNeedsReading;

  /// No description provided for @svcPlanPastPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve passed the published schedule'**
  String get svcPlanPastPlanTitle;

  /// No description provided for @svcPlanPastPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Your car is past the last service in its published schedule. Book a visit and the branch will advise your next service.'**
  String get svcPlanPastPlanBody;

  /// No description provided for @svcPlanPastPlanShort.
  ///
  /// In en, this message translates to:
  /// **'Past the published schedule'**
  String get svcPlanPastPlanShort;

  /// No description provided for @svcPlanPastPlanAdvise.
  ///
  /// In en, this message translates to:
  /// **'The branch will advise your next service.'**
  String get svcPlanPastPlanAdvise;

  /// No description provided for @svcPlanNoPlan.
  ///
  /// In en, this message translates to:
  /// **'There\'s no published maintenance schedule for this model yet. Book a visit and the branch will advise.'**
  String get svcPlanNoPlan;

  /// No description provided for @svcPlanOverdueSentence.
  ///
  /// In en, this message translates to:
  /// **'{km} km overdue.'**
  String svcPlanOverdueSentence(String km);

  /// No description provided for @svcPlanProgressA11y.
  ///
  /// In en, this message translates to:
  /// **'Progress to the next service'**
  String get svcPlanProgressA11y;

  /// No description provided for @svcPlanOdometerNone.
  ///
  /// In en, this message translates to:
  /// **'No odometer reading yet'**
  String get svcPlanOdometerNone;

  /// No description provided for @svcPlanOdometerByBranch.
  ///
  /// In en, this message translates to:
  /// **'Recorded at your visit on {date}'**
  String svcPlanOdometerByBranch(String date);

  /// No description provided for @svcPlanOdometerByYou.
  ///
  /// In en, this message translates to:
  /// **'You entered it on {date}'**
  String svcPlanOdometerByYou(String date);

  /// No description provided for @svcPlanAddReading.
  ///
  /// In en, this message translates to:
  /// **'Add reading'**
  String get svcPlanAddReading;

  /// No description provided for @svcPlanBasisTitle.
  ///
  /// In en, this message translates to:
  /// **'Work out my next service from'**
  String get svcPlanBasisTitle;

  /// No description provided for @svcPlanBasisLast.
  ///
  /// In en, this message translates to:
  /// **'My last service'**
  String get svcPlanBasisLast;

  /// No description provided for @svcPlanBasisOdo.
  ///
  /// In en, this message translates to:
  /// **'My odometer'**
  String get svcPlanBasisOdo;

  /// No description provided for @svcPlanBasisLastHint.
  ///
  /// In en, this message translates to:
  /// **'The service after your last one with us ({km} km).'**
  String svcPlanBasisLastHint(String km);

  /// No description provided for @svcPlanBasisOdoHint.
  ///
  /// In en, this message translates to:
  /// **'The first service at or after your odometer reading ({km} km) that isn\'t done yet.'**
  String svcPlanBasisOdoHint(String km);

  /// No description provided for @svcPlanBasisNoLast.
  ///
  /// In en, this message translates to:
  /// **'No periodic service with us on record yet, so it\'s worked out from your odometer.'**
  String get svcPlanBasisNoLast;

  /// No description provided for @svcPlanLastTitle.
  ///
  /// In en, this message translates to:
  /// **'Last service with us'**
  String get svcPlanLastTitle;

  /// No description provided for @svcPlanLastNone.
  ///
  /// In en, this message translates to:
  /// **'No periodic service with us on record yet.'**
  String get svcPlanLastNone;

  /// No description provided for @svcPlanLastAtKm.
  ///
  /// In en, this message translates to:
  /// **'at {km} km'**
  String svcPlanLastAtKm(String km);

  /// No description provided for @svcPlanStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Service schedule'**
  String get svcPlanStepsTitle;

  /// No description provided for @svcPlanStepsSub.
  ///
  /// In en, this message translates to:
  /// **'Every service in your car\'s plan, by mileage'**
  String get svcPlanStepsSub;

  /// No description provided for @svcPlanStepDone.
  ///
  /// In en, this message translates to:
  /// **'Done with us'**
  String get svcPlanStepDone;

  /// No description provided for @svcPlanStepDoneWithUs.
  ///
  /// In en, this message translates to:
  /// **'Done with us · {date}'**
  String svcPlanStepDoneWithUs(String date);

  /// No description provided for @svcPlanStepPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get svcPlanStepPassed;

  /// No description provided for @svcPlanStepNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not on record with us'**
  String get svcPlanStepNotRecorded;

  /// No description provided for @svcPlanStepNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get svcPlanStepNext;

  /// No description provided for @svcPlanStepIn.
  ///
  /// In en, this message translates to:
  /// **'In {km} km'**
  String svcPlanStepIn(String km);

  /// No description provided for @partsGuestAllTrims.
  ///
  /// In en, this message translates to:
  /// **'All trims'**
  String get partsGuestAllTrims;

  /// No description provided for @partsGuestTrimOptional.
  ///
  /// In en, this message translates to:
  /// **'Trim (optional)'**
  String get partsGuestTrimOptional;

  /// No description provided for @shLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your service history.'**
  String get shLoadFailed;

  /// No description provided for @shEmpty.
  ///
  /// In en, this message translates to:
  /// **'No previous services with us on record for this car yet.'**
  String get shEmpty;

  /// No description provided for @shCount.
  ///
  /// In en, this message translates to:
  /// **'{count} visits'**
  String shCount(String count);

  /// No description provided for @shVisit.
  ///
  /// In en, this message translates to:
  /// **'Service visit'**
  String get shVisit;

  /// No description provided for @shLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get shLatest;

  /// No description provided for @shSar.
  ///
  /// In en, this message translates to:
  /// **'SAR'**
  String get shSar;

  /// No description provided for @svcPlanOdoFromService.
  ///
  /// In en, this message translates to:
  /// **'At last service {km} km'**
  String svcPlanOdoFromService(String km);

  /// No description provided for @svcPlanOdometerByService.
  ///
  /// In en, this message translates to:
  /// **'From your last service with us on {date}'**
  String svcPlanOdometerByService(String date);

  /// No description provided for @galZoomHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch or double-tap to zoom'**
  String get galZoomHint;

  /// No description provided for @galPhotosTab.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get galPhotosTab;

  /// No description provided for @galColorsTab.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get galColorsTab;

  /// No description provided for @bioSignInWith.
  ///
  /// In en, this message translates to:
  /// **'Sign in with {method}'**
  String bioSignInWith(String method);

  /// No description provided for @bioContinueAs.
  ///
  /// In en, this message translates to:
  /// **'Continue as {name}'**
  String bioContinueAs(String name);

  /// No description provided for @bioReason.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Hassan Jameel'**
  String get bioReason;

  /// No description provided for @bioOrCode.
  ///
  /// In en, this message translates to:
  /// **'or sign in with a code'**
  String get bioOrCode;

  /// No description provided for @bioRevoked.
  ///
  /// In en, this message translates to:
  /// **'Face ID / fingerprint sign-in is no longer set up on this phone. Sign in with the code, then turn it on again in Settings.'**
  String get bioRevoked;

  /// No description provided for @secSignInSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'The lock is on, but signing in with Face ID / fingerprint couldn\'t be set up. Try again later.'**
  String get secSignInSetupFailed;

  /// No description provided for @offersValidity.
  ///
  /// In en, this message translates to:
  /// **'Offer period'**
  String get offersValidity;

  /// No description provided for @offersValidFromTo.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String offersValidFromTo(String from, String to);

  /// No description provided for @offersValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String offersValidUntil(String date);

  /// No description provided for @offersImagesA11y.
  ///
  /// In en, this message translates to:
  /// **'Offer images'**
  String get offersImagesA11y;

  /// No description provided for @carCardOfferChip.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get carCardOfferChip;

  /// No description provided for @carCardOrFrom.
  ///
  /// In en, this message translates to:
  /// **'or from'**
  String get carCardOrFrom;

  /// No description provided for @carCardPerMonth.
  ///
  /// In en, this message translates to:
  /// **'/mo'**
  String get carCardPerMonth;

  /// No description provided for @carOffersHeading.
  ///
  /// In en, this message translates to:
  /// **'Offers on this car'**
  String get carOffersHeading;

  /// No description provided for @carOfferSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get carOfferSave;

  /// No description provided for @carOnlineStock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Available online: 1 car} other{Available online: {count} cars}}'**
  String carOnlineStock(int count);

  /// No description provided for @carAboutModel.
  ///
  /// In en, this message translates to:
  /// **'About the model'**
  String get carAboutModel;

  /// No description provided for @carFinanceIt.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get carFinanceIt;

  /// No description provided for @offersSaveWord.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get offersSaveWord;

  /// No description provided for @offersSavingA11y.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} riyals, {pct} percent'**
  String offersSavingA11y(String amount, int pct);

  /// No description provided for @offersCoversYourCar.
  ///
  /// In en, this message translates to:
  /// **'Covers your car'**
  String get offersCoversYourCar;

  /// No description provided for @offersNotYourCar.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t cover your car ({car}) — covers {range}'**
  String offersNotYourCar(String car, String range);

  /// No description provided for @offersNotYourCarShort.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t cover your car ({car})'**
  String offersNotYourCarShort(String car);

  /// No description provided for @offersNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The offer starts on {date}'**
  String offersNotStarted(String date);

  /// No description provided for @offersPricesNoteHidden.
  ///
  /// In en, this message translates to:
  /// **'Our advisor confirms the final price when we contact you.'**
  String get offersPricesNoteHidden;

  /// No description provided for @offersPkgIncludes.
  ///
  /// In en, this message translates to:
  /// **'Includes'**
  String get offersPkgIncludes;

  /// No description provided for @ofkCouponFailed.
  ///
  /// In en, this message translates to:
  /// **'The offer code couldn\'t be applied, so the total below has no offer discount.'**
  String get ofkCouponFailed;

  /// No description provided for @ofkCartTotal.
  ///
  /// In en, this message translates to:
  /// **'Cart total'**
  String get ofkCartTotal;

  /// No description provided for @ofkGoToCart.
  ///
  /// In en, this message translates to:
  /// **'Continue to cart'**
  String get ofkGoToCart;

  /// No description provided for @ofkNoStacking.
  ///
  /// In en, this message translates to:
  /// **'One coupon per order; it can’t be combined with another coupon.'**
  String get ofkNoStacking;

  /// No description provided for @pcCouponRemoved.
  ///
  /// In en, this message translates to:
  /// **'Coupon {code} was removed because the cart changed and it no longer applies.'**
  String pcCouponRemoved(String code);

  /// No description provided for @copiedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedGeneric;

  /// No description provided for @copyLabel.
  ///
  /// In en, this message translates to:
  /// **'Copy {label}'**
  String copyLabel(String label);

  /// No description provided for @copiedLabel.
  ///
  /// In en, this message translates to:
  /// **'{label} copied'**
  String copiedLabel(String label);

  /// No description provided for @cpyVin.
  ///
  /// In en, this message translates to:
  /// **'VIN'**
  String get cpyVin;

  /// No description provided for @cpyPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate number'**
  String get cpyPlate;

  /// No description provided for @cpyOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Order number'**
  String get cpyOrderNo;

  /// No description provided for @cpyRequestNo.
  ///
  /// In en, this message translates to:
  /// **'Request number'**
  String get cpyRequestNo;

  /// No description provided for @cpyJobCardNo.
  ///
  /// In en, this message translates to:
  /// **'Job card number'**
  String get cpyJobCardNo;

  /// No description provided for @cpyBookingRef.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get cpyBookingRef;

  /// No description provided for @cpySadadNo.
  ///
  /// In en, this message translates to:
  /// **'SADAD number'**
  String get cpySadadNo;

  /// No description provided for @cpyInvoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice number'**
  String get cpyInvoiceNo;

  /// No description provided for @cpyTaxNo.
  ///
  /// In en, this message translates to:
  /// **'Tax number'**
  String get cpyTaxNo;

  /// No description provided for @cpyPaymentRef.
  ///
  /// In en, this message translates to:
  /// **'Payment reference'**
  String get cpyPaymentRef;

  /// No description provided for @cpyFinanceReqNo.
  ///
  /// In en, this message translates to:
  /// **'Finance request number'**
  String get cpyFinanceReqNo;

  /// No description provided for @cpyTicketNo.
  ///
  /// In en, this message translates to:
  /// **'Ticket number'**
  String get cpyTicketNo;

  /// No description provided for @cpyComplaintNo.
  ///
  /// In en, this message translates to:
  /// **'Complaint number'**
  String get cpyComplaintNo;

  /// No description provided for @cpyCouponCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get cpyCouponCode;

  /// No description provided for @cpyIban.
  ///
  /// In en, this message translates to:
  /// **'IBAN'**
  String get cpyIban;

  /// No description provided for @cpyPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get cpyPhone;

  /// No description provided for @cpyReference.
  ///
  /// In en, this message translates to:
  /// **'Reference number'**
  String get cpyReference;

  /// No description provided for @ofnMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more offer} other{{count} more offers}}'**
  String ofnMore(int count);

  /// No description provided for @carBenefitsHeading.
  ///
  /// In en, this message translates to:
  /// **'Benefits included with this car'**
  String get carBenefitsHeading;

  /// No description provided for @carBenefitsOtherOffers.
  ///
  /// In en, this message translates to:
  /// **'More offers on this car'**
  String get carBenefitsOtherOffers;

  /// No description provided for @carBenefitsA11y.
  ///
  /// In en, this message translates to:
  /// **'Benefits: {list}'**
  String carBenefitsA11y(String list);

  /// No description provided for @carBenefitWorth.
  ///
  /// In en, this message translates to:
  /// **'Worth'**
  String get carBenefitWorth;

  /// No description provided for @carBenefitFinanceRate.
  ///
  /// In en, this message translates to:
  /// **'{rate}% financing'**
  String carBenefitFinanceRate(String rate);

  /// No description provided for @carBenefitNoDownPayment.
  ///
  /// In en, this message translates to:
  /// **'No down payment'**
  String get carBenefitNoDownPayment;

  /// No description provided for @carBenefitFreeMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Free maintenance'**
  String get carBenefitFreeMaintenance;

  /// No description provided for @carBenefitFreeMaintenanceFor.
  ///
  /// In en, this message translates to:
  /// **'Free maintenance for {span}'**
  String carBenefitFreeMaintenanceFor(String span);

  /// No description provided for @carBenefitMaintenanceDiscount.
  ///
  /// In en, this message translates to:
  /// **'{pct}% off maintenance'**
  String carBenefitMaintenanceDiscount(String pct);

  /// No description provided for @carBenefitWarranty.
  ///
  /// In en, this message translates to:
  /// **'Extended warranty'**
  String get carBenefitWarranty;

  /// No description provided for @carBenefitWarrantyFor.
  ///
  /// In en, this message translates to:
  /// **'Extended warranty for {span}'**
  String carBenefitWarrantyFor(String span);

  /// No description provided for @carBenefitWarrantyPlainFor.
  ///
  /// In en, this message translates to:
  /// **'Warranty for {span}'**
  String carBenefitWarrantyPlainFor(String span);

  /// No description provided for @carBenefitFreeProtection.
  ///
  /// In en, this message translates to:
  /// **'Free protection'**
  String get carBenefitFreeProtection;

  /// No description provided for @carBenefitFreeTint.
  ///
  /// In en, this message translates to:
  /// **'Free tint'**
  String get carBenefitFreeTint;

  /// No description provided for @carBenefitProtectionDiscount.
  ///
  /// In en, this message translates to:
  /// **'{pct}% off protection'**
  String carBenefitProtectionDiscount(String pct);

  /// No description provided for @carBenefitYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String carBenefitYears(int count);

  /// No description provided for @carBenefitMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String carBenefitMonths(int count);

  /// No description provided for @carBenefitVisits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 visit} other{{count} visits}}'**
  String carBenefitVisits(int count);

  /// No description provided for @carBenefitKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String carBenefitKm(String km);

  /// No description provided for @cpColorInPrice.
  ///
  /// In en, this message translates to:
  /// **'Included in the price'**
  String get cpColorInPrice;

  /// No description provided for @cpColorsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 colour} other{{count} colours}}'**
  String cpColorsCount(int count);

  /// No description provided for @cpModelPhotos.
  ///
  /// In en, this message translates to:
  /// **'Model photos · {count}'**
  String cpModelPhotos(int count);

  /// No description provided for @cpRealPhotos.
  ///
  /// In en, this message translates to:
  /// **'This car\'s photos'**
  String get cpRealPhotos;

  /// No description provided for @cpRealPhotosCount.
  ///
  /// In en, this message translates to:
  /// **'This car\'s photos · {count}'**
  String cpRealPhotosCount(int count);

  /// No description provided for @cpRealCaption.
  ///
  /// In en, this message translates to:
  /// **'Photos of this exact car'**
  String get cpRealCaption;

  /// No description provided for @cpStockNumber.
  ///
  /// In en, this message translates to:
  /// **'Stock no.'**
  String get cpStockNumber;

  /// No description provided for @cpRealEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'This car\'s photos are coming soon'**
  String get cpRealEmptyTitle;

  /// No description provided for @cpRealEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The branch uploads photos of this exact car (by its VIN) before delivery. Until then you see the model photos.'**
  String get cpRealEmptyBody;

  /// No description provided for @cpRealPhotoN.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {count}'**
  String cpRealPhotoN(int index, int count);

  /// No description provided for @cpRealViewerTitle.
  ///
  /// In en, this message translates to:
  /// **'This car\'s photos · {index} / {count}'**
  String cpRealViewerTitle(int index, int count);

  /// No description provided for @cpRealViewerNote.
  ///
  /// In en, this message translates to:
  /// **'A real photo of this car'**
  String get cpRealViewerNote;

  /// No description provided for @cpRealSetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose the car and colour'**
  String get cpRealSetsLabel;

  /// No description provided for @cpRealSetN.
  ///
  /// In en, this message translates to:
  /// **'Car {index}'**
  String cpRealSetN(int index);

  /// No description provided for @cpAboutOpenModel.
  ///
  /// In en, this message translates to:
  /// **'All model details'**
  String get cpAboutOpenModel;

  /// No description provided for @cpAboutEmpty.
  ///
  /// In en, this message translates to:
  /// **'No description for this model yet.'**
  String get cpAboutEmpty;

  /// No description provided for @cpShowroomOnly.
  ///
  /// In en, this message translates to:
  /// **'In the showroom only for now — we confirm the price and availability when we call you.'**
  String get cpShowroomOnly;

  /// No description provided for @cpNotOnline.
  ///
  /// In en, this message translates to:
  /// **'Not available online yet'**
  String get cpNotOnline;

  /// No description provided for @cpBuyNow.
  ///
  /// In en, this message translates to:
  /// **'Buy now'**
  String get cpBuyNow;

  /// No description provided for @cpAvailableInColor.
  ///
  /// In en, this message translates to:
  /// **'Available in {color}'**
  String cpAvailableInColor(String color);

  /// No description provided for @cpAvailableAsTrim.
  ///
  /// In en, this message translates to:
  /// **'Available as {trim} in {color}'**
  String cpAvailableAsTrim(String trim, String color);

  /// No description provided for @cpViewOnlineCars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View the car available online} other{View the {count} cars available online}}'**
  String cpViewOnlineCars(int count);

  /// No description provided for @cpOnlineNoPrice.
  ///
  /// In en, this message translates to:
  /// **'Available to buy online — its price shows in the checkout steps.'**
  String get cpOnlineNoPrice;

  /// No description provided for @cpBuyOnlineSub.
  ///
  /// In en, this message translates to:
  /// **'Available to buy online'**
  String get cpBuyOnlineSub;

  /// No description provided for @carBenefitInSalesOffer.
  ///
  /// In en, this message translates to:
  /// **'{benefit} with the «{offer}» purchase offer'**
  String carBenefitInSalesOffer(String benefit, String offer);

  /// No description provided for @carBenefitWithPurchase.
  ///
  /// In en, this message translates to:
  /// **'{benefit} with the car purchase'**
  String carBenefitWithPurchase(String benefit);

  /// No description provided for @ksEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get ksEngine;

  /// No description provided for @ksPower.
  ///
  /// In en, this message translates to:
  /// **'Power (hp)'**
  String get ksPower;

  /// No description provided for @ksTorque.
  ///
  /// In en, this message translates to:
  /// **'Torque'**
  String get ksTorque;

  /// No description provided for @ksTransmission.
  ///
  /// In en, this message translates to:
  /// **'Transmission'**
  String get ksTransmission;

  /// No description provided for @ksDrive.
  ///
  /// In en, this message translates to:
  /// **'Drive'**
  String get ksDrive;

  /// No description provided for @ksEconomy.
  ///
  /// In en, this message translates to:
  /// **'Fuel economy'**
  String get ksEconomy;

  /// No description provided for @ksSeats.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get ksSeats;

  /// No description provided for @ksFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get ksFuel;

  /// No description provided for @specsCompareTrims.
  ///
  /// In en, this message translates to:
  /// **'Compare trims'**
  String get specsCompareTrims;

  /// No description provided for @specsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the specifications'**
  String get specsSearchHint;

  /// No description provided for @specsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No specification matches your search.'**
  String get specsNoMatch;

  /// No description provided for @specsIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get specsIncluded;

  /// No description provided for @specsDiffOnly.
  ///
  /// In en, this message translates to:
  /// **'Differences only'**
  String get specsDiffOnly;

  /// No description provided for @specsShowAll.
  ///
  /// In en, this message translates to:
  /// **'All specifications'**
  String get specsShowAll;

  /// No description provided for @specsCompareNote.
  ///
  /// In en, this message translates to:
  /// **'Only the specifications the trims\' data sends appear here.'**
  String get specsCompareNote;

  /// No description provided for @specsNoDifference.
  ///
  /// In en, this message translates to:
  /// **'The trims do not differ in the available specifications.'**
  String get specsNoDifference;

  /// No description provided for @specsRowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String specsRowCount(int count);

  /// No description provided for @ksCylinders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cylinder} other{{count} cylinders}}'**
  String ksCylinders(int count);

  /// No description provided for @galPhotoOf.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {count}'**
  String galPhotoOf(int index, int count);

  /// No description provided for @galViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all photos ({count})'**
  String galViewAll(int count);

  /// No description provided for @galAllPhotos.
  ///
  /// In en, this message translates to:
  /// **'All photos'**
  String get galAllPhotos;

  /// No description provided for @galGroupExterior.
  ///
  /// In en, this message translates to:
  /// **'Exterior'**
  String get galGroupExterior;

  /// No description provided for @galGroupInterior.
  ///
  /// In en, this message translates to:
  /// **'Interior'**
  String get galGroupInterior;

  /// No description provided for @galGroupDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get galGroupDetails;

  /// No description provided for @carGeneralOffersHeading.
  ///
  /// In en, this message translates to:
  /// **'General finance and purchase offers ({count})'**
  String carGeneralOffersHeading(int count);

  /// No description provided for @cpInterior.
  ///
  /// In en, this message translates to:
  /// **'Interior: {name}'**
  String cpInterior(String name);

  /// No description provided for @cpDownPaymentFrom.
  ///
  /// In en, this message translates to:
  /// **'Lowest finance down payment'**
  String get cpDownPaymentFrom;

  /// No description provided for @cpReservationDeposit.
  ///
  /// In en, this message translates to:
  /// **'Reservation deposit'**
  String get cpReservationDeposit;

  /// No description provided for @carPurchaseOffersHeading.
  ///
  /// In en, this message translates to:
  /// **'Purchase offers on this car ({count})'**
  String carPurchaseOffersHeading(int count);

  /// No description provided for @cpMoreSpecs.
  ///
  /// In en, this message translates to:
  /// **'Show specifications'**
  String get cpMoreSpecs;

  /// No description provided for @clBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Your monthly budget'**
  String get clBudgetTitle;

  /// No description provided for @clUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount}'**
  String clUpTo(String amount);

  /// No description provided for @clUpToMonthly.
  ///
  /// In en, this message translates to:
  /// **'up to {amount}/month'**
  String clUpToMonthly(String amount);

  /// No description provided for @clAllBudgets.
  ///
  /// In en, this message translates to:
  /// **'all budgets'**
  String get clAllBudgets;

  /// No description provided for @clHasOffer.
  ///
  /// In en, this message translates to:
  /// **'Has an offer'**
  String get clHasOffer;

  /// No description provided for @clOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get clOnline;

  /// No description provided for @clCars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 car} other{{count} cars}}'**
  String clCars(int count);

  /// No description provided for @clRealChip.
  ///
  /// In en, this message translates to:
  /// **'Real photos · {count}'**
  String clRealChip(int count);

  /// No description provided for @clSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get clSort;

  /// No description provided for @clSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get clSortTitle;

  /// No description provided for @clSortBest.
  ///
  /// In en, this message translates to:
  /// **'Best match'**
  String get clSortBest;

  /// No description provided for @clSortPriceAsc.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get clSortPriceAsc;

  /// No description provided for @clSortPriceDesc.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get clSortPriceDesc;

  /// No description provided for @clSortMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly: low to high'**
  String get clSortMonthly;

  /// No description provided for @clSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Model year: newest'**
  String get clSortNewest;

  /// No description provided for @clSortNote.
  ///
  /// In en, this message translates to:
  /// **'Cars without a price or a monthly figure come last. The order applies at once.'**
  String get clSortNote;

  /// No description provided for @hPendingPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Order awaiting payment'**
  String get hPendingPayTitle;

  /// No description provided for @hPendingPayBody.
  ///
  /// In en, this message translates to:
  /// **'You already have an unpaid order for this car. Complete its payment instead of starting a new order.'**
  String get hPendingPayBody;

  /// No description provided for @hPendingPayCta.
  ///
  /// In en, this message translates to:
  /// **'Complete payment'**
  String get hPendingPayCta;

  /// No description provided for @hCartRemoved.
  ///
  /// In en, this message translates to:
  /// **'{car} removed from your cart'**
  String hCartRemoved(String car);

  /// No description provided for @hWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get hWhatsNew;

  /// No description provided for @hSendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get hSendFeedback;

  /// No description provided for @hFeedbackSubject.
  ///
  /// In en, this message translates to:
  /// **'App feedback'**
  String get hFeedbackSubject;

  /// No description provided for @hFeedbackIntro.
  ///
  /// In en, this message translates to:
  /// **'Write your feedback here:'**
  String get hFeedbackIntro;

  /// No description provided for @hShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get hShare;

  /// No description provided for @hShareEstimate.
  ///
  /// In en, this message translates to:
  /// **'Share estimate'**
  String get hShareEstimate;

  /// No description provided for @hSignUpIdWhy.
  ///
  /// In en, this message translates to:
  /// **'We use your ID number to verify you through Absher and create your account.'**
  String get hSignUpIdWhy;

  /// No description provided for @hCartPriceChanged.
  ///
  /// In en, this message translates to:
  /// **'Price changed · was {old}'**
  String hCartPriceChanged(String old);

  /// No description provided for @hCartUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No longer available online'**
  String get hCartUnavailable;

  /// No description provided for @mbCallBranch.
  ///
  /// In en, this message translates to:
  /// **'Call the branch'**
  String get mbCallBranch;

  /// No description provided for @trlVisitAbout.
  ///
  /// In en, this message translates to:
  /// **'About this visit'**
  String get trlVisitAbout;

  /// No description provided for @trlOdometerIn.
  ///
  /// In en, this message translates to:
  /// **'Odometer at check-in'**
  String get trlOdometerIn;

  /// No description provided for @trlYouReported.
  ///
  /// In en, this message translates to:
  /// **'What you reported'**
  String get trlYouReported;

  /// No description provided for @trlPaidSoFar.
  ///
  /// In en, this message translates to:
  /// **'Paid so far {amount}'**
  String trlPaidSoFar(String amount);

  /// No description provided for @finReqDownPayment.
  ///
  /// In en, this message translates to:
  /// **'Down payment'**
  String get finReqDownPayment;

  /// No description provided for @finReqTerm.
  ///
  /// In en, this message translates to:
  /// **'Term'**
  String get finReqTerm;

  /// No description provided for @finReqTeamNote.
  ///
  /// In en, this message translates to:
  /// **'Note from our finance team'**
  String get finReqTeamNote;

  /// No description provided for @cntFollowUs.
  ///
  /// In en, this message translates to:
  /// **'Follow us'**
  String get cntFollowUs;

  /// No description provided for @paAvailableAt.
  ///
  /// In en, this message translates to:
  /// **'In stock at {branch}'**
  String paAvailableAt(String branch);

  /// No description provided for @paFewLeftAt.
  ///
  /// In en, this message translates to:
  /// **'Only {count} left at {branch}'**
  String paFewLeftAt(int count, String branch);

  /// No description provided for @paNotAtBranch.
  ///
  /// In en, this message translates to:
  /// **'Not in stock at {branch}'**
  String paNotAtBranch(String branch);

  /// No description provided for @paUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not in stock at our branches right now'**
  String get paUnavailable;

  /// No description provided for @paAvailableIn.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Available in 1 day} other{Available in {days} days}}'**
  String paAvailableIn(int days);

  /// No description provided for @paOtherBranches.
  ///
  /// In en, this message translates to:
  /// **'Other branches'**
  String get paOtherBranches;

  /// No description provided for @paDeliveryDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Delivered in 1 day to {city}} other{Delivered in {days} days to {city}}}'**
  String paDeliveryDays(int days, String city);

  /// No description provided for @paDeliveryRange.
  ///
  /// In en, this message translates to:
  /// **'Delivered in {min}–{max} days to {city}'**
  String paDeliveryRange(int min, int max, String city);

  /// No description provided for @paDeliveryHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Delivered within 1 hour to {city}} other{Delivered within {hours} hours to {city}}}'**
  String paDeliveryHours(int hours, String city);

  /// No description provided for @paNoDeliveryTo.
  ///
  /// In en, this message translates to:
  /// **'No delivery estimate for {city} yet'**
  String paNoDeliveryTo(String city);

  /// No description provided for @paPickCity.
  ///
  /// In en, this message translates to:
  /// **'Choose your city'**
  String get paPickCity;

  /// No description provided for @paCityTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery city'**
  String get paCityTitle;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Help us improve the app'**
  String get consentTitle;

  /// No description provided for @consentBody.
  ///
  /// In en, this message translates to:
  /// **'We collect anonymous usage data (never your name or number) to improve the experience. You can change this in Settings.'**
  String get consentBody;

  /// No description provided for @consentAccept.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get consentAccept;

  /// No description provided for @consentDecline.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get consentDecline;

  /// No description provided for @stShareUsage.
  ///
  /// In en, this message translates to:
  /// **'Share usage data'**
  String get stShareUsage;

  /// No description provided for @stShareUsageCaption.
  ///
  /// In en, this message translates to:
  /// **'Anonymous, never your name or number'**
  String get stShareUsageCaption;

  /// No description provided for @woAmountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get woAmountDue;

  /// No description provided for @acStagePaymentShort.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get acStagePaymentShort;

  /// No description provided for @woStageProcessing.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get woStageProcessing;

  /// No description provided for @opPhaseAwaitingDocs.
  ///
  /// In en, this message translates to:
  /// **'Awaiting documents'**
  String get opPhaseAwaitingDocs;

  /// No description provided for @opPhaseCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get opPhaseCompleted;

  /// No description provided for @opUploadDocs.
  ///
  /// In en, this message translates to:
  /// **'Upload documents'**
  String get opUploadDocs;

  /// No description provided for @rcPreviewBadge.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get rcPreviewBadge;

  /// No description provided for @rcPreviewBadgeA11y.
  ///
  /// In en, this message translates to:
  /// **'Preview mode is on: unpublished content is shown'**
  String get rcPreviewBadgeA11y;

  /// No description provided for @rcPreviewExit.
  ///
  /// In en, this message translates to:
  /// **'End preview'**
  String get rcPreviewExit;

  /// No description provided for @rcPreviewExitCaption.
  ///
  /// In en, this message translates to:
  /// **'Show published content only'**
  String get rcPreviewExitCaption;

  /// No description provided for @rcPreviewStarted.
  ///
  /// In en, this message translates to:
  /// **'Preview started'**
  String get rcPreviewStarted;

  /// No description provided for @rcPreviewInvalid.
  ///
  /// In en, this message translates to:
  /// **'This preview link isn\'t valid'**
  String get rcPreviewInvalid;

  /// No description provided for @rcPopupClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get rcPopupClose;

  /// No description provided for @rcNoticeDismiss.
  ///
  /// In en, this message translates to:
  /// **'Hide notice'**
  String get rcNoticeDismiss;

  /// No description provided for @rcNoticeA11y.
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get rcNoticeA11y;

  /// No description provided for @rcUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update the app to continue'**
  String get rcUpdateTitle;

  /// No description provided for @rcUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'A newer version of the app is needed to keep using its services.'**
  String get rcUpdateBody;

  /// No description provided for @rcUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get rcUpdateNow;

  /// No description provided for @rcUpdateSoft.
  ///
  /// In en, this message translates to:
  /// **'A newer version of the app is available'**
  String get rcUpdateSoft;

  /// No description provided for @rcUpdateSoftAction.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get rcUpdateSoftAction;

  /// No description provided for @rcUpdateSoftDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get rcUpdateSoftDismiss;

  /// No description provided for @rcStoreOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the store. Update the app from the App Store or Google Play.'**
  String get rcStoreOpenFailed;

  /// No description provided for @rcUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'This service is temporarily unavailable'**
  String get rcUnavailableTitle;

  /// No description provided for @rcUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'You can keep using the rest of the app meanwhile.'**
  String get rcUnavailableBody;

  /// No description provided for @rcUnavailableHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get rcUnavailableHome;

  /// No description provided for @rcSplashSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get rcSplashSkip;

  /// No description provided for @rcGreetingThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you'**
  String get rcGreetingThanks;

  /// No description provided for @rcOccasionLook.
  ///
  /// In en, this message translates to:
  /// **'Occasion look'**
  String get rcOccasionLook;

  /// No description provided for @rcUsualLook.
  ///
  /// In en, this message translates to:
  /// **'Back to my usual look'**
  String get rcUsualLook;

  /// No description provided for @rcUsualLookDone.
  ///
  /// In en, this message translates to:
  /// **'Back to your usual look'**
  String get rcUsualLookDone;

  /// No description provided for @protPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get protPayTitle;

  /// No description provided for @protYourBooking.
  ///
  /// In en, this message translates to:
  /// **'Your booking'**
  String get protYourBooking;

  /// No description provided for @protSumPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get protSumPackage;

  /// No description provided for @protSumCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get protSumCar;

  /// No description provided for @protSumWhen.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get protSumWhen;

  /// No description provided for @protSumEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get protSumEdit;

  /// No description provided for @mhWhatsIncluded.
  ///
  /// In en, this message translates to:
  /// **'What does the package include?'**
  String get mhWhatsIncluded;

  /// No description provided for @mhCarSchedule.
  ///
  /// In en, this message translates to:
  /// **'Your car\'s service plan'**
  String get mhCarSchedule;

  /// No description provided for @mhNextKm.
  ///
  /// In en, this message translates to:
  /// **'Next: {km} km'**
  String mhNextKm(Object km);

  /// No description provided for @mhSelfAdded.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get mhSelfAdded;

  /// No description provided for @mhOdoBranch.
  ///
  /// In en, this message translates to:
  /// **'Last odometer reading {km} km by the branch'**
  String mhOdoBranch(Object km);

  /// No description provided for @mhOdoYours.
  ///
  /// In en, this message translates to:
  /// **'Last odometer reading {km} km from you'**
  String mhOdoYours(Object km);

  /// No description provided for @mhUpdateIt.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get mhUpdateIt;

  /// No description provided for @mhBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get mhBook;

  /// No description provided for @mhNoPmTitle.
  ///
  /// In en, this message translates to:
  /// **'We don\'t know its next service yet'**
  String get mhNoPmTitle;

  /// No description provided for @mhNoPmBodyNeutral.
  ///
  /// In en, this message translates to:
  /// **'Enter the odometer reading so the branch can set the service that is due and when.'**
  String get mhNoPmBodyNeutral;

  /// No description provided for @mhNoPmBody.
  ///
  /// In en, this message translates to:
  /// **'We have no service record for it. Enter the odometer reading so the branch can set the service that is due and when.'**
  String get mhNoPmBody;

  /// No description provided for @mhEnterReading.
  ///
  /// In en, this message translates to:
  /// **'Enter the odometer reading'**
  String get mhEnterReading;

  /// No description provided for @mhBookChooseSelf.
  ///
  /// In en, this message translates to:
  /// **'Book a service and choose it yourself'**
  String get mhBookChooseSelf;

  /// No description provided for @mhWhyNoDate.
  ///
  /// In en, this message translates to:
  /// **'Why is no date shown?'**
  String get mhWhyNoDate;

  /// No description provided for @mhWhyNoDate1.
  ///
  /// In en, this message translates to:
  /// **'We don\'t show estimated kilometres or months: the next service comes from the branch record or from an odometer reading.'**
  String get mhWhyNoDate1;

  /// No description provided for @mhWhyNoDate2.
  ///
  /// In en, this message translates to:
  /// **'Need help? Our advisor will set the right service for you.'**
  String get mhWhyNoDate2;

  /// No description provided for @mhNoVisitsTitle.
  ///
  /// In en, this message translates to:
  /// **'No visits recorded yet'**
  String get mhNoVisitsTitle;

  /// No description provided for @mhNoVisitsBody.
  ///
  /// In en, this message translates to:
  /// **'Your visits to Hassan Jameel branches will appear here.'**
  String get mhNoVisitsBody;

  /// No description provided for @mhOdoKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String mhOdoKm(Object km);

  /// No description provided for @pcCartTitle.
  ///
  /// In en, this message translates to:
  /// **'Parts cart'**
  String get pcCartTitle;

  /// No description provided for @pcCartFor.
  ///
  /// In en, this message translates to:
  /// **'For {car} · branch pickup'**
  String pcCartFor(Object car);

  /// No description provided for @storeSearchAllN.
  ///
  /// In en, this message translates to:
  /// **'All {n}'**
  String storeSearchAllN(Object n);

  /// No description provided for @storeSearchCarsN.
  ///
  /// In en, this message translates to:
  /// **'Cars {n}'**
  String storeSearchCarsN(Object n);

  /// No description provided for @storeSearchPartsN.
  ///
  /// In en, this message translates to:
  /// **'Parts {n}'**
  String storeSearchPartsN(Object n);

  /// No description provided for @storeSearchServicesN.
  ///
  /// In en, this message translates to:
  /// **'Services {n}'**
  String storeSearchServicesN(Object n);

  /// No description provided for @favSavedCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 saved car} other{{n} saved cars}}'**
  String favSavedCount(num n);

  /// No description provided for @notifUnreadLine.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 unread} other{{n} unread}} · read when you open its page'**
  String notifUnreadLine(num n);

  /// No description provided for @notifMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notifMarkAllRead;

  /// No description provided for @cfCompareBanks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Calculate your instalment} other{Compare {count} banks}}'**
  String cfCompareBanks(int count);

  /// No description provided for @cfBestBank.
  ///
  /// In en, this message translates to:
  /// **'Best bank for you:'**
  String get cfBestBank;

  /// No description provided for @cfRate.
  ///
  /// In en, this message translates to:
  /// **'rate {rate}'**
  String cfRate(String rate);

  /// No description provided for @cfTerm.
  ///
  /// In en, this message translates to:
  /// **'Term'**
  String get cfTerm;

  /// No description provided for @cfYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String cfYears(int count);

  /// No description provided for @fbModeCalc.
  ///
  /// In en, this message translates to:
  /// **'Calculate instalment'**
  String get fbModeCalc;

  /// No description provided for @fbModeBudget.
  ///
  /// In en, this message translates to:
  /// **'My monthly budget'**
  String get fbModeBudget;

  /// No description provided for @fbQuestion.
  ///
  /// In en, this message translates to:
  /// **'How much do you want to pay a month?'**
  String get fbQuestion;

  /// No description provided for @fbEstimate.
  ///
  /// In en, this message translates to:
  /// **'estimate'**
  String get fbEstimate;

  /// No description provided for @fbCarsWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No cars within your budget} =1{1 car within your budget} other{{count} cars within your budget}}'**
  String fbCarsWithin(int count);

  /// No description provided for @fbInStore.
  ///
  /// In en, this message translates to:
  /// **'In the store'**
  String get fbInStore;

  /// No description provided for @fbNote.
  ///
  /// In en, this message translates to:
  /// **'The instalment is an estimate; the bank confirms it after your request.'**
  String get fbNote;

  /// No description provided for @lmCarPriceNote.
  ///
  /// In en, this message translates to:
  /// **'Estimate from the car price and the bank\'s settings'**
  String get lmCarPriceNote;

  /// No description provided for @cfNoPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculate your monthly instalment'**
  String get cfNoPriceTitle;

  /// No description provided for @cfNoPriceBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This car is priced on request. Enter the price from your quote to estimate the instalment.} other{This car is priced on request. Enter the price from your quote to estimate the instalment with {count} banks.}}'**
  String cfNoPriceBody(int count);

  /// No description provided for @cfNoPriceCta.
  ///
  /// In en, this message translates to:
  /// **'Enter the price and calculate'**
  String get cfNoPriceCta;

  /// No description provided for @fhCalcPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Car price incl. VAT'**
  String get fhCalcPriceLabel;

  /// No description provided for @fhCalcPriceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. your quoted price'**
  String get fhCalcPriceHint;

  /// No description provided for @fhCalcPriceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the car price to see each bank\'s monthly instalment.'**
  String get fhCalcPriceEmpty;

  /// No description provided for @offersDetailsNav.
  ///
  /// In en, this message translates to:
  /// **'Offer details'**
  String get offersDetailsNav;

  /// No description provided for @docsTitle.
  ///
  /// In en, this message translates to:
  /// **'Car documents and reminders'**
  String get docsTitle;

  /// No description provided for @docsEndsOn.
  ///
  /// In en, this message translates to:
  /// **'Ends {date} · we remind you a month before'**
  String docsEndsOn(String date);

  /// No description provided for @docsAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add the expiry date and we\'ll remind you'**
  String get docsAddHint;

  /// No description provided for @docsAddInspection.
  ///
  /// In en, this message translates to:
  /// **'Add the date · and book an inspection before it'**
  String get docsAddInspection;

  /// No description provided for @docsReminderOn.
  ///
  /// In en, this message translates to:
  /// **'Reminder ✓'**
  String get docsReminderOn;

  /// No description provided for @docsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get docsAdd;

  /// No description provided for @docsLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Dates are kept on this phone only and used for reminders.'**
  String get docsLocalNote;

  /// No description provided for @offersOfferPrice.
  ///
  /// In en, this message translates to:
  /// **'Offer price'**
  String get offersOfferPrice;

  /// No description provided for @fhCalcMonthlyWith.
  ///
  /// In en, this message translates to:
  /// **'Monthly with {bank}'**
  String fhCalcMonthlyWith(String bank);

  /// No description provided for @ksUnitHp.
  ///
  /// In en, this message translates to:
  /// **'hp'**
  String get ksUnitHp;

  /// No description provided for @ksUnitSeats.
  ///
  /// In en, this message translates to:
  /// **'seats'**
  String get ksUnitSeats;

  /// No description provided for @ksUnitKmL.
  ///
  /// In en, this message translates to:
  /// **'km/L'**
  String get ksUnitKmL;

  /// No description provided for @finNoPricedCars.
  ///
  /// In en, this message translates to:
  /// **'No cars with finance prices for this brand right now.'**
  String get finNoPricedCars;

  /// Bank card badge: the bank runs a finance-rate offer on some cars (mig 376). rate = lowest offer rate, e.g. 3.3%.
  ///
  /// In en, this message translates to:
  /// **'Offers from {rate} on selected cars'**
  String finBankOfferFrom(String rate);

  /// Last day of a bank offer, dd/MM/yyyy.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String finOfferUntil(String date);

  /// Chip on a car / bank row: this car is financed at a bank-offer rate.
  ///
  /// In en, this message translates to:
  /// **'Offer {rate}'**
  String finCarOfferRate(String rate);

  /// No description provided for @listShowAllCount.
  ///
  /// In en, this message translates to:
  /// **'Show all ({count})'**
  String listShowAllCount(int count);

  /// No description provided for @listShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get listShowLess;

  /// No description provided for @listShowMoreA11y.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more: {items}'**
  String listShowMoreA11y(int count, String items);

  /// No description provided for @storeOfferSlideA11y.
  ///
  /// In en, this message translates to:
  /// **'Offer {n} of {total}: {title}'**
  String storeOfferSlideA11y(int n, int total, String title);

  /// No description provided for @bkMyBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get bkMyBookings;

  /// No description provided for @bkEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer and service bookings'**
  String get bkEntryTitle;

  /// No description provided for @bkEntrySub.
  ///
  /// In en, this message translates to:
  /// **'See the status of each booking'**
  String get bkEntrySub;

  /// No description provided for @bkEntryActive.
  ///
  /// In en, this message translates to:
  /// **'Active: {count}'**
  String bkEntryActive(int count);

  /// No description provided for @bkFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get bkFilterAll;

  /// No description provided for @bkFilterOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get bkFilterOffers;

  /// No description provided for @bkFilterMaint.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get bkFilterMaint;

  /// No description provided for @bkKindOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer booking'**
  String get bkKindOffer;

  /// No description provided for @bkKindMaint.
  ///
  /// In en, this message translates to:
  /// **'Service booking'**
  String get bkKindMaint;

  /// No description provided for @bkRef.
  ///
  /// In en, this message translates to:
  /// **'Booking no. {ref}'**
  String bkRef(String ref);

  /// No description provided for @bkRefLabel.
  ///
  /// In en, this message translates to:
  /// **'Booking number'**
  String get bkRefLabel;

  /// No description provided for @bkSlot.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get bkSlot;

  /// No description provided for @bkBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get bkBranch;

  /// No description provided for @bkCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get bkCar;

  /// No description provided for @bkRequestedOn.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get bkRequestedOn;

  /// No description provided for @bkEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get bkEmptyTitle;

  /// No description provided for @bkEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Offer and service bookings you send show here with their status.'**
  String get bkEmptyBody;

  /// No description provided for @bkBrowseOffers.
  ///
  /// In en, this message translates to:
  /// **'Browse offers'**
  String get bkBrowseOffers;

  /// No description provided for @bkDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking details'**
  String get bkDetailTitle;

  /// No description provided for @bkProgress.
  ///
  /// In en, this message translates to:
  /// **'Booking status'**
  String get bkProgress;

  /// No description provided for @bkStageReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get bkStageReceived;

  /// No description provided for @bkStageContacted.
  ///
  /// In en, this message translates to:
  /// **'We contacted you'**
  String get bkStageContacted;

  /// No description provided for @bkStageConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bkStageConfirmed;

  /// No description provided for @bkStageVisited.
  ///
  /// In en, this message translates to:
  /// **'Visit done'**
  String get bkStageVisited;

  /// No description provided for @bkStageMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed appointment'**
  String get bkStageMissed;

  /// No description provided for @bkStageCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bkStageCancelled;

  /// No description provided for @bkTimeline.
  ///
  /// In en, this message translates to:
  /// **'Booking history'**
  String get bkTimeline;

  /// No description provided for @bkSmsSent.
  ///
  /// In en, this message translates to:
  /// **'We sent you a message'**
  String get bkSmsSent;

  /// No description provided for @bkCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get bkCancel;

  /// No description provided for @bkCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get bkCancelTitle;

  /// No description provided for @bkCancelBody.
  ///
  /// In en, this message translates to:
  /// **'You can tell us why (optional).'**
  String get bkCancelBody;

  /// No description provided for @bkCancelReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get bkCancelReasonHint;

  /// No description provided for @bkCancelKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get bkCancelKeep;

  /// No description provided for @bkCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get bkCancelConfirm;

  /// No description provided for @bkCancelDone.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get bkCancelDone;

  /// No description provided for @bkCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel the booking. Try again.'**
  String get bkCancelFailed;

  /// No description provided for @bkRebook.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get bkRebook;

  /// No description provided for @bkNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking not found'**
  String get bkNotFoundTitle;

  /// No description provided for @bkNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It can take a few minutes to show. All your bookings are in My bookings.'**
  String get bkNotFoundBody;

  /// No description provided for @bkOpenList.
  ///
  /// In en, this message translates to:
  /// **'View my bookings'**
  String get bkOpenList;

  /// No description provided for @bkTrackThis.
  ///
  /// In en, this message translates to:
  /// **'Track my booking'**
  String get bkTrackThis;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
