import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/summary_row.dart';
import 'package:bourgo_arena_mobile/presentation/booking/viewmodels/booking_view_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

class SummaryCard extends StatelessWidget {
  final BookingViewModel viewModel;

  const SummaryCard({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activity = viewModel.selectedActivity;
    final price = viewModel.priceToPay;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.primary.withAlpha(50)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.surface,
            theme.colorScheme.primary.withAlpha(10),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withAlpha(30),
                ),
                child: Icon(
                  _getIcon(activity?.icon ?? ''),
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${price.toStringAsFixed(2)} ${activity?.currency ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      viewModel.isPricingLoading
                          ? '${activity?.category ?? ''} • …'
                          : (activity?.category ?? ''),
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Divider(
              color: theme.colorScheme.outline.withValues(alpha: 0.1),
            ),
          ),
          SummaryRow(
            icon: Symbols.calendar_month,
            label: AppLocalizations.of(context)!.bookingDate,
            value: DateFormat(
              'dd MMMM yyyy',
              Localizations.localeOf(context).toString(),
            ).format(viewModel.selectedDate),
          ),
          const SizedBox(height: 12),
          SummaryRow(
            icon: Symbols.schedule,
            label: AppLocalizations.of(context)!.bookingTime,
            value: viewModel.selectedSlot?.time ?? '',
          ),
          const SizedBox(height: 12),
          SummaryRow(
            icon: Symbols.hourglass_bottom,
            label: AppLocalizations.of(context)!.bookingDuration,
            value: activity?.id == 'padel-1'
                ? AppLocalizations.of(context)!.bookingDurationPadel
                : AppLocalizations.of(context)!.bookingDurationStandard,
          ),
          const SizedBox(height: 12),
          SummaryRow(
            icon: Symbols.stars,
            label: AppLocalizations.of(context)!.bookingPointsToEarned,
            value:
                '${viewModel.projectedPoints} ${AppLocalizations.of(context)!.commonPointsShort}',
          ),
          const SizedBox(height: 12),
          SummaryRow(
            icon: Symbols.payments,
            label: AppLocalizations.of(context)!.paymentDepositRequired,
            value:
                '${viewModel.depositAmount.toStringAsFixed(2)} ${activity?.currency ?? ''}',
          ),
        ],
      ),
    );
  }

  IconData _getIcon(String name) {
    switch (name) {
      case 'sports_soccer':
        return Icons.sports_soccer;
      case 'sports_tennis':
        return Icons.sports_tennis;
      case 'sports_basketball':
        return Icons.sports_basketball;
      case 'fitness_center':
        return Icons.fitness_center;
      default:
        return Icons.sports;
    }
  }
}
