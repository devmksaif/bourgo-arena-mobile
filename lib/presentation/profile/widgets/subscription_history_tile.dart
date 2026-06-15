import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/domain/entities/subscription.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

class SubscriptionHistoryTile extends StatelessWidget {
  final Subscription subscription;

  const SubscriptionHistoryTile({super.key, required this.subscription});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;
    final spacing = context.spacing;
    final l10n = AppLocalizations.of(context)!;

    final planName = subscription.plan?.name ?? l10n.commonUnknownPlan;
    final serviceName = subscription.service?.name;
    final statusLabel = switch (subscription.status.toLowerCase()) {
      'active' => l10n.subscriptionStatusActive,
      'expired' => l10n.subscriptionStatusExpired,
      'cancelled' => l10n.subscriptionStatusCancelled,
      'pending' => l10n.subscriptionStatusPending,
      _ => subscription.status.toUpperCase(),
    };

    String dateRange = '';
    if (subscription.startsAt != null && subscription.endsAt != null) {
      final start = _formatDate(subscription.startsAt!);
      final end = _formatDate(subscription.endsAt!);
      dateRange = l10n.sessionTimeRange(start, end);
    } else if (subscription.startsAt != null) {
      dateRange = l10n.subscriptionFromDate(_formatDate(subscription.startsAt!));
    }

    return Container(
      margin: EdgeInsets.only(bottom: spacing.sm),
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: appColors.bgSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appColors.bgBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(spacing.sm),
                decoration: BoxDecoration(
                  color: appColors.brandPrimaryGhost,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Symbols.card_membership,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      planName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (serviceName != null) ...[
                      SizedBox(height: spacing.xxs),
                      Text(
                        serviceName,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.sm,
                  vertical: spacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: subscription.isActive
                      ? theme.colorScheme.primary.withValues(alpha: 0.1)
                      : theme.colorScheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: subscription.isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          if (dateRange.isNotEmpty) ...[
            SizedBox(height: spacing.sm),
            Row(
              children: [
                Icon(
                  Symbols.calendar_month,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                SizedBox(width: spacing.xxs),
                Text(
                  dateRange,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
          if (subscription.amountPaid != null) ...[
            SizedBox(height: spacing.xxs),
            Text(
              '${subscription.amountPaid!.toStringAsFixed(3)} ${l10n.commonCurrency}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
          if (subscription.daysRemaining != null && subscription.isActive) ...[
            SizedBox(height: spacing.xxs),
            Row(
              children: [
                Icon(Symbols.timer, size: 14, color: theme.colorScheme.primary),
                SizedBox(width: spacing.xxs),
                Text(
                  l10n.commonDaysRemaining(subscription.daysRemaining!),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      return DateFormat.yMMMd().format(date);
    } catch (_) {
      return isoDate;
    }
  }
}
