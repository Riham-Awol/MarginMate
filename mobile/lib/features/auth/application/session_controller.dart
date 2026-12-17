import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../data/models.dart';

/// Where the user is in the account lifecycle. Drives navigation.
sealed class SessionState {
  const SessionState();
}

class SessionLoading extends SessionState {
  const SessionLoading();
}

class SignedOut extends SessionState {
  const SignedOut({this.expired = false});

  /// True when the server ended the session (e.g. signed out from another device).
  final bool expired;
}

class SignedIn extends SessionState {
  const SignedIn(this.data, {this.activeBusinessId});

  final SessionData data;
  final String? activeBusinessId;

  AppUser get user => data.user;
  bool get hasBusiness => data.businesses.isNotEmpty;

  BusinessSummary? get activeBusiness {
    if (data.businesses.isEmpty) return null;
    return data.businesses.firstWhere((b) => b.id == activeBusinessId, orElse: () => data.businesses.first);
  }
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    ref.read(apiClientProvider).onSessionExpired = () => state = const SignedOut(expired: true);
    unawaited(restore());
    return const SessionLoading();
  }

  Future<void> restore() async {
    try {
      final data = await ref.read(authRepositoryProvider).restore();
      state = data == null ? const SignedOut() : SignedIn(data);
      if (data != null && !data.offline) unawaited(_refreshActiveBusiness());
    } on ApiException {
      state = const SignedOut();
    }
  }

  Future<void> login(String email, String password) async {
    final data = await ref.read(authRepositoryProvider).login(email: email, password: password);
    state = SignedIn(data);
    unawaited(_refreshActiveBusiness());
  }

  Future<void> register({required String fullName, required String email, required String password, required String locale}) async {
    final data = await ref.read(authRepositoryProvider).register(fullName: fullName, email: email, password: password, locale: locale);
    state = SignedIn(data);
  }

  /// Reloads profile and memberships from the server (e.g. after accepting an invitation).
  Future<void> reload() async {
    final data = await ref.read(authRepositoryProvider).me();
    final current = state;
    state = SignedIn(data, activeBusinessId: current is SignedIn ? current.activeBusinessId : null);
    unawaited(_refreshActiveBusiness());
  }

  void businessCreated(BusinessSummary business) {
    final current = state;
    if (current is! SignedIn) return;
    state = SignedIn(current.data.copyWith(businesses: [...current.data.businesses, business]), activeBusinessId: business.id);
  }

  void userUpdated(AppUser user) {
    final current = state;
    if (current is SignedIn) state = SignedIn(current.data.copyWith(user: user), activeBusinessId: current.activeBusinessId);
  }

  Future<void> logout({bool everywhere = false}) async {
    final repo = ref.read(authRepositoryProvider);
    if (everywhere) {
      await repo.logoutAll();
    } else {
      await repo.logout();
    }
    state = const SignedOut();
  }

  Future<void> _refreshActiveBusiness() async {
    final current = state;
    if (current is! SignedIn) return;
    final business = current.activeBusiness;
    if (business == null) return;
    try {
      await ref.read(businessRepositoryProvider).refresh(business.id);
    } on ApiException {
      // Cached data stays in use; refreshed again next start.
    }
  }
}

final sessionControllerProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);
