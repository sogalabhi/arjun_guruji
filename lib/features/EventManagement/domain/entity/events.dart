import 'package:arjun_guruji/features/EventManagement/domain/entity/activity.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/organiser.dart';

class EventEntity {
  final String id;
  String title;
  String eventType;
  DateTime startDate;
  DateTime endDate;
  String venue;
  String city;
  String place;
  String? guest;
  String? frequency;
  String? day;
  List<ActivityEntity>? activities;
  String description; // Event details/description
  int interestedCount; // Number of users marked interested
  List<String> galleryLinks; // Array of links to images/videos
  String status; // Event status ("Upcoming", "Completed", "Cancelled", etc.)
  OrganizerInfoEntity? organizerInfo; // Organizer details for Non-Trust events
  List<String>? tags; // Event tags (Spiritual, Cultural, etc.)
  final bool isFeatured;
  final DateTime? lastUpdated;

  /// Programmes that belong together (e.g. "Navaratri 2026") share a series
  /// name and are listed as one entry. Empty when not part of a series.
  final String series;

  /// Cover photo, separate from [galleryLinks]. Empty when not set.
  final String imageUrl;

  /// Link to the venue in a maps app. Empty when not set.
  final String mapUrl;

  /// A fixed website link name from the record's "slug" field ("sai-baba-arti"),
  /// used instead of the one made from the title. Empty when not set.
  final String linkName;

  EventEntity({
    required this.id,
    required this.title,
    required this.eventType,
    required this.startDate,
    required this.endDate,
    required this.venue,
    required this.city,
    required this.place,
    this.guest,
    this.frequency,
    this.day,
    this.activities,
    required this.description,
    required this.interestedCount,
    required this.galleryLinks,
    required this.status,
    this.organizerInfo,
    this.tags,
    this.isFeatured = false,
    this.lastUpdated,
    this.series = '',
    this.imageUrl = '',
    this.mapUrl = '',
    this.linkName = '',
  });
}
