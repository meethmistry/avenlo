import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/notification_model.dart';
import '../../data/repositories/notification_repository.dart';
import 'notification_state.dart';

class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit(this._repository) : super(const NotificationInitial());

  final NotificationRepository _repository;
  bool? _unreadOnly;

  Future<void> load({bool? unreadOnly}) async {
    _unreadOnly = unreadOnly;
    emit(const NotificationLoading());
    try {
      final notifications = await _repository.getAll(unreadOnly: unreadOnly);
      emit(NotificationLoaded(notifications));
    } catch (error) {
      emit(NotificationError(error.toString()));
    }
  }

  Future<bool> create(AppNotification notification) =>
      _mutate(() => _repository.create(notification));

  Future<bool> markRead(String id, {bool isRead = true}) =>
      _mutate(() => _repository.markRead(id, isRead: isRead));

  Future<bool> markAllRead() => _mutate(_repository.markAllRead);

  Future<bool> delete(String id) => _mutate(() => _repository.delete(id));

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load(unreadOnly: _unreadOnly);
      return true;
    } catch (error) {
      emit(NotificationError(error.toString()));
      return false;
    }
  }
}
