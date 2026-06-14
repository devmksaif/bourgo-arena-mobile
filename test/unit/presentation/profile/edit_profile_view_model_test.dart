import 'dart:typed_data';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/core/app_error_code.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_session.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_state.dart';
import 'package:bourgo_arena_mobile/domain/entities/user.dart';
import 'package:bourgo_arena_mobile/domain/repositories/auth_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/user/update_user_profile_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/presentation/profile/edit_profile_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockUpdateUserProfileUseCase extends Mock
    implements UpdateUserProfileUseCase {}

class MockAuthStateNotifier extends Mock implements AuthStateNotifier {}

class FakeUser extends Fake implements User {}

void main() {
  late EditProfileViewModel viewModel;
  late MockAuthRepository mockAuthRepository;
  late MockUpdateUserProfileUseCase mockUpdateUserProfileUseCase;
  late MockAuthStateNotifier mockAuthStateNotifier;

  final testUser = User(
    id: 'user-1',
    firstName: 'Alex',
    lastName: 'Morgan',
    email: 'alex@example.com',
    phone: '+15550000000',
    avatarUrl: 'https://example.com/avatar.png',
    loyaltyPoints: 120,
    subscriptionLevel: 'premium',
  );

  final testSession = AuthSession(
    user: testUser,
    state: AuthState.authenticated,
  );

  setUpAll(() {
    registerFallbackValue(FakeUser());
  });

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    mockUpdateUserProfileUseCase = MockUpdateUserProfileUseCase();
    mockAuthStateNotifier = MockAuthStateNotifier();

    when(() => mockAuthStateNotifier.currentUser).thenReturn(testUser);
    when(() => mockAuthStateNotifier.addListener(any())).thenReturn(null);
    when(() => mockAuthStateNotifier.removeListener(any())).thenReturn(null);
    when(
      () => mockAuthRepository.getUserProfile(),
    ).thenAnswer((_) async => Result.success(testSession));

    viewModel = EditProfileViewModel(
      updateUserProfileUseCase: mockUpdateUserProfileUseCase,
      authRepository: mockAuthRepository,
      authStateNotifier: mockAuthStateNotifier,
    );
  });

  group('EditProfileViewModel', () {
    group('uploadAvatar', () {
      test('calls repository.uploadAvatar and returns true on success', () async {
        when(
          () => mockAuthRepository.uploadAvatar(
            any(),
            fileBytes: any(named: 'fileBytes'),
          ),
        ).thenAnswer((_) async => Result.success(testSession));

        final result = await viewModel.uploadAvatar('/path/to/avatar.jpg');

        expect(result, isTrue);
        verify(
          () => mockAuthRepository.uploadAvatar(
            '/path/to/avatar.jpg',
            fileBytes: null,
          ),
        ).called(1);
      });

      test('calls repository.uploadAvatar with fileBytes on web', () async {
        final bytes = Uint8List.fromList([1, 2, 3]);

        when(
          () => mockAuthRepository.uploadAvatar(
            any(),
            fileBytes: any(named: 'fileBytes'),
          ),
        ).thenAnswer((_) async => Result.success(testSession));

        final result = await viewModel.uploadAvatar(
          '/path/to/avatar.jpg',
          fileBytes: bytes,
        );

        expect(result, isTrue);
        verify(
          () => mockAuthRepository.uploadAvatar(
            '/path/to/avatar.jpg',
            fileBytes: bytes,
          ),
        ).called(1);
      });

      test('sets isUploadingAvatar to true during upload and false after', () async {
        when(
          () => mockAuthRepository.uploadAvatar(
            any(),
            fileBytes: any(named: 'fileBytes'),
          ),
        ).thenAnswer((_) async {
          // Simulate an async upload delay
          await Future.delayed(const Duration(milliseconds: 10));
          return Result.success(testSession);
        });

        final uploadFuture = viewModel.uploadAvatar('/path/to/avatar.jpg');
        expect(viewModel.isUploadingAvatar, isTrue);

        await uploadFuture;
        expect(viewModel.isUploadingAvatar, isFalse);
      });

      test('returns false on repository failure', () async {
        when(
          () => mockAuthRepository.uploadAvatar(
            any(),
            fileBytes: any(named: 'fileBytes'),
          ),
        ).thenAnswer(
          (_) async => Result.failure(
            const ServerFailure(AppErrorCode.serverError, 'Upload failed'),
          ),
        );

        final result = await viewModel.uploadAvatar('/path/to/avatar.jpg');

        expect(result, isFalse);
      });

      test('returns false on exception', () async {
        when(
          () => mockAuthRepository.uploadAvatar(
            any(),
            fileBytes: any(named: 'fileBytes'),
          ),
        ).thenThrow(Exception('Unexpected error'));

        final result = await viewModel.uploadAvatar('/path/to/avatar.jpg');

        expect(result, isFalse);
      });
    });

    group('deleteAvatar', () {
      test('calls repository.deleteAvatar and returns true on success', () async {
        final updatedUser = testUser.copyWith(avatarUrl: null);
        final updatedSession = AuthSession(
          user: updatedUser,
          state: AuthState.authenticated,
        );

        when(
          () => mockAuthRepository.deleteAvatar(),
        ).thenAnswer((_) async => Result.success(updatedSession));

        final result = await viewModel.deleteAvatar();

        expect(result, isTrue);
        verify(() => mockAuthRepository.deleteAvatar()).called(1);
      });

      test('sets isUploadingAvatar to true during delete and false after', () async {
        when(
          () => mockAuthRepository.deleteAvatar(),
        ).thenAnswer((_) async {
          await Future.delayed(const Duration(milliseconds: 10));
          return Result.success(testSession);
        });

        final deleteFuture = viewModel.deleteAvatar();
        expect(viewModel.isUploadingAvatar, isTrue);

        await deleteFuture;
        expect(viewModel.isUploadingAvatar, isFalse);
      });

      test('returns false on repository failure', () async {
        when(
          () => mockAuthRepository.deleteAvatar(),
        ).thenAnswer(
          (_) async => Result.failure(
            const ServerFailure(AppErrorCode.serverError, 'Delete failed'),
          ),
        );

        final result = await viewModel.deleteAvatar();

        expect(result, isFalse);
      });

      test('returns false on exception', () async {
        when(
          () => mockAuthRepository.deleteAvatar(),
        ).thenThrow(Exception('Unexpected error'));

        final result = await viewModel.deleteAvatar();

        expect(result, isFalse);
      });
    });
  });
}
