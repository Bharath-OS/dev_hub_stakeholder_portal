import 'package:equatable/equatable.dart';

class AnnouncementItem extends Equatable {
  const AnnouncementItem({
    required this.id,
    required this.title,
    required this.body,
    required this.createdByName,
    required this.createdAtLabel,
    required this.pinned,
  });

  final String id;
  final String title;
  final String body;
  final String createdByName;
  final String createdAtLabel;
  final bool pinned;

  @override
  List<Object?> get props =>
      [id, title, body, createdByName, createdAtLabel, pinned];
}