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
      'የክምችት ዋጋን፣ የትርፍ ህዳግንና ግራፎችን እዚህ ለማየት ምርቶችዎን ይጨምሩ።';

  @override
  String get possibleProfit => 'ሁሉም ክምችት ቢሸጥ የሚገኝ ትርፍ';

  @override
  String get averageMargin => 'አማካይ የትርፍ ህዳግ';

  @override
  String get averageMarginNote => 'ከመሸጫ ዋጋ፣ በእጅ ላለ ክምችት';

  @override
  String itemsWithoutCost(int count) {
    return 'ወጪ የሌላቸው $count ዕቃዎች አልተቆጠሩም';
  }

  @override
  String get stockMovementTitle => 'የገባና የወጣ ክምችት';

  @override
  String get stockAdded => 'የገባ';

  @override
  String get stockRemoved => 'የወጣ';

  @override
  String dayCount(int days) {
    return '$days ቀናት';
  }

  @override
  String lastDays(int days) {
    return 'ያለፉት $days ቀናት';
  }

  @override
  String get noMovementInPeriod =>
      'በዚህ ጊዜ ውስጥ የገባ ወይም የወጣ ክምችት የለም። የሚመዘግቧቸው ግዢዎችና የክምችት ለውጦች እዚህ ይታያሉ።';

  @override
  String get stockHealthTitle => 'የክምችት ሁኔታ';

  @override
  String get stockValueByCategory => 'የክምችት ዋጋ በምድብ';

  @override
  String get unitsByCategory => 'የዕቃ ብዛት በምድብ';

  @override
  String get otherCategories => 'ሌሎች ምድቦች';

  @override
  String get categoriesChartHint =>
      'እዚህ ለማነጻጸር ምርቶችዎን በሁለት ወይም ከዚያ በላይ ምድቦች ይመድቡ።';

  @override
  String get marginByProduct => 'የትርፍ ህዳግ በምርት';

  @override
  String get highestMargin => 'ከፍተኛ';

  @override
  String get lowestMargin => 'ዝቅተኛ';

  @override
  String get salesChartsNote =>
      'በMarginMate ሽያጭ መመዝገብ ሲቻል የሽያጭና የትርፍ ግራፎች እዚህ ይታያሉ።';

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

  @override
  String get addProduct => 'ምርት ጨምር';

  @override
  String get addFirstProduct => 'የመጀመሪያ ምርትዎን ይጨምሩ';

  @override
  String get newProduct => 'አዲስ ምርት';

  @override
  String get editProduct => 'ምርት አስተካክል';

  @override
  String get deleteProduct => 'ምርት ሰርዝ';

  @override
  String get productNameLabel => 'የምርት ስም';

  @override
  String get descriptionLabel => 'መግለጫ';

  @override
  String get categoryLabel => 'ምድብ';

  @override
  String get supplierLabel => 'አቅራቢ';

  @override
  String get noCategory => 'ምድብ የለም';

  @override
  String get noSupplier => 'አቅራቢ የለም';

  @override
  String get categories => 'ምድቦች';

  @override
  String get suppliers => 'አቅራቢዎች';

  @override
  String get purchases => 'ግዢዎች';

  @override
  String get stockValue => 'የክምችት ዋጋ';

  @override
  String get scanBarcode => 'ባርኮድ ስካን አድርግ';

  @override
  String get searchProductsHint => 'በስም፣ በSKU ወይም በባርኮድ ይፈልጉ';

  @override
  String get clearSearch => 'ፍለጋውን አጽዳ';

  @override
  String get filterAll => 'ሁሉም';

  @override
  String get stockIn => 'በክምችት አለ';

  @override
  String get stockLow => 'ክምችት ዝቅተኛ';

  @override
  String get stockOut => 'ክምችት አልቋል';

  @override
  String get archivedFilter => 'በማህደር የተቀመጡ';

  @override
  String get archivedTag => 'በማህደር';

  @override
  String get allCategories => 'ሁሉም ምድቦች';

  @override
  String productUsage(int used, int max) {
    return 'በዕቅድዎ ከ$max ምርቶች $used ተጠቅመዋል';
  }

  @override
  String get noProductsTitle => 'እስካሁን ምርት የለም';

  @override
  String get noProductsBody => 'ክምችትን፣ ወጪንና ትርፍን ለመከታተል የሚሸጡትን ዕቃዎች ይጨምሩ።';

  @override
  String get noProductsMatch => 'ከፍለጋዎ ወይም ከማጣሪያዎ ጋር የሚዛመድ ምርት የለም።';

  @override
  String variantsCount(int count) {
    return '$count ዓይነቶች';
  }

  @override
  String productCount(int count) {
    return '$count ምርቶች';
  }

  @override
  String get archive => 'በማህደር አስቀምጥ';

  @override
  String get unarchive => 'መልስ';

  @override
  String get delete => 'ሰርዝ';

  @override
  String get rename => 'ስም ቀይር';

  @override
  String get archiveProductConfirm =>
      'ይህን ምርት በማህደር ያስቀምጡ? ከዝርዝርዎና ከሽያጭ ይደበቃል፤ ታሪኩ ግን ይቀመጣል።';

  @override
  String get deleteProductConfirm => 'ይህን ምርት ይሰርዙ? ይህ ሊመለስ አይችልም።';

  @override
  String get productSaved => 'ተቀምጧል።';

  @override
  String get productArchived => 'ምርቱ በማህደር ተቀምጧል።';

  @override
  String get productRestored => 'ምርቱ ተመልሷል።';

  @override
  String get productDeleted => 'ምርቱ ተሰርዟል።';

  @override
  String get sellingPrice => 'የመሸጫ ዋጋ';

  @override
  String get purchaseCostLabel => 'የአንድ ዕቃ ወጪ';

  @override
  String get purchaseCostHelp => 'ለአንዱ ለአቅራቢው የሚከፍሉት። ትርፍን ለማስላት ያገለግላል።';

  @override
  String get avgCost => 'አማካይ ወጪ';

  @override
  String get marginLabel => 'የትርፍ ህዳግ';

  @override
  String get onHand => 'በእጅ ያለ';

  @override
  String get available => 'የሚገኝ';

  @override
  String get reserved => 'የተያዘ';

  @override
  String onHandCount(String count) {
    return '$count በእጅ';
  }

  @override
  String unitsInStock(String count) {
    return '$count ዕቃዎች በክምችት';
  }

  @override
  String get lowStockThresholdLabel => 'ዝቅተኛ ክምችት ማሳወቂያ በ';

  @override
  String get lowStockThresholdHelp => 'ክምችት ወደዚህ ቁጥር ሲወርድ አሳውቀኝ።';

  @override
  String get skuLabel => 'SKU';

  @override
  String get barcodeLabel => 'ባርኮድ';

  @override
  String get initialStockLabel => 'አሁን በክምችት ያለ ብዛት';

  @override
  String get initialStockHelp =>
      'አስቀድመው ያሉዎት ዕቃዎች። እንደ መነሻ ክምችት ይመዘገባል እንጂ እንደ ግዢ አይደለም።';

  @override
  String get hasVariantsToggle => 'ይህ ምርት ዓይነቶች አሉት (መጠን፣ ቀለም…)';

  @override
  String get variantsProOnly => 'ዓይነቶች በፕሮ ዕቅድ ውስጥ ይካተታሉ።';

  @override
  String get variantsTitle => 'ዓይነቶች';

  @override
  String get variantLabel => 'ዓይነት';

  @override
  String variantNumber(int number) {
    return 'ዓይነት $number';
  }

  @override
  String get variantNameLabel => 'የዓይነቱ ስም';

  @override
  String get variantNameHint => 'ለምሳሌ ቀይ / M';

  @override
  String get addVariant => 'ዓይነት ጨምር';

  @override
  String get editVariant => 'ዓይነት አስተካክል';

  @override
  String get removeVariant => 'ዓይነት አስወግድ';

  @override
  String get deleteVariant => 'ዓይነት ሰርዝ';

  @override
  String get deleteVariantConfirm => 'ይህን ዓይነት ይሰርዙ? ይህ ሊመለስ አይችልም።';

  @override
  String get variantDeleted => 'ዓይነቱ ተሰርዟል።';

  @override
  String get defaultVariantTag => 'ዋና';

  @override
  String get editVariantsHint => 'ዋጋ ወይም ኮድ ለመቀየር እያንዳንዱን ዓይነት ከምርቱ ገጽ ይክፈቱ።';

  @override
  String get addPhoto => 'ፎቶ ጨምር';

  @override
  String get changePhoto => 'ፎቶ ቀይር';

  @override
  String get removePhoto => 'ፎቶ አስወግድ';

  @override
  String get takePhoto => 'ፎቶ አንሳ';

  @override
  String get chooseFromGallery => 'ከጋለሪ ምረጥ';

  @override
  String get invalidAmount => 'እንደ 250 ወይም 249.50 ያለ መጠን ያስገቡ።';

  @override
  String get invalidUnitCost => 'እስከ 4 የአስርዮሽ ቦታ ያለው መጠን ያስገቡ።';

  @override
  String get invalidQuantity => 'ሙሉ ቁጥር ያስገቡ።';

  @override
  String get invalidProductCode => 'ፊደላት፣ ቁጥሮችና - _ . / ብቻ ይጠቀሙ (እስከ 64)።';

  @override
  String get adjustStock => 'ክምችት አስተካክል';

  @override
  String get adjustAdd => 'ጨምር';

  @override
  String get adjustRemove => 'ቀንስ';

  @override
  String get adjustCount => 'ቆጠራ';

  @override
  String get quantityLabel => 'ብዛት';

  @override
  String get countedQuantityLabel => 'የተቆጠረ ብዛት';

  @override
  String currentOnHand(String count) {
    return 'አሁን በእጅ: $count';
  }

  @override
  String onHandAfter(String count) {
    return 'ከዚህ በኋላ በእጅ: $count';
  }

  @override
  String get reasonLabel => 'ምክንያት';

  @override
  String get reason_DAMAGED => 'የተበላሸ';

  @override
  String get reason_LOST => 'የጠፋ ወይም የተሰረቀ';

  @override
  String get reason_COUNT_CORRECTION => 'የቆጠራ እርማት';

  @override
  String get reason_FOUND => 'የተገኘ';

  @override
  String get reason_OTHER => 'ሌላ';

  @override
  String get notesLabel => 'ማስታወሻ';

  @override
  String get stockAdjusted => 'ክምችቱ ተዘምኗል።';

  @override
  String get stockUnchanged => 'ቆጠራው ከተመዘገበው ጋር ይዛመዳል። ምንም አልተቀየረም።';

  @override
  String get stockHistory => 'የክምችት ታሪክ';

  @override
  String get noMovements => 'እስካሁን የክምችት ለውጥ የለም።';

  @override
  String byName(String name) {
    return 'በ$name';
  }

  @override
  String get loadMore => 'ተጨማሪ ጫን';

  @override
  String get movement_INITIAL => 'መነሻ ክምችት';

  @override
  String get movement_PURCHASE => 'ግዢ';

  @override
  String get movement_SALE => 'ሽያጭ';

  @override
  String get movement_RETURN => 'ተመላሽ';

  @override
  String get movement_ADJUSTMENT => 'ማስተካከያ';

  @override
  String get movement_TRANSFER => 'ዝውውር';

  @override
  String get recordPurchase => 'ግዢ መዝግብ';

  @override
  String get itemsTitle => 'ዕቃዎች';

  @override
  String get addItem => 'ዕቃ ጨምር';

  @override
  String get removeItem => 'ዕቃ አስወግድ';

  @override
  String get unitCostLabel => 'የአንዱ ወጪ';

  @override
  String get lineTotal => 'ድምር';

  @override
  String get totalCost => 'ጠቅላላ ወጪ';

  @override
  String get paidNowLabel => 'አሁን የተከፈለ';

  @override
  String get paidNowHelp => 'ለአቅራቢው የተከፈለ ገንዘብ። በኋላ የሚከፍሉ ከሆነ ባዶ ይተዉት።';

  @override
  String get paymentMethodLabel => 'የተከፈለበት';

  @override
  String get referenceLabel => 'ማጣቀሻ';

  @override
  String get purchaseNeedsItems => 'ቢያንስ አንድ ዕቃ ይጨምሩ።';

  @override
  String get paidMoreThanTotal => 'የተከፈለው መጠን ከጠቅላላ ወጪው ይበልጣል።';

  @override
  String purchaseSaved(String poNumber) {
    return 'ግዢ $poNumber ተቀምጧል። ክምችቱ ተዘምኗል።';
  }

  @override
  String get noPurchases => 'እስካሁን ግዢ የለም';

  @override
  String get noPurchasesBody =>
      'ወጪዎና ትርፍዎ ትክክል እንዲሆን ከአቅራቢዎች የሚገዙትን ክምችት ይመዝግቡ።';

  @override
  String get balanceDue => 'ቀሪ ክፍያ';

  @override
  String get amountPaid => 'የተከፈለ';

  @override
  String get stockValueAtCost => 'በእጅ ያለ ክምችት ዋጋ በአማካይ ወጪ';

  @override
  String get stockValueExplain =>
      'ከግዢ ወጪዎችዎ ይሰላል። ከዜሮ በታች ክምችት ያላቸው ዕቃዎች እስኪስተካከሉ አይቆጠሩም።';

  @override
  String negativeStockNote(int count) {
    return '$count ዕቃዎች ከዜሮ በታች ክምችት አላቸው። ቆጥረው ክምችቱን ያስተካክሉ።';
  }

  @override
  String missingCostNote(int count) {
    return '$count ዕቃዎች እስካሁን ወጪ የላቸውም፤ ዋጋቸው ዜሮ ነው።';
  }

  @override
  String get addCategory => 'ምድብ ጨምር';

  @override
  String get categoryNameLabel => 'የምድብ ስም';

  @override
  String get noCategories => 'እስካሁን ምድብ የለም';

  @override
  String get noCategoriesBody => 'ምርቶችን ይመድቡ፤ ለምሳሌ \"ቀሚሶች\" ወይም \"ጫማዎች\"።';

  @override
  String get deleteCategoryConfirm => 'ይህን ምድብ ይሰርዙ? ምርቶቹ ምድብ አይኖራቸውም።';

  @override
  String get addSupplier => 'አቅራቢ ጨምር';

  @override
  String get editSupplier => 'አቅራቢ አስተካክል';

  @override
  String get supplierNameLabel => 'የአቅራቢው ስም';

  @override
  String get addressLabel => 'አድራሻ';

  @override
  String get noSuppliers => 'እስካሁን አቅራቢ የለም';

  @override
  String get noSuppliersBody => 'የሚገዙባቸውን ሰዎችና ሱቆች ያስቀምጡ።';

  @override
  String get deleteSupplierConfirm => 'ይህን አቅራቢ ይሰርዙ? ያለፉ ግዢዎች ስሙን ይይዛሉ።';

  @override
  String get scanTitle => 'ባርኮድ ስካን ያድርጉ';

  @override
  String get enterCodeManually => 'ወይም ኮዱን ይጻፉ';

  @override
  String get codeInputLabel => 'ባርኮድ ወይም SKU';

  @override
  String get find => 'ፈልግ';

  @override
  String get useCode => 'ተጠቀም';

  @override
  String get cameraUnavailable =>
      'ካሜራው አይገኝም። በቅንብሮች ውስጥ የካሜራ ፈቃድ ይስጡ ወይም ኮዱን ከታች ይጻፉ።';

  @override
  String productNotFoundForCode(String code) {
    return '$code ኮድ ያለው ምርት የለም።';
  }

  @override
  String get addWithCode => 'ምርት ጨምር';

  @override
  String get errorNotFound => 'ይህ ከእንግዲህ የለም። ተሰርዞ ሊሆን ይችላል።';

  @override
  String get errorForbidden => 'ይህን ለማድረግ ፈቃድ የለዎትም።';

  @override
  String get errorDuplicateSku => 'ሌላ ምርት ይህን SKU አስቀድሞ ይጠቀማል።';

  @override
  String get errorDuplicateBarcode => 'ሌላ ምርት ይህን ባርኮድ አስቀድሞ ይጠቀማል።';

  @override
  String get errorDuplicateName => 'ያ ስም አስቀድሞ ጥቅም ላይ ውሏል።';

  @override
  String get errorHasHistory =>
      'ይህ የሽያጭ፣ የግዢ ወይም የክምችት ታሪክ ስላለው ሊሰረዝ አይችልም። በምትኩ በማህደር ያስቀምጡት።';

  @override
  String get errorInsufficientStock => 'ለዚያ በቂ ክምችት የለም።';

  @override
  String get errorTryAgain => 'አገልጋዩ ተጨናንቋል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get errorUnsupportedFile => 'JPG፣ PNG ወይም WebP ፎቶ ይጠቀሙ።';

  @override
  String get errorFileTooLarge => 'ፎቶው በጣም ትልቅ ነው (ቢበዛ 5 MB)።';

  @override
  String get errorFeatureNotInPlan => 'ይህ ባህሪ በዕቅድዎ ውስጥ አልተካተተም።';

  @override
  String get errorRuleViolation => 'ይህ እዚህ አይፈቀድም። እሴቶቹን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get errorAlreadySaved => 'ይህ አስቀድሞ ተቀምጧል። ለማደስ ወደ ታች ይጎትቱ።';
}
