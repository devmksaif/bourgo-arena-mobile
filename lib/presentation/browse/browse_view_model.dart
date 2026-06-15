import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/base/view_state.dart';
import 'package:bourgo_arena_mobile/domain/entities/activity.dart';
import 'package:bourgo_arena_mobile/domain/entities/course.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/domain/usecases/activity/get_activities_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/course/get_courses_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/event_use_cases.dart';

class BrowseViewModel extends BaseViewModel {
  final GetActivitiesUseCase _getActivitiesUseCase;
  final GetCoursesUseCase _getCoursesUseCase;
  final GetEventsUseCase _getEventsUseCase;

  ViewData<List<Activity>> _activities = ViewData.loading();
  ViewData<List<Course>> _courses = ViewData.loading();
  ViewData<List<Event>> _events = ViewData.loading();

  ViewData<List<Activity>> get activities => _activities;
  ViewData<List<Course>> get courses => _courses;
  ViewData<List<Event>> get events => _events;

  BrowseViewModel({
    required GetActivitiesUseCase getActivitiesUseCase,
    required GetCoursesUseCase getCoursesUseCase,
    required GetEventsUseCase getEventsUseCase,
  }) : _getActivitiesUseCase = getActivitiesUseCase,
       _getCoursesUseCase = getCoursesUseCase,
       _getEventsUseCase = getEventsUseCase;

  Future<void> loadAll() async {
    await Future.wait([_loadActivities(), _loadCourses(), _loadEvents()]);
  }

  Future<void> _loadActivities() async {
    _activities = ViewData.loading();
    notifyListeners();
    final result = await _getActivitiesUseCase();
    if (!hasListeners) return;
    result.when(
      success: (data) {
        _activities = data.isEmpty ? ViewData.empty() : ViewData.data(data);
      },
      failure: (f) {
        _activities = ViewData.error(f.message);
      },
    );
    notifyListeners();
  }

  Future<void> _loadCourses() async {
    _courses = ViewData.loading();
    notifyListeners();
    final result = await _getCoursesUseCase();
    if (!hasListeners) return;
    result.when(
      success: (data) {
        _courses = data.isEmpty ? ViewData.empty() : ViewData.data(data);
      },
      failure: (f) {
        _courses = ViewData.error(f.message);
      },
    );
    notifyListeners();
  }

  Future<void> _loadEvents() async {
    _events = ViewData.loading();
    notifyListeners();
    final result = await _getEventsUseCase();
    if (!hasListeners) return;
    result.when(
      success: (data) {
        _events = data.isEmpty ? ViewData.empty() : ViewData.data(data);
      },
      failure: (f) {
        _events = ViewData.error(f.message);
      },
    );
    notifyListeners();
  }

  void retryActivities() => _loadActivities();
  void retryCourses() => _loadCourses();
  void retryEvents() => _loadEvents();
}
