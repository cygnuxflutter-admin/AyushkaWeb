import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/utils/responsive_layout.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/adaptive_dialog_frame.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_loader.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../data/models/cow_mating_model.dart';
import '../../../data/models/cow_model.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../mating_controller.dart';

/// Simple operator-friendly dialog to record a cow's pregnancy directly
/// without requiring prior Heat or Mating records.
class DirectPregnancyDialog extends StatefulWidget {
  final CowModel? preselectedCow;
  final VoidCallback? onSaved;

  const DirectPregnancyDialog({
    super.key,
    this.preselectedCow,
    this.onSaved,
  });

  static Future<bool?> show(
    BuildContext context, {
    CowModel? preselectedCow,
    VoidCallback? onSaved,
  }) {
    return showAppAdaptiveDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DirectPregnancyDialog(
        preselectedCow: preselectedCow,
        onSaved: onSaved,
      ),
    );
  }

  @override
  State<DirectPregnancyDialog> createState() => _DirectPregnancyDialogState();
}

class _DirectPregnancyDialogState extends State<DirectPregnancyDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = Get.find<ApiService>();
  final GaushalaSessionService _gaushalaService = Get.find<GaushalaSessionService>();

  bool _isLoadingCows = false;
  bool _isSubmitting = false;

  List<CowModel> _femaleCows = [];
  CowModel? _selectedCow;

  /// true = user picks approximate months pregnant (1-9), false = exact date
  bool _useApproximateMonths = true;
  int _pregnancyMonths = 3;
  DateTime _pregnancyDate = DateTime.now();
  DateTime? _expectedCalvingDate;

  final TextEditingController _performedByController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedCow = widget.preselectedCow;
    if (_selectedCow == null) {
      _loadFemaleCows();
    } else {
      _femaleCows = [_selectedCow!];
    }
  }

  @override
  void dispose() {
    _performedByController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _loadFemaleCows() async {
    final gId = _gaushalaService.selectedGaushalaId;
    if (gId.isEmpty) return;

    try {
      setState(() => _isLoadingCows = true);
      final cowsResponse = await _apiService.getCows(gaushalaId: gId, gender: 'female');
      if (mounted) {
        setState(() {
          _femaleCows = cowsResponse.female.where((c) => !c.isDead && !c.isDeleted).toList();
          if (_selectedCow != null) {
            _selectedCow = _femaleCows.firstWhereOrNull((c) => c.id == _selectedCow!.id) ??
                _selectedCow;
          }
          _isLoadingCows = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingCows = false);
    }
  }

  DateTime get _estimatedPregnancyStartDate {
    if (!_useApproximateMonths) return _pregnancyDate;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: _pregnancyMonths * 30));
  }

  DateTime get _estimatedExpectedCalvingDate {
    return _expectedCalvingDate ??
        _estimatedPregnancyStartDate.add(
          const Duration(days: CowMatingModel.fixedStandardGestationDays),
        );
  }

  Future<void> _pickPregnancyDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _pregnancyDate.isAfter(today) ? today : _pregnancyDate,
      firstDate: today.subtract(const Duration(days: 320)),
      lastDate: today,
      helpText: 'SELECT PREGNANCY DATE',
    );
    if (picked != null) {
      setState(() => _pregnancyDate = picked);
    }
  }

  Future<void> _pickExpectedCalvingDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _estimatedExpectedCalvingDate.isBefore(today)
        ? today
        : _estimatedExpectedCalvingDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today.subtract(const Duration(days: 30)),
      lastDate: today.add(const Duration(days: 320)),
      helpText: 'SELECT EXPECTED CALVING DATE (OPTIONAL)',
    );
    if (picked != null) {
      setState(() => _expectedCalvingDate = picked);
    }
  }

  String _extractError(dynamic e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.message != null && e.message!.isNotEmpty) {
        return e.message!;
      }
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    if (_selectedCow == null) {
      CustomSnackbar.showWarning(
        title: 'Select Cow',
        message: 'Please select a female cow first.',
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);

    final gId = _selectedCow?.gaushala?.id ?? _gaushalaService.selectedGaushalaId;
    final pregDateStr = _useApproximateMonths
        ? null
        : DateFormat('yyyy-MM-dd').format(_pregnancyDate);
    final pregMonths = _useApproximateMonths ? _pregnancyMonths : null;
    final expCalvingStr = _expectedCalvingDate != null
        ? DateFormat('yyyy-MM-dd').format(_expectedCalvingDate!)
        : null;
    final performedBy = _performedByController.text.trim().isNotEmpty
        ? _performedByController.text.trim()
        : null;
    final remarks = _remarksController.text.trim().isNotEmpty
        ? _remarksController.text.trim()
        : null;

    try {
      bool success = false;
      if (Get.isRegistered<MatingController>()) {
        success = await Get.find<MatingController>().recordDirectPregnancy(
          gaushalaId: gId.isNotEmpty ? gId : null,
          cowId: _selectedCow!.id,
          pregnancyDate: pregDateStr,
          pregnancyMonths: pregMonths,
          expectedCalvingDate: expCalvingStr,
          pdPerformedBy: performedBy,
          remarks: remarks,
        );
      } else {
        final created = await _apiService.recordDirectPregnancy(
          gaushalaId: gId.isNotEmpty ? gId : null,
          cowId: _selectedCow!.id,
          pregnancyDate: pregDateStr,
          pregnancyMonths: pregMonths,
          expectedCalvingDate: expCalvingStr,
          pdPerformedBy: performedBy,
          remarks: remarks,
        );
        CustomSnackbar.showSuccess(
          title: 'Success',
          message: 'Pregnancy recorded for ${created.cowTagId}',
        );
        success = true;
      }

      if (success && mounted) {
        widget.onSaved?.call();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Error',
        message: _extractError(e),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMobile = ResponsiveLayout.isMobile(context);
    final isCowLocked = widget.preselectedCow != null;

    return AdaptiveDialogFrame(
      title: 'Add Pregnancy (Direct)',
      maxWidth: 540,
      header: Container(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 16),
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
              color: const Color(0xFF10B981).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              PhosphorIconsRegular.heartStraight,
              color: Color(0xFF10B981),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Pregnancy (Direct)',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Record pregnancy directly without heat or mating entry',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      ),
      body: Form(
        key: _formKey,
        child: _isLoadingCows
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CustomInlineLoader(size: 28)),
              )
            : SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  // 1. Female Cow Selector
                  Text(
                    'Female Cow *',
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  if (isCowLocked)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(PhosphorIconsRegular.cow, size: 18, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${_selectedCow!.tagId}${_selectedCow!.calfName?.isNotEmpty == true ? ' (${_selectedCow!.calfName})' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    CustomDropdownSearch<CowModel>(
                      hint: 'Search female cow by Tag ID or Name...',
                      prefixIcon: PhosphorIconsRegular.cow,
                      items: _femaleCows,
                      selectedItem: _selectedCow,
                      itemAsString: (c) =>
                          '${c.tagId}${c.calfName?.isNotEmpty == true ? ' (${c.calfName})' : ''}',
                      compareFn: (a, b) => a.id == b.id,
                      onChanged: (val) => setState(() => _selectedCow = val),
                      showClearButton: true,
                      onClear: () => setState(() => _selectedCow = null),
                    ),
                  const SizedBox(height: 16),

                  // 2. Input mode toggle: Approximate Months vs Exact Date
                  Text(
                    'How do you want to enter pregnancy?',
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeChoiceChip(
                          label: 'Approx. Months',
                          icon: PhosphorIconsRegular.clock,
                          selected: _useApproximateMonths,
                          onTap: () => setState(() => _useApproximateMonths = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeChoiceChip(
                          label: 'Exact Date',
                          icon: PhosphorIconsRegular.calendar,
                          selected: !_useApproximateMonths,
                          onTap: () => setState(() => _useApproximateMonths = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_useApproximateMonths) ...[
                    Text(
                      'Approximate Months Pregnant *',
                      style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(9, (index) {
                        final month = index + 1;
                        final isSelected = _pregnancyMonths == month;
                        return ChoiceChip(
                          label: Text('$month ${month == 1 ? 'Month' : 'Months'}'),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primary
                                : (isDark ? AppColors.borderDark : AppColors.borderLight),
                          ),
                          onSelected: (_) => setState(() => _pregnancyMonths = month),
                        );
                      }),
                    ),
                  ] else ...[
                    Text(
                      'Pregnancy Date *',
                      style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickPregnancyDate,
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
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('dd MMM yyyy').format(_pregnancyDate),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            const Icon(Icons.edit_calendar_rounded, size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // 3. Optional Expected Calving Date (with auto-estimate preview)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Expected Calving Date (Optional)',
                        style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (_expectedCalvingDate != null)
                        TextButton(
                          onPressed: () => setState(() => _expectedCalvingDate = null),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Reset Auto', style: TextStyle(fontSize: 11)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _pickExpectedCalvingDate,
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
                          const Icon(PhosphorIconsRegular.baby, size: 18, color: Color(0xFF0D9488)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _expectedCalvingDate != null
                                  ? DateFormat('dd MMM yyyy').format(_expectedCalvingDate!)
                                  : 'Auto (~${DateFormat('dd MMM yyyy').format(_estimatedExpectedCalvingDate)})',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: _expectedCalvingDate != null
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: _expectedCalvingDate != null
                                    ? null
                                    : (isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight),
                              ),
                            ),
                          ),
                          const Icon(Icons.edit_calendar_rounded, size: 16, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Doctor / Performed By (Optional)
                  CustomTextField(
                    controller: _performedByController,
                    label: 'Doctor / Examined By (Optional)',
                    hint: 'e.g. Dr. Patel or Vet Officer',
                    prefixIcon: const Icon(PhosphorIconsRegular.stethoscope, size: 18),
                  ),
                  const SizedBox(height: 14),

                  // 5. Remarks (Optional)
                  CustomTextField(
                    controller: _remarksController,
                    label: 'Remarks (Optional)',
                    hint: 'Any notes about pregnancy...',
                    prefixIcon: const Icon(PhosphorIconsRegular.notepad, size: 18),
                    maxLines: 2,
                  ),
                ],
              ),
              ),
      ),
      footer: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 14,
        ),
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
            CustomButton(
              text: 'Cancel',
              variant: ButtonVariant.outlined,
              onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
            ),
            const SizedBox(width: 12),
            CustomButton(
              text: _isSubmitting ? 'Saving...' : 'Save Pregnancy',
              icon: PhosphorIconsRegular.checkCircle,
              isLoading: _isSubmitting,
              onPressed: (_isSubmitting || _isLoadingCows) ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeChoiceChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChoiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : (isDark ? AppColors.cardDark : AppColors.cardLight),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? AppColors.primary : Colors.grey),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? AppColors.primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
