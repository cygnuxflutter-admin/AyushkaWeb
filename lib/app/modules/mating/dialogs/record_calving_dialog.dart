import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/utils/responsive_layout.dart';
import '../../../core/widgets/adaptive_dialog_frame.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../data/models/cow_mating_model.dart';
import '../mating_controller.dart';

/// Modal dialog to record successful Calving for a pregnant cow.
class RecordCalvingDialog extends StatefulWidget {
  final CowMatingModel mating;

  const RecordCalvingDialog({
    super.key,
    required this.mating,
  });

  static Future<bool?> show(BuildContext context, CowMatingModel mating) {
    return showAppAdaptiveDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => RecordCalvingDialog(mating: mating),
    );
  }

  @override
  State<RecordCalvingDialog> createState() => _RecordCalvingDialogState();
}

class _RecordCalvingDialogState extends State<RecordCalvingDialog> {
  final _formKey = GlobalKey<FormState>();
  final MatingController _matingController = Get.isRegistered<MatingController>()
      ? Get.find<MatingController>()
      : Get.put(MatingController());

  bool _isSubmitting = false;
  DateTime _calvingDate = DateTime.now();
  final TextEditingController _remarksController = TextEditingController(
    text: 'Healthy calf born. Normal unassisted delivery.',
  );

