import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/milk_summary_controller.dart';
import 'widgets/milk_date_range_selector_widget.dart';
import 'widgets/milk_matrix_metric_cards.dart';
import 'widgets/milk_matrix_table_widget.dart';

/// Embedded Tab View for "Milk Summary (Filtered)" inside MilkMainView
class MilkSummaryTabView extends StatelessWidget {
  const MilkSummaryTabView({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure controller is registered
    final controller = Get.put<MilkSummaryController>(MilkSummaryController());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Metric Cards (Collapsible to save vertical screen space)
        Obx(() {
          if (!controller.showKpiCards.value) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: MilkMatrixMetricCards(controller: controller),
          );
        }),

        // 2. Date Selection & Controls Bar
        MilkDateRangeSelectorWidget(controller: controller),
        const SizedBox(height: 18),

        // 3. Multi-Level 2-Tier Sticky Table
        SizedBox(
          height: 620,
          child: MilkMatrixTableWidget(controller: controller),
        ),
      ],
    );
  }
}
