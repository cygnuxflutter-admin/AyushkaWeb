import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../../../data/models/user_model.dart';
import '../user_controller.dart';

/// Full-screen mobile page for changing a user's password.
class ChangePasswordScreen extends StatefulWidget {
  final UserModel user;

  const ChangePasswordScreen({super.key, required this.user});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _passwordController;
  final UserController controller = Get.find<UserController>();

  @override
  void initState() {
    super.initState();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await controller.changePassword(
      userId: widget.user.id,
      newPassword: _passwordController.text.trim(),
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Password Changed',
        message: 'Password for "${widget.user.name}" updated successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Change Password',
        icon: Icons.lock_reset_rounded,
        headerIconColor: AppColors.warning,
        subtitle: 'Update credentials for ${widget.user.name} (${widget.user.role})',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Change Password',
        onSave: _handleSave,
        children: [
          CustomTextField(
            controller: _passwordController,
            label: 'New Password *',
            hint: 'Enter new password',
            isPassword: true,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'New password is required';
              }
              if (val.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
