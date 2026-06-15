import 'package:bourgo_arena_mobile/core/theme/app_spacing.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/app_shimmer.dart';
import 'package:bourgo_arena_mobile/presentation/loyalty/loyalty_dashboard_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/loyalty/widgets/points_card.dart';
import 'package:bourgo_arena_mobile/presentation/loyalty/widgets/tier_progress_card.dart';
import 'package:bourgo_arena_mobile/presentation/loyalty/widgets/transaction_tile.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

class LoyaltyDashboardScreen extends StatefulWidget {
  final LoyaltyDashboardViewModel viewModel;

  const LoyaltyDashboardScreen({super.key, required this.viewModel});

  @override
  State<LoyaltyDashboardScreen> createState() => _LoyaltyDashboardScreenState();
}

class _LoyaltyDashboardScreenState extends State<LoyaltyDashboardScreen> {
  LoyaltyDashboardViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    if (_viewModel.refreshError != null && mounted) {
      final error = _viewModel.refreshError;
      _viewModel.clearRefreshError();
      AppToast.show(context, error!, type: AppToastType.error,
        actionLabel: AppLocalizations.of(context)!.loyaltyRetryButton,
        onAction: () => _viewModel.loadBalance(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = context.spacing;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppLocalizations.of(context)!.loyaltyMyPointsTitle,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
          color: theme.colorScheme.onSurface,
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading) {
            return _buildShimmerSkeleton(context, theme, spacing);
          }

          if (_viewModel.errorMessage != null &&
              _viewModel.currentPoints == 0 &&
              _viewModel.recentTransactions.isEmpty) {
            return _buildErrorState(context, theme, spacing);
          }

          final points = _viewModel.currentPoints;
          final currentTier = _viewModel.currentTier;
          final nextTier = _viewModel.nextTier;
          final pointsToNext = _viewModel.pointsToNextTier;
          final progress = _viewModel.progressToNextTier;

          return RefreshIndicator(
            onRefresh: () => _viewModel.loadBalance(),
            color: theme.colorScheme.primary,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (_viewModel.isRefreshing)
                  const SliverAppBar(
                    pinned: true,
                    toolbarHeight: 3,
                    automaticallyImplyLeading: false,
                    flexibleSpace: LinearProgressIndicator(minHeight: 3),
                  ),
                SliverPadding(
                  padding: EdgeInsets.all(spacing.lg),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      PointsCard(points: points, tier: currentTier),
                      SizedBox(height: spacing.lg),
                      if (nextTier != null)
                        TierProgressCard(
                          progress: progress,
                          pointsToNext: pointsToNext,
                          nextTier: nextTier,
                        )
                      else
                        const MaxTierMessage(),
                      SizedBox(height: spacing.xl),
                      _buildSectionTitle(theme, AppLocalizations.of(context)!.loyaltyPointsHistoryTitle),
                      SizedBox(height: spacing.md),
                    ]),
                  ),
                ),
                if (_viewModel.recentTransactions.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(context, theme, spacing),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.md),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final tx = _viewModel.recentTransactions[index];
                        return TransactionTile(tx: tx);
                      }, childCount: _viewModel.recentTransactions.length),
                    ),
                  ),
                SliverToBoxAdapter(child: SizedBox(height: spacing.xxl)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Text(
      title.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme, AppSpacing spacing) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(spacing.lg),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(Symbols.receipt_long, size: 56, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
            ),
            SizedBox(height: spacing.lg),
            Text(
              AppLocalizations.of(context)!.loyaltyNoTransactionTitle,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: theme.colorScheme.onSurface),
            ),
            SizedBox(height: spacing.sm),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.xl),
              child: Text(
                AppLocalizations.of(context)!.loyaltyNoTransactionMessage,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerSkeleton(BuildContext context, ThemeData theme, AppSpacing spacing) {
    return AppShimmer(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppShimmer.card(height: 150, borderRadius: 24),
            SizedBox(height: spacing.lg),
            AppShimmer.card(height: 80, borderRadius: 16),
            SizedBox(height: spacing.xl),
            AppShimmer.block(width: 180, height: 12, borderRadius: 4),
            SizedBox(height: spacing.md),
            ...List.generate(5, (_) => Padding(
              padding: EdgeInsets.only(bottom: spacing.sm),
              child: AppShimmer.card(height: 60, borderRadius: 16),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ThemeData theme, AppSpacing spacing) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(spacing.lg),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Symbols.wifi_off, size: 48, color: theme.colorScheme.error),
            ),
            SizedBox(height: spacing.lg),
            Text(
              AppLocalizations.of(context)!.loyaltyLoadFailedTitle,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: theme.colorScheme.onSurface),
            ),
            SizedBox(height: spacing.sm),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.xl),
              child: Text(
                _viewModel.errorMessage ?? AppLocalizations.of(context)!.loyaltyLoadFailedMessage,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: spacing.xl),
            FilledButton.icon(
              onPressed: () => _viewModel.loadBalance(),
              icon: const Icon(Symbols.refresh, size: 20),
              label: Text(AppLocalizations.of(context)!.loyaltyRetryButton),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
