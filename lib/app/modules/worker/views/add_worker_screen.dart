import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../../../data/models/department_model.dart';
import '../../../data/models/gaushala_model.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../department_controller.dart';
import '../worker_controller.dart';

/// Full-screen mobile page for creating a new Worker.
class AddWorkerScreen extends StatefulWidget {
  const AddWorkerScreen({super.key});

  @override
  State<AddWorkerScreen> createState() => _AddWorkerScreenState();
}

class _AddWorkerScreenState extends State<AddWorkerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final WorkerController controller = Get.find<WorkerController>();
  late final DepartmentController deptCtrl;

  late final Rxn<GaushalaModel> _selectedGaushala;
  late final Rxn<DepartmentModel> _selectedDept;
  final Rx<DateTime> _joiningDate = DateTime.now().obs;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();

    deptCtrl = Get.find<DepartmentController>();

    final sessionService = Get.find<GaushalaSessionService>();
    final initialGaushala = sessionService.getUserDefaultGaushala() ?? sessionService.selectedGaushala.value;
    _selectedGaushala = Rxn<GaushalaModel>(initialGaushala);

    final gIdToFetch = _selectedGaushala.value?.id ?? controller.currentGaushalaId;
    if (gIdToFetch.isNotEmpty) {
      deptCtrl.fetchDepartments(gaushalaId: gIdToFetch);
    }

    DepartmentModel? initialDept;
    if (controller.selectedDepartmentFilter.value != null) {
      initialDept = deptCtrl.departments.firstWhereOrNull((d) => d.id == controller.selectedDepartmentFilter.value);
    }
    if (initialDept == null && deptCtrl.departments.isNotEmpty) {
      initialDept = deptCtrl.departments.first;
    }
    _selectedDept = Rxn<DepartmentModel>(initialDept);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedGaushala.value == null) {
      CustomSnackbar.showError(title: 'Validation Error', message: 'Please select a gaushala');
      return;
    }
    if (_selectedDept.value == null) {
      CustomSnackbar.showError(title: 'Validation Error', message: 'Please select a department');
      return;
    }

    final success = await controller.createWorker(
      name: _nameController.text.trim(),
      gaushalaId: _selectedGaushala.value!.id,
      departmentId: _selectedDept.value!.id,
      joiningDate: _joiningDate.value,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Worker Created',
        message: 'Worker "${_nameController.text.trim()}" was created successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(
      () => MobileEditScaffold(
        title: 'Add New Worker',
        icon: PhosphorIconsRegular.userPlus,
        headerIconColor: AppColors.primary,
        subtitle: 'Register a new farm worker or labor staff in Gaushala operations.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Worker',
        onSave: _handleSave,
        children: [
          // Gaushala Dropdown
          Obx(() {
            return CustomDropdownSearch<GaushalaModel>(
              label: 'Gaushala',
              isRequired: true,
              enabled: controller.isSuperAdmin,
              hint: 'Select Gaushala',
              prefixIcon: Icons.storefront_outlined,
              selectedItem: _selectedGaushala.value,
              items: Get.find<GaushalaSessionService>().gaushalas.toList(),
              itemAsString: (g) => g.gaushalaName,
              compareFn: (g1, g2) => g1.id == g2.id,
              searchable: true,
              searchHint: 'Search Gaushala...',
              onChanged: (g) {
                _selectedGaushala.value = g;
                if (g != null) {
                  deptCtrl.fetchDepartments(gaushalaId: g.id);
                  _selectedDept.value = null;
                }
              },
              validator: (g) => g == null && _selectedGaushala.value == null ? 'Please select a gaushala' : null,
            );
          }),
          const SizedBox(height: 16),

          // Worker Name
          CustomTextField(
            label: 'Worker Full Name *',
            hint: 'e.g. Ramesh Patel',
            controller: _nameController,
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Worker name is required' : null,
          ),
          const SizedBox(height: 16),

          // Department Dropdown
          Obx(() {
            return CustomDropdownSearch<DepartmentModel>(
              label: 'Department',
              isRequired: true,
              hint: 'Select Department',
              prefixIcon: Icons.apartment_rounded,
              selectedItem: _selectedDept.value,
              items: deptCtrl.departments.toList(),
              itemAsString: (d) => '${d.departmentName} (${d.departmentCode})',
              compareFn: (d1, d2) => d1.id == d2.id,
              searchable: true,
              searchHint: 'Search department...',
              onChanged: (d) => _selectedDept.value = d,
              validator: (d) => d == null && _selectedDept.value == null ? 'Please select a department' : null,
            );
          }),
          const SizedBox(height: 16),

          // Joining Date
          const Text('Joining Date', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Obx(
            () => InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _joiningDate.value,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  _joiningDate.value = picked;
                }
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Text(
                      DateFormat('dd MMM yyyy').format(_joiningDate.value),
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
