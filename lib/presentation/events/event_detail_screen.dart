import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/core/utils/auth_utils.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/app_toast.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/celebration_overlay.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/child_selector_sheet.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/confirm_action_modal.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/image_carousel.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_error_state.dart';
import 'package:bourgo_arena_mobile/presentation/events/event_detail_view_model.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:intl/intl.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;
  final Event? event;

  const EventDetailScreen({super.key, required this.eventId, this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late final EventDetailViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = EventDetailViewModel(
      getEventByIdUseCase: locator(),
      registerUseCase: locator(),
      withdrawUseCase: locator(),
      checkInUseCase: locator(),
      userRepository: locator(),
      getFamilyMembersUseCase: locator(),
      eventRepository: locator(),
    );
    _viewModel.initialize(widget.eventId, widget.event);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_viewModel.event == null || !ensureAuthenticated(context)) return;

    final theme = Theme.of(context);
    final event = _viewModel.event!;
    final memberName = _viewModel.selectedMember?.name ??
        AppLocalizations.of(context)!.planDetailMyself;

    final confirmed = await ConfirmActionModal.show(
      context: context,
      icon: Symbols.emoji_events,
      title:
          AppLocalizations.of(context)!.eventsDetailRegisterTitleFor(memberName),
      content: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              event.name != null
                  ? _viewModel.tr(event.name!).toUpperCase()
                  : AppLocalizations.of(context)!.eventsDetailEventFallback,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
                fontFamily: AppConstants.displayFontFamily,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            _infoRow(theme, Symbols.calendar_month, _formatDateRange(context)),
            const SizedBox(height: 8),
            _infoRow(
              theme,
              Symbols.group,
              AppLocalizations.of(context)!.eventsDetailParticipantsFormat(
                event.participantsCount ?? 0,
                event.maxParticipants ?? 0,
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    final regResult = await _viewModel.register();
    if (!mounted) return;

    if (regResult != null) {
      if (regResult.isWaitlisted) {
        AppToast.show(context, AppLocalizations.of(context)!.eventsDetailWaitlistSuccess, type: AppToastType.info);
      } else {
        CelebrationOverlay.show(context);
        AppToast.show(context, AppLocalizations.of(context)!.eventsDetailRegisterSuccess, type: AppToastType.success);
      }
    } else if (_viewModel.isRegistered) {
      AppToast.show(context, AppLocalizations.of(context)!.eventsDetailRegisterSuccess, type: AppToastType.success);
      _viewModel.loadEvent(widget.eventId);
    }
  }

  Future<void> _withdraw() async {
    if (_viewModel.event == null || !ensureAuthenticated(context)) return;

    final event = _viewModel.event!;
    final memberName = _viewModel.selectedMember?.name ??
        AppLocalizations.of(context)!.planDetailMyself;

    final confirmed = await ConfirmActionModal.show(
      context: context,
      icon: Symbols.cancel,
      title: AppLocalizations.of(context)!.eventsDetailWithdrawTitle,
      message:
          AppLocalizations.of(context)!.eventsDetailWithdrawPrompt(
            memberName,
            event.name != null
                ? _viewModel.tr(event.name!)
                : AppLocalizations.of(context)!.eventsDetailThisEvent,
          ),
      isDestructive: true,
    );
    if (confirmed != true) return;

    final withdrawOk = await _viewModel.withdraw();
    if (!mounted) return;
    if (withdrawOk) {
      AppToast.show(context, AppLocalizations.of(context)!.eventsDetailWithdrawSuccess, type: AppToastType.success);
    }
  }

  Future<void> _checkIn() async {
    if (_viewModel.event == null || !ensureAuthenticated(context)) return;

    final checkInOk = await _viewModel.checkIn();
    if (!mounted) return;
    if (checkInOk) {
      AppToast.show(context, AppLocalizations.of(context)!.eventsDetailCheckInSuccess, type: AppToastType.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (_viewModel.isLoading) {
          return Scaffold(
            backgroundColor: theme.colorScheme.surface,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (_viewModel.errorMessage != null) {
          return Scaffold(
            appBar: AppBar(),
            body: PremiumErrorState(
              title: AppLocalizations.of(context)!.eventsDetailErrorTitle,
              message: _viewModel.errorMessage!,
              actionLabel: AppLocalizations.of(context)!.eventsDetailRetryButton,
              onRetry: () => _viewModel.loadEvent(widget.eventId),
            ),
          );
        }
        if (_viewModel.event == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(AppLocalizations.of(context)!.eventsDetailNotFound)),
          );
        }

        final event = _viewModel.event!;

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => context.pop(),
              color: theme.colorScheme.onSurface,
            ),
          ),
          body: Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: 280,
                    pinned: true,
                    automaticallyImplyLeading: false,
                    backgroundColor: appColors.bgSurface.withValues(alpha: 0.9),
                    flexibleSpace: FlexibleSpaceBar(
                      background: _buildImageCarousel(theme, event),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 24,
                        right: 24,
                        top: 24,
                        bottom: 100 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: _buildContent(theme, appColors, event),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 32 + MediaQuery.paddingOf(context).bottom,
                child: _buildCTA(theme, appColors, event),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImageCarousel(ThemeData theme, Event event) {
    final images = event.images;
    if (images.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.1),
              theme.colorScheme.surface,
            ],
          ),
        ),
        child: Center(
          child: Icon(
            Symbols.emoji_events,
            size: 80,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
        ),
      );
    }

    return Stack(
      children: [
        ImageCarousel(images: images, height: 280),
        Positioned(
          left: 16,
          bottom: 16,
          child: Row(
            children: [
              if (event.format != null)
                _chip(theme, _viewModel.tr(event.format!), theme.colorScheme.primary),
              const SizedBox(width: 8),
              _chip(
                theme,
                (event.status ?? AppLocalizations.of(context)!.eventsDetailUnknownStatus)
                    .toUpperCase(),
                _statusColor(theme, event),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(ThemeData theme, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color, letterSpacing: 0.5),
      ),
    );
  }

  Color _statusColor(ThemeData theme, Event event) {
    switch (event.status) {
      case 'open': return theme.colorScheme.primary;
      case 'in_progress': return Colors.orange;
      case 'completed': return theme.colorScheme.onSurfaceVariant;
      case 'canceled': return theme.colorScheme.error;
      default: return theme.colorScheme.onSurfaceVariant;
    }
  }

  Widget _buildContent(ThemeData theme, AppColors appColors, Event event) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          event.name != null
              ? _viewModel.tr(event.name!).toUpperCase()
              : AppLocalizations.of(context)!.eventsDetailEventFallback,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontFamily: AppConstants.displayFontFamily,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        _infoRow(theme, Symbols.calendar_month, _formatDateRange(context)),
        if (event.registrationDeadline != null) ...[
          const SizedBox(height: 10),
          _infoRow(theme, Symbols.edit_calendar,
              '${AppLocalizations.of(context)!.eventsDetailRegisterBy} ${_formatDate(event.registrationDeadline!)}'),
        ],
        if (event.format != null) ...[
          const SizedBox(height: 10),
          _infoRow(theme, Symbols.sports_esports, '${_viewModel.tr(event.format!)} ${AppLocalizations.of(context)!.eventsDetailFormat}'),
        ],
        if (event.requiresCheckIn) ...[
          const SizedBox(height: 10),
          _infoRow(theme, Symbols.how_to_reg, AppLocalizations.of(context)!.eventsDetailCheckInRequired),
        ],
        const SizedBox(height: 20),
        _participantsProgress(theme, event),
        const SizedBox(height: 20),
        if (_viewModel.showFamilyFeatures && _viewModel.familyMembers.isNotEmpty) ...[
          _buildForWhom(theme, appColors),
          const SizedBox(height: 20),
        ],
        if (event.description != null && event.description!.isNotEmpty)
          Text(
            _viewModel.tr(event.description!),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.push('/events/${event.id}/bracket', extra: event),
          icon: const Icon(Symbols.emoji_events, size: 18),
          label: Text(AppLocalizations.of(context)!.eventsDetailViewBracketButton),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.5)),
          ),
        ),
      ],
    );
  }

  Widget _buildForWhom(ThemeData theme, AppColors appColors) {
    final memberName = _viewModel.selectedMember?.name ??
        AppLocalizations.of(context)!.planDetailMyself;
    final isPrimary = _viewModel.selectedMember?.isPrimary ?? true;

    return Container(
      decoration: BoxDecoration(
        color: appColors.bgElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.bgBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final childId = await showChildSelectorSheet(context);
          if (!mounted) return;
          if (childId == kAddChildSentinel) {
            await context.push('/add-child');
            return;
          }
          final member = _viewModel.familyMembers.firstWhere(
            (m) => (childId == null && m.isPrimary) || (childId != null && m.id == childId),
            orElse: () => _viewModel.familyMembers.first,
          );
          _viewModel.selectMember(member);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                child: Icon(
                  isPrimary ? Symbols.person : Symbols.child_care,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.planDetailSubscribeFor.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(memberName, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Icon(Symbols.chevron_right, color: theme.colorScheme.onSurfaceVariant, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(ThemeData theme, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          )),
        ),
      ],
    );
  }

  String _formatDateRange(BuildContext context) {
    final start = _viewModel.event!.startDate;
    final end = _viewModel.event!.endDate;
    if (start == null && end == null) return AppLocalizations.of(context)!.eventsDetailDateTBD;
    final s = start != null ? _formatDate(start) : AppLocalizations.of(context)!.eventsDetailTBD;
    final e = end != null ? _formatDate(end) : AppLocalizations.of(context)!.eventsDetailTBD;
    return s == e ? s : AppLocalizations.of(context)!.eventsDetailDateRange(s, e);
  }

  String _formatDate(String iso) {
    try { return DateFormat('MMM d, yyyy').format(DateTime.parse(iso)); }
    catch (_) { return iso; }
  }

  Widget _participantsProgress(ThemeData theme, Event event) {
    final count = event.participantsCount ?? 0;
    final max = event.maxParticipants ?? 0;
    final ratio = max > 0 ? count / max : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Symbols.group, size: 16, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              AppLocalizations.of(context)!.eventsDetailParticipantsFormat(count, max),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text('${(ratio * 100).round()}%', style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
            )),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(
              ratio >= 1 ? theme.colorScheme.error : theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCTA(ThemeData theme, AppColors appColors, Event event) {
    final (String label, VoidCallback? action) = switch ((
      _viewModel.isActionLoading,
      _viewModel.isCheckedIn,
      _viewModel.isRegistered,
      event,
    )) {
      (true, _, _, _) => ('', null),
      (_, true, _, _) => (AppLocalizations.of(context)!.eventsDetailCheckedInStatus, null),
      (_, _, true, final e) when e.requiresCheckIn && _isEventDay(event) => (
        AppLocalizations.of(context)!.eventsDetailCheckInAction, _checkIn,
      ),
      (_, _, true, final e) when e.status == 'open' => (
        AppLocalizations.of(context)!.eventsDetailRegisteredStatus, _withdraw,
      ),
      (_, _, false, final e) when e.isRegistrationOpen => (
        AppLocalizations.of(context)!.eventsDetailRegisterAction, _register,
      ),
      _ => (AppLocalizations.of(context)!.eventsDetailRegistrationClosed, null),
    };

    final isRegisteredOpen = _viewModel.isRegistered && event.status == 'open';

    return ElevatedButton(
      onPressed: _viewModel.isActionLoading ? null : action,
      style: ElevatedButton.styleFrom(
        backgroundColor: _viewModel.isCheckedIn || isRegisteredOpen
            ? appColors.statusSuccess.withValues(alpha: 0.1)
            : theme.colorScheme.primary,
        foregroundColor: _viewModel.isCheckedIn || isRegisteredOpen
            ? appColors.statusSuccess
            : theme.colorScheme.onPrimary,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: _viewModel.isCheckedIn || isRegisteredOpen
              ? BorderSide(color: appColors.statusSuccess)
              : BorderSide.none,
        ),
        disabledBackgroundColor: theme.colorScheme.primary.withValues(alpha: 0.4),
      ),
      child: _viewModel.isActionLoading
          ? SizedBox(
              height: 22, width: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.onPrimary),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
    );
  }

  bool _isEventDay(Event event) {
    final start = event.startDate;
    if (start == null) return false;
    try {
      final now = DateTime.now();
      final eventDay = DateTime.parse(start);
      return now.year == eventDay.year && now.month == eventDay.month && now.day == eventDay.day;
    } catch (_) { return false; }
  }
}
