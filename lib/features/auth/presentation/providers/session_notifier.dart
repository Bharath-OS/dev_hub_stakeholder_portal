import 'dart:async';

import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/stakeholder.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/verify_stakeholder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionState {
  const SessionState({
    required this.isBootstrapped,
    required this.authUser,
    required this.stakeholder,
    required this.selectedWorkspaceId,
    required this.shouldShowProjectPicker,
    required this.isSigningIn,
    required this.errorMessage,
  });

  final bool isBootstrapped;
  final AuthUser? authUser;
  final Stakeholder? stakeholder;
  final String? selectedWorkspaceId;
  final bool shouldShowProjectPicker;
  final bool isSigningIn;
  final String? errorMessage;

  bool get isAuthenticated => authUser != null;

  bool get isStakeholderVerified => stakeholder != null;

  SessionState copyWith({
    bool? isBootstrapped,
    AuthUser? authUser,
    Stakeholder? stakeholder,
    String? selectedWorkspaceId,
    bool? shouldShowProjectPicker,
    bool? isSigningIn,
    String? errorMessage,
    bool clearAuthUser = false,
    bool clearStakeholder = false,
    bool clearError = false,
    bool clearPicker = false,
  }) {
    return SessionState(
      isBootstrapped: isBootstrapped ?? this.isBootstrapped,
      authUser: clearAuthUser ? null : (authUser ?? this.authUser),
      stakeholder: clearStakeholder ? null : (stakeholder ?? this.stakeholder),
      selectedWorkspaceId: selectedWorkspaceId ?? this.selectedWorkspaceId,
      shouldShowProjectPicker: clearPicker
          ? false
          : (shouldShowProjectPicker ?? this.shouldShowProjectPicker),
      isSigningIn: isSigningIn ?? this.isSigningIn,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SessionNotifier extends Notifier<SessionState> {
  late AuthRepository _authRepository;
  late SignInWithGoogle _signInWithGoogle;
  late SignOut _signOut;
  late VerifyStakeholder _verifyStakeholder;
  StreamSubscription<AuthUser?>? _authSub;

  @override
  SessionState build() {
    _authRepository = ref.read(authRepositoryProvider);
    _signInWithGoogle = ref.read(signInWithGoogleProvider);
    _signOut = ref.read(signOutProvider);
    _verifyStakeholder = ref.read(verifyStakeholderProvider);

    ref.onDispose(() {
      _authSub?.cancel();
    });

    _authSub ??= _authRepository.authStateChanges().listen(_onAuthChanged);

    return const SessionState(
      isBootstrapped: false,
      authUser: null,
      stakeholder: null,
      selectedWorkspaceId: null,
      shouldShowProjectPicker: false,
      isSigningIn: false,
      errorMessage: null,
    );
  }

  Future<void> bootstrap() async {
    final current = _authRepository.currentUser;
    if (current != null) {
      await _verifyCurrentUser(current, showPicker: false);
    }
    state = state.copyWith(isBootstrapped: true);
  }

  Future<void> _onAuthChanged(AuthUser? user) async {
    if (user == null) {
      state = const SessionState(
        isBootstrapped: true,
        authUser: null,
        stakeholder: null,
        selectedWorkspaceId: null,
        shouldShowProjectPicker: false,
        isSigningIn: false,
        errorMessage: null,
      );
      return;
    }
    if (state.authUser?.uid != user.uid) {
      await _verifyCurrentUser(user, showPicker: true);
    }
  }

  Future<void> signInWithGoogle() async {
    state = state.copyWith(isSigningIn: true, clearError: true);
    final result = await _signInWithGoogle();
    await result.fold(
      (failure) async {
        state = state.copyWith(
          isSigningIn: false,
          errorMessage: failure.message,
        );
      },
      (user) async {
        await _verifyCurrentUser(user, showPicker: true);
        state = state.copyWith(isSigningIn: false);
      },
    );
  }

  Future<void> _verifyCurrentUser(
    AuthUser user, {
    required bool showPicker,
  }) async {
    final verifyResult = await _verifyStakeholder(user);
    verifyResult.fold(
      (failure) {
        state = SessionState(
          isBootstrapped: true,
          authUser: user,
          stakeholder: null,
          selectedWorkspaceId: null,
          shouldShowProjectPicker: false,
          isSigningIn: false,
          errorMessage: failure.message,
        );
      },
      (stakeholder) {
        final workspaces = stakeholder.workspaceIds;
        String? selected = state.selectedWorkspaceId;
        var picker = false;

        if (workspaces.length == 1) {
          selected = workspaces.first;
        } else if (workspaces.length > 1) {
          picker = showPicker && selected == null;
        }

        state = SessionState(
          isBootstrapped: true,
          authUser: user,
          stakeholder: stakeholder,
          selectedWorkspaceId: selected,
          shouldShowProjectPicker: picker,
          isSigningIn: false,
          errorMessage: null,
        );
      },
    );
  }

  void selectWorkspace(String workspaceId, {bool fromLoginPicker = false}) {
    state = state.copyWith(
      selectedWorkspaceId: workspaceId,
      clearPicker: fromLoginPicker,
    );
  }

  void clearProjectPickerFlag() {
    state = state.copyWith(clearPicker: true);
  }

  Future<void> signOut() async {
    await _signOut();
    state = const SessionState(
      isBootstrapped: true,
      authUser: null,
      stakeholder: null,
      selectedWorkspaceId: null,
      shouldShowProjectPicker: false,
      isSigningIn: false,
      errorMessage: null,
    );
  }
}

final sessionNotifierProvider =
    NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);