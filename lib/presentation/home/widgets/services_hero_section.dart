import 'package:bourgo_arena_mobile/domain/entities/service.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_network_image.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/empty_row.dart';
import 'package:bourgo_arena_mobile/presentation/home/widgets/services_skeleton_row.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

class ServicesHeroSection extends StatelessWidget {
  final List<Service> services;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final void Function(Service service) onServiceTap;
  final String Function(String)? translate;

  const ServicesHeroSection({
    super.key,
    required this.services,
    required this.isLoading,
    this.error,
    required this.onRetry,
    required this.onServiceTap,
    this.translate,
  });

  String _tr(String? text) =>
      translate != null ? translate!(text ?? '') : (text ?? '');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading) {
      return const ServicesSkeletonRow();
    }
    if (error != null) {
      return SizedBox(
        height: 180,
        child: Center(
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Symbols.refresh, size: 16),
            label: Text(AppLocalizations.of(context)!.homeRetryButton),
          ),
        ),
      );
    }
    if (services.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: EmptyRow(
          message: AppLocalizations.of(context)!.homeServicesEmpty,
          accentColor: Colors.blueGrey,
          icon: Symbols.grid_view,
          iconSize: 32,
        ),
      );
    }

    return Container(
      height: 180,
      margin: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Symbols.grid_view,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.homeServicesTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => context.push('/services'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.homeSeeAllButton,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Symbols.chevron_right,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: services.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final service = services[index];
                final hasImage = service.imageUrl != null;
                return GestureDetector(
                  onTap: () => onServiceTap(service),
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: hasImage
                                  ? null
                                  : theme.colorScheme.primary.withValues(
                                      alpha: 0.08,
                                    ),
                            ),
                            child: hasImage
                                ? PremiumNetworkImage(
                                    imageUrl: service.imageUrl!,
                                    fit: BoxFit.cover,
                                  )
                                : Icon(
                                    Symbols.grid_view,
                                    size: 28,
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          child: Text(
                            _tr(service.name).toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
