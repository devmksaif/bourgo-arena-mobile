import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import '../common/widgets/app_toast.dart';
import '../common/widgets/child_selector_sheet.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/event_use_cases.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/get_family_members_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/filter_pill.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/guest_auth_state.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_network_image.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/skeleton_card.dart';
import 'package:bourgo_arena_mobile/presentation/events/events_view_model.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  late final EventsViewModel _viewModel;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _viewModel = EventsViewModel(
      getEventsUseCase: locator<GetEventsUseCase>(),
      registerForEventUseCase: locator<RegisterForEventUseCase>(),
      userRepository: locator<UserRepository>(),
      getFamilyMembersUseCase: locator<GetFamilyMembersUseCase>(),
    );
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _viewModel.loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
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
              AppLocalizations.of(context)!.eventsScreenTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: AppConstants.displayFontFamily,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ),
          body: Column(
            children: [
              _buildFilterBar(),
              Expanded(child: _buildBody(theme)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (!locator<AuthStateNotifier>().isAuthenticated) {
      return const GuestAuthState(icon: Symbols.emoji_events);
    }

    if (_viewModel.isLoading) {
      return RefreshIndicator(
        onRefresh: _viewModel.loadEvents,
        displacement: 20,
        color: theme.colorScheme.primary,
        child: _buildSkeletonLoading(theme),
      );
    }

    if (_viewModel.errorMessage != null) {
      return RefreshIndicator(
        onRefresh: _viewModel.loadEvents,
        displacement: 20,
        color: theme.colorScheme.primary,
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
                      Icon(
                        Symbols.error,
                        size: 48,
                        color: theme.colorScheme.error.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _viewModel.errorMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _viewModel.loadEvents,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          minimumSize: const Size(180, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.eventsScreenRetryButton,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            fontFamily: GoogleFonts.lexend().fontFamily,
                          ),
                        ),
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

    if (_viewModel.events.isEmpty) {
      return RefreshIndicator(
        onRefresh: _viewModel.loadEvents,
        displacement: 20,
        color: theme.colorScheme.primary,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: constraints.maxHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Symbols.emoji_events,
                        size: 64,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.of(context)!.eventsScreenNoTournaments,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFamily: AppConstants.displayFontFamily,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppLocalizations.of(context)!.eventsScreenCheckBackSoon,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.7,
                          ),
                        ),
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

    return RefreshIndicator(
      onRefresh: _viewModel.loadEvents,
      displacement: 20,
      color: theme.colorScheme.primary,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 24,
          top: 12,
          right: 24,
          bottom: 24 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: _viewModel.events.length + (_viewModel.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _viewModel.events.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 3)),
            );
          }
          final event = _viewModel.events[index];
          final isRegistering = _viewModel.registeringEventId == event.id;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child:
                _EventCard(
                      event: event,
                      isRegistering: isRegistering,
                      onTap: () =>
                          context.push('/events/${event.id}', extra: event),
                      onRegister: () async {
                        String? childId;
                        if (_viewModel.showFamilyFeatures) {
                          childId = await showChildSelectorSheet(context);
                          if (childId == kAddChildSentinel || !context.mounted) return;
                        }
                        final success = await _viewModel.registerForEvent(
                          event.id,
                          childId: childId,
                        );
                        if (!context.mounted) return;
                        if (success) {
                          final status = _viewModel.lastRegistrationStatus;
                          final msg = status == 'waitlisted'
                              ? AppLocalizations.of(
                                  context,
                                )!.eventsScreenWaitlistSuccess
                              : AppLocalizations.of(
                                  context,
                                )!.eventsScreenRegisterSuccess;
                          AppToast.show(
                            context,
                            msg,
                            type: AppToastType.success,
                          );
                        } else if (_viewModel.errorMessage != null) {
                          AppToast.show(
                            context,
                            _viewModel.errorMessage!,
                            type: AppToastType.error,
                          );
                        }
                      },
                    )
                    .animate(delay: (index * 50).ms)
                    .fade(duration: 400.ms)
                    .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
          );
        },
      ),
    );
  }

  Widget _buildSkeletonLoading(ThemeData theme) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        left: 24,
        top: 12,
        right: 24,
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: List.generate(3, (_) => const Padding(
        padding: EdgeInsets.only(bottom: 16),
        child: SkeletonCard(type: SkeletonCardType.event),
      )),
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          _buildFilterChip(AppLocalizations.of(context)!.filterAll, null),
          const SizedBox(width: 8),
          _buildFilterChip(AppLocalizations.of(context)!.filterFootball, 'football'),
          const SizedBox(width: 8),
          _buildFilterChip(AppLocalizations.of(context)!.filterPadel, 'padel'),
          const SizedBox(width: 8),
          _buildFilterChip(AppLocalizations.of(context)!.filterTennis, 'tennis'),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? value) {
    return FilterPill(
      label: label,
      isSelected: _viewModel.selectedSportType == value,
      onTap: () => _viewModel.setSportType(value),
      hapticFeedback: true,
    );
  }
}

