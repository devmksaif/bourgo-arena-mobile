import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/translation/translatable.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/event_use_cases.dart';

class EventDetailViewModel extends BaseViewModel with Translatable {
  final GetEventByIdUseCase _getEventByIdUseCase;
  final RegisterForEventUseCase _registerUseCase;
  final WithdrawFromEventUseCase _withdrawUseCase;
  final CheckInToEventUseCase _checkInUseCase;
  final UserRepository _userRepository;

  Event? _event;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isActionLoading = false;
  bool _isRegistered = false;
  bool _isCheckedIn = false;
  bool _showFamilyFeatures = false;
  String? _selectedChildId;

  Event? get event => _event;
  bool get isLoading => _isLoading;
  @override
  String? get errorMessage => _errorMessage;
  bool get isActionLoading => _isActionLoading;
  bool get isRegistered => _isRegistered;
  bool get isCheckedIn => _isCheckedIn;
  bool get showFamilyFeatures => _showFamilyFeatures;
  String? get selectedChildId => _selectedChildId;

  EventDetailViewModel({
    required GetEventByIdUseCase getEventByIdUseCase,
    required RegisterForEventUseCase registerUseCase,
    required WithdrawFromEventUseCase withdrawUseCase,
    required CheckInToEventUseCase checkInUseCase,
    required UserRepository userRepository,
  }) : _getEventByIdUseCase = getEventByIdUseCase,
       _registerUseCase = registerUseCase,
       _withdrawUseCase = withdrawUseCase,
       _checkInUseCase = checkInUseCase,
       _userRepository = userRepository;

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
    userResult.when(
      success: (user) {
        final prefs = user.preferences ?? {};
        _showFamilyFeatures =
            (prefs['app']?['family_enabled'] as bool? ?? false) ||
            user.isParentAccount ||
            user.children.isNotEmpty;
      },
      failure: (_) {},
    );
    notifyListeners();
  }

  void setSelectedChildId(String? childId) {
    _selectedChildId = childId;
    notifyListeners();
  }

  void setActionLoading(bool loading) {
    _isActionLoading = loading;
    notifyListeners();
  }

  Future<RegistrationResult?> register() async {
    if (_event == null) return null;
    _isActionLoading = true;
    notifyListeners();

    final result = await _registerUseCase(_event!.id, childId: _selectedChildId);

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
      _isRegistered = regResult!.isRegistered;
    }
    _isActionLoading = false;
    notifyListeners();
    return regResult;
  }

  Future<bool> withdraw() async {
    if (_event == null) return false;
    _isActionLoading = true;
    notifyListeners();

    final result = await _withdrawUseCase(_event!.id, childId: _selectedChildId);

    final success = result.isSuccess;
    if (success) {
      _isRegistered = false;
    }
    _isActionLoading = false;
    notifyListeners();
    return success;
  }

  Future<bool> checkIn() async {
    if (_event == null) return false;
    _isActionLoading = true;
    notifyListeners();

    final result = await _checkInUseCase(_event!.id, childId: _selectedChildId);

    final success = result.isSuccess;
    if (success) {
      _isCheckedIn = true;
    }
    _isActionLoading = false;
    notifyListeners();
    return success;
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
