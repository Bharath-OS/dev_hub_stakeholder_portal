import 'package:equatable/equatable.dart';

class Stakeholder extends Equatable {
  const Stakeholder({
    required this.email,
    required this.displayName,
    required this.photoUrl,
    required this.workspaceIds,
    required this.active,
    required this.notificationsEnabled,
    this.authUid,
    this.fcmTokens = const [],
    this.role = 'stakeholder',
  });

  final String email;
  final String displayName;
  final String photoUrl;
  final List<String> workspaceIds;
  final bool active;
  final bool notificationsEnabled;
  final String? authUid;
  final List<String> fcmTokens;
  final String role;

  bool get hasWorkspaces => workspaceIds.isNotEmpty;

  @override
  List<Object?> get props => [
        email,
        displayName,
        photoUrl,
        workspaceIds,
        active,
        notificationsEnabled,
        authUid,
        fcmTokens,
        role,
      ];
}