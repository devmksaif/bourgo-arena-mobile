import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_symbols_icons/symbols.dart';

class AvatarOptionsSheet extends StatelessWidget {
  final String? avatarUrl;
  final VoidCallback onCameraTap;
  final VoidCallback onGalleryTap;
  final VoidCallback onDeleteTap;

  const AvatarOptionsSheet({
    super.key,
    this.avatarUrl,
    required this.onCameraTap,
    required this.onGalleryTap,
    required this.onDeleteTap,
  });

  void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => this,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: appColors.bgElevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                AppLocalizations.of(context)!.editProfilePhotoTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 24),
              _buildOption(
                context,
                theme,
                Symbols.camera_alt,
                AppLocalizations.of(context)!.editProfileTakePhoto,
                100.ms,
                onCameraTap,
              ),
              const SizedBox(height: 4),
              _buildOption(
                context,
                theme,
                Symbols.photo_library,
                AppLocalizations.of(context)!.editProfileChoosePhoto,
                200.ms,
                onGalleryTap,
              ),
              if (avatarUrl != null) ...[
                const SizedBox(height: 4),
                _buildOption(
                  context,
                  theme,
                  Symbols.delete,
                  AppLocalizations.of(context)!.editProfileDeletePhoto,
                  300.ms,
                  onDeleteTap,
                  isDestructive: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(
    BuildContext context,
    ThemeData theme,
    IconData icon,
    String title,
    Duration delay,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    final color = isDestructive
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final bgColor = isDestructive
        ? theme.colorScheme.error.withValues(alpha: 0.1)
        : theme.colorScheme.primary.withValues(alpha: 0.1);

    return ListTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          title: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDestructive ? color : null,
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onTap: () {
            Navigator.pop(context);
            onTap();
          },
        )
        .animate(delay: delay)
        .fade(duration: 400.ms)
        .slideY(
          begin: 0.15,
          end: 0,
          duration: 400.ms,
          curve: Curves.easeOut,
        );
  }
}
