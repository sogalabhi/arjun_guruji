import 'package:arjun_guruji/features/EventManagement/domain/entity/activity.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';

/// Parses "2026-12-17T10:00:00" as IST wall-clock time.
DateTime ist(String iso) => DateTime.parse('$iso+05:30');

/// A one-off programme. [start] and [end] are IST wall-clock strings.
EventEntity event(
  String id,
  String start, [
  String? end,
  String? title,
  String eventType = 'Simple',
  String venue = '',
  String city = '',
  String place = '',
  String series = '',
  String imageUrl = '',
  String mapUrl = '',
  List<String> galleryLinks = const [],
  List<ActivityEntity>? activities,
  String status = 'Upcoming',
  String description = '',
]) =>
    EventEntity(
      id: id,
      title: title ?? id,
      eventType: eventType,
      startDate: ist(start),
      endDate: ist(end ?? start),
      venue: venue,
      city: city,
      place: place,
      description: description,
      interestedCount: 0,
      galleryLinks: galleryLinks,
      status: status,
      series: series,
      imageUrl: imageUrl,
      mapUrl: mapUrl,
      activities: activities,
    );

/// A weekly programme on [day] ("Thursday"), valid 12 Apr 2025 - 31 Dec 2030
/// unless [start] / [end] say otherwise.
EventEntity weekly(
  String id,
  String day, {
  String start = '2025-04-12T00:00:00',
  String end = '2030-12-31T00:00:00',
  String status = 'Upcoming',
  String venue = '',
  String city = '',
  List<ActivityEntity>? activities,
  String description = '',
}) =>
    EventEntity(
      id: id,
      title: id,
      eventType: 'Recurring',
      frequency: 'weekly',
      day: day,
      startDate: ist(start),
      endDate: ist(end),
      venue: venue,
      city: city,
      place: '',
      description: description,
      interestedCount: 0,
      galleryLinks: const [],
      status: status,
      activities: activities,
    );
