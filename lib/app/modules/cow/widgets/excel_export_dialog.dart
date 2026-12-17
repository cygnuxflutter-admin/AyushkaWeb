import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../cow_controller.dart';

/// Animated modal dialog for exporting cattle records to Excel (.xlsx)
/// with live byte counter, percentage indicator, download animation, and success badge.
class ExcelExportDialog extends StatefulWidget {
  final CowController controller;

  const ExcelExportDialog({
    super.key,
    required this.controller,
  });

  /// Static helper to display the animated export dialog
  static Future<void> show({
    required BuildContext context,
    required CowController controller,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExcelExportDialog(
        controller: controller,
      ),
    );
  }

  @override
  State<ExcelExportDialog> createState() => _ExcelExportDialogState();
}

class _ExcelExportDialogState extends State<ExcelExportDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );

    _bounceAnimation = Tween<double>(begin: -4.0, end: 6.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeInOut,
      ),
    );

    // Kick off export execution immediately after mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!widget.controller.isExportingExcel.value) {
        widget.controller.executeExportExcel();
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = (screenWidth - 32).clamp(280.0, 500.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(side: BorderSide.none),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: dialogWidth,
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Obx(() {
          final isExporting = widget.controller.isExportingExcel.value;
          final isSuccess = widget.controller.isExportSuccess.value;
          final error = widget.controller.exportError.value;
          final progress = widget.controller.exportProgress.value;
          final downloadedBytes = widget.controller.exportDownloadedBytes.value;
          final totalBytes = widget.controller.exportTotalBytes.value;
          final fileName = widget.controller.exportedFileName.value;
          final fileSize = widget.controller.exportedFileSize.value;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(isDark, canDismiss: !isExporting),
                const SizedBox(height: 18),
                if (error != null)
                  _buildErrorState(context, isDark, error)
                else if (isSuccess)
                  _buildSuccessState(context, isDark, fileName, fileSize)
                else
                  _buildExportingState(
                    context,
                    isDark,
                    progress,
                    downloadedBytes,
                    totalBytes,
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------------------------
  Widget _buildHeader(bool isDark, {required bool canDismiss}) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            PhosphorIconsRegular.fileArrowDown,
            size: 24,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Export Cattle Report',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Excel Spreadsheet (.xlsx)',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
        if (canDismiss)
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            color: AppColors.textSecondaryLight,
            splashRadius: 18,
            onPressed: () => Navigator.of(context).pop(),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // EXPORTING / DOWNLOADING STATE WITH ANIMATION & PERCENTAGE
  // ---------------------------------------------------------------------------
  Widget _buildExportingState(
    BuildContext context,
    bool isDark,
    double progress,
    int downloadedBytes,
    int totalBytes,
  ) {
    final percentInt = (progress * 100).toInt().clamp(0, 100);
    final downloadedStr = widget.controller.formatBytes(downloadedBytes);
    final totalStr = totalBytes > 0 ? widget.controller.formatBytes(totalBytes) : downloadedStr;
    final activeGaushala = widget.controller.activeGaushalaName;
    final totalRecords = widget.controller.filteredCows.length;

    return Column(
      children: [
        // Dataset context badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E261D) : const Color(0xFFF3F7F0),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(PhosphorIconsRegular.cow, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeGaushala,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$totalRecords records to be exported',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '.XLSX',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Animated Downloading Graphic with Pulse Rings and Bouncing Arrow
        AnimatedBuilder(
          animation: _animController,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Outer Pulse Ring
                Container(
                  width: 90 + (14 * _pulseAnimation.value),
                  height: 90 + (14 * _pulseAnimation.value),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(
                      alpha: (0.10 * (1.0 - _pulseAnimation.value)).clamp(0.0, 0.12),
                    ),
                  ),
                ),
                // Inner Glow Circle
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(
                      alpha: 0.12 + (0.08 * _pulseAnimation.value),
                    ),
                  ),
                ),
                // Bouncing Icon
                Transform.translate(
                  offset: Offset(0, _bounceAnimation.value),
                  child: const Icon(
                    PhosphorIconsRegular.cloudArrowDown,
                    size: 38,
                    color: AppColors.primary,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // Large Percentage Display
        Text(
          '$percentInt%',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),

        Text(
          totalBytes > 0 ? 'Exporting Cattle Records...' : 'Preparing Spreadsheet Data...',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          totalBytes > 0
              ? '$downloadedStr of $totalStr downloaded'
              : 'Streaming Excel file from server ($downloadedStr)...',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondaryLight,
          ),
        ),
        const SizedBox(height: 20),

        // Animated Gradient Progress Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                Container(
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                ),
                FractionallySizedBox(
                  widthFactor: progress > 0.02 ? progress : 0.02,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, Color(0xFF6B8E23)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Percentage & Bytes Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$percentInt% Completed',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            Text(
              totalBytes > 0 ? '$downloadedStr / $totalStr' : downloadedStr,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SUCCESS STATE
  // ---------------------------------------------------------------------------
  Widget _buildSuccessState(
    BuildContext context,
    bool isDark,
    String fileName,
    int fileSize,
  ) {
    final sizeStr = widget.controller.formatBytes(fileSize);
    final nowStr = DateFormat('hh:mm a, dd MMM yyyy').format(DateTime.now());

    return Column(
      children: [
        // Success Badge Animation
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
          ),
          child: const Icon(
            Icons.check_circle_rounded,
            size: 46,
            color: Color(0xFF2E7D32),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Export Completed!',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your cattle records have been exported and saved successfully.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondaryLight,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),

        // File Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E261D) : const Color(0xFFF3F7F0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.fileXls,
                    size: 22,
                    color: Color(0xFF2E7D32),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      fileName.isNotEmpty ? fileName : 'cattle_report.xlsx',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Size: $sizeStr',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                  Text(
                    nowStr,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Action Buttons
        CustomButton(
          text: 'Done',
          icon: Icons.check_rounded,
          height: 42,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // ERROR STATE
  // ---------------------------------------------------------------------------
  Widget _buildErrorState(BuildContext context, bool isDark, String error) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.error.withValues(alpha: 0.12),
          ),
          child: const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: AppColors.error,
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Export Failed',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 8),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.error.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Text(
            error,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.error,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: CustomButton(
                text: 'Cancel',
                variant: ButtonVariant.outlined,
                height: 40,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CustomButton(
                text: 'Try Again',
                icon: Icons.refresh_rounded,
                height: 40,
                onPressed: () {
                  widget.controller.executeExportExcel();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
