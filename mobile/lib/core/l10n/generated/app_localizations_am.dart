// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appName => 'MarginMate';

  @override
  String get tagline => 'ንግድዎ። ቁጥሮችዎ። እድገትዎ።';

  @override
  String get continueButton => 'ቀጥል';

  @override
  String get back => 'ተመለስ';

  @override
  String get cancel => 'ሰርዝ';

  @override
  String get save => 'አስቀምጥ';

  @override
  String get retry => 'እንደገና ይሞክሩ';

  @override
  String get optional => 'አማራጭ';

  @override
  String get loading => 'በመጫን ላይ…';

  @override
  String get errorGeneric => 'የሆነ ችግር ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get errorNetwork =>
      'ከMarginMate ጋር መገናኘት አልተቻለም። ኢንተርኔትዎን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get errorSessionExpired => 'ክፍለ ጊዜዎ አብቅቷል። እባክዎ እንደገና ይግቡ።';

  @override
  String get errorInvalidCredentials => 'ኢሜይል ወይም የይለፍ ቃል ትክክል አይደለም።';

  @override
  String get errorEmailInUse => 'በዚህ ኢሜይል የተከፈተ መለያ አለ። ለመግባት ይሞክሩ።';

  @override
  String get errorInvalidCode => 'ኮዱ ትክክል አይደለም ወይም ጊዜው አልፎበታል።';

  @override
  String errorInvalidCodeAttempts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ሙከራዎች ቀርተዋል።',
      one: '1 ሙከራ ቀርቷል።',
      zero: 'ሙከራ አልቀረም — አዲስ ኮድ ይጠይቁ።',
    );
    return 'ኮዱ ትክክል አይደለም። $_temp0';
  }

  @override
  String get errorTooManyRequests => 'በጣም ብዙ ሙከራዎች። እባክዎ ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get errorAccountDisabled => 'ይህ መለያ ታግዷል። ድጋፍ ሰጪዎችን ያነጋግሩ።';

  @override
  String get errorValidation => 'እባክዎ የተመለከቱትን መስኮች ያረጋግጡ።';

  @override
  String get errorPlanLimit => 'የዕቅድዎ ገደብ ደርሷል። ተጨማሪ ለማከል ዕቅድዎን ያሳድጉ።';

  @override
  String get errorPasswordIncorrect => 'የአሁኑ የይለፍ ቃልዎ ትክክል አይደለም።';

  @override
  String get errorEmailNotVerified => 'መጀመሪያ የኢሜይል አድራሻዎን ያረጋግጡ።';

  @override
  String get errorConflict => 'ይህ በሌላ መሳሪያ ላይ ተቀይሯል። አድሰው እንደገና ይሞክሩ።';

  @override
  String get errorAlreadyVerified => 'ኢሜይልዎ አስቀድሞ ተረጋግጧል።';

  @override
  String get fieldRequired => 'ይህ መስክ ያስፈልጋል።';

  @override
  String get invalidEmail => 'ትክክለኛ የኢሜይል አድራሻ ያስገቡ።';

  @override
  String get passwordTooShort => 'ቢያንስ 8 ፊደላት ይጠቀሙ።';

  @override
  String get passwordsDoNotMatch => 'የይለፍ ቃሎቹ አይመሳሰሉም።';

  @override
  String get invalidName => 'ቢያንስ 2 ፊደላት ያስገቡ።';

  @override
  String get invalidCode => 'ባለ 6 አሃዝ ኮዱን ያስገቡ።';

  @override
  String get invalidPhone => 'ትክክለኛ ስልክ ቁጥር ያስገቡ።';

  @override
  String get welcomeTitle => 'እውነተኛ ትርፍዎን ይወቁ';

  @override
  String get welcomeBody =>
      'ዕቃ፣ ሽያጭ፣ ትዕዛዝ፣ ደንበኞችንና ወጪዎችን ይከታተሉ — ያለ ኢንተርኔትም ጭምር።';

  @override
  String get createAccount => 'መለያ ይክፈቱ';

  @override
  String get signIn => 'ይግቡ';

  @override
  String get haveAccount => 'መለያ አለዎት? ይግቡ';

  @override
  String get noAccount => 'ለMarginMate አዲስ ነዎት? መለያ ይክፈቱ';

  @override
  String get registerTitle => 'መለያዎን ይክፈቱ';

  @override
  String get fullNameLabel => 'ሙሉ ስም';

  @override
  String get emailLabel => 'ኢሜይል';

  @override
  String get passwordLabel => 'የይለፍ ቃል';

  @override
  String get passwordHint => 'ቢያንስ 8 ፊደላት';

  @override
  String get phoneLabel => 'ስልክ ቁጥር';

  @override
  String get showPassword => 'የይለፍ ቃሉን አሳይ';

  @override
  String get hidePassword => 'የይለፍ ቃሉን ደብቅ';

  @override
  String get loginTitle => 'እንኳን ደህና መጡ';

  @override
  String get forgotPasswordLink => 'የይለፍ ቃል ረሱ?';

  @override
  String get forgotTitle => 'የይለፍ ቃልዎን ይቀይሩ';

  @override
  String get forgotBody => 'ኢሜይልዎን ያስገቡ። ባለ 6 አሃዝ ኮድ እንልክልዎታለን።';

  @override
  String get sendCode => 'ኮድ ላክ';

  @override
  String get resetTitle => 'ኮዱን ያስገቡ';

  @override
  String resetBody(String email) {
    return 'ለ$email መለያ ካለ ባለ 6 አሃዝ ኮድ ልከናል። ኮዱ በ15 ደቂቃ ውስጥ ያገለግላል።';
  }

  @override
  String get codeLabel => 'ባለ 6 አሃዝ ኮድ';

  @override
  String get newPasswordLabel => 'አዲስ የይለፍ ቃል';

  @override
  String get confirmPasswordLabel => 'አዲሱን የይለፍ ቃል ያረጋግጡ';

  @override
  String get resetButton => 'አዲስ የይለፍ ቃል አስቀምጥ';

  @override
  String get passwordResetSuccess => 'የይለፍ ቃል ተቀይሯል። በአዲሱ የይለፍ ቃል ይግቡ።';

  @override
  String get resendCode => 'አዲስ ኮድ ላክ';

  @override
  String get codeResent => 'አዲስ ኮድ ተልኳል።';

  @override
  String get verifyEmailTitle => 'ኢሜይልዎን ያረጋግጡ';

  @override
  String verifyEmailBody(String email) {
    return 'ወደ $email ባለ 6 አሃዝ ኮድ ልከናል።';
  }

  @override
  String get verifyButton => 'አረጋግጥ';

  @override
  String get emailVerifiedSuccess => 'ኢሜይል ተረጋግጧል።';

  @override
  String get verifyBannerText => 'መለያዎን ለመጠበቅ ኢሜይልዎን ያረጋግጡ።';

  @override
  String get verifyNow => 'አረጋግጥ';

  @override
  String onboardingStep(int current, int total) {
    return 'ደረጃ $current ከ$total';
  }

  @override
  String get businessSetupTitle => 'ስለ ንግድዎ ይንገሩን';

  @override
  String get businessSetupBody => 'እነዚህን በኋላ በቅንብሮች ውስጥ መቀየር ይችላሉ።';

  @override
  String get businessNameLabel => 'የንግድ ስም';

  @override
  String get businessTypeLabel => 'ምን ይሸጣሉ?';

  @override
  String get countryLabel => 'አገር';

  @override
  String get businessType_CLOTHING => 'አልባሳት';

  @override
  String get businessType_COSMETICS => 'የውበት ምርቶች';

  @override
  String get businessType_PERFUME => 'ሽቶ';

  @override
  String get businessType_SHOES_BAGS => 'ጫማና ቦርሳ';

  @override
  String get businessType_ELECTRONICS => 'ኤሌክትሮኒክስ';

  @override
  String get businessType_RETAIL_SHOP => 'ሱቅ';

  @override
  String get businessType_FOOD => 'ምግብ';

  @override
  String get businessType_HOME_BUSINESS => 'የቤት ውስጥ ንግድ';

  @override
  String get businessType_OTHER => 'ሌላ';

  @override
  String get country_ET => 'ኢትዮጵያ';

  @override
  String get country_KE => 'ኬንያ';

  @override
  String get country_UG => 'ዩጋንዳ';

  @override
  String get country_TZ => 'ታንዛኒያ';

  @override
  String get country_RW => 'ሩዋንዳ';

  @override
  String get country_NG => 'ናይጄሪያ';

  @override
  String get country_GH => 'ጋና';

  @override
  String get country_ZA => 'ደቡብ አፍሪካ';

  @override
  String get country_AE => 'የተባበሩት አረብ ኤምሬትስ';

  @override
  String get country_SA => 'ሳዑዲ አረቢያ';

  @override
  String get country_US => 'አሜሪካ';

  @override
  String get country_GB => 'ዩናይትድ ኪንግደም';

  @override
  String get currencyTitle => 'የትኛውን ገንዘብ ይጠቀማሉ?';

  @override
  String get currencyBody => 'ሁሉም ዋጋዎች፣ ሽያጮችና ሪፖርቶች ይህን ገንዘብ ይጠቀማሉ።';

  @override
  String get currencyChangeNote => 'በኋላ ቢቀይሩት የቀድሞ መዝገቦች የመጀመሪያ ገንዘባቸውን ይይዛሉ።';

  @override
  String get languageTitle => 'ቋንቋ ይምረጡ';

  @override
  String get languageBody => 'በማንኛውም ጊዜ «ተጨማሪ» ውስጥ «ቋንቋ» በሚለው መቀየር ይችላሉ።';

  @override
  String get finishSetup => 'MarginMateን መጠቀም ይጀምሩ';

  @override
  String get invitationsTitle => 'ተጋብዘዋል';

  @override
  String invitationFrom(String business, String role) {
    return '$businessን እንደ $role ይቀላቀሉ';
  }

  @override
  String get acceptInvitation => 'ተቀላቀል';

  @override
  String invitationAccepted(String business) {
    return '$businessን ተቀላቅለዋል።';
  }

  @override
  String get orCreateOwn => 'ወይም የራስዎን ንግድ ያደራጁ';

  @override
  String get roleOwner => 'ባለቤት';

  @override
  String get roleManager => 'ሥራ አስኪያጅ';

  @override
  String get roleStaff => 'ሠራተኛ';

  @override
  String get navHome => 'መነሻ';

  @override
  String get navProducts => 'ምርቶች';

  @override
  String get navOrders => 'ትዕዛዞች';

  @override
  String get navAnalytics => 'ትንተና';

  @override
  String get navMore => 'ተጨማሪ';

  @override
  String greeting(String name) {
    return 'ሰላም፣ $name';
  }

  @override
  String get dashboardEmptyTitle => 'ንግድዎ በአንድ እይታ';

  @override
  String get dashboardEmptyBody =>
      'ምርቶችን ሲያክሉና ሽያጭ ሲመዘግቡ ሽያጭ፣ ትርፍ፣ ወጪና ዕቃ እዚህ ይታያሉ።';

  @override
  String featureComingTitle(String feature) {
    return '$feature በቅርቡ ይመጣል';
  }

  @override
  String get featureComingBody =>
      'ይህ የMarginMate ክፍል በመገንባት ላይ ነው፤ በሚቀጥለው ማሻሻያ ይመጣል።';

  @override
  String get profile => 'መገለጫ';

  @override
  String get editProfile => 'መገለጫ አስተካክል';

  @override
  String get profileSaved => 'መገለጫ ተቀምጧል።';

  @override
  String get paymentMethods => 'የክፍያ ዘዴዎች';

  @override
  String get language => 'ቋንቋ';

  @override
  String get changePassword => 'የይለፍ ቃል ቀይር';

  @override
  String get currentPasswordLabel => 'የአሁኑ የይለፍ ቃል';

  @override
  String get passwordChanged => 'የይለፍ ቃል ተቀይሯል። ሌሎች መሳሪያዎች ወጥተዋል።';

  @override
  String get signOut => 'ውጣ';

  @override
  String get signOutAll => 'ከሁሉም መሳሪያዎች ውጣ';

  @override
  String get signOutConfirm => 'በዚህ ስልክ ከMarginMate ይውጡ?';

  @override
  String get signOutAllConfirm =>
      'ከሁሉም ቦታ ይውጡ? በሁሉም መሳሪያዎች ላይ እንደገና መግባት ያስፈልግዎታል።';

  @override
  String appVersion(String version) {
    return 'ስሪት $version';
  }

  @override
  String get pendingInvitations => 'ግብዣዎች';

  @override
  String get business => 'ንግድ';

  @override
  String get account => 'መለያ';

  @override
  String get statusOnline => 'መስመር ላይ';

  @override
  String get statusOffline => 'ከመስመር ውጭ';

  @override
  String get offlineBanner => 'ከመስመር ውጭ ነዎት። በዚህ ስልክ የተቀመጠ መረጃ እየታየ ነው።';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get inactive => 'ያልነቃ';

  @override
  String get noInvitations => 'ምንም በመጠባበቅ ላይ ያለ ግብዣ የለዎትም።';

  @override
  String get noPaymentMethods => 'እስካሁን ምንም የክፍያ ዘዴ የለም።';

  @override
  String get offlineActionUnavailable => 'ይህ የኢንተርኔት ግንኙነት ይፈልጋል።';
}
