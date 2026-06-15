import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/domain/entities/plan.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

class ServicePlanCard extends StatelessWidget {
  final Plan plan;
  final ThemeData theme;

  const ServicePlanCard({super.key, required this.plan, required this.theme});

  @override
  Widget build(BuildContext context) {
    final appColors = theme.extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;

    String durationText = '';
    if (plan.durationDays != null) {
      if (plan.durationDays! >= 365) {
        final years = plan.durationDays! ~/ 365;
        durationText = years == 1
            ? l10n.serviceDetailAnnual
            : '$years ${l10n.serviceDetailYears}';
      } else if (plan.durationDays! >= 30) {
        final months = plan.durationDays! ~/ 30;
        durationText = months == 1
            ? l10n.serviceDetailMonthly
            : '$months ${l10n.serviceDetailMonths}';
      } else {
        durationText = '${plan.durationDays} ${l10n.serviceDetailDays}';
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: appColors.bgElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appColors.bgBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plan.name.toUpperCase(),
              style: theme.textTheme.titleSmall?.copyWith(
                fontFamily: AppConstants.displayFontFamily,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  plan.price.toStringAsFixed(0),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: AppConstants.displayFontFamily,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.primary,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    AppLocalizations.of(context)!.commonCurrency,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (durationText.isNotEmpty)
              Text(
                durationText.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            const SizedBox(height: 8),
            if (plan.hasAllCourses)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: appColors.accentCourse.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  l10n.serviceDetailAllCourses.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: appColors.accentCourse,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
