import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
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
/// import 'generated/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('am'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'MarginMate'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Your business. Your numbers. Your growth.'**
  String get tagline;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to MarginMate. Check your internet and try again.'**
  String get errorNetwork;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Please sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists. Try signing in.'**
  String get errorEmailInUse;

  /// No description provided for @errorInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The code is incorrect or has expired.'**
  String get errorInvalidCode;

  /// No description provided for @errorInvalidCodeAttempts.
  ///
  /// In en, this message translates to:
  /// **'The code is incorrect. {count, plural, =0{No attempts left — request a new code.} =1{1 attempt left.} other{{count} attempts left.}}'**
  String errorInvalidCodeAttempts(int count);

  /// No description provided for @errorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a minute and try again.'**
  String get errorTooManyRequests;

  /// No description provided for @errorAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled. Contact support.'**
  String get errorAccountDisabled;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check the highlighted fields.'**
  String get errorValidation;

  /// No description provided for @errorPlanLimit.
  ///
  /// In en, this message translates to:
  /// **'Your plan\'s limit is reached. Upgrade to add more.'**
  String get errorPlanLimit;

  /// No description provided for @errorPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Your current password is incorrect.'**
  String get errorPasswordIncorrect;

  /// No description provided for @errorEmailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Verify your email address first.'**
  String get errorEmailNotVerified;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'This was changed on another device. Refresh and try again.'**
  String get errorConflict;

  /// No description provided for @errorAlreadyVerified.
  ///
  /// In en, this message translates to:
  /// **'Your email is already verified.'**
  String get errorAlreadyVerified;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @invalidName.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters.'**
  String get invalidName;

  /// No description provided for @invalidCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get invalidCode;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number.'**
  String get invalidPhone;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Know your real profit'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Track stock, sales, orders, customers and expenses — even without internet.'**
  String get welcomeBody;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccount;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New to MarginMate? Create an account'**
  String get noAccount;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get registerTitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneLabel;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginTitle;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get forgotTitle;

  /// No description provided for @forgotBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your email. We\'ll send you a 6-digit code.'**
  String get forgotBody;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for {email}, we sent it a 6-digit code. It expires in 15 minutes.'**
  String resetBody(String email);

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmPasswordLabel;

  /// No description provided for @resetButton.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get resetButton;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Sign in with your new password.'**
  String get passwordResetSuccess;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get resendCode;

  /// No description provided for @codeResent.
  ///
  /// In en, this message translates to:
  /// **'A new code is on its way.'**
  String get codeResent;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}.'**
  String verifyEmailBody(String email);

  /// No description provided for @verifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyButton;

  /// No description provided for @emailVerifiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Email verified.'**
  String get emailVerifiedSuccess;

  /// No description provided for @verifyBannerText.
  ///
  /// In en, this message translates to:
  /// **'Verify your email to protect your account.'**
  String get verifyBannerText;

  /// No description provided for @verifyNow.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyNow;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @businessSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about your business'**
  String get businessSetupTitle;

  /// No description provided for @businessSetupBody.
  ///
  /// In en, this message translates to:
  /// **'You can change these later in Settings.'**
  String get businessSetupBody;

  /// No description provided for @businessNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get businessNameLabel;

  /// No description provided for @businessTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'What do you sell?'**
  String get businessTypeLabel;

  /// No description provided for @countryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countryLabel;

  /// No description provided for @businessType_CLOTHING.
  ///
  /// In en, this message translates to:
  /// **'Clothing'**
  String get businessType_CLOTHING;

  /// No description provided for @businessType_COSMETICS.
  ///
  /// In en, this message translates to:
  /// **'Cosmetics'**
  String get businessType_COSMETICS;

  /// No description provided for @businessType_PERFUME.
  ///
  /// In en, this message translates to:
  /// **'Perfume'**
  String get businessType_PERFUME;

  /// No description provided for @businessType_SHOES_BAGS.
  ///
  /// In en, this message translates to:
  /// **'Shoes & bags'**
  String get businessType_SHOES_BAGS;

  /// No description provided for @businessType_ELECTRONICS.
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get businessType_ELECTRONICS;

  /// No description provided for @businessType_RETAIL_SHOP.
  ///
  /// In en, this message translates to:
  /// **'Retail shop'**
  String get businessType_RETAIL_SHOP;

  /// No description provided for @businessType_FOOD.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get businessType_FOOD;

  /// No description provided for @businessType_HOME_BUSINESS.
  ///
  /// In en, this message translates to:
  /// **'Home business'**
  String get businessType_HOME_BUSINESS;

  /// No description provided for @businessType_OTHER.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get businessType_OTHER;

  /// No description provided for @country_ET.
  ///
  /// In en, this message translates to:
  /// **'Ethiopia'**
  String get country_ET;

  /// No description provided for @country_KE.
  ///
  /// In en, this message translates to:
  /// **'Kenya'**
  String get country_KE;

  /// No description provided for @country_UG.
  ///
  /// In en, this message translates to:
  /// **'Uganda'**
  String get country_UG;

  /// No description provided for @country_TZ.
  ///
  /// In en, this message translates to:
  /// **'Tanzania'**
  String get country_TZ;

  /// No description provided for @country_RW.
  ///
  /// In en, this message translates to:
  /// **'Rwanda'**
  String get country_RW;

  /// No description provided for @country_NG.
  ///
  /// In en, this message translates to:
  /// **'Nigeria'**
  String get country_NG;

  /// No description provided for @country_GH.
  ///
  /// In en, this message translates to:
  /// **'Ghana'**
  String get country_GH;

  /// No description provided for @country_ZA.
  ///
  /// In en, this message translates to:
  /// **'South Africa'**
  String get country_ZA;

  /// No description provided for @country_AE.
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates'**
  String get country_AE;

  /// No description provided for @country_SA.
  ///
  /// In en, this message translates to:
  /// **'Saudi Arabia'**
  String get country_SA;

  /// No description provided for @country_US.
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get country_US;

  /// No description provided for @country_GB.
  ///
  /// In en, this message translates to:
  /// **'United Kingdom'**
  String get country_GB;

  /// No description provided for @currencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Which currency do you use?'**
  String get currencyTitle;

  /// No description provided for @currencyBody.
  ///
  /// In en, this message translates to:
  /// **'All your prices, sales and reports will use this currency.'**
  String get currencyBody;

  /// No description provided for @currencyChangeNote.
  ///
  /// In en, this message translates to:
  /// **'If you change it later, past records keep their original currency.'**
  String get currencyChangeNote;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// No description provided for @languageBody.
  ///
  /// In en, this message translates to:
  /// **'You can change it at any time in More, under Language.'**
  String get languageBody;

  /// No description provided for @finishSetup.
  ///
  /// In en, this message translates to:
  /// **'Start using MarginMate'**
  String get finishSetup;

  /// No description provided for @invitationsTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited'**
  String get invitationsTitle;

  /// No description provided for @invitationFrom.
  ///
  /// In en, this message translates to:
  /// **'Join {business} as {role}'**
  String invitationFrom(String business, String role);

  /// No description provided for @acceptInvitation.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get acceptInvitation;

  /// No description provided for @invitationAccepted.
  ///
  /// In en, this message translates to:
  /// **'You joined {business}.'**
  String invitationAccepted(String business);

  /// No description provided for @orCreateOwn.
  ///
  /// In en, this message translates to:
  /// **'Or set up your own business'**
  String get orCreateOwn;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get roleStaff;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get navProducts;

  /// No description provided for @navOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get navOrders;

  /// No description provided for @navAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get navAnalytics;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String greeting(String name);

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your business at a glance'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your products to see your stock value, margins and graphs here.'**
  String get dashboardEmptyBody;

  /// No description provided for @possibleProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit if all stock sells'**
  String get possibleProfit;

  /// No description provided for @averageMargin.
  ///
  /// In en, this message translates to:
  /// **'Average margin'**
  String get averageMargin;

  /// No description provided for @averageMarginNote.
  ///
  /// In en, this message translates to:
  /// **'of the selling price, for stock on hand'**
  String get averageMarginNote;

  /// No description provided for @itemsWithoutCost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item without a cost not counted} other{{count} items without a cost not counted}}'**
  String itemsWithoutCost(int count);

  /// No description provided for @stockMovementTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock in and out'**
  String get stockMovementTitle;

  /// No description provided for @stockAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get stockAdded;

  /// No description provided for @stockRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get stockRemoved;

  /// No description provided for @dayCount.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String dayCount(int days);

  /// No description provided for @lastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String lastDays(int days);

  /// No description provided for @noMovementInPeriod.
  ///
  /// In en, this message translates to:
  /// **'Nothing came in or went out in this period. Purchases and stock changes you record will show here.'**
  String get noMovementInPeriod;

  /// No description provided for @stockHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock health'**
  String get stockHealthTitle;

  /// No description provided for @stockValueByCategory.
  ///
  /// In en, this message translates to:
  /// **'Stock value by category'**
  String get stockValueByCategory;

  /// No description provided for @unitsByCategory.
  ///
  /// In en, this message translates to:
  /// **'Units by category'**
  String get unitsByCategory;

  /// No description provided for @otherCategories.
  ///
  /// In en, this message translates to:
  /// **'Other categories'**
  String get otherCategories;

  /// No description provided for @categoriesChartHint.
  ///
  /// In en, this message translates to:
  /// **'Put your products into two or more categories to compare them here.'**
  String get categoriesChartHint;

  /// No description provided for @marginByProduct.
  ///
  /// In en, this message translates to:
  /// **'Margin by product'**
  String get marginByProduct;

  /// No description provided for @highestMargin.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get highestMargin;

  /// No description provided for @lowestMargin.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get lowestMargin;

  /// No description provided for @salesChartsNote.
  ///
  /// In en, this message translates to:
  /// **'Sales and profit graphs will appear here once you can record sales in MarginMate.'**
  String get salesChartsNote;

  /// No description provided for @featureComingTitle.
  ///
  /// In en, this message translates to:
  /// **'{feature} is on its way'**
  String featureComingTitle(String feature);

  /// No description provided for @featureComingBody.
  ///
  /// In en, this message translates to:
  /// **'This part of MarginMate is being built and will arrive in an upcoming update.'**
  String get featureComingBody;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @paymentMethods.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get paymentMethods;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPasswordLabel;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Other devices were signed out.'**
  String get passwordChanged;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutAll.
  ///
  /// In en, this message translates to:
  /// **'Sign out of all devices'**
  String get signOutAll;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of MarginMate on this phone?'**
  String get signOutConfirm;

  /// No description provided for @signOutAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere? You\'ll need to sign in again on every device.'**
  String get signOutAllConfirm;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @pendingInvitations.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get pendingInvitations;

  /// No description provided for @business.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get business;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @statusOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get statusOnline;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get statusOffline;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing data saved on this phone.'**
  String get offlineBanner;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageAmharic.
  ///
  /// In en, this message translates to:
  /// **'አማርኛ'**
  String get languageAmharic;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @noInvitations.
  ///
  /// In en, this message translates to:
  /// **'You have no pending invitations.'**
  String get noInvitations;

  /// No description provided for @noPaymentMethods.
  ///
  /// In en, this message translates to:
  /// **'No payment methods yet.'**
  String get noPaymentMethods;

  /// No description provided for @offlineActionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This needs an internet connection.'**
  String get offlineActionUnavailable;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// No description provided for @addFirstProduct.
  ///
  /// In en, this message translates to:
  /// **'Add your first product'**
  String get addFirstProduct;

  /// No description provided for @newProduct.
  ///
  /// In en, this message translates to:
  /// **'New product'**
  String get newProduct;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProduct;

  /// No description provided for @deleteProduct.
  ///
  /// In en, this message translates to:
  /// **'Delete product'**
  String get deleteProduct;

  /// No description provided for @productNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productNameLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @supplierLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplierLabel;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @noSupplier.
  ///
  /// In en, this message translates to:
  /// **'No supplier'**
  String get noSupplier;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @suppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliers;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @stockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock value'**
  String get stockValue;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcode;

  /// No description provided for @searchProductsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, SKU or barcode'**
  String get searchProductsHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @stockIn.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get stockIn;

  /// No description provided for @stockLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get stockLow;

  /// No description provided for @stockOut.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get stockOut;

  /// No description provided for @archivedFilter.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedFilter;

  /// No description provided for @archivedTag.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedTag;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @productUsage.
  ///
  /// In en, this message translates to:
  /// **'{used} of {max} products on your plan'**
  String productUsage(int used, int max);

  /// No description provided for @noProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get noProductsTitle;

  /// No description provided for @noProductsBody.
  ///
  /// In en, this message translates to:
  /// **'Add the things you sell to track stock, costs and profit.'**
  String get noProductsBody;

  /// No description provided for @noProductsMatch.
  ///
  /// In en, this message translates to:
  /// **'No products match your search or filters.'**
  String get noProductsMatch;

  /// No description provided for @variantsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 variant} other{{count} variants}}'**
  String variantsCount(int count);

  /// No description provided for @productCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No products} =1{1 product} other{{count} products}}'**
  String productCount(int count);

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get unarchive;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @archiveProductConfirm.
  ///
  /// In en, this message translates to:
  /// **'Archive this product? It will be hidden from your list and from sales, but its history is kept.'**
  String get archiveProductConfirm;

  /// No description provided for @deleteProductConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this product? This cannot be undone.'**
  String get deleteProductConfirm;

  /// No description provided for @productSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get productSaved;

  /// No description provided for @productArchived.
  ///
  /// In en, this message translates to:
  /// **'Product archived.'**
  String get productArchived;

  /// No description provided for @productRestored.
  ///
  /// In en, this message translates to:
  /// **'Product restored.'**
  String get productRestored;

  /// No description provided for @productDeleted.
  ///
  /// In en, this message translates to:
  /// **'Product deleted.'**
  String get productDeleted;

  /// No description provided for @sellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get sellingPrice;

  /// No description provided for @purchaseCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost per unit'**
  String get purchaseCostLabel;

  /// No description provided for @purchaseCostHelp.
  ///
  /// In en, this message translates to:
  /// **'What you pay the supplier for one. Used to work out profit.'**
  String get purchaseCostHelp;

  /// No description provided for @avgCost.
  ///
  /// In en, this message translates to:
  /// **'Average cost'**
  String get avgCost;

  /// No description provided for @marginLabel.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get marginLabel;

  /// No description provided for @onHand.
  ///
  /// In en, this message translates to:
  /// **'On hand'**
  String get onHand;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @reserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get reserved;

  /// No description provided for @onHandCount.
  ///
  /// In en, this message translates to:
  /// **'{count} on hand'**
  String onHandCount(String count);

  /// No description provided for @unitsInStock.
  ///
  /// In en, this message translates to:
  /// **'{count} units in stock'**
  String unitsInStock(String count);

  /// No description provided for @lowStockThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert at'**
  String get lowStockThresholdLabel;

  /// No description provided for @lowStockThresholdHelp.
  ///
  /// In en, this message translates to:
  /// **'Warn me when stock falls to this number.'**
  String get lowStockThresholdHelp;

  /// No description provided for @skuLabel.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get skuLabel;

  /// No description provided for @barcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcodeLabel;

  /// No description provided for @initialStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity in stock now'**
  String get initialStockLabel;

  /// No description provided for @initialStockHelp.
  ///
  /// In en, this message translates to:
  /// **'Units you already have. Recorded as opening stock, not as a purchase.'**
  String get initialStockHelp;

  /// No description provided for @hasVariantsToggle.
  ///
  /// In en, this message translates to:
  /// **'This product has variants (size, colour…)'**
  String get hasVariantsToggle;

  /// No description provided for @variantsProOnly.
  ///
  /// In en, this message translates to:
  /// **'Variants are included in the Pro plan.'**
  String get variantsProOnly;

  /// No description provided for @variantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Variants'**
  String get variantsTitle;

  /// No description provided for @variantLabel.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get variantLabel;

  /// No description provided for @variantNumber.
  ///
  /// In en, this message translates to:
  /// **'Variant {number}'**
  String variantNumber(int number);

  /// No description provided for @variantNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Variant name'**
  String get variantNameLabel;

  /// No description provided for @variantNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Red / M'**
  String get variantNameHint;

  /// No description provided for @addVariant.
  ///
  /// In en, this message translates to:
  /// **'Add variant'**
  String get addVariant;

  /// No description provided for @editVariant.
  ///
  /// In en, this message translates to:
  /// **'Edit variant'**
  String get editVariant;

  /// No description provided for @removeVariant.
  ///
  /// In en, this message translates to:
  /// **'Remove variant'**
  String get removeVariant;

  /// No description provided for @deleteVariant.
  ///
  /// In en, this message translates to:
  /// **'Delete variant'**
  String get deleteVariant;

  /// No description provided for @deleteVariantConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this variant? This cannot be undone.'**
  String get deleteVariantConfirm;

  /// No description provided for @variantDeleted.
  ///
  /// In en, this message translates to:
  /// **'Variant deleted.'**
  String get variantDeleted;

  /// No description provided for @defaultVariantTag.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get defaultVariantTag;

  /// No description provided for @editVariantsHint.
  ///
  /// In en, this message translates to:
  /// **'To change prices or codes, open each variant from the product page.'**
  String get editVariantsHint;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount like 250 or 249.50.'**
  String get invalidAmount;

  /// No description provided for @invalidUnitCost.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount with up to 4 decimals.'**
  String get invalidUnitCost;

  /// No description provided for @invalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number.'**
  String get invalidQuantity;

  /// No description provided for @invalidProductCode.
  ///
  /// In en, this message translates to:
  /// **'Use letters, numbers and - _ . / only (max 64).'**
  String get invalidProductCode;

  /// No description provided for @adjustStock.
  ///
  /// In en, this message translates to:
  /// **'Adjust stock'**
  String get adjustStock;

  /// No description provided for @adjustAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get adjustAdd;

  /// No description provided for @adjustRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get adjustRemove;

  /// No description provided for @adjustCount.
  ///
  /// In en, this message translates to:
  /// **'Set count'**
  String get adjustCount;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// No description provided for @countedQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Counted quantity'**
  String get countedQuantityLabel;

  /// No description provided for @currentOnHand.
  ///
  /// In en, this message translates to:
  /// **'Now on hand: {count}'**
  String currentOnHand(String count);

  /// No description provided for @onHandAfter.
  ///
  /// In en, this message translates to:
  /// **'On hand after: {count}'**
  String onHandAfter(String count);

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reasonLabel;

  /// No description provided for @reason_DAMAGED.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get reason_DAMAGED;

  /// No description provided for @reason_LOST.
  ///
  /// In en, this message translates to:
  /// **'Lost or stolen'**
  String get reason_LOST;

  /// No description provided for @reason_COUNT_CORRECTION.
  ///
  /// In en, this message translates to:
  /// **'Count correction'**
  String get reason_COUNT_CORRECTION;

  /// No description provided for @reason_FOUND.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get reason_FOUND;

  /// No description provided for @reason_OTHER.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reason_OTHER;

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// No description provided for @stockAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Stock updated.'**
  String get stockAdjusted;

  /// No description provided for @stockUnchanged.
  ///
  /// In en, this message translates to:
  /// **'The count matches what was recorded. Nothing changed.'**
  String get stockUnchanged;

  /// No description provided for @stockHistory.
  ///
  /// In en, this message translates to:
  /// **'Stock history'**
  String get stockHistory;

  /// No description provided for @noMovements.
  ///
  /// In en, this message translates to:
  /// **'No stock changes yet.'**
  String get noMovements;

  /// No description provided for @byName.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String byName(String name);

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @movement_INITIAL.
  ///
  /// In en, this message translates to:
  /// **'Opening stock'**
  String get movement_INITIAL;

  /// No description provided for @movement_PURCHASE.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get movement_PURCHASE;

  /// No description provided for @movement_SALE.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get movement_SALE;

  /// No description provided for @movement_RETURN.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get movement_RETURN;

  /// No description provided for @movement_ADJUSTMENT.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get movement_ADJUSTMENT;

  /// No description provided for @movement_TRANSFER.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get movement_TRANSFER;

  /// No description provided for @recordPurchase.
  ///
  /// In en, this message translates to:
  /// **'Record purchase'**
  String get recordPurchase;

  /// No description provided for @itemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsTitle;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeItem;

  /// No description provided for @unitCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost per unit'**
  String get unitCostLabel;

  /// No description provided for @lineTotal.
  ///
  /// In en, this message translates to:
  /// **'Line total'**
  String get lineTotal;

  /// No description provided for @totalCost.
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get totalCost;

  /// No description provided for @paidNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount paid now'**
  String get paidNowLabel;

  /// No description provided for @paidNowHelp.
  ///
  /// In en, this message translates to:
  /// **'Money paid to the supplier. Leave empty if you will pay later.'**
  String get paidNowHelp;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get paymentMethodLabel;

  /// No description provided for @referenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get referenceLabel;

  /// No description provided for @purchaseNeedsItems.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item.'**
  String get purchaseNeedsItems;

  /// No description provided for @paidMoreThanTotal.
  ///
  /// In en, this message translates to:
  /// **'The amount paid is more than the total cost.'**
  String get paidMoreThanTotal;

  /// No description provided for @purchaseSaved.
  ///
  /// In en, this message translates to:
  /// **'Purchase {poNumber} saved. Stock updated.'**
  String purchaseSaved(String poNumber);

  /// No description provided for @noPurchases.
  ///
  /// In en, this message translates to:
  /// **'No purchases yet'**
  String get noPurchases;

  /// No description provided for @noPurchasesBody.
  ///
  /// In en, this message translates to:
  /// **'Record stock you buy from suppliers to keep your costs and profit accurate.'**
  String get noPurchasesBody;

  /// No description provided for @balanceDue.
  ///
  /// In en, this message translates to:
  /// **'Still to pay'**
  String get balanceDue;

  /// No description provided for @amountPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get amountPaid;

  /// No description provided for @stockValueAtCost.
  ///
  /// In en, this message translates to:
  /// **'Value of stock on hand at average cost'**
  String get stockValueAtCost;

  /// No description provided for @stockValueExplain.
  ///
  /// In en, this message translates to:
  /// **'Calculated from your purchase costs. Items with stock below zero are not counted until they are corrected.'**
  String get stockValueExplain;

  /// No description provided for @negativeStockNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item has stock below zero. Count it and adjust the stock.} other{{count} items have stock below zero. Count them and adjust the stock.}}'**
  String negativeStockNote(int count);

  /// No description provided for @missingCostNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item in stock has no cost yet, so its value is zero.} other{{count} items in stock have no cost yet, so their value is zero.}}'**
  String missingCostNote(int count);

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @categoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryNameLabel;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get noCategories;

  /// No description provided for @noCategoriesBody.
  ///
  /// In en, this message translates to:
  /// **'Group products, for example \"Dresses\" or \"Shoes\".'**
  String get noCategoriesBody;

  /// No description provided for @deleteCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this category? Its products will have no category.'**
  String get deleteCategoryConfirm;

  /// No description provided for @addSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get addSupplier;

  /// No description provided for @editSupplier.
  ///
  /// In en, this message translates to:
  /// **'Edit supplier'**
  String get editSupplier;

  /// No description provided for @supplierNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier name'**
  String get supplierNameLabel;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// No description provided for @noSuppliers.
  ///
  /// In en, this message translates to:
  /// **'No suppliers yet'**
  String get noSuppliers;

  /// No description provided for @noSuppliersBody.
  ///
  /// In en, this message translates to:
  /// **'Save the people and shops you buy from.'**
  String get noSuppliersBody;

  /// No description provided for @deleteSupplierConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this supplier? Past purchases keep their name.'**
  String get deleteSupplierConfirm;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode'**
  String get scanTitle;

  /// No description provided for @enterCodeManually.
  ///
  /// In en, this message translates to:
  /// **'Or type the code'**
  String get enterCodeManually;

  /// No description provided for @codeInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode or SKU'**
  String get codeInputLabel;

  /// No description provided for @find.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get find;

  /// No description provided for @useCode.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get useCode;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t available. Allow camera access in Settings, or type the code below.'**
  String get cameraUnavailable;

  /// No description provided for @productNotFoundForCode.
  ///
  /// In en, this message translates to:
  /// **'No product has the code {code}.'**
  String productNotFoundForCode(String code);

  /// No description provided for @addWithCode.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addWithCode;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This no longer exists. It may have been deleted.'**
  String get errorNotFound;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do that.'**
  String get errorForbidden;

  /// No description provided for @errorDuplicateSku.
  ///
  /// In en, this message translates to:
  /// **'Another product already uses this SKU.'**
  String get errorDuplicateSku;

  /// No description provided for @errorDuplicateBarcode.
  ///
  /// In en, this message translates to:
  /// **'Another product already uses this barcode.'**
  String get errorDuplicateBarcode;

  /// No description provided for @errorDuplicateName.
  ///
  /// In en, this message translates to:
  /// **'That name is already used.'**
  String get errorDuplicateName;

  /// No description provided for @errorHasHistory.
  ///
  /// In en, this message translates to:
  /// **'This has sales, purchases or stock history, so it can\'t be deleted. Archive it instead.'**
  String get errorHasHistory;

  /// No description provided for @errorInsufficientStock.
  ///
  /// In en, this message translates to:
  /// **'There is not enough stock for that.'**
  String get errorInsufficientStock;

  /// No description provided for @errorTryAgain.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Please try again.'**
  String get errorTryAgain;

  /// No description provided for @errorUnsupportedFile.
  ///
  /// In en, this message translates to:
  /// **'Use a JPG, PNG or WebP photo.'**
  String get errorUnsupportedFile;

  /// No description provided for @errorFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That photo is too large (5 MB at most).'**
  String get errorFileTooLarge;

  /// No description provided for @errorFeatureNotInPlan.
  ///
  /// In en, this message translates to:
  /// **'This feature isn\'t included in your plan.'**
  String get errorFeatureNotInPlan;

  /// No description provided for @errorRuleViolation.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t allowed here. Check the values and try again.'**
  String get errorRuleViolation;

  /// No description provided for @errorAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'This was already saved. Pull down to refresh.'**
  String get errorAlreadySaved;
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
      <String>['am', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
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
