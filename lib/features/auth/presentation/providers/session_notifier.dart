import 'dart:async';

import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/invite_access.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionState {
  const SessionState({
    required this.isBootstrapped,
    required this.authUser,
    required this.invites,
    required this.invitesLoaded,
    required this.selectedWorkspaceId,
    required this.isSigningIn,
    required this.errorMessage,
  });

  final bool isBootstrapped;
  final AuthUser? authUser;
  final List<WorkspaceInvite> invites;
  final bool invitesLoaded;
  final String? selectedWorkspaceId;
  final bool isSigningIn;
  final String? errorMessage;

  bool get isAuthenticated => authUser != null;

  List<String> get acceptedWorkspaceIds {
    final user = authUser;
    if (user == null) return const [];
    return InviteAccess.acceptedWorkspaceIds(
      invites,
      signedInEmail: user.email,
      signedInUid: user.uid,
    );
  }

  List<WorkspaceInvite> get pendingInvites =>
      InviteAccess.pendingInvites(invites);

  bool get hasAnyInvite => invites.isNotEmpty;

  bool hasAccepted(String workspaceId) =>
      acceptedWorkspaceIds.contains(workspaceId);

  SessionState copyWith({
    bool? isBootstrapped,
    AuthUser? authUser,
    List<WorkspaceInvite>? invites,
    bool? invitesLoaded,
    String? selectedWorkspaceId,
    bool? isSigningIn,
    String? errorMessage,
    bool clearAuthUser = false,
    bool clearError = false,
  }) {
    return SessionState(
      isBootstrapped: isBootstrapped ?? this.isBootstrapped,
      authUser: clearAuthUser ? null : (authUser ?? this.authUser),
      invites: invites ?? this.invites,
      invitesLoaded: invitesLoaded ?? this.invitesLoaded,
      selectedWorkspaceId: selectedWorkspaceId ?? this.selectedWorkspaceId,
      isSigningIn: isSigningIn ?? this.isSigningIn,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SessionNotifier extends Notifier<SessionState> {
  late AuthRepository _authRepository;
  late SignInWithGoogle _signInWithGoogle;
  late SignOut _signOut;
  late InviteRepository _inviteRepository;
  StreamSubscription<AuthUser?>? _authSub;
  int _inviteLoadId = 0;

  @override
  SessionState build() {
    _authRepository = ref.read(authRepositoryProvider);
    _signInWithGoogle = ref.read(signInWithGoogleProvider);
    _signOut = ref.read(signOutProvider);
    _inviteRepository = ref.read(inviteRepositoryProvider);

    ref.onDispose(() {
      _authSub?.cancel();
    });

    _authSub ??= _authRepository.authStateChanges().listen(_onAuthChanged);

    return const SessionState(
      isBootstrapped: false,
      authUser: null,
      invites: [],
      invitesLoaded: false,
      selectedWorkspaceId: null,
      isSigningIn: false,
      errorMessage: null,
    );
  }

  Future<void> bootstrap() async {
    try {
      final user = await _authRepository.authStateChanges().first.timeout(
        const Duration(seconds: 8),
        onTimeout: () => _authRepository.currentUser,
      );
      if (user != null) {
        await _loadInvites(user);
      }
    } catch (error) {
      state = state.copyWith(errorMessage: error.toString());
    } finally {
      state = state.copyWith(isBootstrapped: true);
    }
  }

  Future<void> _onAuthChanged(AuthUser? user) async {
    if (user == null) {
      _inviteLoadId++;
      state = const SessionState(
        isBootstrapped: true,
        authUser: null,
        invites: [],
        invitesLoaded: false,
        selectedWorkspaceId: null,
        isSigningIn: false,
        errorMessage: null,
      );
      return;
    }
    if (state.authUser?.uid != user.uid || !state.invitesLoaded) {
      await _loadInvites(user);
    }
  }

  Future<void> signInWithGoogle() async {
    state = state.copyWith(isSigningIn: true, clearError: true);
    try {
      final result = await _signInWithGoogle();
      await result.fold(
        (failure) async {
          state = state.copyWith(
            isSigningIn: false,
            errorMessage: failure.message,
          );
        },
        (user) async {
          await _loadInvites(user);
          // Keep invite-load or email-verification errors set by _loadInvites.
          state = state.copyWith(isSigningIn: false);
        },
      );
    } catch (e) {
      state = state.copyWith(isSigningIn: false, errorMessage: e.toString());
    }
  }

  Future<void> _loadInvites(AuthUser user) async {
    final loadId = ++_inviteLoadId;
    if (!user.emailVerified) {
      if (!_isCurrentLoad(loadId, user)) return;
      state = SessionState(
        isBootstrapped: true,
        authUser: user,
        invites: const [],
        invitesLoaded: true,
        selectedWorkspaceId: null,
        isSigningIn: false,
        errorMessage: 'Please verify your Google email before continuing.',
      );
      return;
    }

    final result = await _inviteRepository.listForEmail(
      user.email.trim().toLowerCase(),
    );
    if (!_isCurrentLoad(loadId, user)) return;
    result.fold(
      (failure) {
        final keepExisting =
            state.authUser?.uid == user.uid && state.invites.isNotEmpty;
        state = SessionState(
          isBootstrapped: true,
          authUser: user,
          invites: keepExisting ? state.invites : const [],
          invitesLoaded: true,
          selectedWorkspaceId: keepExisting ? state.selectedWorkspaceId : null,
          isSigningIn: false,
          errorMessage: failure.message,
        );
      },
      (invites) {
        state = SessionState(
          isBootstrapped: true,
          authUser: user,
          invites: invites,
          invitesLoaded: true,
          selectedWorkspaceId: state.selectedWorkspaceId,
          isSigningIn: false,
          errorMessage: null,
        );
      },
    );
  }

  bool _isCurrentLoad(int loadId, AuthUser user) {
    return loadId == _inviteLoadId;
  }

  Future<void> refreshInvites() async {
    final user = state.authUser;
    if (user == null) return;
    await _loadInvites(user);
  }

  void selectWorkspace(String workspaceId) {
    state = state.copyWith(selectedWorkspaceId: workspaceId);
  }

  Future<void> signOut() async {
    final result = await _signOut();
    final failed = result.fold((failure) => failure.message, (_) => null);
    if (failed != null) {
      state = state.copyWith(errorMessage: failed);
      return;
    }
    _inviteLoadId++;
    state = const SessionState(
      isBootstrapped: true,
      authUser: null,
      invites: [],
      invitesLoaded: false,
      selectedWorkspaceId: null,
      isSigningIn: false,
      errorMessage: null,
    );
  }
}

final sessionNotifierProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);
