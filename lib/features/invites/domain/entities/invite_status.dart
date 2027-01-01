enum InviteStatus { pending, accepted, rejected, unknown }

InviteStatus parseInviteStatus(String? raw) {
  switch (raw) {
    case 'accepted':
      return InviteStatus.accepted;
    case 'rejected':
      return InviteStatus.rejected;
    case 'pending':
      return InviteStatus.pending;
    default:
      return InviteStatus.unknown;
  }
}

String inviteStatusValue(InviteStatus status) {
  switch (status) {
    case InviteStatus.pending:
      return 'pending';
    case InviteStatus.accepted:
      return 'accepted';
    case InviteStatus.rejected:
      return 'rejected';
    case InviteStatus.unknown:
      return 'unknown';
  }
}
