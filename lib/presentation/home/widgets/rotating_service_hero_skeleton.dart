import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class RotatingServiceHeroSkeleton extends StatelessWidget {
  const RotatingServiceHeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor = theme.colorScheme.onSurface.withValues(alpha: 0.06);
    final highlightColor = theme.colorScheme.onSurface.withValues(alpha: 0.13);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: highlightColor,
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.white),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
              const Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: _HeroBones(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBones extends StatelessWidget {
  const _HeroBones();

  Widget _bone({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _bone(width: 180, height: 22),
        const SizedBox(height: 8),
        Row(
          children: [
            _bone(width: 60, height: 18),
            const SizedBox(width: 8),
            _bone(width: 72, height: 18),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: 120,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    );
  }
}
