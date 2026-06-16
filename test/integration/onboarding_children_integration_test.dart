import 'package:bourgo_arena_mobile/core/utils/device_identity_storage.dart';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/data/api/api_client.dart';
import 'package:bourgo_arena_mobile/data/repositories/api_auth_repository.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_session.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_state.dart';
import 'package:bourgo_arena_mobile/domain/repositories/device_registration_repository.dart';
import 'package:bourgo_arena_mobile/domain/repositories/session_repository.dart';
import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../unit/data/repositories/repository_test_fixtures.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockSessionRepository extends Mock implements SessionRepository {}

class MockDeviceIdentityStorage extends Mock implements DeviceIdentityStorage {}

class MockDeviceRegistrationRepository extends Mock
    implements DeviceRegistrationRepository {}

void main() {
  late MockApiClient apiClient;
  late MockSessionRepository sessionRepository;
  late MockDeviceIdentityStorage deviceIdentityStorage;
  late MockDeviceRegistrationRepository deviceRegistrationRepo;
  late ApiAuthRepository repository;

  setUp(() {
    apiClient = MockApiClient();
    sessionRepository = MockSessionRepository();
    deviceIdentityStorage = MockDeviceIdentityStorage();
    deviceRegistrationRepo = MockDeviceRegistrationRepository();
    repository = ApiAuthRepository(
      apiClient,
      sessionRepository,
      deviceIdentityStorage,
      deviceRegistrationRepo,
    );

    // Default stubs for session repository
    when(
      () => sessionRepository.saveAuthToken(any()),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.getAuthToken(),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.saveAuthState(any()),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.getAuthState(),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.savePendingVerificationEmail(any()),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.getPendingVerificationEmail(),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.isOnboardingCompleted(),
    ).thenAnswer((_) async => const Success(false));
    when(
      () => sessionRepository.setOnboardingCompleted(any()),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.clearSession(),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => sessionRepository.shouldSkipLoginOtpForever(),
    ).thenAnswer((_) async => const Success(false));
    when(
      () => sessionRepository.getThemeMode(),
    ).thenAnswer((_) async => const Success(ThemeMode.system));
    when(
      () => sessionRepository.getLocale(),
    ).thenAnswer((_) async => const Success(Locale('en')));
    when(
      () => sessionRepository.areNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.arePromotionalNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.areAccountNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.areReservationsNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.areSubscriptionsNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.areCoursesNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.areLoyaltyNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => sessionRepository.areFamilyNotificationsEnabled(),
    ).thenAnswer((_) async => const Success(true));

    when(
      () => apiClient.get(any(), includeAuth: any(named: 'includeAuth')),
    ).thenAnswer(
      (_) async => {
        'email_verified': true,
        'phone_verified': true,
        'is_fully_verified': true,
      },
    );

    // Default mock for profile update
    when(
      () => apiClient.put('/member/profile', any()),
    ).thenAnswer((_) async => {});
  });

  group('completeRegistration with children -', () {
    test('sends children array to the API correctly', () async {
      final child1 = testChildEntity(
        id: 'child-1',
        firstName: 'Mia',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: 'female',
      );
      final child2 = testChildEntity(
        id: 'child-2',
        firstName: 'Leo',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2019, 3, 15),
        gender: 'male',
      );

      final user = testUserEntity(
        birthDate: DateTime.utc(1990, 1, 1),
        isParentAccount: true,
        children: [child1, child2],
      );

      Map<String, dynamic>? capturedBody;
      when(
        () => apiClient.post('/auth/complete-registration', any()),
      ).thenAnswer(
        (invocation) async {
          capturedBody = invocation.positionalArguments[1] as Map<String, dynamic>;
          return {
            'state': 'active',
            'token': 'final-token',
            'user': testUserJson(),
          };
        },
      );

      final result = await repository.completeRegistration(user);

      expect(result, isA<Success<void, dynamic>>());
      expect(capturedBody, isNotNull);

      expect(capturedBody!['is_parent_account'], isTrue);
      expect(capturedBody!['children'], isA<List<dynamic>>());
      expect((capturedBody!['children'] as List<dynamic>).length, 2);

      final children = capturedBody!['children'] as List<dynamic>;
      expect(children[0]['first_name'], 'Mia');
      expect(children[0]['last_name'], 'Morgan');
      expect(children[0]['birth_date'], '2016-05-08');
      expect(children[0]['gender'], 'female');

      expect(children[1]['first_name'], 'Leo');
      expect(children[1]['last_name'], 'Morgan');
      expect(children[1]['birth_date'], '2019-03-15');
      expect(children[1]['gender'], 'male');
    });

    test('omits children from payload when list is empty', () async {
      final user = testUserEntity(
        birthDate: DateTime.utc(1990, 1, 1),
        isParentAccount: false,
        children: const [],
      );

      Map<String, dynamic>? capturedBody;
      when(
        () => apiClient.post('/auth/complete-registration', any()),
      ).thenAnswer(
        (invocation) async {
          capturedBody = invocation.positionalArguments[1] as Map<String, dynamic>;
          return {
            'state': 'active',
            'token': 'final-token',
            'user': testUserJson(),
          };
        },
      );

      final result = await repository.completeRegistration(user);

      expect(result, isA<Success<void, dynamic>>());
      expect(capturedBody, isNotNull);

      expect(capturedBody!['is_parent_account'], isFalse);
      expect(capturedBody!.containsKey('children'), isFalse);
    });

    test('omits gender key when child gender is null', () async {
      final child = testChildEntity(
        id: 'child-1',
        firstName: 'Taylor',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: null,
      );

      final user = testUserEntity(
        birthDate: DateTime.utc(1990, 1, 1),
        isParentAccount: true,
        children: [child],
      );

      Map<String, dynamic>? capturedBody;
      when(
        () => apiClient.post('/auth/complete-registration', any()),
      ).thenAnswer(
        (invocation) async {
          capturedBody = invocation.positionalArguments[1] as Map<String, dynamic>;
          return {
            'state': 'active',
            'token': 'final-token',
            'user': testUserJson(),
          };
        },
      );

      final result = await repository.completeRegistration(user);

      expect(result, isA<Success<void, dynamic>>());
      expect(capturedBody, isNotNull);

      final children = capturedBody!['children'] as List<dynamic>;
      expect(children.length, 1);
      expect(children[0]['first_name'], 'Taylor');
      expect(children[0]['last_name'], 'Morgan');
      expect(children[0]['birth_date'], '2016-05-08');
      expect(children[0].containsKey('gender'), isFalse);
    });

    test('preserves children through auth session user after completion', () async {
      final child = testChildEntity(
        id: 'child-1',
        firstName: 'Mia',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: 'female',
      );

      final user = testUserEntity(
        birthDate: DateTime.utc(1990, 1, 1),
        isParentAccount: true,
        children: [child],
      );

      when(
        () => apiClient.post('/auth/complete-registration', any()),
      ).thenAnswer(
        (_) async => {
          'state': 'active',
          'token': 'final-token',
          'user': testUserJson(
            children: [
              testChildJson(
                id: 'child-1',
                firstName: 'Mia',
                lastName: 'Morgan',
                birthDate: DateTime.utc(2016, 5, 8),
                gender: 'female',
              ),
            ],
          ),
        },
      );

      final expectation = expectLater(
        repository.onAuthStateChanged,
        emitsInOrder([
          predicate(
            (v) =>
                v is AuthSession &&
                v.state == AuthState.authenticated &&
                v.user?.children.length == 1 &&
                v.user?.children.first.firstName == 'Mia',
          ),
        ]),
      );

      final result = await repository.completeRegistration(user);

      expect(result, isA<Success<void, dynamic>>());

      await expectation;
    });
  });
}
