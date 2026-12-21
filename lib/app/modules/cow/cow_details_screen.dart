import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/utils/responsive_layout.dart';
import '../../core/values/app_colors.dart';
import '../../core/values/app_constants.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_loader.dart';
import '../../core/widgets/global_gaushala_selector.dart';
import '../../core/widgets/header_user_profile_badge.dart';
import '../../data/models/cow_model.dart';
import '../../routes/app_routes.dart';
import '../cow_reproduction_report/widgets/reproduction_cow_detail_dialog.dart';
import '../dashboard/widgets/mobile_drawer.dart';
import '../dashboard/widgets/web_sidebar.dart';
import '../notification/widgets/notification_bell_widget.dart';
import 'cow_details_controller.dart';

/// Full-screen responsive Cattle Details screen.
/// Designed for edge-to-edge mobile screens, tablet, and desktop views.
class CowDetailsScreen extends GetView<CowDetailsController> {
  const CowDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobileBuilder: (ctx) => _buildMobileScaffold(ctx),
      tabletBuilder: (ctx) => _buildTabletScaffold(ctx),
      desktopBuilder: (ctx) => _buildDesktopScaffold(ctx),
    );
  }

  // ===========================================================================
  // MOBILE SCAFFOLD
  // ===========================================================================
  Widget _buildMobileScaffold(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final cow = controller.cow.value;
      if (cow == null) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Cattle Details'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Get.back(),
            ),
          ),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(PhosphorIconsRegular.cow, size: 48, color: AppColors.textMutedLight),
                const SizedBox(height: 12),
                const Text(
                  'Cattle record not found',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                CustomButton(
                  text: 'Back to Herd',
                  icon: Icons.arrow_back_rounded,
                  width: 160,
                  onPressed: () => Get.back(),
                ),
              ],
            ),
          ),
        );
      }

      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Get.back(result: true),
          ),
          title: Text(
            cow.tagId,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          actions: [
            if (controller.canEditCow && cow.canEdit)
              IconButton(
                icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 20),
                tooltip: 'Edit Cattle',
                onPressed: controller.goToEditCow,
              ),
            _buildMoreActionsMenu(context, cow, isDark),
            const SizedBox(width: 4),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Executive Profile Header Card
              _buildMobileHeaderCard(context, cow, isDark),
              const SizedBox(height: 14),

              // 2. Micro KPI Cards (Clean 2x2 grid without truncation)
              _buildMobileKpiSection(context, cow, isDark),
              const SizedBox(height: 14),

              // 3. Pedigree & Lineage
              _buildSectionCard(
                isDark: isDark,
                title: 'PEDIGREE & LINEAGE',
                icon: PhosphorIconsRegular.gitFork,
                child: Column(
                  children: [
                    _buildLineageCard(
                      isDark: isDark,
                      role: 'Dam (Mother)',
                      tagId: cow.dam?.tagId,
                      isMother: true,
                    ),
                    const SizedBox(height: 10),
                    _buildLineageCard(
                      isDark: isDark,
                      role: 'Sire (Father)',
                      tagId: cow.sire?.tagId,
                      isMother: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. Classification & Facility Housing
              _buildSectionCard(
                isDark: isDark,
                title: 'CLASSIFICATION & FACILITY HOUSING',
                icon: PhosphorIconsRegular.warehouse,
                child: _buildDetailsList([
                  _DetailRow(icon: PhosphorIconsRegular.dna, label: 'Breed', value: cow.breed?.breedName ?? 'N/A'),
                  _DetailRow(icon: PhosphorIconsRegular.tag, label: 'Stage / Type', value: cow.cowType?.typeName ?? 'N/A'),
                  _DetailRow(icon: PhosphorIconsRegular.buildings, label: 'Gaushala Unit', value: cow.gaushala?.gaushalaName ?? 'N/A'),
                  _DetailRow(icon: PhosphorIconsRegular.warehouse, label: 'Housing Shed', value: (cow.shed != null && cow.shed!.display.isNotEmpty) ? cow.shed!.display : 'Unassigned'),
                  _DetailRow(icon: PhosphorIconsRegular.hash, label: 'Shed Number / ID', value: (cow.shed != null && cow.shed!.display.isNotEmpty) ? cow.shed!.display : 'N/A'),
                  _DetailRow(icon: PhosphorIconsRegular.user, label: 'Registered By', value: cow.addedBy?.name ?? cow.addedBy?.username ?? 'Ayushka Admin'),
                ], isDark),
              ),
              const SizedBox(height: 14),

              // 5. Lifecycle & Acquisition Timeline
              _buildSectionCard(
                isDark: isDark,
                title: 'LIFECYCLE & ACQUISITION TIMELINE',
                icon: PhosphorIconsRegular.clock,
                child: _buildDetailsList([
                  _DetailRow(
                    icon: PhosphorIconsRegular.calendarBlank,
                    label: 'Date of Birth',
                    value: controller.formatDate(cow.dob),
                    badge: controller.calculateAge(cow.dob),
                  ),
                  _DetailRow(icon: PhosphorIconsRegular.shoppingCart, label: 'Purchase Date', value: controller.formatDate(cow.purchaseDate)),
                  _DetailRow(icon: PhosphorIconsRegular.clockAfternoon, label: 'Calving / Delivery Time', value: cow.deliveryTime?.isNotEmpty == true ? cow.deliveryTime! : 'Not recorded'),
                  _DetailRow(
                    icon: PhosphorIconsRegular.notepad,
                    label: 'Current Status',
                    value: (cow.isDeleted || cow.isDelete)
                        ? 'Deleted'
                        : ((cow.isDead || cow.isDied)
                            ? (cow.sendDiedDate?.isNotEmpty == true
                                ? 'Died (${controller.formatDate(cow.sendDiedDate)})'
                                : 'Died')
                            : (cow.isActive ? 'Active Gaushala Cattle' : 'InActive')),
                  ),
                ], isDark),
              ),

              // 6. Remarks if present
              if (cow.remark?.isNotEmpty == true) ...[
                const SizedBox(height: 14),
                _buildRemarksCard(cow.remark!, isDark),
              ],

              if (cow.isFemale) ...[
                const SizedBox(height: 14),
                _buildReproductionReportSection(context, cow, isDark),
              ],

              const SizedBox(height: 14),
              // 7. System ID strip
              _buildSystemIdStrip(cow, isDark),
              const SizedBox(height: 20),
            ],
          ),
        ),
        bottomNavigationBar: _buildMobileBottomBar(context, cow, isDark),
      );
    });
  }

  // ===========================================================================
  // MOBILE BOTTOM ACTION BAR
  // ===========================================================================
  Widget _buildMobileBottomBar(BuildContext context, CowModel cow, bool isDark) {
    final bool canHistory = controller.canViewShedTransferHistory;
    final bool canTransfer = cow.canTransferShed && controller.canTransferShed;
    final bool canEdit = controller.canEditCow && cow.canEdit;

    final int actionCount = (canHistory ? 1 : 0) + (canTransfer ? 1 : 0) + (canEdit ? 1 : 0);
    if (actionCount == 0) return const SizedBox.shrink();

    final int historyFlex = actionCount == 3 ? 10 : 1;
    final int transferFlex = actionCount == 3 ? 10 : 1;
    final int editFlex = actionCount == 3 ? 13 : 1;

    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Shed History Button
          if (canHistory)
            Expanded(
              flex: historyFlex,
              child: CustomButton(
                text: 'History',
                icon: PhosphorIconsRegular.clockCounterClockwise,
                variant: ButtonVariant.outlined,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                iconSize: 15,
                iconSpacing: 4,
                fontSize: 12.5,
                onPressed: () => controller.viewShedHistory(context),
              ),
            ),

          if (canHistory && (canTransfer || canEdit))
            const SizedBox(width: 6),

          // Transfer Shed Button
          if (canTransfer) ...[
            Expanded(
              flex: transferFlex,
              child: CustomButton(
                text: 'Transfer',
                icon: PhosphorIconsRegular.arrowsLeftRight,
                variant: ButtonVariant.outlined,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                iconSize: 15,
                iconSpacing: 4,
                fontSize: 12.5,
                onPressed: () => controller.openShedTransfer(context),
              ),
            ),
            if (canEdit) const SizedBox(width: 6),
          ],

          // Primary Edit Button
          if (canEdit)
            Expanded(
              flex: editFlex,
              child: CustomButton(
                text: 'Edit Cattle',
                icon: PhosphorIconsRegular.pencilSimple,
                variant: ButtonVariant.primary,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                iconSize: 15,
                iconSpacing: 4,
                fontSize: 12.5,
                onPressed: controller.goToEditCow,
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MOBILE HEADER CARD
  // ===========================================================================
  Widget _buildMobileHeaderCard(BuildContext context, CowModel cow, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [AppColors.surfaceDark, AppColors.cardDark]
              : [
                  AppColors.primary.withValues(alpha: 0.08),
                  AppColors.primaryLight.withValues(alpha: 0.02),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: cow.isFemale ? const Color(0xFFE8F5E9) : const Color(0xFFE3F2FD),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: cow.isFemale
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : Colors.blue.withValues(alpha: 0.45),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: cow.avatarUrl != null && cow.avatarUrl!.trim().isNotEmpty
                      ? Image.network(
                          cow.avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => _buildAvatarFallback(cow),
                        )
                      : _buildAvatarFallback(cow),
                ),
              ),
              const SizedBox(width: 14),

              // Tag ID + Badges
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            cow.tagId,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => controller.copyToClipboard(cow.tagId, 'Tag ID'),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                              ),
                            ),
                            child: const Icon(Icons.copy_rounded, size: 13, color: AppColors.textSecondaryLight),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Badges wrap
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        // Gender
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: cow.isFemale ? AppColors.primary.withValues(alpha: 0.12) : Colors.blue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: cow.isFemale ? AppColors.primary.withValues(alpha: 0.25) : Colors.blue.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cow.isFemale ? PhosphorIconsRegular.genderFemale : PhosphorIconsRegular.genderMale,
                                size: 12,
                                color: cow.isFemale ? AppColors.primary : Colors.blue.shade700,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                cow.isFemale ? 'Female' : 'Male',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: cow.isFemale ? AppColors.primary : Colors.blue.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Breed
                        if (cow.breed?.breedName.isNotEmpty == true)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(PhosphorIconsRegular.dna, size: 12, color: AppColors.accent),
                                const SizedBox(width: 4),
                                Text(
                                  cow.breed!.breedName,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Status
                        _buildStatusPill(cow, isDark),

                        // Milking & Pregnancy Status (Female cows only)
                        if (cow.isFemale) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: cow.isMilking
                                  ? (isDark ? const Color(0xFF0F3E2E) : const Color(0xFFDCFCE7))
                                  : (isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6)),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: cow.isMilking
                                    ? (isDark ? const Color(0xFF4ADE80).withValues(alpha: 0.35) : const Color(0xFF15803D).withValues(alpha: 0.25))
                                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cow.isMilking ? PhosphorIconsRegular.drop : PhosphorIconsRegular.dropSlash,
                                  size: 12,
                                  color: cow.isMilking
                                      ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D))
                                      : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  cow.isMilking ? 'Milking' : 'Non-Milking',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: cow.isMilking
                                        ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D))
                                        : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: cow.isPregnant
                                  ? (isDark ? const Color(0xFF381B2B) : const Color(0xFFFFE4E6))
                                  : (isDark ? AppColors.surfaceDark : const Color(0xFFF3F4F6)),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: cow.isPregnant
                                    ? (isDark ? const Color(0xFFFB7185).withValues(alpha: 0.35) : const Color(0xFFBE123C).withValues(alpha: 0.25))
                                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cow.isPregnant ? PhosphorIconsRegular.heart : PhosphorIconsRegular.minusCircle,
                                  size: 12,
                                  color: cow.isPregnant
                                      ? (isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C))
                                      : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  cow.isPregnant ? 'Pregnant' : 'Non-Pregnant',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: cow.isPregnant
                                        ? (isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C))
                                        : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // Subtitle Metadata Row: Alias & Stage
          Row(
            children: [
              const Icon(PhosphorIconsRegular.tag, size: 13, color: AppColors.textSecondaryLight),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  cow.calfName?.isNotEmpty == true ? 'Alias: "${cow.calfName}"' : 'No alias assigned',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cow.calfName?.isNotEmpty == true
                        ? (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)
                        : AppColors.textMutedLight,
                  ),
                ),
              ),
              if (cow.cowType?.typeName.isNotEmpty == true) ...[
                const SizedBox(width: 8),
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: AppColors.textMutedLight,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Stage: ${cow.cowType!.typeName}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MOBILE KPI SECTION (Without text truncation)
  // ===========================================================================
  Widget _buildMobileKpiSection(BuildContext context, CowModel cow, bool isDark) {
    final ageText = controller.calculateAge(cow.dob);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCleanKpiCard(
                isDark: isDark,
                icon: PhosphorIconsRegular.scales,
                color: const Color(0xFFE98324),
                label: 'WEIGHT',
                value: cow.calfWeight > 0 ? '${cow.calfWeight} kg' : 'Not recorded',
                subtitle: 'Recorded mass',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildCleanKpiCard(
                isDark: isDark,
                icon: PhosphorIconsRegular.calendarBlank,
                color: AppColors.primary,
                label: 'AGE',
                value: ageText.isNotEmpty ? ageText : controller.formatDate(cow.dob),
                subtitle: cow.dob?.isNotEmpty == true ? 'Born: ${controller.formatDate(cow.dob)}' : 'DOB not recorded',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildCleanKpiCard(
                isDark: isDark,
                icon: PhosphorIconsRegular.warehouse,
                color: const Color(0xFF2E7D32),
                label: 'HOUSING SHED',
                value: (cow.shed != null && cow.shed!.display.isNotEmpty)
                    ? cow.shed!.display
                    : 'Unassigned',
                subtitle: (cow.shed != null && cow.shed!.display.isNotEmpty)
                    ? 'ID: ${cow.shed!.display}'
                    : 'No code',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildCleanKpiCard(
                isDark: isDark,
                icon: PhosphorIconsRegular.buildings,
                color: const Color(0xFF455A64),
                label: 'GAUSHALA STATION',
                value: cow.gaushala?.gaushalaName ?? 'N/A',
                subtitle: 'Primary station',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCleanKpiCard({
    required bool isDark,
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(icon, color: color, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMutedLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION CARD WRAPPER
  // ===========================================================================
  Widget _buildSectionCard({
    required bool isDark,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Icon(icon, size: 15, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: child,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // PEDIGREE LINEAGE CARD
  // ===========================================================================
  Widget _buildLineageCard({
    required bool isDark,
    required String role,
    required String? tagId,
    required bool isMother,
  }) {
    final hasParent = tagId != null &&
        tagId.trim().isNotEmpty &&
        !tagId.toLowerCase().contains('unknown') &&
        !tagId.toLowerCase().contains('not linked');
    final accentColor = isMother ? AppColors.primary : Colors.blue.shade700;
    final bgTint = isMother
        ? (isDark ? AppColors.primary.withValues(alpha: 0.10) : const Color(0xFFF2F7EF))
        : (isDark ? Colors.blue.withValues(alpha: 0.08) : const Color(0xFFF0F6FD));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    isMother ? PhosphorIconsRegular.genderFemale : PhosphorIconsRegular.genderMale,
                    color: accentColor,
                    size: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  role,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: (hasParent ? accentColor : AppColors.textMutedLight).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  hasParent ? 'Linked' : 'Unlinked',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: hasParent ? accentColor : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasParent ? tagId : 'Unknown / Not Linked',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFamily: hasParent ? 'monospace' : null,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hasParent
                ? (isMother ? 'Registered Dam Profile' : 'Registered Sire Profile')
                : (isMother ? 'External purchase or dam untracked' : 'Artificial Insemination / Sire untracked'),
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // DETAILS LIST (Clean vertical key-value rows)
  // ===========================================================================
  Widget _buildDetailsList(List<_DetailRow> items, bool isDark) {
    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0)
            Divider(
              height: 16,
              thickness: 0.6,
              color: isDark ? AppColors.borderDark.withValues(alpha: 0.5) : AppColors.borderLight,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(items[i].icon, size: 13, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      items[i].label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            items[i].value,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        if (items[i].badge != null && items[i].badge!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              items[i].badge!,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // FIELD REMARKS CARD
  // ===========================================================================
  Widget _buildReproductionReportSection(
    BuildContext context,
    CowModel cow,
    bool isDark,
  ) {
    return _buildSectionCard(
      isDark: isDark,
      title: 'REPRODUCTION REPORT (PREGNANCY, DELIVERY & ABORTION)',
      icon: PhosphorIconsRegular.heartbeat,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.canAddMating && cow.isActive && !cow.isDead && !cow.isDeleted) ...[
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                CustomButton(
                  text: 'Add Pregnancy (Direct)',
                  icon: PhosphorIconsRegular.heartStraight,
                  variant: ButtonVariant.outlined,
                  height: 36,
                  onPressed: () => controller.openDirectPregnancyDialog(context),
                ),
                CustomButton(
                  text: 'Record Delivery (Direct)',
                  icon: PhosphorIconsRegular.sparkle,
                  variant: ButtonVariant.outlined,
                  height: 36,
                  onPressed: () => controller.openDirectCalvingDialog(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Obx(() {
            if (controller.isLoadingReproductionReport.value) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CustomInlineLoader()),
              );
            }

            if (controller.reproductionReportError.value.isNotEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warningCircle,
                      color: AppColors.error,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        controller.reproductionReportError.value,
                        style: const TextStyle(fontSize: 13, color: AppColors.error),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: controller.fetchReproductionReport,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            final row = controller.reproductionRow.value;
            if (row == null) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'No reproduction report records found for this cow.',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: controller.fetchReproductionReport,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: controller.fetchReproductionReport,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Refresh Report'),
              ),
            ),
            ReproductionHistorySections(row: row),
          ],
        );
      }),
        ],
      ),
    );
  }

  Widget _buildRemarksCard(String remarks, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : const Color(0xFFF9FBF7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(PhosphorIconsRegular.chatText, size: 16, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'FIELD REMARKS & OBSERVATIONS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  remarks,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SYSTEM ID METADATA STRIP
  // ===========================================================================
  Widget _buildSystemIdStrip(CowModel cow, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => controller.copyToClipboard(cow.id, 'System ID'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.tag_rounded, size: 12, color: AppColors.textSecondaryLight),
                const SizedBox(width: 4),
                Text(
                  cow.id.length > 12 ? '${cow.id.substring(0, 10)}...' : cow.id,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.copy_rounded, size: 11, color: AppColors.textSecondaryLight),
              ],
            ),
          ),
        ),
        if (cow.createdAt != null)
          Text(
            'Added on ${controller.formatDate(cow.createdAt!.toIso8601String())}',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // STATUS BADGES & HELPERS
  // ===========================================================================
  Widget _buildStatusPill(CowModel cow, bool isDark) {
    final isCowDeleted = cow.isDeleted || cow.isDelete;
    final isCowDied = !isCowDeleted && (cow.isDead || cow.isDied);
    final isCowInactive = !isCowDeleted && !isCowDied && !cow.isActive;

    final String pillText;
    final Color pillBg;
    final Color pillTextColor;

    if (isCowDeleted) {
      pillText = '● Deleted';
      pillBg = isDark ? Colors.red.withValues(alpha: 0.15) : AppColors.errorBg;
      pillTextColor = AppColors.error;
    } else if (isCowDied) {
      pillText = cow.sendDiedDate?.isNotEmpty == true
          ? '● Died (${controller.formatDate(cow.sendDiedDate)})'
          : '● Died';
      pillBg = Colors.red.withValues(alpha: 0.12);
      pillTextColor = Colors.red.shade700;
    } else if (isCowInactive) {
      pillText = '● InActive';
      pillBg = isDark ? Colors.white10 : Colors.grey.withValues(alpha: 0.15);
      pillTextColor = isDark ? AppColors.textSecondaryDark : Colors.grey.shade700;
    } else {
      pillText = '● Active';
      pillBg = const Color(0xFFE8F5E9);
      pillTextColor = const Color(0xFF2E7D32);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        pillText,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: pillTextColor,
        ),
      ),
    );
  }

  Widget _buildMoreActionsMenu(BuildContext context, CowModel cow, bool isDark) {
    if (cow.isDead || cow.isDied || cow.isDeleted || cow.isDelete) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      icon: const Icon(PhosphorIconsRegular.dotsThreeVertical, size: 20),
      tooltip: 'More Actions',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      onSelected: (val) {
        if (val == 'status') {
          controller.toggleStatus(context);
        } else if (val == 'died') {
          controller.markDied(context);
        }
      },
      itemBuilder: (menuCtx) => [
        PopupMenuItem(
          value: 'status',
          height: 38,
          child: Row(
            children: [
              Icon(
                cow.isActive ? Icons.power_settings_new_rounded : Icons.check_circle_outline_rounded,
                size: 16,
                color: cow.isActive ? Colors.orange : AppColors.primary,
              ),
              const SizedBox(width: 10),
              Text(
                cow.isActive ? 'Deactivate Record' : 'Activate Record',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'died',
          height: 38,
          child: Row(
            children: [
              Icon(Icons.heart_broken_rounded, size: 16, color: Colors.red.shade700),
              const SizedBox(width: 10),
              Text(
                (cow.isDead || cow.isDied) ? 'Update Death Date' : 'Mark as Died',
                style: TextStyle(fontSize: 13, color: Colors.red.shade700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarFallback(CowModel cow) {
    return Center(
      child: Icon(
        cow.isFemale ? PhosphorIconsRegular.genderFemale : PhosphorIconsRegular.genderMale,
        color: cow.isFemale ? AppColors.primary : Colors.blue.shade700,
        size: 24,
      ),
    );
  }

  // ===========================================================================
  // TABLET SCAFFOLD
  // ===========================================================================
  Widget _buildTabletScaffold(BuildContext context) {
    final cow = controller.cow.value;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Get.offAllNamed(AppRoutes.cows);
            }
          },
        ),
        title: Text(cow != null ? 'Cattle: ${cow.tagId}' : 'Cattle Details'),
        actions: const [
          NotificationBellWidget(),
        ],
      ),
      drawer: Obx(
        () => MobileDrawer(
          currentUser: controller.currentUser.value,
          onLogout: controller.logout,
        ),
      ),
      body: cow == null
          ? const Center(child: CustomBrandedSpinner(message: 'Loading cattle...'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMobileHeaderCard(context, cow, Theme.of(context).brightness == Brightness.dark),
                      const SizedBox(height: 16),
                      _buildMobileKpiSection(context, cow, Theme.of(context).brightness == Brightness.dark),
                      const SizedBox(height: 16),
                      _buildSectionCard(
                        isDark: Theme.of(context).brightness == Brightness.dark,
                        title: 'PEDIGREE & LINEAGE',
                        icon: PhosphorIconsRegular.gitFork,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildLineageCard(
                                isDark: Theme.of(context).brightness == Brightness.dark,
                                role: 'Dam (Mother)',
                                tagId: cow.dam?.tagId,
                                isMother: true,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildLineageCard(
                                isDark: Theme.of(context).brightness == Brightness.dark,
                                role: 'Sire (Father)',
                                tagId: cow.sire?.tagId,
                                isMother: false,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (cow.isFemale) ...[
                        _buildReproductionReportSection(
                          context,
                          cow,
                          Theme.of(context).brightness == Brightness.dark,
                        ),
                        const SizedBox(height: 20),
                      ],
                      _buildMobileBottomBar(context, cow, Theme.of(context).brightness == Brightness.dark),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  // ===========================================================================
  // DESKTOP SCAFFOLD
  // ===========================================================================
  Widget _buildDesktopScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Row(
        children: [
          Obx(
            () => WebSidebar(
              isCollapsed: controller.isSidebarCollapsed.value,
              onToggle: controller.toggleSidebar,
              currentUser: controller.currentUser.value,
              onLogout: controller.logout,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(context),
                Expanded(
                  child: Obx(() {
                    final cow = controller.cow.value;
                    if (cow == null) {
                      return const Center(child: CustomBrandedSpinner(message: 'Loading cattle records...'));
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(28.0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildDesktopBreadcrumb(context, cow),
                              const SizedBox(height: 20),
                              _buildMobileHeaderCard(context, cow, isDark),
                              const SizedBox(height: 20),
                              _buildMobileKpiSection(context, cow, isDark),
                              const SizedBox(height: 20),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildSectionCard(
                                      isDark: isDark,
                                      title: 'PEDIGREE & LINEAGE',
                                      icon: PhosphorIconsRegular.gitFork,
                                      child: Column(
                                        children: [
                                          _buildLineageCard(
                                            isDark: isDark,
                                            role: 'Dam (Mother)',
                                            tagId: cow.dam?.tagId,
                                            isMother: true,
                                          ),
                                          const SizedBox(height: 12),
                                          _buildLineageCard(
                                            isDark: isDark,
                                            role: 'Sire (Father)',
                                            tagId: cow.sire?.tagId,
                                            isMother: false,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    child: _buildSectionCard(
                                      isDark: isDark,
                                      title: 'CLASSIFICATION & FACILITY HOUSING',
                                      icon: PhosphorIconsRegular.warehouse,
                                      child: _buildDetailsList([
                                        _DetailRow(icon: PhosphorIconsRegular.dna, label: 'Breed', value: cow.breed?.breedName ?? 'N/A'),
                                        _DetailRow(icon: PhosphorIconsRegular.tag, label: 'Stage / Type', value: cow.cowType?.typeName ?? 'N/A'),
                                        _DetailRow(icon: PhosphorIconsRegular.buildings, label: 'Gaushala Unit', value: cow.gaushala?.gaushalaName ?? 'N/A'),
                                        _DetailRow(icon: PhosphorIconsRegular.warehouse, label: 'Housing Shed', value: (cow.shed != null && cow.shed!.display.isNotEmpty) ? cow.shed!.display : 'Unassigned'),
                                        _DetailRow(icon: PhosphorIconsRegular.hash, label: 'Shed Number / ID', value: (cow.shed != null && cow.shed!.display.isNotEmpty) ? cow.shed!.display : 'N/A'),
                                      ], isDark),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              if (cow.isFemale) ...[
                                _buildReproductionReportSection(context, cow, isDark),
                                const SizedBox(height: 24),
                              ],
                              _buildMobileBottomBar(context, cow, isDark),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Obx(
                () => IconButton(
                  icon: Icon(
                    controller.isSidebarCollapsed.value ? Icons.menu_open_rounded : Icons.menu_rounded,
                    size: 22,
                  ),
                  onPressed: controller.toggleSidebar,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'HERD PROFILE',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Obx(
                () => Text(
                  controller.cow.value != null ? 'Cattle ${controller.cow.value!.tagId}' : 'Cattle Details',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const GlobalGaushalaSelector(),
              const SizedBox(width: 8),
              const NotificationBellWidget(),
              const SizedBox(width: 8),
              Obx(() => HeaderUserProfileBadge(user: controller.currentUser.value)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopBreadcrumb(BuildContext context, CowModel cow) {
    return Row(
      children: [
        InkWell(
          onTap: () => Get.offNamed(AppRoutes.dashboard),
          child: const Text('Dashboard', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textSecondaryLight),
        const SizedBox(width: 6),
        InkWell(
          onTap: () => Get.offNamed(AppRoutes.cows),
          child: const Text('Herd & Cattle', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textSecondaryLight),
        const SizedBox(width: 6),
        Text(
          cow.tagId,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
      ],
    );
  }
}

class _DetailRow {
  final IconData icon;
  final String label;
  final String value;
  final String? badge;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.badge,
  });
}
