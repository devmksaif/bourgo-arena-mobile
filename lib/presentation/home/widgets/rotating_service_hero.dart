import 'dart:async';

import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/domain/entities/service.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_network_image.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/stat_badge.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

class RotatingServiceHero extends StatefulWidget {
  final List<Service> services;
  final void Function(Service service) onServiceTap;
  final String Function(String)? translate;

  const RotatingServiceHero({
    super.key,
    required this.services,
    required this.onServiceTap,
    this.translate,
  });

  @override
  State<RotatingServiceHero> createState() => _RotatingServiceHeroState();
}

class _RotatingServiceHeroState extends State<RotatingServiceHero> {
  int _rotationIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant RotatingServiceHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.services.length != widget.services.length) {
      _rotationIndex = 0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (widget.services.length <= 1) return;
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _advance(),
    );
  }

  void _advance() {
    if (!mounted) return;
    setState(() {
      _rotationIndex = (_rotationIndex + 1) % widget.services.length;
    });
  }

  Service get _currentService =>
      widget.services[_rotationIndex % widget.services.length];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = _currentService;
    final hasImage = service.imageUrl != null;
    final stats = [
      if (service.plansCount > 0)
        '${service.plansCount} ${AppLocalizations.of(context)!.homeServicePlans}',
      if (service.coursesCount > 0)
        '${service.coursesCount} ${AppLocalizations.of(context)!.homeServiceCourses}',
      if (service.eventsCount > 0)
        '${service.eventsCount} ${AppLocalizations.of(context)!.homeServiceEvents}',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: GestureDetector(
        onTap: () => widget.onServiceTap(service),
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: theme.colorScheme.surfaceContainerHighest,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 600),
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: SizedBox(
                  key: ValueKey(service.id),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasImage)
                        PremiumNetworkImage(
                          imageUrl: service.imageUrl!,
                          fit: BoxFit.cover,
                        )
                      else
                        Container(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.08,
                          ),
                          child: Icon(
                            Symbols.grid_view,
                            size: 64,
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.7),
                              ],
                              stops: const [0.4, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      (widget.translate?.call(service.name) ?? service.name).toUpperCase(),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFamily: AppConstants.displayFontFamily,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (stats.isNotEmpty)
                      Row(
                        children: stats.map((stat) {
                          final isLast = stats.last == stat;
                          return Padding(
                            padding: EdgeInsets.only(right: isLast ? 0 : 8),
                            child: StatBadge(label: stat),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 120,
                      height: 36,
                      child: ElevatedButton(
                        onPressed: () => widget.onServiceTap(service),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.homeExploreButton,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.services.length > 1)
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(widget.services.length, (i) {
                      final isActive = i == _rotationIndex;
                      return Container(
                        margin: const EdgeInsets.only(left: 5),
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isActive
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.4),
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
