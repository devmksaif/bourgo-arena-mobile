import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/utils/auth_utils.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/brand_logo.dart';
import 'package:bourgo_arena_mobile/presentation/home/home_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/home_activity_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/course_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/dashboard_section.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/event_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/rotating_service_hero.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/services_hero_section.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/static_hero_section.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/ticker_strip.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final HomeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = HomeViewModel(
      getActivitiesUseCase: locator(),
      getCoursesUseCase: locator(),
      getServicesUseCase: locator(),
      getEventsUseCase: locator(),
      getNotificationsUseCase: locator(),
    );
    _viewModel.loadHomeData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _viewModel.refreshUnreadCount();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandLogo(size: 32, isPremium: true),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    l10n.appName.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppConstants.displayFontFamily,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      fontSize: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => context.push('/search'),
                icon: const Icon(Symbols.search),
                tooltip: AppLocalizations.of(context)!.homeGlobalSearchTooltip,
              ),
              Badge(
                isLabelVisible: _viewModel.unreadNotificationCount > 0,
                label: Text(
                  '${_viewModel.unreadNotificationCount}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                child: IconButton(
                  onPressed: () async {
                    if (ensureAuthenticated(context)) {
                      await context.push('/notifications');
                      _viewModel.setUnreadCount(0);
                      _viewModel.refreshUnreadCount();
                    }
                  },
                  icon: const Icon(Symbols.notifications),
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _viewModel.loadHomeData,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(child: StaticHeroSection()),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: TickerStrip(
                      text: l10n.homeTicker,
                      backgroundColor: theme.colorScheme.primary,
                      textColor: Colors.black,
                    ),
                  ),
                ),
                // Horizontal scrollable services carousel (always present)
                SliverToBoxAdapter(
                  child: ServicesHeroSection(
                    services: _viewModel.services,
                    isLoading: _viewModel.servicesLoading,
                    error: _viewModel.servicesError,
                    onRetry: () => _viewModel.loadHomeData(),
                    onServiceTap: (service) =>
                        context.push('/services/${service.id}', extra: service),
                    translate: _viewModel.tr,
                  ),
                ),
                // Hero card shown when services are loaded
                if (_viewModel.services.isNotEmpty &&
                    !_viewModel.servicesLoading &&
                    _viewModel.servicesError == null)
                  SliverToBoxAdapter(
                    child: RotatingServiceHero(
                      services: _viewModel.services,
                      onServiceTap: (service) =>
                          context.push('/services/${service.id}', extra: service),
                      translate: _viewModel.tr,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: DashboardSection(
                    title: AppLocalizations.of(context)!.homeEventsTitle,
                    icon: Symbols.emoji_events,
                    accentColor: Colors.purple.shade400,
                    isLoading: _viewModel.eventsLoading,
                    error: _viewModel.eventsError,
                    isEmpty: _viewModel.events.isEmpty,
                    itemCount: _viewModel.events.length,
                    cardWidth: 200,
                    onSeeAll: () => context.push('/events'),
                    onRetry: () => _viewModel.loadHomeData(),
                    itemBuilder: (context, index) => HomeEventCard(
                      event: _viewModel.events[index],
                      onTap: () => context.push(
                        '/events/${_viewModel.events[index].id}',
                        extra: _viewModel.events[index],
                      ),
                      translate: _viewModel.tr,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: DashboardSection(
                    title: AppLocalizations.of(context)!.homeCoursesTitle,
                    icon: Symbols.school,
                    accentColor: Colors.orange.shade400,
                    isLoading: _viewModel.coursesLoading,
                    error: _viewModel.coursesError,
                    isEmpty: _viewModel.courses.isEmpty,
                    itemCount: _viewModel.courses.length,
                    cardWidth: 200,
                    onSeeAll: () => context.push('/courses'),
                    onRetry: () => _viewModel.loadHomeData(),
                    itemBuilder: (context, index) => HomeCourseCard(
                      course: _viewModel.courses[index],
                      onTap: () => context.push(
                        '/courses/${_viewModel.courses[index].id}',
                        extra: _viewModel.courses[index],
                      ),
                      translate: _viewModel.tr,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: DashboardSection(
                    title: AppLocalizations.of(context)!.homeActivitiesTitle,
                    icon: Symbols.sports_soccer,
                    accentColor: Colors.teal.shade400,
                    isLoading: _viewModel.activitiesLoading,
                    error: _viewModel.activitiesError,
                    isEmpty: _viewModel.activities.isEmpty,
                    itemCount: _viewModel.activities.length,
                    cardWidth: 200,
                    onSeeAll: () => context.push('/activities'),
                    onRetry: () => _viewModel.loadHomeData(),
                    itemBuilder: (context, index) => HomeActivityCard(
                      activity: _viewModel.activities[index],
                      onTap: () => context.push(
                        '/activities/${_viewModel.activities[index].id}',
                        extra: _viewModel.activities[index],
                      ),
                      translate: _viewModel.tr,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 100 + MediaQuery.paddingOf(context).bottom,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
