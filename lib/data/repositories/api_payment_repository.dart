import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/data/api/api_client.dart';
import 'package:bourgo_arena_mobile/data/api/api_error_handler.dart';
import 'package:bourgo_arena_mobile/data/mappers/payment_mapper.dart';
import 'package:bourgo_arena_mobile/data/models/payment_model.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/payment.dart';
import 'package:bourgo_arena_mobile/domain/repositories/payment_repository.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

class ApiPaymentRepository implements PaymentRepository {
  final ApiClient _apiClient;

  ApiPaymentRepository(this._apiClient);

  @override
  Future<Result<List<Payment>, Failure>> getUserPayments({
    int page = 1,
    int limit = 15,
  }) {
    return executeApiCall(() async {
      final response =
          await _apiClient.get(
                '/user/payments',
                fullResponse: true,
                queryParameters: {
                  'page': page.toString(),
                  'per_page': limit.toString(),
                },
                cachePolicy: CachePolicy.request,
                maxStale: const Duration(minutes: 5),
              )
              as Map<String, dynamic>;

      final data = response['data'] as List<dynamic>? ?? [];
      final payments = data.map((json) {
        return PaymentMapper.toEntity(
          PaymentModel.fromJson(json as Map<String, dynamic>),
        );
      }).toList();

      return Result.success(payments);
    });
  }

  @override
  Future<Result<Map<String, dynamic>, Failure>> initiatePayment({
    required double amount,
    String? currency = 'TND',
    String? provider,
    String? description,
    String? type,
    int? reservationId,
    int? subscriptionId,
    String? successUrl,
    String? failureUrl,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
  }) {
    return executeApiCall(() async {
      final body = <String, dynamic>{'amount': amount};
      if (currency != null) body['currency'] = currency;
      if (provider != null) body['provider'] = provider;
      if (description != null) body['description'] = description;
      if (type != null) body['type'] = type;
      if (reservationId != null) body['reservation_id'] = reservationId;
      if (subscriptionId != null) body['subscription_id'] = subscriptionId;
      if (successUrl != null) body['success_url'] = successUrl;
      if (failureUrl != null) body['failure_url'] = failureUrl;
      if (firstName != null) body['first_name'] = firstName;
      if (lastName != null) body['last_name'] = lastName;
      if (email != null) body['email'] = email;
      if (phone != null) body['phone'] = phone;

      final response =
          await _apiClient.post('/payments/initiate', body)
              as Map<String, dynamic>;
      return Result.success(response);
    });
  }

  @override
  Future<Result<Map<String, dynamic>, Failure>> verifyPayment({
    String? paymentReference,
    String? gatewayTransactionId,
  }) {
    return executeApiCall(() async {
      final body = <String, dynamic>{};
      if (paymentReference != null) {
        body['payment_reference'] = paymentReference;
      }
      if (gatewayTransactionId != null) {
        body['gateway_transaction_id'] = gatewayTransactionId;
      }

      final response =
          await _apiClient.post('/payments/verify', body)
              as Map<String, dynamic>;
      return Result.success(response);
    });
  }
}
