import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/domain/entities/service.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/app_shimmer.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_network_image.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/home_activity_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/course_card.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/event_card.dart';
import 'package:bourgo_arena_mobile/presentation/service/service_detail_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/service/widgets/service_plan_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

class ServiceDetailScreen extends StatefulWidget {
  final Service? service;
  final String serviceId;

  const ServiceDetailScreen({super.key, this.service, required this.serviceId});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  late final ServiceDetailViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ServiceDetailViewModel(getServiceDetailsUseCase: locator());
    if (widget.service != null) {
      _viewModel.setService(widget.service!);
    } else {
      _viewModel.loadService(int.parse(widget.serviceId));
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Service? get _service => _viewModel.service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (_viewModel.isLoading && _service == null) {
          return _buildLoading(theme);
        }
        if (_viewModel.errorMessage != null && _service == null) {
          return _buildError(theme);
        }

        final service = _service!;
        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: theme.colorScheme.surface,
            leading: IconButton(
              icon: const Icon(Symbols.chevron_left),
              onPressed: () => context.pop(),
            ),
          ),
          body: CustomScrollView(
            slivers: [
              _buildHeroSliver(theme, service),
              _buildDescriptionSection(theme, service),
              if (service.plans.isNotEmpty)
                _buildHorizSection(
                  theme: theme,
                  title: l10n.serviceDetailPlans.toUpperCase(),
                  icon: Symbols.workspace_premium,
                  accentColor: theme.colorScheme.primary,
                  itemCount: service.plans.length,
                  itemWidth: 180,
                  itemBuilder: (context, index) =>
                      ServicePlanCard(plan: service.plans[index], theme: theme),
                ),
              if (service.courses.isNotEmpty)
                _buildHorizSection(
                  theme: theme,
                  title: l10n.serviceDetailCourses.toUpperCase(),
                  icon: Symbols.school,
                  accentColor: Colors.orange.shade400,
                  itemCount: service.courses.length,
                  itemWidth: 220,
                  itemBuilder: (context, index) => HomeCourseCard(
                    course: service.courses[index],
                    onTap: () => context.push('/courses/${service.courses[index].id}', extra: service.courses[index]),
                  ),
                ),
              if (service.events.isNotEmpty)
                _buildHorizSection(
                  theme: theme,
                  title: l10n.serviceDetailEvents.toUpperCase(),
                  icon: Symbols.emoji_events,
                  accentColor: Colors.purple.shade400,
                  itemCount: service.events.length,
                  itemWidth: 220,
                  itemBuilder: (context, index) => HomeEventCard(
                    event: service.events[index],
                    onTap: () => context.push('/events/${service.events[index].id}', extra: service.events[index]),
                  ),
                ),
              if (service.activities.isNotEmpty)
                _buildHorizSection(
                  theme: theme,
                  title: l10n.serviceDetailActivities.toUpperCase(),
                  icon: Symbols.sports_soccer,
                  accentColor: Colors.teal.shade400,
                  itemCount: service.activities.length,
                  itemWidth: 220,
                  itemBuilder: (context, index) => HomeActivityCard(
                    activity: service.activities[index],
                    onTap: () => context.push('/booking', extra: service.activities[index]),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoading(ThemeData theme) {
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: AppShimmer(
        child: Column(
          children: [
            const SizedBox(height: 320, child: ColoredBox(color: Colors.white)),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppShimmer.block(height: 14),
                  const SizedBox(height: 12),
                  AppShimmer.block(width: 200, height: 14),
                  const SizedBox(height: 12),
                  AppShimmer.block(width: 160, height: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Symbols.chevron_left),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Symbols.error, size: 48, color: theme.colorScheme.error.withValues(alpha: 0.6)),
            const SizedBox(height: 16),
            Text(
              _viewModel.errorMessage ?? l10n.serviceDetailErrorMsg,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _viewModel.loadService(int.parse(widget.serviceId)),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                minimumSize: const Size(180, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(l10n.serviceDetailRetry.toUpperCase()),
            ),
          ],
        ),
      ),
    );
  }

  SliverAppBar _buildHeroSliver(ThemeData theme, Service service) {
    final appColors = theme.extension<AppColors>()!;
    final hasImage = service.imageUrl != null;

    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      automaticallyImplyLeading: false,
      backgroundColor: theme.colorScheme.surface,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              PremiumNetworkImage(imageUrl: service.imageUrl!, fit: BoxFit.cover)
            else
              Container(
                color: appColors.bgElevated,
                child: Icon(Symbols.grid_view, size: 80, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withValues(alpha: 0.1), Colors.black.withValues(alpha: 0.3), theme.colorScheme.surface],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildDescriptionSection(ThemeData theme, Service service) {
    final l10n = AppLocalizations.of(context)!;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _viewModel.tr(service.name).toUpperCase(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: AppConstants.displayFontFamily,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l10n.serviceDetailActive.toUpperCase(),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1, color: theme.colorScheme.onPrimary),
              ),
            ),
            if (service.description != null && service.description!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(_viewModel.tr(service.description!), style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.6)),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _miniStat(theme, l10n.serviceDetailStatPlans(service.plansCount), theme.colorScheme.primary),
                _miniStat(theme, l10n.serviceDetailStatCourses(service.coursesCount), Colors.orange.shade400),
                _miniStat(theme, l10n.serviceDetailStatEvents(service.eventsCount), Colors.purple.shade400),
                _miniStat(theme, l10n.serviceDetailStatActivities(service.activitiesCount), Colors.teal.shade400),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(ThemeData theme, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.3)),
    );
  }

  SliverToBoxAdapter _buildHorizSection({
    required ThemeData theme,
    required String title,
    required IconData icon,
    required Color accentColor,
    required int itemCount,
    required double itemWidth,
    required Widget Function(BuildContext context, int index) itemBuilder,
  }) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Row(
              children: [
                Icon(icon, size: 18, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 24, right: 8),
              itemCount: itemCount,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(width: itemWidth, child: itemBuilder(context, index)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
