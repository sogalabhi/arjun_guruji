import 'package:arjun_guruji/features/EventManagement/data/model/events_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

abstract class EventRemoteDataSource {
  Future<List<EventModel>> getAllEvents();
  Future<void> updateInterestedCount(
      {required String eventId, required bool increment});
  Future<List<Map<String, dynamic>>> fetchEventTimestamps();
}

class EventRemoteDataSourceImpl implements EventRemoteDataSource {
  final FirebaseFirestore firestore;

  EventRemoteDataSourceImpl(this.firestore);

  @override
  Future<List<EventModel>> getAllEvents() async {
    final snapshot = await firestore.collection('events').get();
    // A malformed document (no usable start date) is skipped instead of
    // failing the whole list.
    return snapshot.docs
        .map((doc) => EventModel.tryFromFirestore(doc.id, doc.data()))
        .whereType<EventModel>()
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchEventTimestamps() async {
    final snapshot = await firestore.collection('events').get();
    // Same filter as getAllEvents, so skipped documents don't look like
    // missing ones and trigger a resync on every open.
    return snapshot.docs
        .where((doc) => EventModel.tryFromFirestore(doc.id, doc.data()) != null)
        .map((doc) {
      final data = doc.data();
      final lastUpdated = data['lastUpdated'];
      return {
        'id': doc.id,
        'title': data['title'] as String? ?? '',
        'lastUpdated': lastUpdated is Timestamp ? lastUpdated.toDate() : null,
      };
    }).toList();
  }

  @override
  Future<void> updateInterestedCount(
      {required String eventId, required bool increment}) async {
    final docRef = firestore.collection('events').doc(eventId);

    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;

      final currentCount = snapshot.get('interestedCount') ?? 0;
      final updatedCount = increment
          ? currentCount + 1
          : (currentCount - 1).clamp(0, double.infinity);

      transaction.update(docRef, {'interestedCount': updatedCount});
    });
  }
}
