import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:ayushka/app/core/values/app_colors.dart';
import 'package:ayushka/app/core/widgets/custom_button.dart';
import '../../controllers/milk_controller.dart';
import '../../models/milk_bulk_import_model.dart';

/// Animated modal dialog for uploading Milk Production Excel/CSV templates with live
/// byte progress, server processing state, result summary, and failed rows details.
class MilkBulkImportDialog extends StatefulWidget {
  final String fileName;
  final List<int> fileBytes;
  final MilkController controller;

  const MilkBulkImportDialog({
    super.key,
    required this.fileName,
    required this.fileBytes,
    required this.controller,
  });

  /// Static helper to display the modal dialog
  static Future<void> show({
    required BuildContext context,
    required String fileName,
    required List<int> fileBytes,
    required MilkController controller,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MilkBulkImportDialog(
        fileName: fileName,
        fileBytes: fileBytes,
        controller: controller,
      ),
    );
  }

  @override
  State<MilkBulkImportDialog> createState() => _MilkBulkImportDialogState();
}

class _MilkBulkImportDialogState extends State<MilkBulkImportDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );

    // Kick off upload immediately after widget is mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.executeUploadExcel(
        fileBytes: widget.fileBytes,
        fileName: widget.fileName,
      );
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = (screenWidth - 32).clamp(280.0, 560.0);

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
          final isUploading = widget.controller.isUploadingExcel.value;
          final isProcessing = widget.controller.isProcessingServer.value;
          final isSuccess = widget.controller.isUploadSuccess.value;
          final error = widget.controller.uploadError.value;
          final progress = widget.controller.uploadProgress.value;
          final uploadedBytes = widget.controller.uploadedBytes.value;
          final totalBytes = widget.controller.totalUploadBytes.value;
          final importedCount = widget.controller.importedCount.value;
          final failedCount = widget.controller.failedCount.value;
          final totalRows = widget.controller.totalRowsCount.value;
          final errors = widget.controller.importErrors;
          final serverMsg = widget.controller.uploadSuccessMessage.value;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(isDark, canDismiss: !isUploading && !isProcessing),
                const SizedBox(height: 20),
                if (error != null)
                  _buildErrorState(context, isDark, error)
                else if (isSuccess)
                  _buildSuccessState(
                    context,
                    isDark,
                    importedCount: importedCount,
                    failedCount: failedCount,
                    totalRows: totalRows,
                    errors: errors,
                    serverMessage: serverMsg,
                  )
                else if (isProcessing)
                  _buildProcessingState(context, isDark, totalBytes)
                else
                  _buildUploadingState(
                    context,
                    isDark,
                    progress,
                    uploadedBytes,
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
    final shiftName = widget.controller.productionShift.value.toLowerCase() == 'all'
        ? 'All Shifts'
        : widget.controller.productionShift.value.capitalizeFirst ?? widget.controller.productionShift.value;

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            PhosphorIconsRegular.fileXls,
            color: AppColors.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bulk Milk Production Import',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${widget.controller.selectedGaushalaName} • ${widget.controller.selectedDateDisplay} ($shiftName)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryLight,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
  // 1. UPLOADING STATE (Live Bytes Progress + Animation)
  // ---------------------------------------------------------------------------
  Widget _buildUploadingState(
    BuildContext context,
    bool isDark,
    double progress,
    int uploadedBytes,
    int totalBytes,
  ) {
    final percentInt = (progress * 100).toInt().clamp(0, 100);
    final uploadedStr = widget.controller.formatBytes(uploadedBytes);
    final totalStr = widget.controller.formatBytes(
      totalBytes > 0 ? totalBytes : widget.fileBytes.length,
    );

    return Column(
      children: [
        // File badge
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
              const Icon(PhosphorIconsRegular.paperclip, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.fileName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                totalStr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Animated Uploading Graphic
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, -6 * _pulseAnimation.value),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.1 + (0.1 * _pulseAnimation.value)),
                ),
                child: const Icon(
                  PhosphorIconsRegular.cloudArrowUp,
                  size: 34,
                  color: AppColors.primary,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        Text(
          'Uploading Milk Production Spreadsheet...',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Sending file to server ($uploadedStr of $totalStr)',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondaryLight,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),

        // Animated Progress Bar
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
        const SizedBox(height: 8),

        // Percentage & Bytes count row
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
              '$uploadedStr / $totalStr',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 2. SERVER PROCESSING STATE
  // ---------------------------------------------------------------------------
  Widget _buildProcessingState(BuildContext context, bool isDark, int totalBytes) {
    final totalStr = widget.controller.formatBytes(
      totalBytes > 0 ? totalBytes : widget.fileBytes.length,
    );

    return Column(
      children: [
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2E7D32).withValues(alpha: 0.12 + (0.1 * _pulseAnimation.value)),
              ),
              child: const Center(
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2E7D32)),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          'Processing & Importing Records...',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'The server received $totalStr and is verifying cattle tags, shifts, milking workers, and writing records to the database.',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondaryLight,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E261D) : const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF2E7D32)),
              SizedBox(width: 8),
              Text(
                '100% Uploaded • Awaiting database confirmation...',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3. SUCCESS / SUMMARY STATE
  // ---------------------------------------------------------------------------
  Widget _buildSuccessState(
    BuildContext context,
    bool isDark, {
    required int importedCount,
    required int failedCount,
    required int totalRows,
    required List<MilkImportErrorItem> errors,
    required String serverMessage,
  }) {
    final totalStr = widget.controller.formatBytes(widget.controller.totalUploadBytes.value);
    final hasFailed = failedCount > 0 || errors.isNotEmpty;
    final primaryColor = hasFailed ? const Color(0xFFE65100) : const Color(0xFF2E7D32);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Scale animated check or warning circle
        Center(
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            tween: Tween<double>(begin: 0.0, end: 1.0),
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withValues(alpha: 0.15),
                  ),
                  child: Center(
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryColor,
                      ),
                      child: Icon(
                        hasFailed ? Icons.warning_amber_rounded : Icons.check_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        Text(
          hasFailed ? 'Import Completed with Issues' : 'Import Successful!',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),

        if (serverMessage.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(
              serverMessage,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 16),

        // Prominent Metric Badges Row
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildCountBadge(
              icon: PhosphorIconsRegular.listNumbers,
              label: '$totalRows Total Rows',
              color: AppColors.primary,
              isDark: isDark,
            ),
            _buildCountBadge(
              icon: PhosphorIconsRegular.checkCircle,
              label: '$importedCount Imported',
              color: const Color(0xFF2E7D32),
              isDark: isDark,
            ),
            if (failedCount > 0)
              _buildCountBadge(
                icon: PhosphorIconsRegular.warningCircle,
                label: '$failedCount Failed',
                color: AppColors.error,
                isDark: isDark,
              ),
          ],
        ),
        const SizedBox(height: 18),

        // Summary details box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E261D) : const Color(0xFFF9FAF8),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              _buildSummaryRow(
                icon: PhosphorIconsRegular.fileXls,
                label: 'File Name',
                value: widget.fileName,
                isDark: isDark,
              ),
              const Divider(height: 14),
              _buildSummaryRow(
                icon: PhosphorIconsRegular.arrowUpRight,
                label: 'Uploaded Size',
                value: totalStr,
                isDark: isDark,
              ),
              const Divider(height: 14),
              _buildSummaryRow(
                icon: PhosphorIconsRegular.buildings,
                label: 'Gaushala',
                value: widget.controller.selectedGaushalaName,
                isDark: isDark,
              ),
            ],
          ),
        ),

        // Failed Rows Breakdown
        if (errors.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
              const SizedBox(width: 8),
              Text(
                'Failed Rows (${errors.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2A1B1B) : const Color(0xFFFFF5F5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              itemCount: errors.length,
              separatorBuilder: (context, index) => Divider(
                height: 10,
                color: AppColors.error.withValues(alpha: 0.15),
              ),
              itemBuilder: (ctx, index) {
                final err = errors[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Row ${err.row}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white12 : Colors.black12,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Tag: ${err.tagId}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        err.error,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.red.shade200 : AppColors.error,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],

        const SizedBox(height: 22),

        CustomButton(
          text: 'Done & View Milk Records',
          icon: Icons.check_circle_outline_rounded,
          width: double.infinity,
          height: 44,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildCountBadge({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondaryLight),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 4. ERROR STATE
  // ---------------------------------------------------------------------------
  Widget _buildErrorState(BuildContext context, bool isDark, String errorMessage) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.error.withValues(alpha: 0.12),
          ),
          child: const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 34,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Import Failed',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
          ),
          child: Text(
            errorMessage,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.error,
              height: 1.4,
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
                height: 42,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CustomButton(
                text: 'Retry',
                icon: Icons.refresh_rounded,
                height: 42,
                onPressed: () {
                  widget.controller.executeUploadExcel(
                    fileBytes: widget.fileBytes,
                    fileName: widget.fileName,
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
