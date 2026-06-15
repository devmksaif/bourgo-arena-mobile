import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/domain/entities/activity.dart';
import 'package:bourgo_arena_mobile/domain/entities/course.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/browse/browse_tab.dart';
import 'package:bourgo_arena_mobile/presentation/browse/browse_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/browse/event_tile.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/pressable_card.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/skeleton_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/activity_card.dart';
import 'package:bourgo_arena_mobile/presentation/planning/widgets/course_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final BrowseViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _viewModel = BrowseViewModel(
      getActivitiesUseCase: locator(),
      getCoursesUseCase: locator(),
      getEventsUseCase: locator(),
    );
    _viewModel.loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text(
          AppLocalizations.of(context)!.navActivities.toUpperCase(),
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: AppConstants.displayFontFamily,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
          tabs: [
            Tab(text: AppLocalizations.of(context)!.browseTabCourses),
            Tab(text: AppLocalizations.of(context)!.browseTabActivities),
            Tab(text: AppLocalizations.of(context)!.browseTabEvents),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          return TabBarView(
            controller: _tabController,
            children: [
              BrowseTab<Course>(
                viewData: _viewModel.courses,
                onRetry: _viewModel.retryCourses,
                searchHint: AppLocalizations.of(context)!.browseSearchCoursesHint,
                searchText: (c) => '${c.name} ${c.description ?? ''}',
                skeletonType: SkeletonCardType.course,
                itemBuilder: (context, course) => PressableCard(
                  onTap: () => context.push(
                    '/courses/${course.id}',
                    extra: course,
                  ),
                  child: CourseCard(course: course, translate: _viewModel.tr),
                ),
              ),
              BrowseTab<Activity>(
                viewData: _viewModel.activities,
                onRetry: _viewModel.retryActivities,
                searchHint: AppLocalizations.of(context)!.browseSearchActivitiesHint,
                searchText: (a) =>
                    '${a.title} ${a.name} ${a.description}',
                skeletonType: SkeletonCardType.activity,
                itemBuilder: (context, activity) => PressableCard(
                  onTap: () => context.push(
                    '/activities/${activity.id}',
                    extra: activity,
                  ),
                  child: ActivityCard(activity: activity, translate: _viewModel.tr),
                ),
              ),
              BrowseTab<Event>(
                viewData: _viewModel.events,
                onRetry: _viewModel.retryEvents,
                searchHint: AppLocalizations.of(context)!.browseSearchEventsHint,
                searchText: (e) => '${e.name ?? ''} ${e.description ?? ''}',
                skeletonType: SkeletonCardType.event,
                itemBuilder: (context, event) =>
                    EventTile(event: event, translate: _viewModel.tr),
              ),
            ],
          );
        },
      ),
    );
  }
}
