import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/translation/translatable.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/domain/entities/family_member.dart';
import 'package:bourgo_arena_mobile/domain/repositories/event_repository.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/event_use_cases.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/get_family_members_use_case.dart';

class EventDetailViewModel extends BaseViewModel with Translatable {
  final GetEventByIdUseCase _getEventByIdUseCase;
  final RegisterForEventUseCase _registerUseCase;
  final WithdrawFromEventUseCase _withdrawUseCase;
  final CheckInToEventUseCase _checkInUseCase;
  final UserRepository _userRepository;
  final GetFamilyMembersUseCase _getFamilyMembersUseCase;
  final EventRepository _eventRepository;

  Event? _event;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isActionLoading = false;
  bool _isRegistered = false;
  bool _isCheckedIn = false;
  bool _showFamilyFeatures = false;
  List<FamilyMember> _familyMembers = [];
  FamilyMember? _selectedMember;
  List<EventParticipant> _allRegistrations = [];

  Event? get event => _event;
  bool get isLoading => _isLoading;
  @override
  String? get errorMessage => _errorMessage;
  bool get isActionLoading => _isActionLoading;
  bool get isRegistered => _isRegistered;
  bool get isCheckedIn => _isCheckedIn;
  bool get showFamilyFeatures => _showFamilyFeatures;
  List<FamilyMember> get familyMembers => _familyMembers;
  FamilyMember? get selectedMember => _selectedMember;

  EventDetailViewModel({
    required GetEventByIdUseCase getEventByIdUseCase,
    required RegisterForEventUseCase registerUseCase,
    required WithdrawFromEventUseCase withdrawUseCase,
    required CheckInToEventUseCase checkInUseCase,
    required UserRepository userRepository,
    required GetFamilyMembersUseCase getFamilyMembersUseCase,
    required EventRepository eventRepository,
  }) : _getEventByIdUseCase = getEventByIdUseCase,
       _registerUseCase = registerUseCase,
       _withdrawUseCase = withdrawUseCase,
       _checkInUseCase = checkInUseCase,
       _userRepository = userRepository,
       _getFamilyMembersUseCase = getFamilyMembersUseCase,
       _eventRepository = eventRepository;

  Future<void> initialize(String eventId, Event? initialEvent) async {
    if (initialEvent != null) {
      _event = initialEvent;
      _isRegistered = initialEvent.isRegistered;
      _isLoading = false;
      notifyListeners();
    } else {
      await loadEvent(eventId);
    }
    await _loadFamilyContext();
  }

  Future<void> loadEvent(String eventId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final result = await _getEventByIdUseCase(eventId);
    result.when(
      success: (event) {
        _event = event;
        _isRegistered = event.isRegistered;
        _isLoading = false;
        _updateSelectedMemberStatus();
        _translateEvent(event);
      },
      failure: (f) {
        _errorMessage = f.message;
        _isLoading = false;
      },
    );
    notifyListeners();
  }

  Future<void> _loadFamilyContext() async {
    if (_event == null) return;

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
      final regsResult = await _eventRepository.getAccountRegistrations();
      List<FamilyMember> members = [];
      membersResult.when(success: (m) => members = m, failure: (_) {});
      List<EventParticipant> regs = [];
      regsResult.when(success: (r) => regs = r, failure: (_) {});

      _showFamilyFeatures = true;
      _familyMembers = members;
      _allRegistrations = regs;
      if (members.isNotEmpty) {
        _selectedMember ??= members.firstWhere(
          (m) => m.isPrimary,
          orElse: () => members.first,
        );
      }
      _updateSelectedMemberStatus();
    } else {
      final regsResult = await _eventRepository.getAccountRegistrations();
      regsResult.when(success: (r) => _allRegistrations = r, failure: (_) {});

      final membersResult = await _getFamilyMembersUseCase();
      List<FamilyMember> members = [];
      membersResult.when(success: (m) => members = m, failure: (_) {});
      if (members.length > 1) {
        _showFamilyFeatures = true;
        _familyMembers = members;
        _selectedMember ??= members.firstWhere(
          (m) => m.isPrimary,
          orElse: () => members.first,
        );
        _updateSelectedMemberStatus();
      }
    }
    notifyListeners();
  }

  void _updateSelectedMemberStatus() {
    if (_event == null) return;
    final member = _selectedMember;

    if (!_showFamilyFeatures || member == null) {
      _isRegistered = _event!.isRegistered;
      _isCheckedIn = false;
      notifyListeners();
      return;
    }

    final matchId = member.id;
    final reg = _allRegistrations.firstWhere(
      (r) =>
          r.eventId == _event!.id &&
          ((member.isPrimary && r.user != null) ||
              r.user?.id.toString() == matchId.toString()),
      orElse: () => const EventParticipant(id: -1, eventId: ''),
    );

    if (reg.id != -1) {
      _isRegistered = true;
      _isCheckedIn = reg.hasCheckedIn;
    } else {
      _isRegistered = member.isPrimary ? _event!.isRegistered : false;
      _isCheckedIn = false;
    }
    notifyListeners();
  }

  void selectMember(FamilyMember member) {
    _selectedMember = member;
    _updateSelectedMemberStatus();
  }

  void setActionLoading(bool loading) {
    _isActionLoading = loading;
    notifyListeners();
  }

  Future<RegistrationResult?> register() async {
    if (_event == null) return null;
    _isActionLoading = true;
    notifyListeners();

    final childId = _selectedMember?.isPrimary == true ? null : _selectedMember?.id;
    final result = await _registerUseCase(_event!.id, childId: childId);

    RegistrationResult? regResult;
    result.when(
      success: (reg) {
        regResult = reg;
      },
      failure: (f) {
        if (f.message.contains('Already registered')) {
          _isRegistered = true;
        }
      },
    );

    if (regResult != null) {
      await _refreshRegistrations();
    }
    _isActionLoading = false;
    notifyListeners();
    return regResult;
  }

  Future<bool> withdraw() async {
    if (_event == null) return false;
    _isActionLoading = true;
    notifyListeners();

    final childId = _selectedMember?.isPrimary == true ? null : _selectedMember?.id;
    final result = await _withdrawUseCase(_event!.id, childId: childId);

    final success = result.isSuccess;
    if (success) await _refreshRegistrations();
    _isActionLoading = false;
    notifyListeners();
    return success;
  }

  Future<bool> checkIn() async {
    if (_event == null) return false;
    _isActionLoading = true;
    notifyListeners();

    final childId = _selectedMember?.isPrimary == true ? null : _selectedMember?.id;
    final result = await _checkInUseCase(_event!.id, childId: childId);

    final success = result.isSuccess;
    if (success) await _refreshRegistrations();
    _isActionLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> _refreshRegistrations() async {
    final regsResult = await _eventRepository.getAccountRegistrations();
    regsResult.when(
      success: (r) {
        _allRegistrations = r;
        _updateSelectedMemberStatus();
      },
      failure: (_) {},
    );
  }

  void _translateEvent(Event event) {
    final texts = <String>[];
    final name = event.name;
    final description = event.description;
    final sportType = event.sportType;
    final format = event.format;
    if (name != null && name.isNotEmpty) texts.add(name);
    if (description != null && description.isNotEmpty) texts.add(description);
    if (sportType != null && sportType.isNotEmpty) texts.add(sportType);
    if (format != null && format.isNotEmpty) texts.add(format);
    translateFields(texts);
  }
}
