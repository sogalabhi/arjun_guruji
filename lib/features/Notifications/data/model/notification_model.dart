import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/notification.dart';

class NotificationModel {
  final String id;
  final String title;
  final String description;
  final DateTime dateTime;
  final String? image;
  final String? onTapLink;

  NotificationModel({
    required this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    this.image,
    this.onTapLink,
  });

  /// From a document in `Notifications`. Returns null for a document without
  /// a usable date, so one bad entry never hides the rest. Blank `image` and
  /// `onTapLink` values count as missing.
  static NotificationModel? fromFirestore(String id, Map<String, dynamic> data) {
    final raw = data['dateTime'];
    DateTime? when;
    if (raw is Timestamp) {
      when = raw.toDate();
    } else if (raw is String) {
      when = DateTime.tryParse(raw);
    }
    if (when == null) return null;

    String? clean(dynamic v) {
      if (v is! String) return null;
      final t = v.trim();
      return t.isEmpty ? null : t;
    }

    return NotificationModel(
      id: id,
      title: (data['title'] as String?)?.trim() ?? '',
      description: (data['description'] as String?)?.trim() ?? '',
      dateTime: when,
      image: clean(data['image']),
      onTapLink: clean(data['onTapLink']),
    );
  }

  NotificationEntity toEntity() {
    return NotificationEntity(
      id: id,
      title: title,
      description: description,
      dateTime: dateTime,
      image: image,
      onTapLink: onTapLink,
    );
  }
}