  @override
  void initState() {
    super.initState();
    // Default to expected calving date if reached, otherwise today
    if (widget.mating.expectedCalvingDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final exp = DateTime(
        widget.mating.expectedCalvingDate!.year,
        widget.mating.expectedCalvingDate!.month,
        widget.mating.expectedCalvingDate!.day,
      );
      if (!exp.isAfter(today)) {
        _calvingDate = exp;
      }
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final matingDate = widget.mating.matingDate != null
        ? DateTime(widget.mating.matingDate!.year, widget.mating.matingDate!.month, widget.mating.matingDate!.day)
        : null;

    final minAllowed = matingDate != null
        ? matingDate.add(const Duration(days: 1))
        : today.subtract(const Duration(days: 365));
    final firstDate = minAllowed.isBefore(today) ? minAllowed : today;
    final lastDate = today;

    final initial = _calvingDate.isBefore(firstDate)
        ? firstDate
        : (_calvingDate.isAfter(lastDate) ? lastDate : _calvingDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'SELECT ACTUAL CALVING DATE',
    );
    if (picked != null) {
      setState(() => _calvingDate = picked);
    }
  }

  Future<bool> _showGestationConfirmationDialog(int gestationDays) async {
    final isEarly = gestationDays < CowMatingModel.normalGestationMinDays;
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(PhosphorIconsRegular.warning, color: Colors.amber, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isEarly ? 'Pre-Term Calving Confirmation' : 'Post-Term Calving Confirmation',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recorded gestation is $gestationDays days (Fixed standard is ~282 days, normal full-term window is 270–295 days).',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 10),
              Text(
                isEarly
                    ? 'This delivery is considered pre-term ($gestationDays days < 270 days). Please confirm the newborn calf condition.'
                    : 'This delivery is post-term / overdue ($gestationDays days > 295 days). Please confirm if this delivery date is accurate.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Review Date'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Confirm & Record'),
            ),
          ],
        );
      },
    );
    return res ?? false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // 1. Status Check: Cow must be confirmed pregnant
    if (!widget.mating.isPregnant) {
      CustomSnackbar.showError(
        title: 'Cow Not Pregnant',
        message: 'Calving can only be recorded for cows confirmed Pregnant (PD Positive). Current status is ${widget.mating.status.label}.',
      );
      return;
    }

    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final calvingDay = DateTime(_calvingDate.year, _calvingDate.month, _calvingDate.day);

    // 2. Future date check
    if (calvingDay.isAfter(todayEnd)) {
      CustomSnackbar.showError(
        title: 'Invalid Calving Date',
        message: 'Actual calving date cannot be in the future.',
      );
      return;
    }

    // 3. Mating date & fixed gestation period checks
    if (widget.mating.matingDate != null) {
      final matingDay = DateTime(
        widget.mating.matingDate!.year,
        widget.mating.matingDate!.month,
        widget.mating.matingDate!.day,
      );

      if (calvingDay.isBefore(matingDay) || DateUtils.isSameDay(calvingDay, matingDay)) {
        CustomSnackbar.showError(
          title: 'Invalid Calving Date',
          message: 'Calving date cannot be on or before the mating date (${DateFormat('dd MMM yyyy').format(matingDay)}).',
        );
        return;
      }

      final gestationDays = calvingDay.difference(matingDay).inDays;

      // 3.1 Minimum viable gestation: < 260 days cannot be a full-term calving
      if (gestationDays < CowMatingModel.minViableGestationDays) {
        CustomSnackbar.showError(
          title: 'Fixed Gestation Validation Failed ($gestationDays Days)',
          message: 'Bovine gestation period is fixed at ~282 days (normal delivery window is 270–295 days). A delivery at only $gestationDays days cannot result in a viable full-term calving. For early pregnancy loss, please update mating status to Aborted / Loss.',
        );
        return;
      }

      // 3.2 Maximum gestation limit: > 305 days exceeds biological bounds
      if (gestationDays > CowMatingModel.maxGestationLimitDays) {
        CustomSnackbar.showError(
          title: 'Fixed Gestation Validation Failed ($gestationDays Days)',
          message: 'Calving date exceeds the fixed bovine gestation limit of 305 days ($gestationDays days recorded). Fixed standard is ~282 days (Expected: ${widget.mating.formattedExpectedCalvingDate}). Please verify the actual calving date.',
        );
        return;
      }

      // 3.3 Confirmation if outside normal 270-295 days window
      if (gestationDays < CowMatingModel.normalGestationMinDays || gestationDays > CowMatingModel.normalGestationMaxDays) {
        final confirmed = await _showGestationConfirmationDialog(gestationDays);
        if (!confirmed) return;
      }
    }

    // 4. Pregnancy diagnosis check date comparison
    if (widget.mating.pdDate != null) {
      final pdDay = DateTime(
        widget.mating.pdDate!.year,
        widget.mating.pdDate!.month,
        widget.mating.pdDate!.day,
      );
      if (calvingDay.isBefore(pdDay)) {
        CustomSnackbar.showError(
          title: 'Invalid Date Sequence',
          message: 'Calving date cannot be before the Pregnancy Diagnosis examination date (${DateFormat('dd MMM yyyy').format(pdDay)}).',
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    final success = await _matingController.recordCalving(
      widget.mating.id,
      actualCalvingDate: DateFormat('yyyy-MM-dd').format(_calvingDate),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMobile = ResponsiveLayout.isMobile(context);

    int? selectedGestationDays;
    if (widget.mating.matingDate != null) {
      selectedGestationDays = _calvingDate.difference(DateTime(
        widget.mating.matingDate!.year,
        widget.mating.matingDate!.month,
        widget.mating.matingDate!.day,
      )).inDays;
    }

    final isGestationValid = selectedGestationDays != null &&
        selectedGestationDays >= CowMatingModel.minViableGestationDays &&
        selectedGestationDays <= CowMatingModel.maxGestationLimitDays;
    final isOptimalWindow = selectedGestationDays != null &&
        selectedGestationDays >= CowMatingModel.normalGestationMinDays &&
        selectedGestationDays <= CowMatingModel.normalGestationMaxDays;

    final headerWidget = Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: isMobile ? 14 : 18),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0D9488).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              PhosphorIconsRegular.sparkle,
              color: Color(0xFF0D9488),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Record Calving Event',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cow: ${widget.mating.cowTagId} • Expected: ${widget.mating.formattedExpectedCalvingDate}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
            splashRadius: 20,
          ),
        ],
      ),
    );

    return Form(
      key: _formKey,
      child: AdaptiveDialogFrame(
        title: 'Record Calving Event',
        header: headerWidget,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Fixed Gestation Timeline & Real-time Validation Card
                    if (widget.mating.matingDate != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isOptimalWindow
                              ? const Color(0xFF0D9488).withValues(alpha: 0.08)
                              : (isGestationValid
                                  ? Colors.amber.withValues(alpha: 0.1)
                                  : Colors.red.withValues(alpha: 0.1)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isOptimalWindow
                                ? const Color(0xFF0D9488).withValues(alpha: 0.35)
                                : (isGestationValid ? Colors.amber.shade400 : Colors.red.shade300),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isOptimalWindow
                                      ? PhosphorIconsRegular.sparkle
                                      : (isGestationValid ? PhosphorIconsRegular.warning : PhosphorIconsRegular.warningCircle),
                                  color: isOptimalWindow
                                      ? const Color(0xFF0D9488)
                                      : (isGestationValid ? Colors.amber.shade800 : Colors.red.shade700),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Fixed Bovine Gestation Validation',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isOptimalWindow
                                          ? const Color(0xFF0D9488)
                                          : (isGestationValid ? Colors.amber.shade900 : Colors.red.shade800),
                                    ),
                                  ),
                                ),
                                if (selectedGestationDays != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isOptimalWindow
                                          ? const Color(0xFF0D9488)
                                          : (isGestationValid ? Colors.amber.shade700 : Colors.red.shade600),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '$selectedGestationDays Days',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Mating Date',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        widget.mating.formattedMatingDate,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  height: 32,
                                  width: 1,
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Fixed Standard (~282d)',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        widget.mating.formattedExpectedCalvingDate,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: Color(0xFF0D9488),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.black26 : Colors.white60),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    PhosphorIconsRegular.info,
                                    size: 14,
                                    color: isDark ? Colors.white70 : Colors.black87,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      selectedGestationDays == null
                                          ? 'Standard cow gestation is fixed at ~282 days (viable window: 270–295 days).'
                                          : (selectedGestationDays < CowMatingModel.minViableGestationDays
                                              ? 'Invalid: $selectedGestationDays days is too early for a full-term viable calving. Normal gestation is fixed at ~282 days. Record as Aborted instead.'
                                              : (selectedGestationDays < CowMatingModel.normalGestationMinDays
                                                  ? 'Pre-term: $selectedGestationDays days is viable but below standard window (270–295d).'
                                                  : (selectedGestationDays <= CowMatingModel.normalGestationMaxDays
                                                      ? 'Optimal full-term delivery matching fixed gestation duration (~282 days).'
                                                      : (selectedGestationDays <= CowMatingModel.maxGestationLimitDays
                                                          ? 'Post-term: $selectedGestationDays days is overdue but within biological threshold (max 305d).'
                                                          : 'Invalid: $selectedGestationDays days exceeds maximum biological gestation limit (305d).')))),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark ? Colors.white70 : Colors.black87,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Calving Date Picker
                    Text(
                      'Actual Calving Date *',
                      style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(PhosphorIconsRegular.calendar, size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(DateFormat('dd MMM yyyy').format(_calvingDate)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Delivery & Calf Remarks
                    CustomTextField(
                      controller: _remarksController,
                      label: 'Delivery & Calf Details',
                      hint: 'e.g. Healthy female calf born, weight 22kg, unassisted delivery.',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // Information Notice
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF0D9488).withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(PhosphorIconsRegular.info, color: Color(0xFF0D9488), size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Automated Lifecycle Update: Submitting calving marks this mating cycle as CALVED and updates the cow\'s breeding status to CALVED.',
                              style: TextStyle(fontSize: 12, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isMobile) ...[
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CustomButton(
                              text: 'Record Calving',
                              icon: PhosphorIconsRegular.check,
                              isLoading: _isSubmitting,
                              onPressed: _submit,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
        footer: isMobile
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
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
                      text: 'Record Calving',
                      icon: PhosphorIconsRegular.check,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
