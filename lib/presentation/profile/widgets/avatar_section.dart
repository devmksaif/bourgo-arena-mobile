import 'dart:developer' as developer;

import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shimmer/shimmer.dart';

class AvatarSection extends StatefulWidget {
  final String? avatarUrl;
  final VoidCallback? onEditTap;
  final bool isUploading;

  const AvatarSection({
    super.key,
    this.avatarUrl,
    this.onEditTap,
    this.isUploading = false,
  });

  @override
  State<AvatarSection> createState() => _AvatarSectionState();
}

class _AvatarSectionState extends State<AvatarSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didUpdateWidget(covariant AvatarSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isUploading && !oldWidget.isUploading) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isUploading && oldWidget.isUploading) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarUrl = widget.avatarUrl;
    final isUploading = widget.isUploading;
    final onEditTap = widget.onEditTap;

    return Center(
      child: SizedBox(
        width: 132,
        height: 132,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 128,
              height: 128,
              child: _buildAvatarCore(theme, avatarUrl, isUploading),
            ),
            if (isUploading) _buildUploadOverlay(theme),
            _buildEditFAB(theme, isUploading, onEditTap),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarCore(ThemeData theme, String? avatarUrl, bool isUploading) {
    return Hero(
      tag: 'profile_avatar',
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: avatarUrl != null && avatarUrl.isNotEmpty
              ? _buildNetworkAvatar(theme, avatarUrl)
              : _buildPlaceholderAvatar(theme),
        ),
      ),
    );
  }

  Widget _buildNetworkAvatar(ThemeData theme, String url) {
    return ClipOval(
      key: const ValueKey('avatar_network'),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        width: 120,
        height: 120,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildShimmer(theme);
        },
        errorBuilder: (context, error, stackTrace) {
          developer.log('AvatarSection: failed to load $url', error: error, stackTrace: stackTrace);
          return Container(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: Icon(
              Symbols.person,
              size: 60,
              color: theme.colorScheme.primary,
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlaceholderAvatar(ThemeData theme) {
    return CircleAvatar(
      key: const ValueKey('avatar_placeholder'),
      radius: 60,
      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
      child: Icon(Symbols.person, size: 60, color: theme.colorScheme.primary),
    );
  }

  Widget _buildShimmer(ThemeData theme) {
    return Shimmer.fromColors(
      baseColor: theme.colorScheme.surfaceContainerHighest,
      highlightColor: theme.colorScheme.surfaceContainerHighest.withValues(
        alpha: 0.4,
      ),
      child: const CircleAvatar(radius: 60, backgroundColor: Colors.white),
    );
  }

  Widget _buildUploadOverlay(ThemeData theme) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final pulse = _pulseController.value;
        return IgnorePointer(
          child: Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.30 + 0.15 * pulse),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.editProfileUploadingLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 9,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEditFAB(ThemeData theme, bool isUploading, VoidCallback? onEditTap) {
    return Positioned(
      bottom: 0,
      right: 0,
      child: AnimatedScale(
            scale: isUploading ? 0.85 : 1.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: GestureDetector(
              onTap: isUploading ? null : onEditTap,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Symbols.edit,
                  size: 18,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
          )
          .animate(
            autoPlay: true,
            onInit: (controller) =>
                controller.repeat(reverse: true, period: 3000.ms),
          )
          .shimmer(duration: 800.ms, delay: 1500.ms),
    );
  }
}
