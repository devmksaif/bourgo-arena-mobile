import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/utils/auth_utils.dart';
import 'package:bourgo_arena_mobile/domain/entities/activity.dart';
import 'package:bourgo_arena_mobile/domain/usecases/activity/get_activities_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/activities/viewmodels/activities_view_model.dart';
import 'package:bourgo_arena_mobile/domain/usecases/booking/get_user_bookings_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/filter_pill.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/pressable_card.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/skeleton_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/activity_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';

class ActivitiesListScreen extends StatefulWidget {
  const ActivitiesListScreen({super.key});

  @override
  State<ActivitiesListScreen> createState() => _ActivitiesListScreenState();
}

class _ActivitiesListScreenState extends State<ActivitiesListScreen> {
  late final ActivitiesViewModel _viewModel;
  late String _selectedFilter;

  final ScrollController _scrollController = ScrollController();
  int _displayCount = 5;
  bool _isLoadingMore = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selectedFilter = AppLocalizations.of(context)!.filterAll;
  }

  @override
  void initState() {
    super.initState();
    _viewModel = ActivitiesViewModel(
      getActivitiesUseCase: locator<GetActivitiesUseCase>(),
      getUserBookingsUseCase: locator<GetUserBookingsUseCase>(),
      authStateNotifier: locator<AuthStateNotifier>(),
    );
    _viewModel.loadData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;

    // Check if we have more items to show
    List<Activity> filtered = _viewModel.activities;
    if (_selectedFilter == AppLocalizations.of(context)!.filterSports) {
      filtered = _viewModel.sports;
    } else if (_selectedFilter == AppLocalizations.of(context)!.filterWellbeing) {
      filtered = _viewModel.wellbeing;
    }

    if (_displayCount >= filtered.length) return;

    setState(() => _isLoadingMore = true);
    // Simulate network delay for clean pagination effect
    await Future.delayed(const Duration(milliseconds: 800));

    if (mounted) {
      setState(() {
        _displayCount += 5;
        _isLoadingMore = false;
      });
    }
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
          color: theme.colorScheme.onSurface,
        ),
        title: Text(
          AppLocalizations.of(context)!.activitiesTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: AppConstants.displayFontFamily,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_viewModel.isLoading && _viewModel.activities.isNotEmpty)
              _buildFilterBar(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          _buildFilterChip(AppLocalizations.of(context)!.filterAll),
          const SizedBox(width: 8),
          _buildFilterChip(AppLocalizations.of(context)!.filterSports),
          const SizedBox(width: 8),
          _buildFilterChip(AppLocalizations.of(context)!.filterWellbeing),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    return FilterPill(
      label: label,
      isSelected: _selectedFilter == label,
      onTap: () {
        setState(() {
          _selectedFilter = label;
          _displayCount = 5;
        });
      },
      hapticFeedback: true,
    );
  }

  Widget _buildBody() {
    if (_viewModel.isLoading) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: List.generate(
          3,
          (_) => const SkeletonCard(type: SkeletonCardType.activity),
        ),
      );
    }

    if (_viewModel.errorMessage != null) {
      return RefreshIndicator(
        onRefresh: _viewModel.loadData,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: [
                SizedBox(
                  height: constraints.maxHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _viewModel.errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _viewModel.loadData,
                        child: Text(AppLocalizations.of(context)!.actionRetry),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    List<Activity> filteredActivities = _viewModel.activities;
    if (_selectedFilter == AppLocalizations.of(context)!.filterSports) {
      filteredActivities = _viewModel.sports;
    } else if (_selectedFilter == AppLocalizations.of(context)!.filterWellbeing) {
      filteredActivities = _viewModel.wellbeing;
    }

    if (filteredActivities.isEmpty) {
      return RefreshIndicator(
        onRefresh: _viewModel.loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [],
        ),
      );
    }

    final itemCount = _displayCount < filteredActivities.length
        ? _displayCount + 1
        : filteredActivities.length;

    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _displayCount = 5);
        await _viewModel.loadData();
      },
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 8,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index == _displayCount &&
              _displayCount < filteredActivities.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 3)),
            );
          }

          final activity = filteredActivities[index];
          return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PressableCard(
                  onTap: () {
                    if (ensureAuthenticated(context)) {
                      context.push('/booking', extra: activity);
                    }
                  },
                  child: ActivityCard(activity: activity),
                ),
              )
              .animate(delay: (index * 50).ms)
              .fade(duration: 400.ms)
              .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad);
        },
      ),
    );
  }
}
