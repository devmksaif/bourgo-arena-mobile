import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/domain/entities/event.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_network_image.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

class HomeEventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  final String Function(String)? translate;

  const HomeEventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.translate,
  });

  String _tr(String? text) =>
      translate != null ? translate!(text ?? '') : (text ?? '');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    String? formattedDate;
    if (event.startDate != null) {
      try {
        formattedDate = DateFormat('MMM d').format(
          DateTime.parse(event.startDate!),
        );
      } catch (_) {
        formattedDate = event.startDate;
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: appColors.bgElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: appColors.bgBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: _buildImage(theme, appColors)),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr(event.name).toUpperCase().isEmpty
                          ? AppLocalizations.of(context)!.homeEventFallback
                          : _tr(event.name).toUpperCase(),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontFamily: AppConstants.displayFontFamily,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    if (formattedDate != null)
                      Row(
                        children: [
                          Icon(
                            Symbols.calendar_month,
                            size: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formattedDate,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(ThemeData theme, AppColors appColors) {
    final hasImage = event.images.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: hasImage ? null : Colors.purple.withValues(alpha: 0.1),
      ),
      child: hasImage
          ? PremiumNetworkImage(
              imageUrl: event.images.first,
              fit: BoxFit.cover,
            )
          : Center(
              child: Icon(
                Symbols.emoji_events,
                size: 32,
                color: Colors.purple.shade300.withValues(alpha: 0.5),
              ),
            ),
    );
  }
}
