import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/domain/entities/loyalty_balance.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

({String label, IconData icon}) mapSourceType(String sourceType, AppLocalizations l10n) {
  switch (sourceType) {
    case 'daily_checkin':
      return (label: l10n.loyaltySourceDailyCheckin, icon: Symbols.calendar_check);
    case 'referral':
      return (label: l10n.loyaltySourceReferral, icon: Symbols.person_add);
    case 'subscription_renewal':
      return (label: l10n.loyaltySourceSubscriptionRenewal, icon: Symbols.card_membership);
    case 'reservation_completed':
      return (label: l10n.loyaltySourceReservationCompleted, icon: Symbols.event_available);
    case 'welcome_bonus':
      return (label: l10n.loyaltySourceWelcomeBonus, icon: Symbols.celebration);
    default:
      if (sourceType.isEmpty) {
        return (label: l10n.loyaltySourceTransaction, icon: Symbols.receipt_long);
      }
      final label = sourceType.replaceAll('_', ' ');
      return (label: label[0].toUpperCase() + label.substring(1), icon: Symbols.receipt_long);
  }
}

class TransactionTile extends StatelessWidget {
  final LoyaltyTransaction tx;

  const TransactionTile({super.key, required this.tx});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    final spacing = context.spacing;
    final sourceType = tx.description ?? '';
    final mapped = mapSourceType(sourceType, l10n);
    final isPositive = tx.points >= 0;
    final sign = isPositive ? '+' : '';

    return Container(
      margin: EdgeInsets.only(bottom: spacing.sm),
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: appColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.bgBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isPositive ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(mapped.icon, color: isPositive ? Colors.green.shade600 : Colors.red.shade600, size: 22),
          ),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mapped.label, style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface,
                )),
                if (tx.createdAt != null) ...[
                  SizedBox(height: spacing.xxs),
                  Text(_formatDate(tx.createdAt!), style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  )),
                ],
              ],
            ),
          ),
          Text(
            '$sign${tx.points}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: isPositive ? Colors.green.shade600 : Colors.red.shade600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String isoString) {
    try { return DateFormat('MMM d, yyyy').format(DateTime.parse(isoString)); }
    catch (_) { return isoString; }
  }
}
