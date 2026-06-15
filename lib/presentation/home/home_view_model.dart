import 'dart:async';

import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/translation/translatable.dart';
import 'package:bourgo_arena_mobile/domain/entities/activity.dart';
import 'package:bourgo_arena_mobile/domain/entities/course.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/domain/entities/service.dart';
import 'package:bourgo_arena_mobile/domain/usecases/activity/get_activities_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/course/get_courses_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/event_use_cases.dart';
import 'package:bourgo_arena_mobile/domain/usecases/notification/get_notifications_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/service/get_services_use_case.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_state.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';

class HomeViewModel extends BaseViewModel with Translatable {
  final GetActivitiesUseCase _getActivitiesUseCase;
  final GetCoursesUseCase _getCoursesUseCase;
  final GetServicesUseCase _getServicesUseCase;
  final GetEventsUseCase _getEventsUseCase;
  final GetNotificationsUseCase _getNotificationsUseCase;

  bool _isDisposed = false;
  Timer? _pollTimer;

  HomeViewModel({
    required GetActivitiesUseCase getActivitiesUseCase,
    required GetCoursesUseCase getCoursesUseCase,
    required GetServicesUseCase getServicesUseCase,
    required GetEventsUseCase getEventsUseCase,
    required GetNotificationsUseCase getNotificationsUseCase,
  }) : _getActivitiesUseCase = getActivitiesUseCase,
       _getCoursesUseCase = getCoursesUseCase,
       _getServicesUseCase = getServicesUseCase,
       _getEventsUseCase = getEventsUseCase,
       _getNotificationsUseCase = getNotificationsUseCase;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Event> _events = [];
  List<Event> get events => _events;
  bool _eventsLoading = true;
  bool get eventsLoading => _eventsLoading;
  String? _eventsError;
  String? get eventsError => _eventsError;

  List<Course> _courses = [];
  List<Course> get courses => _courses;
  bool _coursesLoading = true;
  bool get coursesLoading => _coursesLoading;
  String? _coursesError;
  String? get coursesError => _coursesError;

  List<Activity> _activities = [];
  List<Activity> get activities => _activities;
  bool _activitiesLoading = true;
  bool get activitiesLoading => _activitiesLoading;
  String? _activitiesError;
  String? get activitiesError => _activitiesError;

  List<Service> _services = [];
  List<Service> get services => _services;
  bool _servicesLoading = true;
  bool get servicesLoading => _servicesLoading;
  String? _servicesError;
  String? get servicesError => _servicesError;

  int _unreadNotificationCount = 0;
  int get unreadNotificationCount => _unreadNotificationCount;

  Future<void> loadHomeData() async {
    if (_isDisposed) return;
    final authState = locator<AuthStateNotifier>().state;
    if (authState == AuthState.unauthenticated) {
      _isLoading = false;
      _servicesLoading = false;
      _eventsLoading = false;
      _coursesLoading = false;
      _activitiesLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    final isGuest = authState == AuthState.guest;
    await Future.wait([
      _loadEvents(),
      _loadCourses(),
      _loadActivities(),
      _loadServices(),
      if (!isGuest) _loadUnreadNotificationCount(),
    ]).catchError((_) => <void>[]);

    if (!_isDisposed) {
      _isLoading = false;
      notifyListeners();
    }

    _startPolling();
  }

  Future<void> _loadEvents() async {
    _eventsLoading = true;
    _eventsError = null;
    notifyListeners();
    try {
      final result = await _getEventsUseCase();
      if (_isDisposed) return;
      result.when(
        success: (data) {
          _events = data.take(5).toList();
          _translateEvents(_events);
        },
        failure: (f) {
          _eventsError = f.message;
        },
      );
    } catch (_) {
      _eventsError = 'Failed to load events';
    }
    _eventsLoading = false;
    notifyListeners();
  }

  Future<void> _loadCourses() async {
    _coursesLoading = true;
    _coursesError = null;
    notifyListeners();
    try {
      final result = await _getCoursesUseCase();
      if (_isDisposed) return;
      result.when(
        success: (data) {
          _courses = data.take(5).toList();
          _translateCourses(_courses);
        },
        failure: (f) {
          _coursesError = f.message;
        },
      );
    } catch (_) {
      _coursesError = 'Failed to load courses';
    }
    _coursesLoading = false;
    notifyListeners();
  }

  Future<void> _loadActivities() async {
    _activitiesLoading = true;
    _activitiesError = null;
    notifyListeners();
    try {
      final result = await _getActivitiesUseCase();
      if (_isDisposed) return;
      result.when(
        success: (data) {
          _activities = data.take(5).toList();
          _translateActivities(_activities);
        },
        failure: (f) {
          _activitiesError = f.message;
        },
      );
    } catch (_) {
      _activitiesError = 'Failed to load activities';
    }
    _activitiesLoading = false;
    notifyListeners();
  }

  Future<void> _loadServices() async {
    _servicesLoading = true;
    _servicesError = null;
    notifyListeners();
    try {
      final result = await _getServicesUseCase();
      if (_isDisposed) return;
      result.when(
        success: (data) {
          _services = data.take(5).toList();
          _translateServices(_services);
        },
        failure: (f) {
          _servicesError = f.message;
        },
      );
    } catch (_) {
      _servicesError = 'Failed to load services';
    }
    _servicesLoading = false;
    notifyListeners();
  }

  Future<void> _loadUnreadNotificationCount() async {
    if (!locator<AuthStateNotifier>().isAuthenticated) return;
    final result = await _getNotificationsUseCase(page: 1);
    if (_isDisposed) return;
    result.when(
      success: (paginated) {
        _unreadNotificationCount =
            paginated.data.where((n) => !n.isRead).length;
      },
      failure: (_) {},
    );
    notifyListeners();
  }

  void _translateEvents(List<Event> events) {
    final texts = <String>[];
    for (final e in events) {
      final name = e.name;
      final sportType = e.sportType;
      if (name != null && name.isNotEmpty) texts.add(name);
      if (sportType != null && sportType.isNotEmpty) texts.add(sportType);
    }
    translateFields(texts);
  }

  void _translateCourses(List<Course> courses) {
    final texts = <String>[];
    for (final c in courses) {
      if (c.name.isNotEmpty) texts.add(c.name);
      final desc = c.description;
      if (desc != null && desc.isNotEmpty) texts.add(desc);
    }
    translateFields(texts);
  }

  void _translateActivities(List<Activity> activities) {
    final texts = <String>[];
    for (final a in activities) {
      if (a.title.isNotEmpty) texts.add(a.title);
      if (a.name.isNotEmpty) texts.add(a.name);
      if (a.category.isNotEmpty) texts.add(a.category);
    }
    translateFields(texts);
  }

  void _translateServices(List<Service> services) {
    final texts = <String>[];
    for (final s in services) {
      if (s.name.isNotEmpty) texts.add(s.name);
      final desc = s.description;
      if (desc != null && desc.isNotEmpty) texts.add(desc);
    }
    translateFields(texts);
  }

  void setUnreadCount(int count) {
    if (_isDisposed) return;
    _unreadNotificationCount = count;
    notifyListeners();
  }

  Future<void> refreshUnreadCount() async {
    if (_isDisposed) return;
    await _loadUnreadNotificationCount();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isDisposed) return;
      _loadUnreadNotificationCount();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}
