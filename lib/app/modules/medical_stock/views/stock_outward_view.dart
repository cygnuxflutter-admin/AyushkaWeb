import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/utils/responsive_layout.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../data/models/cow_model.dart';
import '../../../data/models/medical_item_model.dart';
import '../../../data/models/shed_model.dart';
import '../dialogs/outward_success_dialog.dart';
import '../medical_stock_controller.dart';
import '../widgets/medical_stock_animations.dart';

/// Screen D: Stock Outward / Dispensing (Auto FEFO Smart Engine)
/// Automatically deducts stock from earliest-expiring batches (First-Expired First-Out),
/// with real-time visual simulation, patient cow & shed association, doctor prescriptions,
/// and automated batch breakdown.
class StockOutwardView extends StatelessWidget {
  const StockOutwardView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MedicalStockController>();
    final dateFormat = DateFormat('dd MMM yyyy');
    final isMobile = ResponsiveLayout.isMobile(context);

    // Ensure Auto FEFO mode is strictly active
    if (controller.outwardBatchMode.value != OutwardBatchMode.fefo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.setOutwardMode(OutwardBatchMode.fefo);
      });
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 24,
        isMobile ? 12 : 20,
        isMobile ? 12 : 24,
        isMobile ? 48 : 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // -----------------------------------------------------------
              // TOP HEADER (Desktop / Tablet only)
              // -----------------------------------------------------------
              if (!isMobile) ...[
                _buildHeader(context, controller),
                const SizedBox(height: 18),
              ],

              // -----------------------------------------------------------
              // MAIN WORKSPACE: FORM + FEFO BATCH ALLOCATION
              // -----------------------------------------------------------
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 880;

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left: Dispense Form
                        Expanded(
                          flex: 6,
                          child: _buildDesktopDispenseForm(context, controller, dateFormat),
                        ),
                        const SizedBox(width: 20),

                        // Right: Real-time FEFO Batch Preview
                        Expanded(
                          flex: 5,
                          child: _buildDesktopBatchPanel(context, controller, dateFormat),
                        ),
                      ],
                    );
                  } else {
                    // Mobile: Seamless top-to-bottom single flow
                    return _buildMobileDispenseView(context, controller, dateFormat);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, MedicalStockController controller) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 650;

        final titleRow = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(PhosphorIconsRegular.arrowUpRight, color: AppColors.primary, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Stock Outward & Dispensing (Auto FEFO)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                  Text(
                    'Real-time automated First-Expired First-Out deduction for treatments and herd care in ${controller.activeGaushalaName}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                  ),
                ],
              ),
            ),
          ],
        );

        final resetBtn = CustomButton(
          text: 'Reset Form',
          icon: PhosphorIconsRegular.arrowCounterClockwise,
          variant: ButtonVariant.outlined,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          onPressed: controller.clearOutwardForm,
        );

        return Container(
          padding: EdgeInsets.all(isMobile ? 14 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    titleRow,
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerRight, child: resetBtn),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: titleRow),
                    const SizedBox(width: 14),
                    resetBtn,
                  ],
                ),
        );
      },
    );
  }

  // =========================================================================
  // 1. MOBILE UNIFIED DISPENSE VIEW
  // Sequential flow: Medicine -> Qty / Reason (Auto FEFO) -> Meta -> Submit
  // =========================================================================
  Widget _buildMobileDispenseView(
    BuildContext context,
    MedicalStockController controller,
    DateFormat dateFormat,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          const Row(
            children: [
              Icon(PhosphorIconsRegular.prescription, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dispensing Parameters',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 1. Medicine Autocomplete
          Obx(() {
            final medicineList = controller.items.toList();
            final selectedMed = controller.outwardSelectedItem.value;

            return CustomDropdownSearch<MedicalItemModel>(
              label: 'Select Medicine SKU to Dispense *',
              hint: 'Search and choose medicine...',
              isRequired: true,
              searchable: true,
              prefixIcon: PhosphorIconsRegular.pill,
              searchHint: 'Type medicine name or code...',
              items: medicineList,
              selectedItem: selectedMed,
              itemAsString: (item) => '${item.itemName} (${item.categoryEnum.label} - ${item.unit})',
              onChanged: controller.onOutwardItemChanged,
            );
          }),
          const SizedBox(height: 16),

          // 2. Quantity & Auto FEFO Deduction (Default Auto FEFO)
          Obx(() {
            final item = controller.outwardSelectedItem.value;
            if (item == null) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Row(
                  children: [
                    Icon(PhosphorIconsRegular.info, size: 20, color: AppColors.textSecondaryLight),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Select a medicine above to configure auto FEFO dispensing.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                      ),
                    ),
                  ],
                ),
              );
            }

            final availStock = controller.outwardItemAvailableStock;
            final activeBatches = item.fefoBatches.isNotEmpty
                ? item.fefoBatches
                : controller
                    .getBatchesForItem(item.id)
                    .where((b) => b.availableQuantity > 0 && !b.isExpired)
                    .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Available Stock Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: availStock > 0 ? const Color(0xFFF1F8F1) : const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: availStock > 0 ? const Color(0xFF81C784) : const Color(0xFFEF5350),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        availStock > 0 ? PhosphorIconsRegular.checkCircle : PhosphorIconsRegular.warningCircle,
                        size: 18,
                        color: availStock > 0 ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          availStock > 0
                              ? '${availStock.toStringAsFixed(0)} ${item.unit} available across ${activeBatches.length} batch(es)'
                              : 'No safe stock available for this medicine',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: availStock > 0 ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (activeBatches.isEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFFB74D)),
                    ),
                    child: const Text(
                      'No active, non-expired batches found with stock for this medicine. Please record stock inward first.',
                      style: TextStyle(fontSize: 12, color: Color(0xFFE65100), fontWeight: FontWeight.w500),
                    ),
                  ),
                ] else ...[
                  _buildFefoModeBody(controller, item, dateFormat, isMobile: true),
                ],
              ],
            );
          }),
          const SizedBox(height: 16),

          // 3. Clinical & Shed Metadata Section
          _buildMetaFields(controller, isMobile: true),
          const SizedBox(height: 24),

          // 4. Submit Button
          _buildSubmitButton(context, controller),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. DESKTOP DISPENSE FORM (Left Column)
  // =========================================================================
  Widget _buildDesktopDispenseForm(
    BuildContext context,
    MedicalStockController controller,
    DateFormat dateFormat,
  ) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(PhosphorIconsRegular.prescription, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dispensing Parameters',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 1. Medicine Autocomplete
          Obx(() {
            final medicineList = controller.items.toList();
            final selectedMed = controller.outwardSelectedItem.value;

            return CustomDropdownSearch<MedicalItemModel>(
              label: 'Select Medicine SKU to Dispense *',
              hint: 'Search and choose medicine...',
              isRequired: true,
              searchable: true,
              prefixIcon: PhosphorIconsRegular.pill,
              searchHint: 'Type medicine name or code...',
              items: medicineList,
              selectedItem: selectedMed,
              itemAsString: (item) => '${item.itemName} (${item.categoryEnum.label} - ${item.unit})',
              onChanged: controller.onOutwardItemChanged,
            );
          }),
          const SizedBox(height: 16),

          // 2. Quantity & Auto FEFO Inputs
          Obx(() {
            final item = controller.outwardSelectedItem.value;
            if (item == null) {
              return const SizedBox.shrink();
            }

            final activeBatches = item.fefoBatches.isNotEmpty
                ? item.fefoBatches
                : controller
                    .getBatchesForItem(item.id)
                    .where((b) => b.availableQuantity > 0 && !b.isExpired)
                    .toList();

            if (activeBatches.isEmpty) {
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFB74D)),
                ),
                child: const Row(
                  children: [
                    Icon(PhosphorIconsRegular.warning, size: 18, color: Color(0xFFE65100)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No active, non-expired batches found with stock for this medicine. Please record stock inward first.',
                        style: TextStyle(fontSize: 12, color: Color(0xFFE65100), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFefoModeBody(controller, item, dateFormat, isMobile: false),
                const SizedBox(height: 16),
              ],
            );
          }),

          // 3. Clinical & Shed Metadata
          _buildMetaFields(controller, isMobile: false),
          const SizedBox(height: 24),

          // 4. Submit Button
          _buildSubmitButton(context, controller),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. DESKTOP BATCH PANEL (Right Column)
  // Real-time Visual Waterfall & Batch Breakdown Verification
  // =========================================================================
  Widget _buildDesktopBatchPanel(
    BuildContext context,
    MedicalStockController controller,
    DateFormat dateFormat,
  ) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Obx(() {
        final item = controller.outwardSelectedItem.value;
        final availStock = controller.outwardItemAvailableStock;

        if (item == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(PhosphorIconsRegular.hourglassMedium, size: 48, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  const Text(
                    'Real-time Batch Deduction',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimaryLight),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Select a medicine on the left to preview automated FEFO batch deduction.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.hourglassMedium,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'FEFO Deduction Simulation',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${availStock.toStringAsFixed(0)} ${item.unit} Safe Stock',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _buildFefoWaterfallPreview(controller, item, dateFormat),
          ],
        );
      }),
    );
  }

  // =========================================================================
  // HELPER WIDGETS
  // =========================================================================

  /// Auto FEFO Mode Body (Direct Quantity & Reason inputs)
  Widget _buildFefoModeBody(
    MedicalStockController controller,
    MedicalItemModel item,
    DateFormat dateFormat, {
    required bool isMobile,
  }) {
    final availStock = controller.outwardItemAvailableStock;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F8F1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF81C784).withValues(alpha: 0.5)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.lightning, size: 14, color: Color(0xFF2E7D32)),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Auto FEFO: Earliest expiring batch(es) will be deducted first automatically.',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Quantity & Reason Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomTextField(
                label: 'Quantity to Dispense *',
                hint: 'Max ${availStock.toStringAsFixed(0)} ${item.unit}',
                controller: controller.outwardQuantityController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                prefixIcon: const Icon(PhosphorIconsRegular.numberSquareOne, size: 18),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildReasonDropdown(controller),
            ),
          ],
        ),

        // Inline FEFO Preview on mobile
        if (isMobile) ...[
          const SizedBox(height: 14),
          _buildFefoWaterfallPreview(controller, item, dateFormat),
        ],
      ],
    );
  }

  /// FEFO Waterfall Simulation Preview
  Widget _buildFefoWaterfallPreview(
    MedicalStockController controller,
    MedicalItemModel item,
    DateFormat dateFormat,
  ) {
    final previews = controller.outwardFefoPreviews;
    final reqQty = controller.outwardRequestedQuantity.value;
    final hasExcess = controller.outwardHasExcessStockError.value;
    final availStock = controller.outwardItemAvailableStock;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasExcess) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFEF5350)),
            ),
            child: Row(
              children: [
                PulsingBadge(
                  child: const Icon(PhosphorIconsRegular.warningCircle, color: Color(0xFFC62828), size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Requested $reqQty ${item.unit} exceeds safe available stock (${availStock.toStringAsFixed(0)} ${item.unit}) by ${(reqQty - availStock).toStringAsFixed(0)} units!',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFC62828)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (previews.isEmpty) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Center(
              child: Text(
                'Enter a positive quantity above to preview batch breakdown.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight),
              ),
            ),
          ),
        ] else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: previews.length,
            separatorBuilder: (ctx, i) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) {
              final p = previews[i];
              final isConsumed = p.deductedQuantity > 0;
              final isFully = p.isFullyConsumed;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isConsumed
                      ? (isFully ? const Color(0xFFFBF4EB) : const Color(0xFFF9FBF7))
                      : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isConsumed
                        ? (isFully ? const Color(0xFFE98324) : AppColors.primary)
                        : AppColors.borderLight,
                    width: isConsumed ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isConsumed ? AppColors.primary : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Priority #${i + 1}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isConsumed ? Colors.white : Colors.grey.shade700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Batch: ${p.batch.batchNumber}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        if (p.batch.isExpiringSoon)
                          PulsingBadge(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Exp: ${dateFormat.format(p.batch.expiryDate)} (${p.batch.daysRemainingLabel})',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE65100),
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Exp: ${dateFormat.format(p.batch.expiryDate)} (${p.batch.daysRemainingLabel})',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2E7D32),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Available: ${p.batch.availableQuantity.toStringAsFixed(0)} ${item.unit}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                        ),
                        if (isConsumed)
                          Text(
                            '- ${p.deductedQuantity.toStringAsFixed(0)} ${item.unit} (${isFully ? '100% Depleted' : 'Remaining: ${p.remainingQuantity.toStringAsFixed(0)}'})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isFully ? const Color(0xFFD97706) : AppColors.primary,
                            ),
                          )
                        else
                          const Text(
                            'Untouched (Sufficient stock in earlier batches)',
                            style: TextStyle(fontSize: 11, color: AppColors.textMutedLight),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  /// Metadata Fields (Reason, Shed, Cow, Doctor, Diagnosis, Notes)
  Widget _buildMetaFields(MedicalStockController controller, {required bool isMobile}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shed & Cow Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Shed
            Expanded(
              child: Obx(() {
                final shedsList = controller.sheds.toList();
                final selectedShed = controller.outwardSelectedShed.value;

                return CustomDropdownSearch<ShedModel>(
                  label: 'Target Shed (Optional)',
                  hint: 'Select shed...',
                  searchable: false,
                  prefixIcon: PhosphorIconsRegular.warehouse,
                  items: shedsList,
                  selectedItem: selectedShed,
                  itemAsString: (s) => s.shedNumber.isNotEmpty ? 'Shed ${s.shedNumber}' : s.shedName,
                  onChanged: (s) => controller.outwardSelectedShed.value = s,
                );
              }),
            ),
            const SizedBox(width: 14),

            // Patient Cow
            Expanded(
              child: Obx(() {
                final cowsList = controller.cows.toList();
                final selectedCow = controller.outwardSelectedCow.value;

                return CustomDropdownSearch<CowModel>(
                  label: 'Patient Cow (Optional)',
                  hint: 'Select cow...',
                  searchable: true,
                  prefixIcon: PhosphorIconsRegular.cow,
                  searchHint: 'Search tag number...',
                  items: cowsList,
                  selectedItem: selectedCow,
                  itemAsString: (c) =>
                      c.calfName?.isNotEmpty == true ? '${c.tagId} (${c.calfName})' : c.tagId,
                  onChanged: (c) => controller.outwardSelectedCow.value = c,
                );
              }),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Doctor & Prescribed For Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomTextField(
                label: 'Veterinary Doctor / Prescribed By',
                hint: 'e.g. Dr. Ramesh Sharma',
                controller: controller.outwardDoctorController,
                prefixIcon: const Icon(PhosphorIconsRegular.userGear, size: 18),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: CustomTextField(
                label: 'Diagnosis / Prescribed For',
                hint: 'e.g. Joint inflammation, Mastitis',
                controller: controller.outwardPrescribedForController,
                prefixIcon: const Icon(PhosphorIconsRegular.stethoscope, size: 18),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Notes
        CustomTextField(
          label: 'Administration Instructions / Notes',
          hint: 'e.g. 10ml administered intramuscularly twice daily.',
          controller: controller.outwardNotesController,
          maxLines: 2,
        ),
      ],
    );
  }

  /// Reason Dropdown Widget
  Widget _buildReasonDropdown(MedicalStockController controller) {
    return Obx(
      () => CustomDropdownSearch<MedicalTransactionReason>(
        label: 'Reason / Purpose *',
        hint: 'Select reason...',
        isRequired: true,
        searchable: false,
        prefixIcon: PhosphorIconsRegular.tag,
        items: MedicalTransactionReason.outwardReasons,
        selectedItem: controller.outwardReason.value,
        itemAsString: (rsn) => rsn.label,
        onChanged: (val) {
          if (val != null) controller.outwardReason.value = val;
        },
      ),
    );
  }

  /// Submit Button (At the very bottom of the entire flow)
  Widget _buildSubmitButton(BuildContext context, MedicalStockController controller) {
    return Obx(() {
      final isExcess = controller.outwardHasExcessStockError.value;
      final isBusy = controller.isSubmitting.value;
      final item = controller.outwardSelectedItem.value;
      final totalReq = controller.outwardRequestedQuantity.value;
      final hasZero = totalReq <= 0;

      String buttonText = 'Authorize & Dispense Stock (Auto FEFO)';
      if (isExcess) {
        buttonText = 'Insufficient Stock to Dispense';
      } else if (hasZero) {
        buttonText = 'Enter Quantity to Dispense';
      } else {
        buttonText =
            'Authorize & Dispense (${totalReq.toStringAsFixed(0)} ${item?.unit ?? ''} - Auto FEFO)';
      }

      final isDisabled = isExcess || hasZero || item == null;

      return CustomButton(
        text: buttonText,
        icon: PhosphorIconsRegular.checkCircle,
        height: 46,
        variant: isDisabled ? ButtonVariant.outlined : ButtonVariant.primary,
        isLoading: isBusy,
        onPressed: isDisabled
            ? null
            : () async {
                final res = await controller.submitStockOutward();
                if (res != null && context.mounted) {
                  OutwardSuccessDialog.show(context, response: res);
                }
              },
      );
    });
  }
}
