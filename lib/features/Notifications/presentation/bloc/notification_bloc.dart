import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/usecases/usecase.dart';
import 'notification_event.dart';
import 'notification_state.dart';
import '../../domain/usecases/fetch_notifications_usecase.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final FetchNotificationsUseCase fetchNotificationsUseCase;

  NotificationBloc(this.fetchNotificationsUseCase)
      : super(NotificationInitial()) {
    on<FetchNotifications>((event, emit) async {
      final previous = state;
      final keepList = event.refresh && previous is NotificationLoaded;
      if (!keepList) emit(NotificationLoading());
      try {
        final result = await fetchNotificationsUseCase(NoParams());
        result.fold(
          (failure) => emit(keepList
              ? NotificationLoaded(previous.notifications, refreshFailed: true)
              : NotificationError(failure)),
          (notifications) => emit(NotificationLoaded(notifications)),
        );
      } catch (e) {
        emit(keepList
            ? NotificationLoaded(previous.notifications, refreshFailed: true)
            : NotificationError('$e'));
      } finally {
        if (!(event.done?.isCompleted ?? true)) event.done!.complete();
      }
    });
  }
}
