import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:ayushka/app/core/values/app_colors.dart';
import '../../controllers/milk_summary_controller.dart';

/// KPI metric cards displaying key summary insights for the filtered date range,
/// including Today vs Yesterday Before/After Milk Variance.
class MilkMatrixMetricCards extends StatelessWidget {
  final MilkSummaryController controller;

  const MilkMatrixMetricCards({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final totalMilk = controller.totalProductionLiters;
      final cowCount = controller.activeCowCount;
      final dailyAvg = controller.dailyAverageProduction;
      final hasVar = controller.hasVarianceComparison;
      final varDiff = controller.dayOverDayVariance;
      final varStr = controller.dayOverDayVarianceFormatted;
      final peakDay = controller.peakProductionDay;

      return LayoutBuilder(
        builder: (context, constraints) {
          final double cardWidth;
          if (constraints.maxWidth < 460) {
            cardWidth = constraints.maxWidth;
          } else if (constraints.maxWidth < 700) {
            cardWidth = (constraints.maxWidth - 12) / 2;
          } else {
            cardWidth = (constraints.maxWidth - 36) / 4;
          }

          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              // Card 1: Total Yield
              _buildMetricCard(
                width: cardWidth,
                title: 'Total Production',
                value: '${totalMilk.toStringAsFixed(1)} L',
                subtitle: controller.dateRangeDisplay,
                icon: PhosphorIconsRegular.drop,
                iconColor: const Color(0xFF2E6930),
                bgColor: isDark ? const Color(0xFF1B2E1A) : const Color(0xFFF1F7EE),
                isDark: isDark,
              ),

              // Card 2: Cattle Monitored
              _buildMetricCard(
                width: cardWidth,
                title: 'Cattle Monitored',
                value: '$cowCount Cows',
                subtitle: 'Active in matrix',
                icon: PhosphorIconsRegular.cow,
                iconColor: AppColors.primary,
                bgColor: isDark ? const Color(0xFF1D2A1C) : const Color(0xFFF4F7F2),
                isDark: isDark,
              ),

              // Card 3: Daily Average
              _buildMetricCard(
                width: cardWidth,
                title: 'Daily Average',
                value: '${dailyAvg.toStringAsFixed(1)} L/day',
                subtitle: 'Across all shifts',
                icon: PhosphorIconsRegular.chartLineUp,
                iconColor: const Color(0xFFE98324),
                bgColor: isDark ? const Color(0xFF2E2416) : const Color(0xFFFDF6EE),
                isDark: isDark,
              ),

              // Card 4: Day-Over-Day Variance (Today vs Yesterday / Before vs After)
              if (hasVar)
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Today vs Yesterday',
                  value: varStr,
                  subtitle: '${controller.latestDateDisplay}: ${controller.todayTotalYield.toStringAsFixed(1)}L | ${controller.previousDateDisplay}: ${controller.yesterdayTotalYield.toStringAsFixed(1)}L',
                  icon: varDiff >= 0 ? PhosphorIconsRegular.trendUp : PhosphorIconsRegular.trendDown,
                  iconColor: varDiff >= 0 ? const Color(0xFF2E6930) : const Color(0xFFD32F2F),
                  bgColor: isDark
                      ? (varDiff >= 0 ? const Color(0xFF1B2E1A) : const Color(0xFF331E1E))
                      : (varDiff >= 0 ? const Color(0xFFF1F7EE) : const Color(0xFFFDF0EF)),
                  isDark: isDark,
                )
              else
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Peak Production',
                  value: peakDay,
                  subtitle: 'Highest single day',
                  icon: PhosphorIconsRegular.trophy,
                  iconColor: const Color(0xFF2563EB),
                  bgColor: isDark ? const Color(0xFF1A263D) : const Color(0xFFEEF4FF),
                  isDark: isDark,
                ),
            ],
          );
        },
      );
    });
  }

  Widget _buildMetricCard({
    required double width,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required bool isDark,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
