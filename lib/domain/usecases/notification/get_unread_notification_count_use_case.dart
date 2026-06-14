import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/repositories/notification_repository.dart';

class GetUnreadNotificationCountUseCase {
  final NotificationRepository _repository;

  GetUnreadNotificationCountUseCase(this._repository);

  Future<Result<int, Failure>> call() => _repository.getUnreadCount();
}
