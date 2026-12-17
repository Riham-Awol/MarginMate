/// Signed-in user, as returned by the API (`User` schema).
class AppUser {
  const AppUser({required this.id, required this.email, required this.fullName, this.phone, required this.preferredLocale, required this.emailVerified});

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String preferredLocale;
  final bool emailVerified;

  /// First name for greetings ("Hello, Hana").
  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as String,
    email: j['email'] as String,
    fullName: j['fullName'] as String,
    phone: j['phone'] as String?,
    preferredLocale: j['preferredLocale'] as String? ?? 'en',
    emailVerified: j['emailVerified'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'fullName': fullName,
    'phone': phone,
    'preferredLocale': preferredLocale,
    'emailVerified': emailVerified,
  };

  AppUser copyWith({String? fullName, String? phone, String? preferredLocale, bool? emailVerified}) => AppUser(
    id: id,
    email: email,
    fullName: fullName ?? this.fullName,
    phone: phone ?? this.phone,
    preferredLocale: preferredLocale ?? this.preferredLocale,
    emailVerified: emailVerified ?? this.emailVerified,
  );
}

/// A business the user belongs to, with their role in it.
class BusinessSummary {
  const BusinessSummary({required this.id, required this.name, required this.baseCurrency, required this.role});

  final String id;
  final String name;
  final String baseCurrency;

  /// OWNER | MANAGER | STAFF
  final String role;

  factory BusinessSummary.fromJson(Map<String, dynamic> j) => BusinessSummary(
    id: j['id'] as String,
    name: j['name'] as String,
    baseCurrency: j['baseCurrency'] as String,
    role: j['role'] as String? ?? j['myRole'] as String? ?? 'OWNER',
  );
}

/// A pending staff invitation for the signed-in user's email.
class Invitation {
  const Invitation({required this.id, required this.businessId, required this.businessName, required this.role, this.invitedByName});

  final String id;
  final String businessId;
  final String businessName;
  final String role;
  final String? invitedByName;

  factory Invitation.fromJson(Map<String, dynamic> j) => Invitation(
    id: j['id'] as String,
    businessId: j['businessId'] as String,
    businessName: j['businessName'] as String,
    role: j['role'] as String,
    invitedByName: j['invitedByName'] as String?,
  );
}

/// Everything the app needs after signing in.
class SessionData {
  const SessionData({required this.user, required this.businesses, this.offline = false});

  final AppUser user;
  final List<BusinessSummary> businesses;

  /// True when restored from this phone's cache because the server could not be reached.
  final bool offline;

  SessionData copyWith({AppUser? user, List<BusinessSummary>? businesses, bool? offline}) =>
      SessionData(user: user ?? this.user, businesses: businesses ?? this.businesses, offline: offline ?? this.offline);
}
