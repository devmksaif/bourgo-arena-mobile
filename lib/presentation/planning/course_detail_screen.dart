import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/core/utils/auth_utils.dart';
import 'package:bourgo_arena_mobile/domain/entities/course.dart';
import 'package:bourgo_arena_mobile/domain/usecases/course/enroll_in_course_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/book_child_session_use_case.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/app_toast.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/child_selector_sheet.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/celebration_overlay.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/confirm_action_modal.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/image_carousel.dart';
import 'package:bourgo_arena_mobile/presentation/planning/course_detail_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/planning/widgets/session_tile.dart';
import 'package:bourgo_arena_mobile/presentation/planning/widgets/session_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:material_symbols_icons/symbols.dart';

class CourseDetailScreen extends StatefulWidget {
  final Course? course;
  final String courseId;

  const CourseDetailScreen({super.key, this.course, required this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  late final CourseDetailViewModel _viewModel;
  String? _bookingSessionId;

  Course? get _course => widget.course;

  @override
  void initState() {
    super.initState();
    _viewModel = CourseDetailViewModel(
      courseRepository: locator(),
      userRepository: locator(),
    );
    _viewModel.loadFamilyStatus();
    _viewModel.loadSessions(widget.courseId);
    _translateCourseFields();
  }

  void _translateCourseFields() {
    final course = widget.course;
    if (course == null) return;
    final texts = <String>[course.name];
    if (course.description != null && course.description!.isNotEmpty) {
      texts.add(course.description!);
    }
    _viewModel.translateFields(texts);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _handleBookSession(CourseSession session) async {
    if (_bookingSessionId != null) return;

    if (_viewModel.showFamilyFeatures) {
      final childId = await showChildSelectorSheet(context);
      if (!mounted) return;
      if (childId == kAddChildSentinel) {
        await context.push('/add-child');
        return;
      }
      _viewModel.setSelectedChildId(childId);
    }

    final targetWeekday = session.dayOfWeek == 0
        ? DateTime.sunday
        : session.dayOfWeek;
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final nextDate = _findNextMatchingDate(today, targetWeekday);
    final dateStr =
        '${nextDate.year}-${nextDate.month.toString().padLeft(2, '0')}-${nextDate.day.toString().padLeft(2, '0')}';

    final confirmed = await _showBookingModal(context, session, nextDate);
    if (!confirmed || !mounted) return;

    setState(() => _bookingSessionId = session.id);

    if (_viewModel.selectedChildId != null) {
      final childUseCase = locator<BookChildSessionUseCase>();
      final result = await childUseCase(
        childId: _viewModel.selectedChildId!,
        sessionId: session.id,
        date: dateStr,
      );
      if (!mounted) return;
      setState(() => _bookingSessionId = null);
      result.when(
        success: (_) {
          CelebrationOverlay.show(context);
          _showSuccessToast(session, dateStr);
          _viewModel.loadSessions(widget.courseId);
        },
        failure: (f) => AppToast.show(context, f.message, type: AppToastType.error),
      );
      return;
    }

    final useCase = locator<BookCourseSessionUseCase>();
    final result = await useCase(widget.courseId, session.id, dateStr);
    if (!mounted) return;
    setState(() => _bookingSessionId = null);

    result.when(
      success: (_) {
        CelebrationOverlay.show(context);
        _showSuccessToast(session, dateStr);
        _viewModel.loadSessions(widget.courseId);
      },
      failure: (f) {
        AppToast.show(context, f.message, type: AppToastType.error);
        _showSubscriptionGate();
      },
    );
  }

  void _showSuccessToast(CourseSession session, String dateStr) {
    AppToast.show(
      context,
      AppLocalizations.of(context)!.courseDetailBookedSession(
        _viewModel.tr(session.title),
        dateStr,
        session.startTime,
      ),
      type: AppToastType.success,
    );
  }

  void _showSubscriptionGate() {
    final theme = Theme.of(context);
    final isAuthenticated = locator<AuthStateNotifier>().isAuthenticated;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Icon(
            Symbols.lock,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        title: Text(
          AppLocalizations.of(context)!.subscriptionRequiredTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: AppConstants.displayFontFamily,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        content: Text(
          isAuthenticated
              ? AppLocalizations.of(context)!.subscriptionRequiredBookMessage
              : AppLocalizations.of(context)!.subscriptionRequiredSignInMessage,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context)!.closeButton),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.push(isAuthenticated ? '/plans' : '/login');
              },
              child: Text(
                isAuthenticated
                    ? AppLocalizations.of(context)!.viewPlansButton
                    : AppLocalizations.of(context)!.signInButton,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _showBookingModal(
    BuildContext context,
    CourseSession session,
    DateTime nextDate,
  ) async {
    final theme = Theme.of(context);
    final capitalDay = _formatDayName(session.dayOfWeek);
    final months = [
      AppLocalizations.of(context)!.monthJanuary,
      AppLocalizations.of(context)!.monthFebruary,
      AppLocalizations.of(context)!.monthMarch,
      AppLocalizations.of(context)!.monthApril,
      AppLocalizations.of(context)!.monthMay,
      AppLocalizations.of(context)!.monthJune,
      AppLocalizations.of(context)!.monthJuly,
      AppLocalizations.of(context)!.monthAugust,
      AppLocalizations.of(context)!.monthSeptember,
      AppLocalizations.of(context)!.monthOctober,
      AppLocalizations.of(context)!.monthNovember,
      AppLocalizations.of(context)!.monthDecember,
    ];
    final formattedDate =
        '$capitalDay ${nextDate.day} ${months[nextDate.month - 1]} ${nextDate.year}';

    return await ConfirmActionModal.show(
          context: context,
          icon: Symbols.event,
          title: AppLocalizations.of(context)!.reserveAction,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _viewModel.tr(session.title).toUpperCase(),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.primary,
                  fontFamily: AppConstants.displayFontFamily,
                  letterSpacing: 1,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                formattedDate,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppLocalizations.of(context)!.sessionTimeRange(session.startTime, session.endTime),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  String _formatDayName(int dayOfWeek) {
    final raw = [
      AppLocalizations.of(context)!.daySunday,
      AppLocalizations.of(context)!.dayMonday,
      AppLocalizations.of(context)!.dayTuesday,
      AppLocalizations.of(context)!.dayWednesday,
      AppLocalizations.of(context)!.dayThursday,
      AppLocalizations.of(context)!.dayFriday,
      AppLocalizations.of(context)!.daySaturday,
    ];
    return raw[dayOfWeek];
  }

  DateTime _findNextMatchingDate(DateTime from, int targetWeekday) {
    var date = from;
    while (date.weekday != targetWeekday) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final images = _course?.images ?? [];

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => context.pop(),
              color: theme.colorScheme.onSurface,
            ),
            title: Text(
              _course != null
                  ? _viewModel.tr(_course!.name).toUpperCase()
                  : AppLocalizations.of(context)!.courseDefaultTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: AppConstants.displayFontFamily,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            backgroundColor: theme.colorScheme.surface,
          ),
          body: _viewModel.isLoading
              ? const SessionSkeleton()
              : CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 220,
                      pinned: true,
                      automaticallyImplyLeading: false,
                      backgroundColor: appColors.bgSurface.withValues(alpha: 0.9),
                      flexibleSpace: FlexibleSpaceBar(
                        background: ImageCarousel(
                          images: images,
                          height: 220,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_course != null) ...[
                              Text(
                                _viewModel.tr(_course!.name).toUpperCase(),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontFamily: AppConstants.displayFontFamily,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_course!.status != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _course!.status == 'active'
                                        ? theme.colorScheme.primary.withValues(alpha: 0.1)
                                        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _course!.status!.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _course!.status == 'active'
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              if (_course!.description != null && _course!.description!.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                Text(
                                  _viewModel.tr(_course!.description!),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                            ],
                            if (_viewModel.accessDenied)
                              _buildAccessDenied(theme)
                            else ...[
                              Text(
                                AppLocalizations.of(context)!.upcomingSessionsTitle,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                ),
                              ).animate().fade(duration: 300.ms).slideX(begin: -0.05),
                              const SizedBox(height: 12),
                              if (_viewModel.sessions.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 32),
                                  child: Center(
                                    child: Text(
                                      AppLocalizations.of(context)!.noUpcomingSessionsMessage,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                ...List.generate(_viewModel.sessions.length, (i) {
                                  final session = _viewModel.sessions[i];
                                  return SessionTile(
                                        session: session,
                                        isBooking: _bookingSessionId == session.id,
                                        onBook: () => _handleBookSession(session),
                                      )
                                      .animate(delay: (i * 50).ms)
                                      .fade(duration: 400.ms)
                                      .slideY(
                                        begin: 0.1,
                                        end: 0,
                                        curve: Curves.easeOutQuad,
                                      );
                                }),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildAccessDenied(ThemeData theme) {
    final isAuthenticated = locator<AuthStateNotifier>().isAuthenticated;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Symbols.lock, size: 48, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context)!.subscriptionRequiredTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFamily: AppConstants.displayFontFamily,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              color: theme.colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isAuthenticated
                ? AppLocalizations.of(context)!.subscriptionRequiredViewBookMessage
                : AppLocalizations.of(context)!.subscriptionRequiredSignInViewBookMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (!isAuthenticated) {
                ensureAuthenticated(context);
                return;
              }
              context.push('/plans');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              isAuthenticated
                  ? AppLocalizations.of(context)!.viewPlansButton
                  : AppLocalizations.of(context)!.signInButton,
              style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}
