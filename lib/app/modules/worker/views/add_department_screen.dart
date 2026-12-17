import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../department_controller.dart';

/// Full-screen mobile page for creating a new Department.
class AddDepartmentScreen extends StatefulWidget {
  final VoidCallback? onSuccess;

  const AddDepartmentScreen({super.key, this.onSuccess});

  @override
  State<AddDepartmentScreen> createState() => _AddDepartmentScreenState();
}

class _AddDepartmentScreenState extends State<AddDepartmentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _descController;
  final DepartmentController controller = Get.find<DepartmentController>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _codeController = TextEditingController();
    _descController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await controller.createDepartment(
      departmentName: _nameController.text.trim(),
      departmentCode: _codeController.text.trim().toUpperCase(),
      description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
    );

    if (success && mounted) {
      widget.onSuccess?.call();
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Department Created',
        message: 'Department "${_nameController.text.trim()}" was created successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Add Department',
        icon: PhosphorIconsRegular.buildings,
        headerIconColor: AppColors.primary,
        subtitle: 'Define a work department or duty team within the Gaushala.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Department',
        onSave: _handleSave,
        children: [
          CustomTextField(
            label: 'Department Name *',
            hint: 'e.g. Milking Staff, Veterinary, Cleaning',
            controller: _nameController,
            prefixIcon: const Icon(Icons.business_rounded, size: 18),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Department name is required' : null,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Department Code *',
            hint: 'e.g. MILK, VET, CLEAN',
            controller: _codeController,
            isUpperCase: true,
            prefixIcon: const Icon(Icons.tag_rounded, size: 18),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Code is required' : null,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Description (Optional)',
            hint: 'Describe department scope and responsibilities',
            controller: _descController,
            maxLines: 2,
            prefixIcon: const Icon(Icons.description_outlined, size: 18),
          ),
        ],
      ),
    );
  }
}