class _EventCard extends StatelessWidget {
  final Event event;
  final bool isRegistering;
  final VoidCallback onTap;
  final VoidCallback onRegister;

  const _EventCard({
    required this.event,
    required this.isRegistering,
    required this.onTap,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;
    final isOpen = event.isRegistrationOpen;

    String? formattedDate;
    if (event.startDate != null) {
      try {
        formattedDate = DateFormat(
          'dd MMM yyyy',
        ).format(DateTime.parse(event.startDate!));
      } catch (_) {
        formattedDate = event.startDate;
      }
    }

    final count = event.participantsCount ?? 0;
    final max = event.maxParticipants ?? 0;
    final ratio = max > 0 ? count / max : 0.0;
    final hasImage = event.images.isNotEmpty;
    final imageSrc = event.imageUrl ?? (hasImage ? event.images.first : null);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: appColors.bgElevated,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: appColors.bgBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 160,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImage)
                    PremiumNetworkImage(imageUrl: imageSrc!, fit: BoxFit.cover)
                  else
                    Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Symbols.emoji_events,
                        size: 48,
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.6),
                          ],
                          stops: const [0.6, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 16,
                    child: Row(
                      children: [
                        if (event.format != null)
                          _Chip(
                            theme: theme,
                            label: event.format!,
                            color: theme.colorScheme.primary,
                          ),
                        const SizedBox(width: 8),
                        _Chip(
                          theme: theme,
                          label: (event.status ?? '').toUpperCase(),
                          color: _statusColor(theme),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.name?.toUpperCase() ??
                        AppLocalizations.of(context)!.eventsScreenEventFallback,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: AppConstants.displayFontFamily,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: 0.5,
                      color: theme.colorScheme.onSurface,
                      height: 1.1,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (event.description != null &&
                      event.description!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      event.description!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (formattedDate != null) ...[
                        Icon(
                          Symbols.calendar_month,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formattedDate,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                      Icon(
                        Symbols.group,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$count/$max',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppLocalizations.of(
                          context,
                        )!.eventsScreenViewDetailsButton,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          fontFamily: GoogleFonts.lexend().fontFamily,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 4,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation(
                        ratio >= 1
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  if (isOpen) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton(
                        onPressed: event.isRegistered
                            ? null
                            : (isRegistering ? null : onRegister),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: event.isRegistered
                              ? appColors.statusSuccess.withValues(alpha: 0.1)
                              : theme.colorScheme.primary,
                          foregroundColor: event.isRegistered
                              ? appColors.statusSuccess
                              : theme.colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: event.isRegistered
                                ? BorderSide(color: appColors.statusSuccess)
                                : BorderSide.none,
                          ),
                          elevation: 0,
                          textStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            fontFamily: GoogleFonts.lexend().fontFamily,
                          ),
                          disabledBackgroundColor: event.isRegistered
                              ? appColors.statusSuccess.withValues(alpha: 0.1)
                              : theme.colorScheme.primary.withValues(
                                  alpha: 0.4,
                                ),
                          disabledForegroundColor: event.isRegistered
                              ? appColors.statusSuccess
                              : theme.colorScheme.onPrimary.withValues(
                                  alpha: 0.6,
                                ),
                        ),
                        child: isRegistering
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              )
                            : Text(
                                event.isRegistered
                                    ? AppLocalizations.of(context)!
                                          .eventsDetailRegisteredStatus
                                          .toUpperCase()
                                    : AppLocalizations.of(context)!
                                          .eventsScreenRegisterButton
                                          .toUpperCase(),
                              ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(ThemeData theme) {
    switch (event.status) {
      case 'open':
        return theme.colorScheme.primary;
      case 'in_progress':
        return Colors.orange;
      case 'completed':
        return theme.colorScheme.onSurfaceVariant;
      case 'canceled':
        return theme.colorScheme.error;
      default:
        return theme.colorScheme.onSurfaceVariant;
    }
  }
}

class _Chip extends StatelessWidget {
  final ThemeData theme;
  final String label;
  final Color color;

  const _Chip({required this.theme, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}


