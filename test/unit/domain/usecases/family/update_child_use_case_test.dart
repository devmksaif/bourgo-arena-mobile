import 'dart:typed_data';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/child_profile.dart';
import 'package:bourgo_arena_mobile/domain/repositories/family_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/update_child_use_case.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:bourgo_arena_mobile/domain/core/app_error_code.dart';

class MockFamilyRepository extends Mock implements FamilyRepository {}

void main() {
  late MockFamilyRepository repository;
  late UpdateChildUseCase useCase;

  setUp(() {
    repository = MockFamilyRepository();
    useCase = UpdateChildUseCase(repository);
  });

  group('UpdateChildUseCase', () {
    final tChild = ChildProfile(
      id: 'child-1',
      firstName: 'Mia',
      lastName: 'Morgan',
      birthDate: DateTime.utc(2016, 5, 8),
      gender: 'female',
      avatarUrl: 'https://example.com/child.png',
    );

    test('passes avatarFilePath to repository', () async {
      when(
        () => repository.updateChild(
          id: any(named: 'id'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          birthDate: any(named: 'birthDate'),
          gender: any(named: 'gender'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer((_) async => Success<ChildProfile, Failure>(tChild));

      final result = await useCase.execute(
        id: 'child-1',
        firstName: 'Mia',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: 'female',
        avatarFilePath: '/path/to/avatar.jpg',
      );

      expect(result, isA<Success<ChildProfile, Failure>>());
      verify(
        () => repository.updateChild(
          id: 'child-1',
          firstName: 'Mia',
          lastName: 'Morgan',
          birthDate: DateTime.utc(2016, 5, 8),
          gender: 'female',
          avatarFilePath: '/path/to/avatar.jpg',
          avatarBytes: null,
        ),
      ).called(1);
    });

    test('passes avatarBytes to repository', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);

      when(
        () => repository.updateChild(
          id: any(named: 'id'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          birthDate: any(named: 'birthDate'),
          gender: any(named: 'gender'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer((_) async => Success<ChildProfile, Failure>(tChild));

      final result = await useCase.execute(
        id: 'child-1',
        firstName: 'Mia',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: 'female',
        avatarFilePath: '/path/to/avatar.jpg',
        avatarBytes: bytes,
      );

      expect(result, isA<Success<ChildProfile, Failure>>());
      verify(
        () => repository.updateChild(
          id: 'child-1',
          firstName: 'Mia',
          lastName: 'Morgan',
          birthDate: DateTime.utc(2016, 5, 8),
          gender: 'female',
          avatarFilePath: '/path/to/avatar.jpg',
          avatarBytes: bytes,
        ),
      ).called(1);
    });

    test('returns the child profile on success', () async {
      when(
        () => repository.updateChild(
          id: any(named: 'id'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          birthDate: any(named: 'birthDate'),
          gender: any(named: 'gender'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer((_) async => Success<ChildProfile, Failure>(tChild));

      final result = await useCase.execute(
        id: 'child-1',
        firstName: 'Mia',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: 'female',
        avatarFilePath: '/path/to/avatar.jpg',
      );

      expect(result, isA<Success<ChildProfile, Failure>>());
      expect(
        (result as Success<ChildProfile, Failure>).data.id,
        tChild.id,
      );
    });

    test('propagates repository failures unchanged', () async {
      const failure = ValidationFailure(
        AppErrorCode.validationFailed,
        'validation failed',
      );

      when(
        () => repository.updateChild(
          id: any(named: 'id'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          birthDate: any(named: 'birthDate'),
          gender: any(named: 'gender'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer(
        (_) async => FailureResult<ChildProfile, Failure>(failure),
      );

      final result = await useCase.execute(
        id: 'child-1',
        firstName: 'Mia',
        lastName: 'Morgan',
        birthDate: DateTime.utc(2016, 5, 8),
        gender: 'female',
        avatarFilePath: '/path/to/avatar.jpg',
      );

      expect(result, isA<FailureResult<ChildProfile, Failure>>());
      expect(
        (result as FailureResult<ChildProfile, Failure>).failure,
        same(failure),
      );
    });
  });
}
