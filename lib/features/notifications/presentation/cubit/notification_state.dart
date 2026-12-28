import '../../data/models/notification_model.dart';

sealed class NotificationState {
  const NotificationState();
}

final class NotificationInitial extends NotificationState {
  const NotificationInitial();
}

final class NotificationLoading extends NotificationState {
  const NotificationLoading();
}

final class NotificationLoaded extends NotificationState {
  const NotificationLoaded(this.notifications);

  final List<AppNotification> notifications;

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;
}

final class NotificationError extends NotificationState {
  const NotificationError(this.message);

  final String message;
}
