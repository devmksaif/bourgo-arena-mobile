import 'dart:typed_data';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/child_profile.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/add_child_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/update_child_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/profile/viewmodels/add_edit_child_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bourgo_arena_mobile/domain/core/app_error_code.dart';

class MockAddChildUseCase extends Mock implements AddChildUseCase {}

class MockUpdateChildUseCase extends Mock implements UpdateChildUseCase {}

class FakeChildProfile extends Fake implements ChildProfile {}

void main() {
  late MockAddChildUseCase mockAddChildUseCase;
  late MockUpdateChildUseCase mockUpdateChildUseCase;

  setUpAll(() {
    registerFallbackValue(FakeChildProfile());
  });

  setUp(() {
    mockAddChildUseCase = MockAddChildUseCase();
    mockUpdateChildUseCase = MockUpdateChildUseCase();
  });

  group('AddEditChildViewModel (add mode)', () {
    late AddEditChildViewModel viewModel;

    setUp(() {
      viewModel = AddEditChildViewModel(
        addChildUseCase: mockAddChildUseCase,
        updateChildUseCase: mockUpdateChildUseCase,
      );
    });

    test('passes avatarFilePath to addChild use case on submit', () async {
      viewModel.setAvatarFilePath('/path/to/avatar.jpg');
      viewModel.firstNameController.text = 'Mia';
      viewModel.lastNameController.text = 'Morgan';
      viewModel.setGender('female');
      viewModel.setBirthDate(DateTime.utc(2016, 5, 8));

      when(
        () => mockAddChildUseCase.execute(
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          gender: any(named: 'gender'),
          birthDate: any(named: 'birthDate'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer(
        (_) async => Result.success(
          ChildProfile(
            id: 'child-1',
            firstName: 'Mia',
            lastName: 'Morgan',
            birthDate: DateTime.utc(2016, 5, 8),
            gender: 'female',
          ),
        ),
      );

      await viewModel.submitChild();

      verify(
        () => mockAddChildUseCase.execute(
          firstName: 'Mia',
          lastName: 'Morgan',
          gender: 'female',
          birthDate: DateTime.utc(2016, 5, 8),
          avatarFilePath: '/path/to/avatar.jpg',
          avatarBytes: null,
        ),
      ).called(1);
    });

    test('passes avatarBytes to addChild use case on submit', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      viewModel.setAvatarFilePath('/path/to/avatar.jpg', bytes: bytes);
      viewModel.firstNameController.text = 'Mia';
      viewModel.lastNameController.text = 'Morgan';
      viewModel.setGender('female');
      viewModel.setBirthDate(DateTime.utc(2016, 5, 8));

      when(
        () => mockAddChildUseCase.execute(
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          gender: any(named: 'gender'),
          birthDate: any(named: 'birthDate'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer(
        (_) async => Result.success(
          ChildProfile(
            id: 'child-1',
            firstName: 'Mia',
            lastName: 'Morgan',
            birthDate: DateTime.utc(2016, 5, 8),
            gender: 'female',
          ),
        ),
      );

      await viewModel.submitChild();

      verify(
        () => mockAddChildUseCase.execute(
          firstName: 'Mia',
          lastName: 'Morgan',
          gender: 'female',
          birthDate: DateTime.utc(2016, 5, 8),
          avatarFilePath: '/path/to/avatar.jpg',
          avatarBytes: bytes,
        ),
      ).called(1);
    });

    test('returns true on successful submit with avatar', () async {
      viewModel.setAvatarFilePath('/path/to/avatar.jpg');
      viewModel.firstNameController.text = 'Mia';
      viewModel.lastNameController.text = 'Morgan';
      viewModel.setGender('female');
      viewModel.setBirthDate(DateTime.utc(2016, 5, 8));

      when(
        () => mockAddChildUseCase.execute(
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          gender: any(named: 'gender'),
          birthDate: any(named: 'birthDate'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer(
        (_) async => Result.success(
          ChildProfile(
            id: 'child-1',
            firstName: 'Mia',
            lastName: 'Morgan',
            birthDate: DateTime.utc(2016, 5, 8),
            gender: 'female',
          ),
        ),
      );

      final result = await viewModel.submitChild();
      expect(result, isTrue);
    });

    test('returns false when validation fails', () async {
      viewModel.setAvatarFilePath('/path/to/avatar.jpg');
      // Don't set any form fields - validation should fail

      final result = await viewModel.submitChild();
      expect(result, isFalse);
      verifyNoMoreInteractions(mockAddChildUseCase);
    });
  });

  group('AddEditChildViewModel (edit mode)', () {
    late AddEditChildViewModel viewModel;

    final existingChild = ChildProfile(
      id: 'child-1',
      firstName: 'Mia',
      lastName: 'Morgan',
      birthDate: DateTime.utc(2016, 5, 8),
      gender: 'female',
      avatarUrl: 'https://example.com/old_avatar.png',
    );

    setUp(() {
      viewModel = AddEditChildViewModel(
        addChildUseCase: mockAddChildUseCase,
        updateChildUseCase: mockUpdateChildUseCase,
        child: existingChild,
      );
    });

    test('passes avatarFilePath to updateChild use case', () async {
      viewModel.setAvatarFilePath('/path/to/new_avatar.jpg');

      when(
        () => mockUpdateChildUseCase.execute(
          id: any(named: 'id'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          gender: any(named: 'gender'),
          birthDate: any(named: 'birthDate'),
          avatarFilePath: any(named: 'avatarFilePath'),
          avatarBytes: any(named: 'avatarBytes'),
        ),
      ).thenAnswer(
        (_) async => Result.success(existingChild),
      );

      await viewModel.submitChild();

      verify(
        () => mockUpdateChildUseCase.execute(
          id: 'child-1',
          firstName: 'Mia',
          lastName: 'Morgan',
          gender: 'female',
          birthDate: DateTime.utc(2016, 5, 8),
          avatarFilePath: '/path/to/new_avatar.jpg',
          avatarBytes: null,
        ),
      ).called(1);
    });
  });
}
