import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/empty_row.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/error_row.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/section_header.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/skeleton_row.dart';
import 'package:flutter/material.dart';

class DashboardSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final bool isLoading;
  final String? error;
  final bool isEmpty;
  final int itemCount;
  final double cardWidth;
  final VoidCallback? onSeeAll;
  final VoidCallback onRetry;
  final Widget Function(BuildContext context, int index) itemBuilder;

  const DashboardSection({
    super.key,
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.isLoading,
    this.error,
    required this.isEmpty,
    required this.itemCount,
    required this.cardWidth,
    this.onSeeAll,
    required this.onRetry,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          icon: icon,
          onSeeAll: onSeeAll,
          accentColor: accentColor,
        ),
        if (isLoading)
          SkeletonRow(cardWidth: cardWidth)
        else if (error != null)
          ErrorRow(
            message: error!,
            accentColor: accentColor,
            onRetry: onRetry,
          )
        else if (isEmpty)
          Builder(
            builder: (context) => EmptyRow(
              message:
                  '${AppLocalizations.of(context)!.homeNo} $title ${AppLocalizations.of(context)!.homeAvailable}',
              accentColor: accentColor,
              icon: icon,
            ),
          )
        else
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 24, right: 8),
              itemCount: itemCount,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: cardWidth,
                  child: itemBuilder(context, index),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
