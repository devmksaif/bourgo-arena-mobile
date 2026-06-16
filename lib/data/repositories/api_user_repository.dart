import 'dart:async';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/data/api/api_client.dart';
import 'package:bourgo_arena_mobile/data/api/api_error_handler.dart';
import 'package:bourgo_arena_mobile/data/mappers/user_mapper.dart';
import 'package:bourgo_arena_mobile/data/models/user_profile_model.dart';
import 'package:bourgo_arena_mobile/domain/core/app_error_code.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/user.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

/// Laravel API implementation of [UserRepository].
class ApiUserRepository implements UserRepository {
  final ApiClient _apiClient;

  ApiUserRepository(this._apiClient);

  @override
  Future<Result<User, Failure>> getUserProfile() {
    if (!_apiClient.hasToken) {
      return Future.value(
        Result.failure(
          AuthFailure(AppErrorCode.invalidCredentials, 'Guest user'),
        ),
      );
    }
    return executeApiCall(() async {
      final response =
          await _apiClient.get(
                '/member/profile',
                fullResponse: true,
                cachePolicy: CachePolicy.refresh,
                maxStale: const Duration(minutes: 1),
              )
              as Map<String, dynamic>;
      final data = response['data'] as Map<String, dynamic>? ?? response;
      final userModel = UserProfileModel.fromJson(data);
      return Result.success(UserMapper.toEntity(userModel));
    });
  }

  @override
  Future<Result<User, Failure>> updateUserProfile(User user) {
    if (!_apiClient.hasToken) {
      return Future.value(
        Result.failure(
          AuthFailure(AppErrorCode.invalidCredentials, 'Guest user'),
        ),
      );
    }
    return executeApiCall(() async {
      final model = UserMapper.fromEntity(user);
      final response =
          await _apiClient.put('/member/profile', model.toJson())
              as Map<String, dynamic>;
      unawaited(_apiClient.invalidateCacheForPath('/member/profile'));
      final updatedModel = UserProfileModel.fromJson(response);
      return Result.success(UserMapper.toEntity(updatedModel));
    });
  }

  @override
  Future<Result<void, Failure>> updatePreferences(
    Map<String, dynamic> preferences,
  ) {
    if (!_apiClient.hasToken) {
      return Future.value(
        Result.failure(
          AuthFailure(AppErrorCode.invalidCredentials, 'Guest user'),
        ),
      );
    }
    return executeApiCall(() async {
      await _apiClient.put('/member/profile', {'preferences': preferences});
      unawaited(_apiClient.invalidateCacheForPath('/member/profile'));
      return Result.success(null);
    });
  }
}
