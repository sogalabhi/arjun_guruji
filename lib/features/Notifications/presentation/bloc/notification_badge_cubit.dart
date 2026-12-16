import 'package:arjun_guruji/core/usecases/usecase.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification_logic.dart';
import 'package:arjun_guruji/features/Notifications/domain/usecases/fetch_notifications_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationBadgeState extends Equatable {
  /// Announcements the user has not seen yet.
  final int unread;

  /// The announcement to show as the Home popup right now, if any.
  final NotificationEntity? popup;

  const NotificationBadgeState({this.unread = 0, this.popup});

  @override
  List<Object?> get props => [unread, popup?.id];
}

/// Feeds the Home bell badge and the Home popup from one fetch.
class NotificationBadgeCubit extends Cubit<NotificationBadgeState> {
  final FetchNotificationsUseCase _fetch;
  final NotificationSeenStore _store;
  final DateTime Function() _now;

  List<NotificationEntity> _all = const [];

  NotificationBadgeCubit(
    this._fetch,
    this._store, {
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(const NotificationBadgeState()) {
    // Reading on the Notifications page ticks this: recount without a fetch.
    _store.changes.addListener(_recount);
  }

  /// Loads the list and recounts. With [offerPopup] the newest eligible
  /// announcement is offered as [NotificationBadgeState.popup]. Failures are
  /// silent: the bell just shows no badge.
  Future<void> refresh({bool offerPopup = false}) async {
    try {
      final result = await _fetch(NoParams());
      final list = result.fold<List<NotificationEntity>?>((_) => null, (l) => l);
      if (list == null || isClosed) return;
      _all = list;
      final seen = await _store.load();
      if (isClosed) return;
      emit(NotificationBadgeState(
        unread: unreadCount(_all, seen),
        popup: offerPopup ? popupCandidate(_all, seen, _now()) : state.popup,
      ));
    } catch (_) {
      // Nothing to show; try again next time.
    }
  }

  /// The popup was shown: never offer this announcement again.
  Future<void> popupShown(NotificationEntity n) async {
    await _store.markPopupShown(n.id);
    if (!isClosed) emit(NotificationBadgeState(unread: state.unread));
  }

  Future<void> _recount() async {
    final seen = await _store.load();
    if (isClosed) return;
    emit(NotificationBadgeState(unread: unreadCount(_all, seen), popup: state.popup));
  }

  @override
  Future<void> close() {
    _store.changes.removeListener(_recount);
    return super.close();
  }
}
