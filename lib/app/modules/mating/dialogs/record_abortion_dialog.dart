import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/utils/responsive_layout.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/adaptive_dialog_frame.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../data/models/cow_mating_model.dart';
import '../mating_controller.dart';

/// Modal dialog to record an abortion / pregnancy loss for a mating record
/// with status PREGNANT or PENDING_PD.
class RecordAbortionDialog extends StatefulWidget {
  final CowMatingModel mating;

  const RecordAbortionDialog({
    super.key,
    required this.mating,
  });

  static Future<bool?> show(BuildContext context, CowMatingModel mating) {
    return showAppAdaptiveDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => RecordAbortionDialog(mating: mating),
    );
  }

  @override
  State<RecordAbortionDialog> createState() => _RecordAbortionDialogState();
}

class _RecordAbortionDialogState extends State<RecordAbortionDialog> {
  final _formKey = GlobalKey<FormState>();
  final MatingController _matingController =
      Get.isRegistered<MatingController>()
          ? Get.find<MatingController>()
          : Get.put(MatingController());

  bool _isSubmitting = false;
  DateTime _abortionDate = DateTime.now();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final matingDate = widget.mating.matingDate != null
        ? DateTime(
            widget.mating.matingDate!.year,
            widget.mating.matingDate!.month,
            widget.mating.matingDate!.day,
          )
        : null;

    final minAllowed = matingDate ?? today.subtract(const Duration(days: 365));
    final firstDate = minAllowed.isBefore(today) ? minAllowed : today;
    final lastDate = today;

    final initial = _abortionDate.isBefore(firstDate)
        ? firstDate
        : (_abortionDate.isAfter(lastDate) ? lastDate : _abortionDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'SELECT ABORTION DATE',
    );
    if (picked != null) {
      setState(() => _abortionDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!widget.mating.isPregnant && !widget.mating.isPendingPD) {
      CustomSnackbar.showError(
        title: 'Invalid Mating Status',
        message:
            'Abortion can only be recorded for Pregnant or Pending PD matings. Current status is ${widget.mating.status.label}.',
      );
      return;
    }

    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final selectedDay =
        DateTime(_abortionDate.year, _abortionDate.month, _abortionDate.day);

    if (selectedDay.isAfter(todayEnd)) {
      CustomSnackbar.showError(
        title: 'Invalid Date',
        message: 'Abortion date cannot be in the future.',
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final success = await _matingController.recordAbortion(
      widget.mating.id,
      abortionDate: DateFormat('yyyy-MM-dd').format(_abortionDate),
      abortionReason: _reasonController.text.trim().isNotEmpty
          ? _reasonController.text.trim()
          : null,
      remarks: _remarksController.text.trim().isNotEmpty
          ? _remarksController.text.trim()
          : null,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = ResponsiveLayout.isMobile(context);

    const accentColor = Color(0xFFEA580C);

    final headerWidget = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 24,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        border: Border(
          bottom: BorderSide(
            color: accentColor.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              PhosphorIconsRegular.prohibit,
              color: accentColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Record Abortion / Loss',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cow ${widget.mating.cowTagId}'
                  '${widget.mating.cowCalfName?.isNotEmpty == true ? ' • ${widget.mating.cowCalfName}' : ''}'
                  ' • Status: ${widget.mating.status.label}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Close',
          ),
        ],
      ),
    );

    final footerWidget = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 24,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.grey.shade50,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          CustomButton(
            text: 'Confirm & Record Abortion',
            icon: PhosphorIconsRegular.checkCircle,
            backgroundColor: accentColor,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
    );

    return Form(
      key: _formKey,
      child: AdaptiveDialogFrame(
        title: 'Record Abortion / Loss',
        header: headerWidget,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warningCircle,
                      color: accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Recording an abortion will mark this mating record as ABORTED. Please verify the date and enter any veterinary reason or remarks.',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Abortion Date (YYYY-MM-DD)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _isSubmitting ? null : _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        PhosphorIconsRegular.calendar,
                        size: 18,
                        color: accentColor,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        DateFormat('yyyy-MM-dd').format(_abortionDate),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Change Date',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              CustomTextField(
                label: 'Abortion Reason (Optional)',
                hint: 'e.g., Early embryonic loss, infection, trauma',
                controller: _reasonController,
                prefixIcon: const Icon(PhosphorIconsRegular.notePencil, size: 18),
              ),
              const SizedBox(height: 18),
              CustomTextField(
                label: 'Veterinary Remarks (Optional)',
                hint: 'Optional veterinary observations or follow-up notes',
                controller: _remarksController,
                maxLines: 3,
              ),
            ],
          ),
        ),
        footer: footerWidget,
      ),
    );
  }
}
