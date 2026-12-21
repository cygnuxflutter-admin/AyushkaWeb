import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/utils/responsive_layout.dart';
import '../../core/values/app_colors.dart';
import '../../core/widgets/custom_loader.dart';
import '../../core/widgets/header_user_profile_badge.dart';
import '../../data/models/treatment_model.dart';
import '../dashboard/widgets/mobile_drawer.dart';
import '../dashboard/widgets/web_sidebar.dart';
import '../notification/widgets/notification_bell_widget.dart';
import 'treatment_details_controller.dart';
import 'widgets/dose_timeline_widget.dart';

/// Screen 3: Treatment Details & Chronological Dose Timeline Stepper Screen
class TreatmentDetailsScreen extends GetView<TreatmentDetailsController> {
  const TreatmentDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobileBuilder: (context) => _buildMobileScaffold(context),
      tabletBuilder: (context) => _buildTabletScaffold(context),
      desktopBuilder: (context) => _buildDesktopScaffold(context),
    );
  }

  // ---------------------------------------------------------------------------
  // DESKTOP SCAFFOLD
  // ---------------------------------------------------------------------------
  Widget _buildDesktopScaffold(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Web Sidebar
          Obx(
            () => WebSidebar(
              isCollapsed: controller.isSidebarCollapsed.value,
              onToggle: controller.toggleSidebar,
              currentUser: controller.currentUser.value,
              onLogout: controller.logout,
            ),
          ),

          // Main Workspace
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(context),
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(child: CustomBrandedSpinner(message: 'Loading case medical records...'));
                    }

                    final t = controller.treatment.value;
                    if (t == null) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(PhosphorIconsRegular.warningCircle, size: 48, color: Colors.orange),
                            const SizedBox(height: 12),
                            const Text('Treatment Case Not Found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: controller.backToTreatments,
                              child: const Text('Back to Treatments'),
                            ),
                          ],
                        ),
                      );
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCaseHeaderCard(context, t),
                          const SizedBox(height: 20),
                          _buildViewTabs(context),
                          const SizedBox(height: 20),
                          _buildSelectedTabView(context, t),
                        ],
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

  // ---------------------------------------------------------------------------
  // TABLET SCAFFOLD
  // ---------------------------------------------------------------------------
  Widget _buildTabletScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: controller.backToTreatments,
        ),
        title: const Text('Treatment Case Details'),
        actions: [
          const NotificationBellWidget(),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: controller.refreshDetails,
          ),
        ],
      ),
      drawer: Obx(
        () => MobileDrawer(
          currentUser: controller.currentUser.value,
          onLogout: controller.logout,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CustomInlineLoader(size: 32));
        }
        final t = controller.treatment.value;
        if (t == null) {
          return const Center(child: Text('Treatment case not found.'));
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCaseHeaderCard(context, t, isCompact: true),
              const SizedBox(height: 16),
              _buildViewTabs(context),
              const SizedBox(height: 16),
              _buildSelectedTabView(context, t),
            ],
          ),
        );
      }),
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE SCAFFOLD
  // ---------------------------------------------------------------------------
  Widget _buildMobileScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: controller.backToTreatments,
        ),
        title: const Text('Treatment Case'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: controller.refreshDetails,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'Actions',
            onSelected: (value) {
              if (value == 'status') {
                controller.changeStatus(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'status',
                child: Row(
                  children: [
                    Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
                    SizedBox(width: 10),
                    Text('Change Status'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      drawer: Obx(
        () => MobileDrawer(
          currentUser: controller.currentUser.value,
          onLogout: controller.logout,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CustomInlineLoader(size: 32));
        }
        final t = controller.treatment.value;
        if (t == null) {
          return const Center(child: Text('Treatment case not found.'));
        }
        return RefreshIndicator(
          onRefresh: controller.refreshDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCaseHeaderCard(context, t, isCompact: true),
                const SizedBox(height: 12),
                _buildViewTabs(context, isMobile: true),
                const SizedBox(height: 12),
                _buildSelectedTabView(context, t, isMobile: true),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ---------------------------------------------------------------------------
  // DESKTOP TOP HEADER
  // ---------------------------------------------------------------------------
  Widget _buildDesktopHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
          Expanded(
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  tooltip: 'Back to Treatments',
                  onPressed: controller.backToTreatments,
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Treatment Details & Multi-Dose Timeline',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            children: [
              const NotificationBellWidget(),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, size: 20),
                tooltip: 'Refresh Case',
                onPressed: controller.refreshDetails,
              ),
              const SizedBox(width: 8),
              Obx(() => HeaderUserProfileBadge(user: controller.currentUser.value)),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => controller.printMedicalSummary(context),
                icon: const Icon(PhosphorIconsRegular.printer, size: 16),
                label: const Text('Export / Print Summary'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: () => controller.changeStatus(context),
                icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 16),
                label: const Text('Change Status'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CASE HEADER CARD (Case #, Badges, Cow Profile, Doctor Info)
  // ---------------------------------------------------------------------------
  Widget _buildCaseHeaderCard(BuildContext context, CowTreatmentModel t, {bool isCompact = false}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final caseHeader = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(isCompact ? 8 : 10),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            PhosphorIconsRegular.firstAidKit,
            color: AppColors.primary,
            size: isCompact ? 20 : 24,
          ),
        ),
        SizedBox(width: isCompact ? 10 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Case #${t.treatmentNumber.isNotEmpty ? t.treatmentNumber : t.id}',
                    style: TextStyle(
                      fontSize: isCompact ? 16 : 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: t.status.bgColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: t.status.color.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      t.status.label,
                      style: TextStyle(
                        color: t.status.color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: t.severity.bgColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: t.severity.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(t.severity.icon, size: 11, color: t.severity.color),
                        const SizedBox(width: 4),
                        Text(
                          t.severity.label,
                          style: TextStyle(
                            color: t.severity.color,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Disease: ${t.diseaseName} • Started: ${t.treatmentStartDate != null ? DateFormat('dd MMM yyyy').format(t.treatmentStartDate!) : 'N/A'}',
                style: TextStyle(
                  fontSize: isCompact ? 11.5 : 12.5,
                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final cowSummaryGrid = Container(
      padding: EdgeInsets.all(isCompact ? 12 : 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : const Color(0xFFF9FAF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(PhosphorIconsRegular.cow, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Cattle Profile Summary',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  t.cowIsFemale ? '♀ Female' : '♂ Male',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textMutedDark : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          if (isCompact) ...[
            Row(
              children: [
                Expanded(child: _buildInfoPill('Tag ID', t.displayCowTag, isBold: true)),
                Expanded(child: _buildInfoPill('Calf Name', (t.cowCalfName?.trim().isNotEmpty == true) ? t.cowCalfName!.trim() : 'N/A')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildInfoPill('Shed', t.cowShedName ?? 'Unassigned')),
                Expanded(child: _buildInfoPill('Breed', t.cowBreedName ?? 'Not specified')),
              ],
            ),
            if (t.cowWeight != null && t.cowWeight! > 0) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildInfoPill('Weight', '${t.cowWeight} kg')),
                  const Spacer(),
                ],
              ),
            ],
          ] else ...[
            Wrap(
              spacing: 18,
              runSpacing: 10,
              children: [
                _buildInfoPill('Tag ID', t.displayCowTag, isBold: true),
                _buildInfoPill('Calf Name', (t.cowCalfName?.trim().isNotEmpty == true) ? t.cowCalfName!.trim() : 'N/A'),
                _buildInfoPill('Shed', t.cowShedName ?? 'Unassigned'),
                _buildInfoPill('Breed', t.cowBreedName ?? 'Not specified'),
                if (t.cowWeight != null && t.cowWeight! > 0)
                  _buildInfoPill('Weight', '${t.cowWeight} kg'),
              ],
            ),
          ],
        ],
      ),
    );

    final doctorInfoCard = Container(
      padding: EdgeInsets.all(isCompact ? 12 : 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : const Color(0xFFF9FAF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(PhosphorIconsRegular.stethoscope, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isCompact ? 'Attending Doctor' : 'Attending Veterinary Doctor',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  t.doctorType.label,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          if (isCompact) ...[
            Row(
              children: [
                Expanded(
                  child: _buildInfoPill(
                    'Doctor Name',
                    t.doctorName.isNotEmpty ? t.doctorName : 'In-House Vet',
                    isBold: true,
                  ),
                ),
                Expanded(
                  child: _buildInfoPill(
                    'Contact',
                    t.doctorContact.isNotEmpty ? t.doctorContact : 'N/A',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildInfoPill('Doses Progress', '${t.completedDoses} / ${t.totalDoses} doses given'),
          ] else ...[
            Wrap(
              spacing: 18,
              runSpacing: 10,
              children: [
                _buildInfoPill('Doctor Name', t.doctorName.isNotEmpty ? t.doctorName : 'In-House Vet', isBold: true),
                _buildInfoPill('Contact', t.doctorContact.isNotEmpty ? t.doctorContact : 'N/A'),
                _buildInfoPill('Doses Progress', '${t.completedDoses} / ${t.totalDoses} doses given'),
              ],
            ),
          ],
        ],
      ),
    );

    return Container(
      padding: EdgeInsets.all(isCompact ? 14 : 22),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          caseHeader,
          const SizedBox(height: 16),
          if (isCompact) ...[
            cowSummaryGrid,
            const SizedBox(height: 12),
            doctorInfoCard,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cowSummaryGrid),
                const SizedBox(width: 16),
                Expanded(child: doctorInfoCard),
              ],
            ),
          if (t.symptoms.isNotEmpty || (t.diagnosisNotes != null && t.diagnosisNotes!.isNotEmpty)) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : const Color(0xFFF3F7EF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : const Color(0xFFE2EBDC),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (t.symptoms.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(PhosphorIconsRegular.heartbeat, size: 14, color: AppColors.primary),
                        const SizedBox(width: 6),
                        const Text(
                          'Symptoms Observed:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: t.symptoms.map((symptom) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white10 : Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark ? Colors.white12 : const Color(0xFFD6E2CE),
                            ),
                          ),
                          child: Text(
                            symptom,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (t.diagnosisNotes != null && t.diagnosisNotes!.isNotEmpty) ...[
                    if (t.symptoms.isNotEmpty) const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(PhosphorIconsRegular.note, size: 14, color: Colors.grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Remarks: ${t.diagnosisNotes}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontStyle: FontStyle.italic,
                              color: isDark ? AppColors.textMutedDark : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoPill(String label, String value, {bool isBold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW TABS (Dose Stepper Timeline vs Prescription History)
  // ---------------------------------------------------------------------------
  Widget _buildViewTabs(BuildContext context, {bool isMobile = false}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final tab = controller.selectedViewTab.value;
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : const Color(0xFFF0F4EC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: isMobile
            ? Row(
                children: [
                  Expanded(
                    child: _buildTabButton(
                      index: 0,
                      label: 'Dose Timeline',
                      icon: PhosphorIconsRegular.calendarDots,
                      isSelected: tab == 0,
                      isCompact: true,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildTabButton(
                      index: 1,
                      label: 'Prescriptions',
                      icon: PhosphorIconsRegular.pill,
                      isSelected: tab == 1,
                      isCompact: true,
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTabButton(
                      index: 0,
                      label: 'Visual Dose Timeline & Administration',
                      icon: PhosphorIconsRegular.calendarDots,
                      isSelected: tab == 0,
                    ),
                    const SizedBox(width: 4),
                    _buildTabButton(
                      index: 1,
                      label: 'Prescription & Medicine History',
                      icon: PhosphorIconsRegular.pill,
                      isSelected: tab == 1,
                    ),
                  ],
                ),
              ),
      );
    });
  }

  Widget _buildTabButton({
    required int index,
    required String label,
    required IconData icon,
    required bool isSelected,
    bool isCompact = false,
  }) {
    return InkWell(
      onTap: () => controller.selectedViewTab.value = index,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 8 : 16,
          vertical: isCompact ? 9 : 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: isCompact ? 15 : 16,
              color: isSelected ? AppColors.primary : Colors.grey.shade600,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: isCompact ? 12 : 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppColors.primary : Colors.grey.shade700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedTabView(BuildContext context, CowTreatmentModel t, {bool isMobile = false}) {
    return Obx(() {
      final tab = controller.selectedViewTab.value;
      if (tab == 0) {
        return DoseTimelineWidget(
          treatment: t,
          isMobile: isMobile,
          onAdministerDose: (doseNumber) => controller.administerDose(context, doseNumber),
        );
      } else {
        return _buildPrescriptionHistoryView(context, t, isMobile: isMobile);
      }
    });
  }

  // ---------------------------------------------------------------------------
  // PRESCRIPTION & MEDICINE HISTORY TAB (Requirement Screen 3)
  // ---------------------------------------------------------------------------
  Widget _buildPrescriptionHistoryView(BuildContext context, CowTreatmentModel t, {bool isMobile = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Collect all medicines administered across all doses
    final List<Map<String, dynamic>> allMeds = [];

    for (final dose in t.doses) {
      for (final med in dose.medicines) {
        allMeds.add({
          'doseNumber': dose.doseNumber,
          'doseStatus': dose.status,
          'date': dose.administeredDate ?? dose.scheduledDate,
          'administeredBy': dose.administeredBy ?? t.doctorName,
          'medicine': med,
        });
      }
    }

    // Fallback if no specific dose medicines recorded yet
    if (allMeds.isEmpty && t.medicines.isNotEmpty) {
      for (final med in t.medicines) {
        allMeds.add({
          'doseNumber': 1,
          'doseStatus': DoseStatus.given,
          'date': t.treatmentStartDate,
          'administeredBy': t.doctorName,
          'medicine': med,
        });
      }
    }

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 22),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(PhosphorIconsRegular.prescription, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMobile ? 'Prescriptions Log' : 'Prescription & Medicine Administration History',
                  style: TextStyle(fontSize: isMobile ? 14 : 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${allMeds.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20),

          if (allMeds.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: Text('No medicines recorded in this case.')),
            )
          else if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allMeds.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final entry = allMeds[idx];
                final DoseMedicineModel m = entry['medicine'] as DoseMedicineModel;
                final int doseNum = entry['doseNumber'] as int;
                final DateTime? dt = entry['date'] as DateTime?;
                final String staff = entry['administeredBy'] as String;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : const Color(0xFFF9FAF7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Dose $doseNum',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              m.medicineName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: m.isStockItem
                                  ? AppColors.primary.withValues(alpha: 0.1)
                                  : AppColors.warningBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              m.isStockItem ? 'Stock' : 'Outside',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: m.isStockItem ? AppColors.primary : AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            '${m.dosage} ${m.unit} • ${m.route}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.textMutedDark : Colors.grey.shade700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            staff,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      if (dt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('dd MMM yyyy, hh:mm a').format(dt),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 900),
                child: DataTable(
                  headingRowHeight: 44,
                  dataRowMinHeight: 52,
                  dataRowMaxHeight: 58,
                  columns: const [
                    DataColumn(label: Text('Dose #', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Medicine Name', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Dosage', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Route', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Inventory / Outside', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Date & Time', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Administered By', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                  rows: allMeds.map((entry) {
                    final DoseMedicineModel m = entry['medicine'] as DoseMedicineModel;
                    final int doseNum = entry['doseNumber'] as int;
                    final DateTime? dt = entry['date'] as DateTime?;
                    final String staff = entry['administeredBy'] as String;

                    return DataRow(
                      cells: [
                        DataCell(Text('Dose $doseNum', style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(
                          Row(
                            children: [
                              Icon(
                                m.isStockItem ? PhosphorIconsRegular.package : PhosphorIconsRegular.pill,
                                size: 16,
                                color: m.isStockItem ? AppColors.primary : AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Text(m.medicineName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        DataCell(Text('${m.dosage} ${m.unit}')),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.cardDark : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(m.route, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          ),
                        ),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: m.isStockItem ? AppColors.primary.withValues(alpha: 0.1) : AppColors.warningBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              m.isStockItem ? 'Stock Item' : 'Outside Drug',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: m.isStockItem ? AppColors.primary : AppColors.warning,
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(dt != null ? DateFormat('dd MMM yyyy, hh:mm a').format(dt) : 'Immediate')),
                        DataCell(Text(staff)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
