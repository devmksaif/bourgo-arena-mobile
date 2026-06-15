import 'package:bourgo_arena_mobile/core/base/view_state.dart';
import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/premium_error_state.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/skeleton_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_symbols_icons/symbols.dart';

class BrowseTab<T> extends StatefulWidget {
  final ViewData<List<T>> viewData;
  final VoidCallback onRetry;
  final String searchHint;
  final String Function(T) searchText;
  final Widget Function(BuildContext, T) itemBuilder;
  final SkeletonCardType skeletonType;

  const BrowseTab({
    super.key,
    required this.viewData,
    required this.onRetry,
    required this.searchHint,
    required this.searchText,
    required this.itemBuilder,
    required this.skeletonType,
  });

  @override
  State<BrowseTab<T>> createState() => _BrowseTabState<T>();
}

class _BrowseTabState<T> extends State<BrowseTab<T>> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<T> _applySearch(List<T> items) {
    if (_searchQuery.isEmpty) return items;
    final q = _searchQuery.toLowerCase();
    return items.where((item) {
      return widget.searchText(item).toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.viewData;

    if (data.isLoading) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: List.generate(
          4,
          (_) => SkeletonCard(type: widget.skeletonType),
        ),
      );
    }

    if (data.isError) {
      return PremiumErrorState(
        title: AppLocalizations.of(context)!.browseErrorTitle,
        message: data.error ?? '',
        actionLabel: AppLocalizations.of(context)!.browseErrorRetry,
        onRetry: widget.onRetry,
      );
    }

    if (data.isEmpty_) {
      return RefreshIndicator(
        onRefresh: () async => widget.onRetry(),
        child: ListView(children: const []),
      );
    }

    final items = data.data ?? [];
    final filtered = _applySearch(items);

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async => widget.onRetry(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _buildSearchBar(context),
            ),
            SliverFillRemaining(child: _buildSearchEmpty(context)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => widget.onRetry(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildSearchBar(context)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: widget.itemBuilder(context, filtered[index]),
                    )
                    .animate(delay: (index * 50).ms)
                    .fade(duration: 400.ms)
                    .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad);
              }, childCount: filtered.length),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: widget.searchHint,
          prefixIcon: const Icon(Symbols.search, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Symbols.close, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.5,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchEmpty(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Symbols.search_off,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.commonNoResults,
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: AppConstants.displayFontFamily,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(context)!.commonNoResultsSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
