import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/repositories/reservation_repository.dart';

/// Use case for checking slot availability before making a reservation.
class CheckAvailabilityUseCase {
  final ReservationRepository _repository;

  const CheckAvailabilityUseCase(this._repository);

  /// Returns true if the slot is available for booking on the given [date].
  Future<Result<bool, Failure>> call(
    String activitySessionId,
    String date,
  ) async {
    return _repository.checkAvailability(activitySessionId, date);
  }
}
