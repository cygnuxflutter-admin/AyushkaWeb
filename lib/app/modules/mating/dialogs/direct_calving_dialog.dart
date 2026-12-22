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
import '../../../data/models/cow_model.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../mating_controller.dart';

/// Simple operator-friendly dialog to record a cow's delivery / calving directly
/// without requiring prior Heat or Mating records.
class DirectCalvingDialog extends StatefulWidget {
  final CowModel? preselectedCow;
  final VoidCallback? onSaved;

  const DirectCalvingDialog({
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
      builder: (ctx) => DirectCalvingDialog(
        preselectedCow: preselectedCow,
        onSaved: onSaved,
      ),
    );
  }

  @override
  State<DirectCalvingDialog> createState() => _DirectCalvingDialogState();
}

class _DirectCalvingDialogState extends State<DirectCalvingDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = Get.find<ApiService>();
  final GaushalaSessionService _gaushalaService = Get.find<GaushalaSessionService>();

  bool _isLoadingCows = false;
  bool _isSubmitting = false;

  List<CowModel> _femaleCows = [];
  CowModel? _selectedCow;
  DateTime _deliveryDate = DateTime.now();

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

  Future<void> _pickDeliveryDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate.isAfter(today) ? today : _deliveryDate,
      firstDate: today.subtract(const Duration(days: 365 * 2)),
      lastDate: today,
      helpText: 'SELECT DELIVERY / CALVING DATE',
    );
    if (picked != null) {
      setState(() => _deliveryDate = picked);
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
    final calvingDateStr = DateFormat('yyyy-MM-dd').format(_deliveryDate);
    final remarks = _remarksController.text.trim().isNotEmpty
        ? _remarksController.text.trim()
        : null;

    try {
      bool success = false;
      if (Get.isRegistered<MatingController>()) {
        success = await Get.find<MatingController>().recordDirectCalving(
          gaushalaId: gId.isNotEmpty ? gId : null,
          cowId: _selectedCow!.id,
          actualCalvingDate: calvingDateStr,
          remarks: remarks,
        );
      } else {
        final created = await _apiService.recordDirectCalving(
          gaushalaId: gId.isNotEmpty ? gId : null,
          cowId: _selectedCow!.id,
          actualCalvingDate: calvingDateStr,
          remarks: remarks,
        );
        CustomSnackbar.showSuccess(
          title: 'Success',
          message: 'Delivery / calving recorded for ${created.cowTagId}',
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
      title: 'Record Delivery (Direct)',
      maxWidth: 500,
      maxHeight: 560,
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
              color: const Color(0xFF0D9488).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              PhosphorIconsRegular.sparkle,
              color: Color(0xFF0D9488),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Record Delivery (Direct)',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Record calving directly without heat or mating entry',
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
                  // Info banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF0D9488).withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(PhosphorIconsRegular.info, size: 18, color: Color(0xFF0D9488)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'If this cow has an active Pregnant record, it will automatically be marked as Calved. Otherwise, a new direct delivery record is created.',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.teal.shade200 : const Color(0xFF0F766E),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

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

                  // 2. Delivery Date
                  Text(
                    'Delivery / Calving Date *',
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _pickDeliveryDate,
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
                          const Icon(PhosphorIconsRegular.calendarCheck, size: 18, color: Color(0xFF0D9488)),
                          const SizedBox(width: 10),
                          Text(
                            DateFormat('dd MMM yyyy').format(_deliveryDate),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          const Icon(Icons.edit_calendar_rounded, size: 16, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Remarks
                  CustomTextField(
                    controller: _remarksController,
                    label: 'Remarks (Optional)',
                    hint: 'Calf gender, health notes, etc.',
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
              text: _isSubmitting ? 'Saving...' : 'Record Delivery',
              icon: PhosphorIconsRegular.checkCircle,
              backgroundColor: const Color(0xFF0D9488),
              isLoading: _isSubmitting,
              onPressed: (_isSubmitting || _isLoadingCows) ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
