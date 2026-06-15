import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/translation/translatable.dart';
import 'package:bourgo_arena_mobile/domain/entities/course.dart';
import 'package:bourgo_arena_mobile/domain/repositories/course_repository.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';

class CourseDetailViewModel extends BaseViewModel with Translatable {
  final CourseRepository _courseRepository;
  final UserRepository _userRepository;

  List<CourseSession> _sessions = [];
  bool _isLoading = true;
  bool _accessDenied = false;
  bool _showFamilyFeatures = false;
  String? _bookingSessionId;
  String? _selectedChildId;

  List<CourseSession> get sessions => _sessions;
  bool get isLoading => _isLoading;
  bool get accessDenied => _accessDenied;
  bool get showFamilyFeatures => _showFamilyFeatures;
  String? get bookingSessionId => _bookingSessionId;
  String? get selectedChildId => _selectedChildId;

  CourseDetailViewModel({
    required CourseRepository courseRepository,
    required UserRepository userRepository,
  }) : _courseRepository = courseRepository,
       _userRepository = userRepository;

  Future<void> loadFamilyStatus() async {
    final result = await _userRepository.getUserProfile();
    result.when(
      success: (user) {
        final prefs = user.preferences ?? {};
        final familyEnabled = prefs['app']?['family_enabled'] as bool? ?? false;
        _showFamilyFeatures =
            familyEnabled || user.isParentAccount || user.children.isNotEmpty;
      },
      failure: (_) {},
    );
    notifyListeners();
  }

  Future<void> loadSessions(String courseId) async {
    _isLoading = true;
    _accessDenied = false;
    notifyListeners();
    final result = await _courseRepository.getCourseSessions(courseId);
    result.when(
      success: (sessions) {
        _sessions = sessions;
        _isLoading = false;
        _translateSessions(sessions);
      },
      failure: (failure) {
        _accessDenied = true;
        _isLoading = false;
      },
    );
    notifyListeners();
  }

  void setBookingSessionId(String? id) {
    _bookingSessionId = id;
    notifyListeners();
  }

  void setSelectedChildId(String? id) {
    _selectedChildId = id;
    notifyListeners();
  }

  void _translateSessions(List<CourseSession> sessions) {
    final texts = <String>[];
    for (final s in sessions) {
      if (s.title.isNotEmpty) texts.add(s.title);
    }
    translateFields(texts);
  }
}
