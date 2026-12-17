import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_loader.dart';
import '../../../core/widgets/custom_shimmer.dart';
import '../../../data/models/cow_model.dart';
import '../../../data/models/shed_model.dart';
import '../shed_cows_controller.dart';

/// Screen 2 of Shed Cattle Module: Lists all Cows inside a tapped Shed.
/// Fetches cattle data using GET /cows API, supporting search, gender filtering, and details view.
class ShedCowListScreen extends GetView<ShedCowsController> {
  const ShedCowListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final shed = controller.selectedShed.value;
      final shedName = shed?.shedName ?? 'Shed Cattle';
      final shedNumber = shed?.shedNumber ?? '';

      return Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back to Sheds',
            onPressed: () => Get.back(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                shedName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              Row(
                children: [
                  if (shedNumber.isNotEmpty) ...[
                    Text(
                      shedNumber,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const Text(' • ', style: TextStyle(fontSize: 11)),
                  ],
                  Text(
                    '${controller.selectedShedTotalCount} Cattle',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Obx(() {
              final isBusy = controller.isLoadingCows.value;
              return IconButton(
                icon: isBusy
                    ? const CustomInlineLoader(size: 18, strokeWidth: 2)
                    : const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh Cattle in this Shed',
                onPressed: isBusy ? null : controller.fetchCowsForSelectedShed,
              );
            }),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: controller.fetchCowsForSelectedShed,
          child: Column(
            children: [
              // Sticky Filter & Search Header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      width: 0.8,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // Search box
                    _buildCowSearchBox(context, isDark),
                    const SizedBox(height: 10),

                    // Gender filter tabs
                    _buildGenderFilterTabs(context, isDark),
                  ],
                ),
              ),

              // Cow List body
              Expanded(
                child: _buildCowList(context, isDark, shed),
              ),
            ],
          ),
        ),
      );
    });
  }

  // -------------------------------------------------------------
  // COW SEARCH BOX
  // -------------------------------------------------------------
  Widget _buildCowSearchBox(BuildContext context, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: TextField(
        onChanged: (val) => controller.searchCowQuery.value = val,
        decoration: InputDecoration(
          hintText: 'Search by Tag ID, Calf Name, or Breed...',
          hintStyle: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
          ),
          prefixIcon: const Icon(Icons.search_rounded, size: 19),
          suffixIcon: Obx(() {
            if (controller.searchCowQuery.value.isEmpty) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.clear_rounded, size: 16),
              onPressed: () => controller.searchCowQuery.value = '',
            );
          }),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // GENDER FILTER TABS
  // -------------------------------------------------------------
  Widget _buildGenderFilterTabs(BuildContext context, bool isDark) {
    return Obx(() {
      final selected = controller.selectedGenderFilter.value;
      final total = controller.selectedShedTotalCount;
      final female = controller.selectedShedFemaleCount;
      final male = controller.selectedShedMaleCount;

      return Row(
        children: [
          _buildFilterChip(
            label: 'All ($total)',
            isSelected: selected == 'all',
            onTap: () => controller.selectedGenderFilter.value = 'all',
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: '♀ Cows ($female)',
            isSelected: selected == 'female',
            onTap: () => controller.selectedGenderFilter.value = 'female',
            isDark: isDark,
            activeColor: const Color(0xFF10B981),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: '♂ Bulls ($male)',
            isSelected: selected == 'male',
            onTap: () => controller.selectedGenderFilter.value = 'male',
            isDark: isDark,
            activeColor: const Color(0xFF3B82F6),
          ),
        ],
      );
    });
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    Color activeColor = AppColors.primary,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: isDark ? 0.3 : 0.15)
              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? activeColor
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? (isDark ? Colors.white : activeColor)
                : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // COW LIST
  // -------------------------------------------------------------
  Widget _buildCowList(BuildContext context, bool isDark, ShedModel? shed) {
    return Obx(() {
      if (controller.isLoadingCows.value && controller.selectedShedCows.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(16.0),
          child: CustomListShimmer(itemCount: 6),
        );
      }

      final list = controller.filteredSelectedShedCows;
      if (list.isEmpty) {
        final isSearching = controller.searchCowQuery.value.isNotEmpty;
        final isFiltered = controller.selectedGenderFilter.value != 'all';

        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsRegular.cow,
                  size: 56,
                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                ),
                const SizedBox(height: 14),
                Text(
                  isSearching || isFiltered
                      ? 'No cattle match the current filters'
                      : 'No cattle currently assigned to ${shed?.shedName ?? "this shed"}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isSearching || isFiltered
                      ? 'Try adjusting your search query or gender tab'
                      : 'You can assign or transfer cattle into this shed from Herd Management.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
                if (isSearching || isFiltered) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    icon: const Icon(Icons.clear_rounded, size: 16),
                    label: const Text('Reset Filters'),
                    onPressed: () {
                      controller.searchCowQuery.value = '';
                      controller.selectedGenderFilter.value = 'all';
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, index) => const SizedBox(height: 10),
        itemBuilder: (ctx, index) {
          final cow = list[index];
          return _buildCowCard(context, cow, isDark);
        },
      );
    });
  }

  Widget _buildCowCard(BuildContext context, CowModel cow, bool isDark) {
    final bool isFemale = cow.isFemale;
    final String calfName = (cow.calfName != null && cow.calfName!.trim().isNotEmpty)
        ? cow.calfName!.trim()
        : '';
    final String breedName = cow.breed?.breedName ?? 'Indeterminate';
    final String typeName = cow.cowType?.typeName ?? '';

    return Material(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => controller.openCowDetails(cow),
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
              // Avatar / Gender Badge
              _buildCowAvatar(cow, isFemale, isDark),
              const SizedBox(width: 14),

              // Details Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ear Tag Number & Gender Pill
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            cow.tagId,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Gender badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: isFemale
                                ? const Color(0xFF10B981).withValues(alpha: 0.12)
                                : const Color(0xFF3B82F6).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isFemale ? Icons.female_rounded : Icons.male_rounded,
                                size: 12,
                                color: isFemale ? const Color(0xFF10B981) : const Color(0xFF3B82F6),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                isFemale ? 'Cow' : 'Bull',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isFemale ? const Color(0xFF10B981) : const Color(0xFF3B82F6),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Status chip
                        _buildStatusBadge(cow, isDark),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Calf Name if exists
                    if (calfName.isNotEmpty) ...[
                      Text(
                        calfName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],

                    // Breed & Type info
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.cow,
                          size: 13,
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            typeName.isNotEmpty ? '$breedName • $typeName' : breedName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),
              // Chevron Right
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCowAvatar(CowModel cow, bool isFemale, bool isDark) {
    final avatar = cow.avatarUrl?.trim();
    if (avatar != null && avatar.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          avatar,
          width: 46,
          height: 46,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildDefaultAvatar(isFemale, isDark),
        ),
      );
    }
    return _buildDefaultAvatar(isFemale, isDark);
  }

  Widget _buildDefaultAvatar(bool isFemale, bool isDark) {
    final baseColor = isFemale ? const Color(0xFF10B981) : const Color(0xFF3B82F6);
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: baseColor.withValues(alpha: 0.3),
        ),
      ),
      child: Center(
        child: Icon(
          PhosphorIconsRegular.cow,
          color: baseColor,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(CowModel cow, bool isDark) {
    final status = cow.statusDisplay;
    Color color = const Color(0xFF10B981);
    if (!cow.isActive) color = const Color(0xFFF59E0B);
    if (cow.isDead) color = const Color(0xFF6B7280);
    if (cow.isDelete) color = const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
