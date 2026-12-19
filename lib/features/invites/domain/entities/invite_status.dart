enum InviteStatus { pending, accepted, rejected }

InviteStatus parseInviteStatus(String? raw) {
  switch (raw) {
    case 'accepted':
      return InviteStatus.accepted;
    case 'rejected':
      return InviteStatus.rejected;
    case 'pending':
    default:
      return InviteStatus.pending;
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
  }
}