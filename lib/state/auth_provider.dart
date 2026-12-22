import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../data/supabase/backend_client.dart';
import '../data/supabase/supabase_storage_adapters.dart';
import '../models/group.dart';
import '../models/roommate.dart';
import 'balance_provider.dart';
import 'expense_provider.dart';
import 'group_provider.dart';
import 'member_api_provider.dart';

/// Active remote backend client. `null` in offline demo mode and unit tests.
final backendClientProvider = Provider<BackendClient?>((ref) => null);

/// Builds the [ProviderScope] overrides that swap all local storage services
/// for Supabase-backed adapters without modifying teammates' storage files.
List<Override> buildSupabaseOverrides(BackendClient backend) {
  final groupStorage = SupabaseGroupStorage(backend);
  final memberStorage = SupabaseMemberStorage(
    backend,
    knownGroupIds: groupStorage.knownGroupIds,
  );
  final expenseStorage = SupabaseExpenseStorage(
    backend,
    knownGroupIds: groupStorage.knownGroupIds,
  );
  final repaymentStorage = SupabaseRepaymentStorage(backend);

  return [
    backendClientProvider.overrideWithValue(backend),
    groupStorageProvider.overrideWithValue(groupStorage),
    memberStorageProvider.overrideWithValue(memberStorage),
    expenseStorageServiceProvider.overrideWithValue(expenseStorage),
    repaymentStorageProvider.overrideWithValue(repaymentStorage),
  ];
}

/// Immutable auth state used by [GoRouter] redirects and UI controls.
class AuthState {
  final bool backendEnabled;
  final AppUser? user;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.backendEnabled = false,
    this.user,
    this.isLoading = false,
    this.error,
  });

  bool get isSignedIn => user != null;

  AuthState copyWith({
    bool? backendEnabled,
    AppUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      backendEnabled: backendEnabled ?? this.backendEnabled,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages authentication, session restoration, realtime refresh, and backend
/// group membership actions (create with owner, join by code, add by username).
class AuthNotifier extends Notifier<AuthState> {
  StreamSubscription<AppUser?>? _authSub;
  void Function()? _unsubscribeRealtime;
  Timer? _realtimeDebounce;

  @override
  AuthState build() {
    final backend = ref.read(backendClientProvider);
    ref.onDispose(_cleanup);

    if (backend == null) {
      return const AuthState(backendEnabled: false);
    }

    _authSub = backend.authStateChanges().listen((user) {
      if (!ref.mounted) return;
      final previousId = state.user?.id;
      state = AuthState(
        backendEnabled: true,
        user: user,
        isLoading: false,
      );
      if (user != null && user.id != previousId) {
        _ensureRealtime(backend);
        refreshData();
      } else if (user == null && previousId != null) {
        _stopRealtime();
        refreshData();
      }
    });

    final initialUser = backend.currentUser;
    if (initialUser != null) {
      _ensureRealtime(backend);
    }
    unawaited(_restore(backend));

    return AuthState(
      backendEnabled: true,
      user: initialUser,
      isLoading: initialUser == null,
    );
  }

  void _cleanup() {
    _authSub?.cancel();
    _authSub = null;
    _stopRealtime();
  }

  void _stopRealtime() {
    _realtimeDebounce?.cancel();
    _realtimeDebounce = null;
    _unsubscribeRealtime?.call();
    _unsubscribeRealtime = null;
  }

  void _ensureRealtime(BackendClient backend) {
    if (_unsubscribeRealtime != null) return;
    _unsubscribeRealtime = backend.subscribeChanges(() {
      _realtimeDebounce?.cancel();
      _realtimeDebounce = Timer(const Duration(milliseconds: 250), () {
        if (!ref.mounted) return;
        refreshData();
      });
    });
  }

  Future<void> _restore(BackendClient backend) async {
    try {
      final restored = await backend.restoreSession();
      if (!ref.mounted) return;
      final changed = state.user?.id != restored?.id;
      state = AuthState(
        backendEnabled: true,
        user: restored,
        isLoading: false,
      );
      if (restored != null) {
        _ensureRealtime(backend);
        if (changed) refreshData();
      }
    } catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Invalidates all domain providers so they reload fresh data from Supabase.
  void refreshData() {
    ref.invalidate(groupProvider);
    ref.invalidate(memberProvider);
    ref.invalidate(expenseProvider);
    ref.invalidate(balanceProvider);
  }

  BackendClient _requireBackend() {
    final backend = ref.read(backendClientProvider);
    if (backend == null) {
      throw Exception('Backend is not configured.');
    }
    return backend;
  }

  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    final backend = _requireBackend();
    final result = await backend.signUp(
      email: email,
      password: password,
      username: username,
      displayName: displayName,
    );
    if (!ref.mounted) return result;
    if (result.user != null) {
      state = AuthState(backendEnabled: true, user: result.user);
      _ensureRealtime(backend);
      refreshData();
    }
    return result;
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final backend = _requireBackend();
    final user = await backend.signIn(email: email, password: password);
    if (!ref.mounted) return user;
    state = AuthState(backendEnabled: true, user: user);
    _ensureRealtime(backend);
    refreshData();
    return user;
  }

  Future<void> signOut() async {
    final backend = _requireBackend();
    _stopRealtime();
    await backend.signOut();
    if (!ref.mounted) return;
    state = const AuthState(backendEnabled: true);
    refreshData();
  }

  /// Creates a group owned by the current user, assigns a random invite code,
  /// and inserts the creator as the first member.
  Future<Group> createGroup(Group group) async {
    final backend = _requireBackend();
    final created = await backend.createGroupWithOwner(group);
    if (ref.mounted) refreshData();
    return created;
  }

  /// Joins a non-archived group using its 6-character invite code.
  Future<Group> joinGroupByCode(String code) async {
    final backend = _requireBackend();
    final joined = await backend.joinGroupByCode(code);
    if (ref.mounted) refreshData();
    return joined;
  }

  /// Adds an existing user to [groupId] by username (owner only).
  Future<Roommate> addMemberByUsername({
    required String groupId,
    required String username,
  }) async {
    final backend = _requireBackend();
    final member = await backend.addMemberByUsername(
      groupId: groupId,
      username: username,
    );
    if (ref.mounted) refreshData();
    return member;
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
