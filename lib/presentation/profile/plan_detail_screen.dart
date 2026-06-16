import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/core/utils/auth_utils.dart';
import 'package:bourgo_arena_mobile/domain/entities/plan.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/app_toast.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/sub_screen_app_bar.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/child_selector_sheet.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/image_carousel.dart';
import 'package:bourgo_arena_mobile/presentation/profile/plan_detail_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/profile/widgets/plan_detail_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';

class PlanDetailScreen extends StatefulWidget {
  final String planId;
  final Plan? plan;
  final String? childId;

  const PlanDetailScreen({
    super.key,
    required this.planId,
    this.plan,
    this.childId,
  });

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  late final PlanDetailViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = PlanDetailViewModel(
      planRepository: locator(),
      userRepository: locator(),
      getActiveSubscriptionsUseCase: locator(),
      subscribeToPlanUseCase: locator(),
      buyChildSubscriptionUseCase: locator(),
    );
    _viewModel.setInitialChildId(widget.childId);
    _viewModel.initialize(widget.planId, widget.plan);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _subscribe() async {
    if (_viewModel.plan == null) return;
    if (!ensureAuthenticated(context)) return;

    final result = await _viewModel.subscribe();

    if (!mounted) return;

    result.when(
      success: (subscription) {
        context.push(
          '/payment-selection',
          extra: {
            'plan': _viewModel.plan,
            'subscription': subscription,
            if (_viewModel.selectedChildId != null)
              'childId': _viewModel.selectedChildId,
          },
        );
      },
      failure: (failure) {
        if (_viewModel.isChildOnlyPlanError(failure)) {
          _showChildOnlyPlanDialog();
        } else {
          AppToast.show(context, failure.message, type: AppToastType.error);
        }
      },
    );
  }

  Future<void> _showChildOnlyPlanDialog() async {
    final theme = Theme.of(context);

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Symbols.child_care, size: 24, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Text(
              AppLocalizations.of(context)!.planDetailChildOnlyPlan,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
          ],
        ),
        content: Text(
          AppLocalizations.of(context)!.planDetailChildOnlyDesc,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'select_child'),
            child: Text(AppLocalizations.of(context)!.planDetailSelectChild),
          ),
        ],
      ),
    );

    if (action != 'select_child' || !mounted) return;

    final childId = await showChildSelectorSheet(context);
    if (!mounted || childId == null) return;

    if (childId == kAddChildSentinel) {
      await context.push('/add-child');
      if (!mounted) return;
      AppToast.show(context, AppLocalizations.of(context)!.planDetailChildAdded, type: AppToastType.info);
      return;
    }

    _viewModel.setSelectedChildId(childId);
    await _subscribe();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: SubScreenAppBar(
            title: (_viewModel.plan != null
                    ? _viewModel.tr(_viewModel.plan!.name)
                    : '').toUpperCase(),
          ),
          body: _viewModel.isLoading
              ? const Center(child: CircularProgressIndicator())
              : _viewModel.errorMessage != null
              ? PlanDetailError(
                  message: _viewModel.errorMessage,
                  onRetry: () => _viewModel.initialize(widget.planId, widget.plan),
                )
              : _viewModel.plan == null
              ? const PlanDetailNotFound()
              : _buildContent(theme, appColors),
        );
      },
    );
  }

  Widget _buildContent(ThemeData theme, AppColors appColors) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                ImageCarousel(
                  images: _viewModel.images,
                  height: 300,
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_viewModel.plan!.service != null)
                        _buildServiceBadge(theme, appColors)
                            .animate(delay: 50.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: 16),
                      Text(
                            _viewModel.tr(_viewModel.plan!.name).toUpperCase(),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFamily: AppConstants.displayFontFamily,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: theme.colorScheme.onSurface,
                            ),
                          )
                          .animate(delay: 100.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: 12),
                      Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${_viewModel.plan!.price.toStringAsFixed(0)} ${AppLocalizations.of(context)!.commonCurrency}',
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              if (_viewModel.plan!.durationDays != null) ...[
                                const SizedBox(width: 8),
                                Text(
                                  AppLocalizations.of(context)!.planDetailDurationDays(_viewModel.plan!.durationDays!),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ],
                          )
                          .animate(delay: 150.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: 32),
                      Text(
                            AppLocalizations.of(context)!.planDetailIncludes,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          )
                          .animate(delay: 200.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: 16),
                      if (_viewModel.plan!.service != null)
                        _buildFeatureRow(theme, Symbols.category, AppLocalizations.of(context)!.planDetailServiceLabel(_viewModel.plan!.service!.name ?? ''))
                            .animate(delay: 250.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      if (_viewModel.plan!.hasAllCourses)
                        _buildFeatureRow(theme, Symbols.all_inclusive, AppLocalizations.of(context)!.planDetailAccessAllCourses)
                            .animate(delay: 300.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      if (_viewModel.plan!.service?.description != null && _viewModel.plan!.service!.description!.isNotEmpty)
                        _buildFeatureRow(theme, Symbols.info, _viewModel.plan!.service!.description!)
                            .animate(delay: 350.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: 40),
                      if (_viewModel.showFamilyFeatures) ...[
                        _buildForWhom(context, theme),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: _buildCTA(theme, appColors)
              .animate(delay: 400.ms).fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
        ),
      ],
    );
  }

  Widget _buildServiceBadge(ThemeData theme, AppColors appColors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: appColors.bgElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appColors.bgBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Symbols.bolt, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            _viewModel.plan?.service?.name != null
                ? _viewModel.tr(_viewModel.plan!.service!.name!).toUpperCase()
                : AppLocalizations.of(context)!.commonServiceFallback,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(ThemeData theme, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForWhom(BuildContext context, ThemeData theme) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final childId = await showChildSelectorSheet(context);
        if (!context.mounted) return;
        if (childId == kAddChildSentinel) {
          await context.push('/add-child');
          return;
        }
        if (childId != _viewModel.selectedChildId) {
          _viewModel.setSelectedChildId(childId);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          children: [
            Icon(
              _viewModel.selectedChildId == null
                  ? Symbols.person
                  : Symbols.group,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _viewModel.selectedChildId == null
                    ? AppLocalizations.of(context)!.meLabel
                    : AppLocalizations.of(context)!.childSelectorTitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Symbols.chevron_right,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCTA(ThemeData theme, AppColors appColors) {
    if (_viewModel.isAlreadySubscribed) {
      return Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: appColors.statusSuccess.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: appColors.statusSuccess),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Symbols.check_circle, color: appColors.statusSuccess),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.planDetailActivePlan,
                style: TextStyle(
                  color: appColors.statusSuccess,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ElevatedButton(
      onPressed: _viewModel.isSubscribing ? null : _subscribe,
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        disabledBackgroundColor: theme.colorScheme.primary.withValues(alpha: 0.4),
      ),
      child: _viewModel.isSubscribing
          ? SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.onPrimary,
              ),
            )
          : Text(
              AppLocalizations.of(context)!.planDetailPriceButton(
                AppLocalizations.of(context)!.planDetailSubscribeBtn,
                _viewModel.plan!.price.toStringAsFixed(0),
                AppLocalizations.of(context)!.commonCurrency,
              ),
              style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
            ),
    );
  }
}
