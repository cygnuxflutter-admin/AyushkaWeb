import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_loader.dart';
import '../../../core/widgets/custom_shimmer.dart';
import '../../../data/models/shed_model.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/widgets/mobile_drawer.dart';
import '../shed_cows_controller.dart';

/// Screen 1 of Shed Cattle Module: Lists all Cattle Sheds fetched from GET /sheds.
/// Tapping any shed navigates to the list of cattle assigned to that shed.
class ShedCowsScreen extends GetView<ShedCowsController> {
  const ShedCowsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Get.offAllNamed(AppRoutes.dashboard);
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Shed Cattle',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Obx(
              () => Text(
                controller.currentGaushalaName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.normal,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Station switcher button
          IconButton(
            icon: const Icon(PhosphorIconsRegular.barn, size: 20),
            tooltip: 'Switch Gaushala',
            onPressed: () => MobileDrawer.showGaushalaPicker(context),
          ),
          // Refresh button
          Obx(() {
            final isBusy = controller.isLoadingSheds.value || controller.isRefreshing.value;
            return IconButton(
              icon: isBusy
                  ? const CustomInlineLoader(size: 18, strokeWidth: 2)
                  : const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh Sheds',
              onPressed: isBusy ? null : controller.refreshData,
            );
          }),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Telemetry / KPI Summary Header
              _buildSummaryHeader(context, isDark),
              const SizedBox(height: 16),

              // 2. Search Box
              _buildSearchBox(context, isDark),
              const SizedBox(height: 16),

              // 3. Shed Cards List
              _buildShedsList(context, isDark),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 1. KPI SUMMARY HEADER
  // -------------------------------------------------------------
  Widget _buildSummaryHeader(BuildContext context, bool isDark) {
    return Obx(() {
      final totalSheds = controller.sheds.length;
      final totalCattle = controller.allGaushalaCows
          .where((c) => !c.isDelete && !c.isDead && c.shed != null && c.shed!.id.isNotEmpty)
          .length;
      final unassigned = controller.unassignedCowsCount.value;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF132B1A), const Color(0xFF1A3B24)]
                : [const Color(0xFF1B432A), const Color(0xFF2C633E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B432A).withValues(alpha: isDark ? 0.35 : 0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        PhosphorIconsRegular.warehouse,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shed & Cattle Overview',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Tap any shed to inspect assigned cows',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    label: 'Active Sheds',
                    value: '$totalSheds',
                    icon: PhosphorIconsRegular.houseLine,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    label: 'In Sheds',
                    value: '$totalCattle',
                    icon: PhosphorIconsRegular.cow,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    label: 'Unassigned',
                    value: '$unassigned',
                    icon: PhosphorIconsRegular.warningCircle,
                    isWarning: unassigned > 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    bool isWarning = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isWarning
            ? const Color(0xFFEF4444).withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isWarning
              ? const Color(0xFFEF4444).withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 13,
                color: isWarning ? const Color(0xFFFCA5A5) : Colors.white70,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: isWarning ? const Color(0xFFFCA5A5) : Colors.white70,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 2. SEARCH BOX
  // -------------------------------------------------------------
  Widget _buildSearchBox(BuildContext context, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: TextField(
        onChanged: (val) => controller.searchShedQuery.value = val,
        decoration: InputDecoration(
          hintText: 'Search shed by name or number (e.g. Shed 1, SH-01)...',
          hintStyle: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
          ),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: Obx(() {
            if (controller.searchShedQuery.value.isEmpty) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.clear_rounded, size: 18),
              onPressed: () => controller.searchShedQuery.value = '',
            );
          }),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. SHEDS LIST
  // -------------------------------------------------------------
  Widget _buildShedsList(BuildContext context, bool isDark) {
    return Obx(() {
      if (controller.isLoadingSheds.value && controller.sheds.isEmpty) {
        return const CustomListShimmer(itemCount: 5);
      }

      final list = controller.filteredSheds;
      if (list.isEmpty) {
        final isSearching = controller.searchShedQuery.value.isNotEmpty;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(40.0),
            child: Column(
              children: [
                Icon(
                  PhosphorIconsRegular.warehouse,
                  size: 56,
                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                ),
                const SizedBox(height: 14),
                Text(
                  isSearching
                      ? 'No sheds match "${controller.searchShedQuery.value}"'
                      : 'No sheds found for this gaushala station.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
                if (isSearching) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    icon: const Icon(Icons.clear_rounded, size: 16),
                    label: const Text('Clear Search'),
                    onPressed: () => controller.searchShedQuery.value = '',
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        separatorBuilder: (_, index) => const SizedBox(height: 10),
        itemBuilder: (ctx, index) {
          final shed = list[index];
          return _buildShedCard(context, shed, isDark);
        },
      );
    });
  }

  Widget _buildShedCard(BuildContext context, ShedModel shed, bool isDark) {
    return Obx(() {
      final cowCount = controller.getCowCount(shed.id);
      final femaleCount = controller.getFemaleCount(shed.id);
      final maleCount = controller.getMaleCount(shed.id);

      return Material(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => controller.onSelectShed(shed),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: Row(
              children: [
                // Shed Icon Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      PhosphorIconsRegular.warehouse,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Shed Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shed.shedName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              shed.shedNumber,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Cattle Counts Strip
                      Row(
                        children: [
                          // Total cattle badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: cowCount > 0
                                  ? (isDark
                                      ? const Color(0xFF132B1A)
                                      : const Color(0xFFECFDF5))
                                  : (isDark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade100),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: cowCount > 0
                                    ? const Color(0xFF10B981).withValues(alpha: 0.4)
                                    : Colors.grey.shade400.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  PhosphorIconsRegular.cow,
                                  size: 13,
                                  color: cowCount > 0
                                      ? const Color(0xFF10B981)
                                      : Colors.grey.shade600,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$cowCount Cattle',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: cowCount > 0
                                        ? (isDark
                                            ? const Color(0xFF6EE7B7)
                                            : const Color(0xFF047857))
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (cowCount > 0) ...[
                            const SizedBox(width: 8),
                            Text(
                              '♀ $femaleCount  ♂ $maleCount',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Navigation Chevron
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
