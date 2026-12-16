import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/notification_model.dart';

class NotificationsRemoteDataSource {
  final FirebaseFirestore firestore;

  NotificationsRemoteDataSource({FirebaseFirestore? firestoreInstance})
      : firestore = firestoreInstance ?? FirebaseFirestore.instance;

  /// Visible announcements, newest first.
  Future<List<NotificationModel>> fetchNotifications() async {
    final querySnapshot = await firestore
        .collection('Notifications')
        .where('isVisible', isEqualTo: true)
        .get();

    final notifications = <NotificationModel>[];
    for (final doc in querySnapshot.docs) {
      final model = NotificationModel.fromFirestore(doc.id, doc.data());
      if (model != null) notifications.add(model);
    }
    notifications.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return notifications;
  }
}
