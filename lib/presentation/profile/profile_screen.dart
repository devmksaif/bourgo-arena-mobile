import 'dart:developer' as developer;

import 'package:bourgo_arena_mobile/domain/entities/user.dart';
import 'package:bourgo_arena_mobile/domain/repositories/auth_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/auth/logout_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/auth/delete_account_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/booking/get_ongoing_reservations_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/event/get_my_events_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/payment/get_full_payment_history_use_case.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/utils/format.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/loyalty/widgets/tier_badge.dart';
import 'package:bourgo_arena_mobile/presentation/profile/profile_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_state.dart';
import 'package:bourgo_arena_mobile/presentation/profile/widgets/profile_list_item.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/guest_auth_state.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shimmer/shimmer.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/confirm_action_modal.dart';

/// The user profile screen enhanced with premium design standards.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final ProfileViewModel _viewModel;
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _viewModel = ProfileViewModel(
      authRepository: locator<AuthRepository>(),
      logoutUseCase: locator<LogoutUseCase>(),
      deleteAccountUseCase: locator<DeleteAccountUseCase>(),
      authStateNotifier: locator<AuthStateNotifier>(),
      getOngoingReservationsUseCase: locator<GetOngoingReservationsUseCase>(),
      getFullPaymentHistoryUseCase: locator<GetFullPaymentHistoryUseCase>(),
      getMyEventsUseCase: locator<GetMyEventsUseCase>(),
    );

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final spacing = context.spacing;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (_viewModel.isLoading) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        final user = _viewModel.user;
        final authState = locator<AuthStateNotifier>().state;

        if (authState == AuthState.unauthenticated ||
            authState == AuthState.guest) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: AppBar(
              title: Text(
                l10n.navProfile.toUpperCase(),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              centerTitle: true,
            ),
            body: const GuestAuthState(icon: Symbols.person),
          );
        }

        if (user == null) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Symbols.error,
                    size: 48,
                    color: theme.colorScheme.error.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.commonLoadingError),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: RefreshIndicator(
            onRefresh: _viewModel.reloadProfile,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                _buildAppBar(context, user),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: spacing.horizontalPadding(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: spacing.lg),
                        _StatsDashboard(
                          user: user,
                          ongoingReservationsCount:
                              _viewModel.ongoingReservationsCount,
                          successfulPaymentsCount:
                              _viewModel.successfulPaymentsCount,
                          myEventsCount: _viewModel.myEventsCount,
                          animation: _animationController,
                        ),
                        SizedBox(height: spacing.xl),
                        _buildSectionHeader(context, l10n.profileSettings),
                        SizedBox(height: spacing.md),
                        _ProfileMenu(
                          animation: _animationController,
                          onTapAbonnement: () => context.push('/subscription'),
                          onTapNotifications: () =>
                              context.push('/notifications'),
                          onTapSettings: () => context.push('/settings'),
                        ),
                        SizedBox(height: spacing.xxl),
                        _LogoutButton(
                          onLogout: () async {
                            await _viewModel.logout();
                            if (context.mounted) {
                              context.go('/login');
                            }
                          },
                        ),
                        SizedBox(height: spacing.xxxl),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final typography = context.typography;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.xs),
      child: Text(
        title.toUpperCase(),
        style: typography.sectionTitle?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, User user) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    final spacing = context.spacing;

    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      stretch: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.blurBackground,
        ],
        background: Stack(
          alignment: Alignment.center,
          children: [
            // Kinetic Background Gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.1),
                    theme.scaffoldBackgroundColor,
                  ],
                ),
              ),
            ),
            // Asymmetric Decorative Ring
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.05),
                    width: 40,
                  ),
                ),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 60),
                Hero(
                  tag: 'profile_avatar',
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: ClipOval(
                      child: SizedBox(
                        width: 110,
                        height: 110,
                        child: user.avatarUrl != null
                            ? Image.network(
                                user.avatarUrl!,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Shimmer.fromColors(
                                        baseColor: theme
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        highlightColor: theme
                                            .colorScheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.4),
                                        child: Container(
                                          color: theme
                                              .colorScheme
                                              .surfaceContainerHighest,
                                        ),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) {
                                  developer.log('ProfileScreen: failed to load ${user.avatarUrl}', error: error, stackTrace: stackTrace);
                                  return Container(
                                    decoration: BoxDecoration(
                                      color: appColors.bgElevated,
                                      boxShadow: [
                                        BoxShadow(
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.15),
                                          blurRadius: 30,
                                          spreadRadius: 5,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Symbols.person_filled,
                                      size: 48,
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.5),
                                    ),
                                  );
                                },
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  color: appColors.bgElevated,
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.15),
                                      blurRadius: 30,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Symbols.person_filled,
                                  size: 48,
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: spacing.lg),
                Text(
                  user.name.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: AppConstants.displayFontFamily,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.0,
                    fontSize: 28,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 12),
                TierBadge(
                  tierName: user.subscriptionLevel ?? l10n.profileStandardTier,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsDashboard extends StatelessWidget {
  final User user;
  final int ongoingReservationsCount;
  final int successfulPaymentsCount;
  final int myEventsCount;
  final Animation<double> animation;

  const _StatsDashboard({
    required this.user,
    required this.ongoingReservationsCount,
    required this.successfulPaymentsCount,
    required this.myEventsCount,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: animation,
              curve: const Interval(0.2, 0.7, curve: Curves.easeOutCubic),
            ),
          ),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0.2, 0.7, curve: Curves.easeIn),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: appColors.bgElevated,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: appColors.bgBorder.withValues(alpha: 0.5),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _StatTile(
                    value: compactPoints(user.loyaltyPoints),
                    icon: Symbols.stars,
                    color: theme.colorScheme.primary,
                    onTap: () => context.push('/loyalty'),
                  ),
                ),
                _buildDivider(appColors),
                Expanded(
                  child: _StatTile(
                    value: '$ongoingReservationsCount',
                    icon: Symbols.event_available,
                    color: theme.colorScheme.primary,
                    onTap: () => context.push('/bookings'),
                  ),
                ),
                _buildDivider(appColors),
                Expanded(
                  child: _StatTile(
                    value: '$successfulPaymentsCount',
                    icon: Symbols.history,
                    color: theme.colorScheme.primary,
                    onTap: () => context.push('/transactions'),
                  ),
                ),
                _buildDivider(appColors),
                Expanded(
                  child: _StatTile(
                    value: '$myEventsCount',
                    icon: Symbols.emoji_events,
                    color: theme.colorScheme.primary,
                    onTap: () => context.push('/my-events'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(AppColors appColors) {
    return VerticalDivider(
      width: 1,
      thickness: 1,
      color: appColors.bgBorder.withValues(alpha: 0.5),
      indent: 20,
      endIndent: 20,
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatTile({
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: spacing.lg,
          horizontal: spacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color.withValues(alpha: 0.8), size: 24),
            SizedBox(height: spacing.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: typography.statValue?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenu extends StatelessWidget {
  final VoidCallback onTapAbonnement;
  final VoidCallback onTapNotifications;
  final VoidCallback onTapSettings;
  final Animation<double> animation;

  const _ProfileMenu({
    required this.onTapAbonnement,
    required this.onTapNotifications,
    required this.onTapSettings,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        _buildAnimatedItem(
          0.3,
          ProfileListItem(
            icon: Symbols.card_membership,
            title: l10n.profileMySubscription,
            subtitle: l10n.profileSubscriptionSubtitle,
            onTap: onTapAbonnement,
          ),
        ),
        _buildAnimatedItem(
          0.4,
          ProfileListItem(
            icon: Symbols.notifications,
            title: l10n.profileNotifications,
            subtitle: l10n.profileNotificationsSubtitle,
            onTap: onTapNotifications,
          ),
        ),
        _buildAnimatedItem(
          0.5,
          ProfileListItem(
            icon: Symbols.settings,
            title: l10n.profileSettings,
            subtitle: l10n.profileSettingsSubtitle,
            onTap: onTapSettings,
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedItem(double delay, Widget child) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0.1, 0), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: animation,
              curve: Interval(delay, delay + 0.5, curve: Curves.easeOutCubic),
            ),
          ),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Interval(delay, delay + 0.5, curve: Curves.easeIn),
        ),
        child: child,
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onLogout;

  const _LogoutButton({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ProfileListItem(
      icon: Symbols.logout,
      title: l10n.profileLogout,
      isDestructive: true,
      onTap: () => _showLogoutModal(context, l10n),
    );
  }

  void _showLogoutModal(BuildContext context, AppLocalizations l10n) {
    ConfirmActionModal.show(
      context: context,
      icon: Symbols.logout,
      title: l10n.profileLogoutTitle,
      message: l10n.profileLogoutMessage,
      cancelLabel: l10n.commonCancel,
      confirmLabel: l10n.profileLogoutConfirm,
      isDestructive: true,
    ).then((confirmed) {
      if (confirmed == true) onLogout();
    });
  }
}
