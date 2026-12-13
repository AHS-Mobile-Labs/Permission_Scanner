import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/screens/app_detail_screen.dart';
import 'package:permission_scanner/services/app_providers.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:permission_scanner/widgets/app_card.dart';
import 'package:permission_scanner/widgets/filter_sort_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(searchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    await ref.read(installedAppsProvider.notifier).forceRefresh();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).state = '';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final filteredAppsAsync = ref.watch(filteredAppsProvider);
    final totalAppsCount = ref.watch(installedAppsProvider).valueOrNull?.length;
    final currentQuery = ref.watch(searchQueryProvider);
    final activeRiskFilter = ref.watch(riskFilterProvider);
    final activeQuickFilter = ref.watch(quickFilterProvider);

    // Keep controller in sync if query changed externally without resetting cursor
    if (_searchController.text != currentQuery) {
      _searchController.value = TextEditingValue(
        text: currentQuery,
        selection: TextSelection.collapsed(offset: currentQuery.length),
      );
    }

    return Column(
      children: [
        // Sticky search + filters
        Container(
          color: colors.background,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SearchBar(
                  controller: _searchController,
                  onChanged: (value) {
                    ref.read(searchQueryProvider.notifier).state = value;
                  },
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.search_rounded,
                      color: colors.textLight,
                      size: 20,
                    ),
                  ),
                  trailing: [
                    if (currentQuery.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: _clearSearch,
                        tooltip: 'Clear search',
                      ),
                  ],
                  hintText: 'Search by app or package name...',
                ),
              ),
              const FilterSortBar(),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _quickChip(
                      colors,
                      label: 'Watchlist',
                      icon: Icons.bookmark_outline_rounded,
                      filter: AppQuickFilter.watchlist,
                      activeFilter: activeQuickFilter,
                    ),
                    const SizedBox(width: 8),
                    _quickChip(
                      colors,
                      label: 'Has Trackers',
                      icon: Icons.radar_rounded,
                      filter: AppQuickFilter.hasTrackers,
                      activeFilter: activeQuickFilter,
                    ),
                    const SizedBox(width: 8),
                    _quickChip(
                      colors,
                      label: 'High / Critical',
                      icon: Icons.warning_amber_rounded,
                      filter: AppQuickFilter.highRisk,
                      activeFilter: activeQuickFilter,
                    ),
                    const SizedBox(width: 8),
                    _quickChip(
                      colors,
                      label: 'Cam / Mic / Loc',
                      icon: Icons.sensors_rounded,
                      filter: AppQuickFilter.sensitiveMedia,
                      activeFilter: activeQuickFilter,
                    ),
                  ],
                ),
              ),
              if (activeRiskFilter != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      InputChip(
                        label: Text('Risk: ${activeRiskFilter.label}'),
                        onDeleted: () {
                          ref.read(riskFilterProvider.notifier).state = null;
                        },
                        deleteIcon: const Icon(Icons.close_rounded, size: 16),
                        backgroundColor: colors.primaryContainer,
                        labelStyle: TextStyle(
                          color: colors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                ),
              if (filteredAppsAsync.hasValue)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      totalAppsCount != null
                          ? 'Showing ${filteredAppsAsync.value!.length} of $totalAppsCount apps'
                          : '${filteredAppsAsync.value!.length} apps',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.textLight,
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _handleRefresh,
            color: colors.primary,
            child: filteredAppsAsync.when(
              skipLoadingOnReload: true,
              data: (apps) {
                if (apps.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.4,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 54,
                                color: colors.textLight,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No matching applications found',
                                style: TextStyle(
                                  color: colors.textDark,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Try adjusting your search query or category filters.',
                                style: TextStyle(
                                  color: colors.textLight,
                                  fontSize: 12,
                                ),
                              ),
                              if (currentQuery.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                FilledButton.tonalIcon(
                                  onPressed: _clearSearch,
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Reset Search'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  itemCount: apps.length,
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    return RepaintBoundary(
                      child: AppCard(
                        app: app,
                        onTap: () {
                          ref.read(selectedAppProvider.notifier).state = app;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AppDetailScreen(app: app),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
              loading: () => const _HomeScreenSkeleton(),
              error: (error, stack) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.45,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: colors.riskDangerous,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Failed to load installed apps',
                              style: TextStyle(
                                color: colors.textDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$error',
                              style: TextStyle(
                                color: colors.textLight,
                                fontSize: 12,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _handleRefresh,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry Scan'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickChip(
    AppPalette colors, {
    required String label,
    required IconData icon,
    required AppQuickFilter filter,
    required AppQuickFilter? activeFilter,
  }) {
    final selected = activeFilter == filter;
    return FilterChip(
      selected: selected,
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 15,
        color: selected ? colors.primary : colors.textLight,
      ),
      label: Text(label),
      selectedColor: colors.primaryContainer,
      backgroundColor: colors.surfaceVariant,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? colors.primary : colors.textMedium,
      ),
      side: BorderSide(
        color: selected
            ? colors.primary.withValues(alpha: 0.3)
            : colors.divider,
      ),
      onSelected: (_) {
        ref.read(quickFilterProvider.notifier).state = selected ? null : filter;
      },
    );
  }
}

class _HomeScreenSkeleton extends StatefulWidget {
  const _HomeScreenSkeleton();

  @override
  State<_HomeScreenSkeleton> createState() => _HomeScreenSkeletonState();
}

class _HomeScreenSkeletonState extends State<_HomeScreenSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bone(double width, double height, Color color) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color.withValues(
            alpha: 0.4 + _controller.value * 0.3,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: 8,
      itemBuilder: (_, _) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _bone(double.infinity, 76, colors.divider),
      ),
    );
  }
}
