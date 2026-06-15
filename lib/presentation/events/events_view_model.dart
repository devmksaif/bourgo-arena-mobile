import 'dart:developer' as developer;

import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/domain/entities/family_member.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/event_use_cases.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/get_family_members_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:flutter/material.dart';

enum EventsLoadState { idle, loading, loaded, error, loadingMore }

class EventsViewModel extends ChangeNotifier {
  final GetEventsUseCase _getEventsUseCase;
  final RegisterForEventUseCase _registerForEventUseCase;
  final UserRepository _userRepository;
  final GetFamilyMembersUseCase _getFamilyMembersUseCase;

  List<Event> _events = [];
  EventsLoadState _state = EventsLoadState.idle;
  String? _errorMessage;
  String? _registeringEventId;
  String? _lastRegistrationStatus;
  int _currentPage = 1;
  bool _hasMore = true;
  String? _selectedSportType;
  bool _showFamilyFeatures = false;
  List<FamilyMember> _familyMembers = [];
  FamilyMember? _selectedMember;

  EventsViewModel({
    required GetEventsUseCase getEventsUseCase,
    required RegisterForEventUseCase registerForEventUseCase,
    required UserRepository userRepository,
    required GetFamilyMembersUseCase getFamilyMembersUseCase,
  }) : _getEventsUseCase = getEventsUseCase,
       _registerForEventUseCase = registerForEventUseCase,
       _userRepository = userRepository,
       _getFamilyMembersUseCase = getFamilyMembersUseCase {
    if (locator<AuthStateNotifier>().isAuthenticated) {
      loadEvents();
      _loadFamilyContext();
    }
  }

  List<Event> get events => _events;
  EventsLoadState get state => _state;
  bool get isLoading => _state == EventsLoadState.loading;
  bool get isLoadingMore => _state == EventsLoadState.loadingMore;
  String? get errorMessage => _errorMessage;
  String? get registeringEventId => _registeringEventId;
  bool get hasMore => _hasMore;
  String? get selectedSportType => _selectedSportType;
  bool get showFamilyFeatures => _showFamilyFeatures;
  List<FamilyMember> get familyMembers => _familyMembers;
  FamilyMember? get selectedMember => _selectedMember;

  void selectMember(FamilyMember member) {
    _selectedMember = member;
    notifyListeners();
  }

  void setSportType(String? sportType) {
    if (_selectedSportType == sportType) return;
    _selectedSportType = sportType;
    loadEvents();
  }

  Future<void> loadEvents() async {
    if (!locator<AuthStateNotifier>().isAuthenticated) {
      _state = EventsLoadState.loaded;
      notifyListeners();
      return;
    }

    _state = EventsLoadState.loading;
    _errorMessage = null;
    _currentPage = 1;
    _hasMore = true;
    notifyListeners();

    final result = await _getEventsUseCase(
      sportType: _selectedSportType,
      page: _currentPage,
    );
    result.when(
      success: (events) {
        _events = events;
        _hasMore = events.length >= 15;
        _state = EventsLoadState.loaded;
      },
      failure: (failure) {
        developer.log('EventsViewModel: ${failure.message}');
        _errorMessage = failure.message;
        _state = EventsLoadState.error;
      },
    );
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoadingMore || !_hasMore) return;
    _state = EventsLoadState.loadingMore;
    notifyListeners();

    final nextPage = _currentPage + 1;
    final result = await _getEventsUseCase(
      sportType: _selectedSportType,
      page: nextPage,
    );
    result.when(
      success: (events) {
        _events.addAll(events);
        _currentPage = nextPage;
        _hasMore = events.length >= 15;
        _state = EventsLoadState.loaded;
      },
      failure: (failure) {
        developer.log('EventsViewModel loadMore: ${failure.message}');
        _state = EventsLoadState.loaded;
      },
    );
    notifyListeners();
  }

  Future<void> _loadFamilyContext() async {
    final userResult = await _userRepository.getUserProfile();
    bool familyEnabled = false;
    userResult.when(
      success: (user) {
        final prefs = user.preferences ?? {};
        familyEnabled =
            (prefs['app']?['family_enabled'] as bool? ?? false) ||
                user.isParentAccount ||
                user.children.isNotEmpty;
      },
      failure: (_) {},
    );

    if (familyEnabled) {
      final membersResult = await _getFamilyMembersUseCase();
      membersResult.when(
        success: (members) {
          _familyMembers = members;
          if (members.isNotEmpty) {
            _selectedMember ??= members.firstWhere(
              (m) => m.isPrimary,
              orElse: () => members.first,
            );
          }
        },
        failure: (_) => _familyMembers = [],
      );
      _showFamilyFeatures = true;
    }
    notifyListeners();
  }

  Future<bool> registerForEvent(String eventId, {String? childId}) async {
    if (!locator<AuthStateNotifier>().isAuthenticated) return false;

    _registeringEventId = eventId;
    _lastRegistrationStatus = null;
    notifyListeners();

    final result = await _registerForEventUseCase(eventId, childId: childId);
    _registeringEventId = null;

    return result.when(
      success: (reg) {
        _lastRegistrationStatus = reg.status;

        final index = _events.indexWhere((e) => e.id == eventId);
        if (index != -1) {
          final oldEvent = _events[index];
          _events[index] = Event(
            id: oldEvent.id,
            name: oldEvent.name,
            description: oldEvent.description,
            sportType: oldEvent.sportType,
            format: oldEvent.format,
            maxParticipants: oldEvent.maxParticipants,
            participantsCount: (oldEvent.participantsCount ?? 0) + 1,
            registrationDeadline: oldEvent.registrationDeadline,
            startDate: oldEvent.startDate,
            endDate: oldEvent.endDate,
            images: oldEvent.images,
            imageUrl: oldEvent.imageUrl,
            status: oldEvent.status,
            requiresCheckIn: oldEvent.requiresCheckIn,
            isRegistered: true,
            createdAt: oldEvent.createdAt,
          );
        }

        notifyListeners();
        return true;
      },
      failure: (failure) {
        if (failure.message.contains('Already registered')) {
          _lastRegistrationStatus = 'approved';

          final index = _events.indexWhere((e) => e.id == eventId);
          if (index != -1) {
            final oldEvent = _events[index];
            _events[index] = Event(
              id: oldEvent.id,
              name: oldEvent.name,
              description: oldEvent.description,
              sportType: oldEvent.sportType,
              format: oldEvent.format,
              maxParticipants: oldEvent.maxParticipants,
              participantsCount: oldEvent.participantsCount,
              registrationDeadline: oldEvent.registrationDeadline,
              startDate: oldEvent.startDate,
              endDate: oldEvent.endDate,
              images: oldEvent.images,
              imageUrl: oldEvent.imageUrl,
              status: oldEvent.status,
              requiresCheckIn: oldEvent.requiresCheckIn,
              isRegistered: true,
              createdAt: oldEvent.createdAt,
            );
          }

          notifyListeners();
          return true;
        }

        developer.log('EventsViewModel register: ${failure.message}');
        _errorMessage = failure.message;
        notifyListeners();
        return false;
      },
    );
  }

  String? get lastRegistrationStatus => _lastRegistrationStatus;
}
