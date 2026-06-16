import 'dart:async';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/data/api/api_client.dart';
import 'package:bourgo_arena_mobile/data/api/api_error_handler.dart';
import 'package:bourgo_arena_mobile/data/mappers/subscription_mapper.dart';
import 'package:bourgo_arena_mobile/data/models/subscription_model.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/subscription.dart';
import 'package:bourgo_arena_mobile/domain/repositories/subscription_repository.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

/// Laravel API implementation of [SubscriptionRepository].
class ApiSubscriptionRepository implements SubscriptionRepository {
  final ApiClient _apiClient;

  ApiSubscriptionRepository(this._apiClient);

  @override
  Future<Result<List<Subscription>, Failure>> getActiveSubscriptions() {
    if (!_apiClient.hasToken) {
      return Future.value(const Success([]));
    }
    return executeApiCall(() async {
      final response = await _apiClient.get(
        '/member/subscription',
        fullResponse: true,
        cachePolicy: CachePolicy.refresh,
        maxStale: const Duration(minutes: 5),
      );

      final data =
          (response as Map<String, dynamic>)['data'] as List<dynamic>? ?? [];
      final subscriptions = data.map((json) {
        return SubscriptionMapper.toEntity(
          SubscriptionModel.fromJson(json as Map<String, dynamic>),
        );
      }).toList();

      return Result.success(subscriptions);
    });
  }

  @override
  Future<Result<List<Subscription>, Failure>> getSubscriptionHistory() {
    if (!_apiClient.hasToken) {
      return Future.value(const Success([]));
    }
    return executeApiCall(() async {
      final response = await _apiClient.get(
        '/member/subscriptions/history',
        fullResponse: true,
      );

      final data =
          (response as Map<String, dynamic>)['data'] as List<dynamic>? ?? [];
      final subscriptions = data.map((json) {
        return SubscriptionMapper.toEntity(
          SubscriptionModel.fromJson(json as Map<String, dynamic>),
        );
      }).toList();

      return Result.success(subscriptions);
    });
  }

  @override
  Future<Result<Subscription, Failure>> subscribeToPlan(
    String planId, {
    String? childId,
  }) {
    return executeApiCall(() async {
      final body = <String, dynamic>{'plan_id': planId};
      final Map<String, dynamic> response;
      if (childId != null) {
        response =
            await _apiClient.post(
                  '/family/children/$childId/subscriptions',
                  body,
                )
                as Map<String, dynamic>;
      } else {
        response =
            await _apiClient.post('/subscriptions', body)
                as Map<String, dynamic>;
      }
      unawaited(_apiClient.invalidateCacheForPath('/member/subscription'));
      final data = response['data'] as Map<String, dynamic>? ?? response;
      return Result.success(
        SubscriptionMapper.toEntity(SubscriptionModel.fromJson(data)),
      );
    });
  }

  @override
  Future<Result<void, Failure>> cancelSubscription(String subscriptionId) {
    return executeApiCall(() async {
      await _apiClient.post('/subscriptions/$subscriptionId/cancel', {});
      unawaited(_apiClient.invalidateCacheForPath('/member/subscription'));
      return Result.success(null);
    });
  }
}
