import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/empty_state.dart';
import 'package:flutter/material.dart';

class EmptyRow extends StatelessWidget {
  final String message;
  final Color accentColor;
  final IconData icon;
  final double iconSize;

  const EmptyRow({
    super.key,
    required this.message,
    required this.accentColor,
    required this.icon,
    this.iconSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: EmptyState(
        title: AppLocalizations.of(context)!.homeCarouselEmpty,
        message: message,
        icon: icon,
      ),
    );
  }
}
