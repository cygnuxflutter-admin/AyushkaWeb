import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../role_controller.dart';

/// Full-screen mobile page for creating a new Role.
class AddRoleScreen extends StatefulWidget {
  const AddRoleScreen({super.key});

  @override
  State<AddRoleScreen> createState() => _AddRoleScreenState();
}

class _AddRoleScreenState extends State<AddRoleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final RoleController controller = Get.find<RoleController>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    final success = await controller.createRole(name);
    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Role Created',
        message: 'Role "$name" was added successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Add New Role',
        icon: PhosphorIconsRegular.shieldCheck,
        headerIconColor: AppColors.primary,
        subtitle: 'Define a new administrative or staff role for farm management.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Role',
        onSave: _handleSave,
        children: [
          CustomTextField(
            controller: _nameController,
            label: 'Role Name *',
            hint: 'e.g. Manager, Doctor, Supervisor',
            prefixIcon: const Icon(Icons.badge_outlined, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Role name is required';
              }
              if (val.trim().length < 2) {
                return 'Role name must be at least 2 characters';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
