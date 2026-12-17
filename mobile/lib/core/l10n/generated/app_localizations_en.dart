// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'MarginMate';

  @override
  String get tagline => 'Your business. Your numbers. Your growth.';

  @override
  String get continueButton => 'Continue';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Try again';

  @override
  String get optional => 'Optional';

  @override
  String get loading => 'Loading…';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork =>
      'No connection to MarginMate. Check your internet and try again.';

  @override
  String get errorSessionExpired => 'Your session ended. Please sign in again.';

  @override
  String get errorInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get errorEmailInUse =>
      'An account with this email already exists. Try signing in.';

  @override
  String get errorInvalidCode => 'The code is incorrect or has expired.';

  @override
  String errorInvalidCodeAttempts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attempts left.',
      one: '1 attempt left.',
      zero: 'No attempts left — request a new code.',
    );
    return 'The code is incorrect. $_temp0';
  }

  @override
  String get errorTooManyRequests =>
      'Too many attempts. Please wait a minute and try again.';

  @override
  String get errorAccountDisabled =>
      'This account is disabled. Contact support.';

  @override
  String get errorValidation => 'Please check the highlighted fields.';

  @override
  String get errorPlanLimit =>
      'Your plan\'s limit is reached. Upgrade to add more.';

  @override
  String get errorPasswordIncorrect => 'Your current password is incorrect.';

  @override
  String get errorEmailNotVerified => 'Verify your email address first.';

  @override
  String get errorConflict =>
      'This was changed on another device. Refresh and try again.';

  @override
  String get errorAlreadyVerified => 'Your email is already verified.';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get invalidName => 'Enter at least 2 characters.';

  @override
  String get invalidCode => 'Enter the 6-digit code.';

  @override
  String get invalidPhone => 'Enter a valid phone number.';

  @override
  String get welcomeTitle => 'Know your real profit';

  @override
  String get welcomeBody =>
      'Track stock, sales, orders, customers and expenses — even without internet.';

  @override
  String get createAccount => 'Create account';

  @override
  String get signIn => 'Sign in';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get noAccount => 'New to MarginMate? Create an account';

  @override
  String get registerTitle => 'Create your account';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get forgotTitle => 'Reset your password';

  @override
  String get forgotBody => 'Enter your email. We\'ll send you a 6-digit code.';

  @override
  String get sendCode => 'Send code';

  @override
  String get resetTitle => 'Enter the code';

  @override
  String resetBody(String email) {
    return 'If an account exists for $email, we sent it a 6-digit code. It expires in 15 minutes.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Confirm new password';

  @override
  String get resetButton => 'Set new password';

  @override
  String get passwordResetSuccess =>
      'Password changed. Sign in with your new password.';

  @override
  String get resendCode => 'Send a new code';

  @override
  String get codeResent => 'A new code is on its way.';

  @override
  String get verifyEmailTitle => 'Verify your email';

  @override
  String verifyEmailBody(String email) {
    return 'We sent a 6-digit code to $email.';
  }

  @override
  String get verifyButton => 'Verify';

  @override
  String get emailVerifiedSuccess => 'Email verified.';

  @override
  String get verifyBannerText => 'Verify your email to protect your account.';

  @override
  String get verifyNow => 'Verify';

  @override
  String onboardingStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get businessSetupTitle => 'Tell us about your business';

  @override
  String get businessSetupBody => 'You can change these later in Settings.';

  @override
  String get businessNameLabel => 'Business name';

  @override
  String get businessTypeLabel => 'What do you sell?';

  @override
  String get countryLabel => 'Country';

  @override
  String get businessType_CLOTHING => 'Clothing';

  @override
  String get businessType_COSMETICS => 'Cosmetics';

  @override
  String get businessType_PERFUME => 'Perfume';

  @override
  String get businessType_SHOES_BAGS => 'Shoes & bags';

  @override
  String get businessType_ELECTRONICS => 'Electronics';

  @override
  String get businessType_RETAIL_SHOP => 'Retail shop';

  @override
  String get businessType_FOOD => 'Food';

  @override
  String get businessType_HOME_BUSINESS => 'Home business';

  @override
  String get businessType_OTHER => 'Other';

  @override
  String get country_ET => 'Ethiopia';

  @override
  String get country_KE => 'Kenya';

  @override
  String get country_UG => 'Uganda';

  @override
  String get country_TZ => 'Tanzania';

  @override
  String get country_RW => 'Rwanda';

  @override
  String get country_NG => 'Nigeria';

  @override
  String get country_GH => 'Ghana';

  @override
  String get country_ZA => 'South Africa';

  @override
  String get country_AE => 'United Arab Emirates';

  @override
  String get country_SA => 'Saudi Arabia';

  @override
  String get country_US => 'United States';

  @override
  String get country_GB => 'United Kingdom';

  @override
  String get currencyTitle => 'Which currency do you use?';

  @override
  String get currencyBody =>
      'All your prices, sales and reports will use this currency.';

  @override
  String get currencyChangeNote =>
      'If you change it later, past records keep their original currency.';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageBody =>
      'You can change it at any time in More, under Language.';

  @override
  String get finishSetup => 'Start using MarginMate';

  @override
  String get invitationsTitle => 'You\'ve been invited';

  @override
  String invitationFrom(String business, String role) {
    return 'Join $business as $role';
  }

  @override
  String get acceptInvitation => 'Join';

  @override
  String invitationAccepted(String business) {
    return 'You joined $business.';
  }

  @override
  String get orCreateOwn => 'Or set up your own business';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleStaff => 'Staff';

  @override
  String get navHome => 'Home';

  @override
  String get navProducts => 'Products';

  @override
  String get navOrders => 'Orders';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navMore => 'More';

  @override
  String greeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get dashboardEmptyTitle => 'Your business at a glance';

  @override
  String get dashboardEmptyBody =>
      'Sales, profit, expenses and stock will appear here once you add products and record sales.';

  @override
  String featureComingTitle(String feature) {
    return '$feature is on its way';
  }

  @override
  String get featureComingBody =>
      'This part of MarginMate is being built and will arrive in an upcoming update.';

  @override
  String get profile => 'Profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get paymentMethods => 'Payment methods';

  @override
  String get language => 'Language';

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPasswordLabel => 'Current password';

  @override
  String get passwordChanged =>
      'Password changed. Other devices were signed out.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutAll => 'Sign out of all devices';

  @override
  String get signOutConfirm => 'Sign out of MarginMate on this phone?';

  @override
  String get signOutAllConfirm =>
      'Sign out everywhere? You\'ll need to sign in again on every device.';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get pendingInvitations => 'Invitations';

  @override
  String get business => 'Business';

  @override
  String get account => 'Account';

  @override
  String get statusOnline => 'Online';

  @override
  String get statusOffline => 'Offline';

  @override
  String get offlineBanner =>
      'You\'re offline. Showing data saved on this phone.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get inactive => 'Inactive';

  @override
  String get noInvitations => 'You have no pending invitations.';

  @override
  String get noPaymentMethods => 'No payment methods yet.';

  @override
  String get offlineActionUnavailable => 'This needs an internet connection.';
}
