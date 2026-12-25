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
      'Add your products to see your stock value, margins and graphs here.';

  @override
  String get possibleProfit => 'Profit if all stock sells';

  @override
  String get averageMargin => 'Average margin';

  @override
  String get averageMarginNote => 'of the selling price, for stock on hand';

  @override
  String itemsWithoutCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items without a cost not counted',
      one: '1 item without a cost not counted',
    );
    return '$_temp0';
  }

  @override
  String get stockMovementTitle => 'Stock in and out';

  @override
  String get stockAdded => 'Added';

  @override
  String get stockRemoved => 'Removed';

  @override
  String dayCount(int days) {
    return '$days days';
  }

  @override
  String lastDays(int days) {
    return 'Last $days days';
  }

  @override
  String get noMovementInPeriod =>
      'Nothing came in or went out in this period. Purchases and stock changes you record will show here.';

  @override
  String get stockHealthTitle => 'Stock health';

  @override
  String get stockValueByCategory => 'Stock value by category';

  @override
  String get unitsByCategory => 'Units by category';

  @override
  String get otherCategories => 'Other categories';

  @override
  String get categoriesChartHint =>
      'Put your products into two or more categories to compare them here.';

  @override
  String get marginByProduct => 'Margin by product';

  @override
  String get highestMargin => 'Highest';

  @override
  String get lowestMargin => 'Lowest';

  @override
  String get salesChartsNote =>
      'Sales and profit graphs will appear here once you can record sales in MarginMate.';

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

  @override
  String get addProduct => 'Add product';

  @override
  String get addFirstProduct => 'Add your first product';

  @override
  String get newProduct => 'New product';

  @override
  String get editProduct => 'Edit product';

  @override
  String get deleteProduct => 'Delete product';

  @override
  String get productNameLabel => 'Product name';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get categoryLabel => 'Category';

  @override
  String get supplierLabel => 'Supplier';

  @override
  String get noCategory => 'No category';

  @override
  String get noSupplier => 'No supplier';

  @override
  String get categories => 'Categories';

  @override
  String get suppliers => 'Suppliers';

  @override
  String get purchases => 'Purchases';

  @override
  String get stockValue => 'Stock value';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get searchProductsHint => 'Search by name, SKU or barcode';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get filterAll => 'All';

  @override
  String get stockIn => 'In stock';

  @override
  String get stockLow => 'Low stock';

  @override
  String get stockOut => 'Out of stock';

  @override
  String get archivedFilter => 'Archived';

  @override
  String get archivedTag => 'Archived';

  @override
  String get allCategories => 'All categories';

  @override
  String productUsage(int used, int max) {
    return '$used of $max products on your plan';
  }

  @override
  String get noProductsTitle => 'No products yet';

  @override
  String get noProductsBody =>
      'Add the things you sell to track stock, costs and profit.';

  @override
  String get noProductsMatch => 'No products match your search or filters.';

  @override
  String variantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count variants',
      one: '1 variant',
    );
    return '$_temp0';
  }

  @override
  String productCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
      zero: 'No products',
    );
    return '$_temp0';
  }

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Restore';

  @override
  String get delete => 'Delete';

  @override
  String get rename => 'Rename';

  @override
  String get archiveProductConfirm =>
      'Archive this product? It will be hidden from your list and from sales, but its history is kept.';

  @override
  String get deleteProductConfirm =>
      'Delete this product? This cannot be undone.';

  @override
  String get productSaved => 'Saved.';

  @override
  String get productArchived => 'Product archived.';

  @override
  String get productRestored => 'Product restored.';

  @override
  String get productDeleted => 'Product deleted.';

  @override
  String get sellingPrice => 'Selling price';

  @override
  String get purchaseCostLabel => 'Cost per unit';

  @override
  String get purchaseCostHelp =>
      'What you pay the supplier for one. Used to work out profit.';

  @override
  String get avgCost => 'Average cost';

  @override
  String get marginLabel => 'Margin';

  @override
  String get onHand => 'On hand';

  @override
  String get available => 'Available';

  @override
  String get reserved => 'Reserved';

  @override
  String onHandCount(String count) {
    return '$count on hand';
  }

  @override
  String unitsInStock(String count) {
    return '$count units in stock';
  }

  @override
  String get lowStockThresholdLabel => 'Low-stock alert at';

  @override
  String get lowStockThresholdHelp =>
      'Warn me when stock falls to this number.';

  @override
  String get skuLabel => 'SKU';

  @override
  String get barcodeLabel => 'Barcode';

  @override
  String get initialStockLabel => 'Quantity in stock now';

  @override
  String get initialStockHelp =>
      'Units you already have. Recorded as opening stock, not as a purchase.';

  @override
  String get hasVariantsToggle => 'This product has variants (size, colour…)';

  @override
  String get variantsProOnly => 'Variants are included in the Pro plan.';

  @override
  String get variantsTitle => 'Variants';

  @override
  String get variantLabel => 'Variant';

  @override
  String variantNumber(int number) {
    return 'Variant $number';
  }

  @override
  String get variantNameLabel => 'Variant name';

  @override
  String get variantNameHint => 'e.g. Red / M';

  @override
  String get addVariant => 'Add variant';

  @override
  String get editVariant => 'Edit variant';

  @override
  String get removeVariant => 'Remove variant';

  @override
  String get deleteVariant => 'Delete variant';

  @override
  String get deleteVariantConfirm =>
      'Delete this variant? This cannot be undone.';

  @override
  String get variantDeleted => 'Variant deleted.';

  @override
  String get defaultVariantTag => 'Main';

  @override
  String get editVariantsHint =>
      'To change prices or codes, open each variant from the product page.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get invalidAmount => 'Enter an amount like 250 or 249.50.';

  @override
  String get invalidUnitCost => 'Enter an amount with up to 4 decimals.';

  @override
  String get invalidQuantity => 'Enter a whole number.';

  @override
  String get invalidProductCode =>
      'Use letters, numbers and - _ . / only (max 64).';

  @override
  String get adjustStock => 'Adjust stock';

  @override
  String get adjustAdd => 'Add';

  @override
  String get adjustRemove => 'Remove';

  @override
  String get adjustCount => 'Set count';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get countedQuantityLabel => 'Counted quantity';

  @override
  String currentOnHand(String count) {
    return 'Now on hand: $count';
  }

  @override
  String onHandAfter(String count) {
    return 'On hand after: $count';
  }

  @override
  String get reasonLabel => 'Reason';

  @override
  String get reason_DAMAGED => 'Damaged';

  @override
  String get reason_LOST => 'Lost or stolen';

  @override
  String get reason_COUNT_CORRECTION => 'Count correction';

  @override
  String get reason_FOUND => 'Found';

  @override
  String get reason_OTHER => 'Other';

  @override
  String get notesLabel => 'Notes';

  @override
  String get stockAdjusted => 'Stock updated.';

  @override
  String get stockUnchanged =>
      'The count matches what was recorded. Nothing changed.';

  @override
  String get stockHistory => 'Stock history';

  @override
  String get noMovements => 'No stock changes yet.';

  @override
  String byName(String name) {
    return 'by $name';
  }

  @override
  String get loadMore => 'Load more';

  @override
  String get movement_INITIAL => 'Opening stock';

  @override
  String get movement_PURCHASE => 'Purchase';

  @override
  String get movement_SALE => 'Sale';

  @override
  String get movement_RETURN => 'Return';

  @override
  String get movement_ADJUSTMENT => 'Adjustment';

  @override
  String get movement_TRANSFER => 'Transfer';

  @override
  String get recordPurchase => 'Record purchase';

  @override
  String get itemsTitle => 'Items';

  @override
  String get addItem => 'Add item';

  @override
  String get removeItem => 'Remove item';

  @override
  String get unitCostLabel => 'Cost per unit';

  @override
  String get lineTotal => 'Line total';

  @override
  String get totalCost => 'Total cost';

  @override
  String get paidNowLabel => 'Amount paid now';

  @override
  String get paidNowHelp =>
      'Money paid to the supplier. Leave empty if you will pay later.';

  @override
  String get paymentMethodLabel => 'Paid with';

  @override
  String get referenceLabel => 'Reference';

  @override
  String get purchaseNeedsItems => 'Add at least one item.';

  @override
  String get paidMoreThanTotal =>
      'The amount paid is more than the total cost.';

  @override
  String purchaseSaved(String poNumber) {
    return 'Purchase $poNumber saved. Stock updated.';
  }

  @override
  String get noPurchases => 'No purchases yet';

  @override
  String get noPurchasesBody =>
      'Record stock you buy from suppliers to keep your costs and profit accurate.';

  @override
  String get balanceDue => 'Still to pay';

  @override
  String get amountPaid => 'Paid';

  @override
  String get stockValueAtCost => 'Value of stock on hand at average cost';

  @override
  String get stockValueExplain =>
      'Calculated from your purchase costs. Items with stock below zero are not counted until they are corrected.';

  @override
  String negativeStockNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items have stock below zero. Count them and adjust the stock.',
      one: '1 item has stock below zero. Count it and adjust the stock.',
    );
    return '$_temp0';
  }

  @override
  String missingCostNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items in stock have no cost yet, so their value is zero.',
      one: '1 item in stock has no cost yet, so its value is zero.',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'Add category';

  @override
  String get categoryNameLabel => 'Category name';

  @override
  String get noCategories => 'No categories yet';

  @override
  String get noCategoriesBody =>
      'Group products, for example \"Dresses\" or \"Shoes\".';

  @override
  String get deleteCategoryConfirm =>
      'Delete this category? Its products will have no category.';

  @override
  String get addSupplier => 'Add supplier';

  @override
  String get editSupplier => 'Edit supplier';

  @override
  String get supplierNameLabel => 'Supplier name';

  @override
  String get addressLabel => 'Address';

  @override
  String get noSuppliers => 'No suppliers yet';

  @override
  String get noSuppliersBody => 'Save the people and shops you buy from.';

  @override
  String get deleteSupplierConfirm =>
      'Delete this supplier? Past purchases keep their name.';

  @override
  String get scanTitle => 'Scan a barcode';

  @override
  String get enterCodeManually => 'Or type the code';

  @override
  String get codeInputLabel => 'Barcode or SKU';

  @override
  String get find => 'Find';

  @override
  String get useCode => 'Use';

  @override
  String get cameraUnavailable =>
      'The camera isn\'t available. Allow camera access in Settings, or type the code below.';

  @override
  String productNotFoundForCode(String code) {
    return 'No product has the code $code.';
  }

  @override
  String get addWithCode => 'Add product';

  @override
  String get errorNotFound =>
      'This no longer exists. It may have been deleted.';

  @override
  String get errorForbidden => 'You don\'t have permission to do that.';

  @override
  String get errorDuplicateSku => 'Another product already uses this SKU.';

  @override
  String get errorDuplicateBarcode =>
      'Another product already uses this barcode.';

  @override
  String get errorDuplicateName => 'That name is already used.';

  @override
  String get errorHasHistory =>
      'This has sales, purchases or stock history, so it can\'t be deleted. Archive it instead.';

  @override
  String get errorInsufficientStock => 'There is not enough stock for that.';

  @override
  String get errorTryAgain => 'The server is busy. Please try again.';

  @override
  String get errorUnsupportedFile => 'Use a JPG, PNG or WebP photo.';

  @override
  String get errorFileTooLarge => 'That photo is too large (5 MB at most).';

  @override
  String get errorFeatureNotInPlan =>
      'This feature isn\'t included in your plan.';

  @override
  String get errorRuleViolation =>
      'That isn\'t allowed here. Check the values and try again.';

  @override
  String get errorAlreadySaved =>
      'This was already saved. Pull down to refresh.';
}
