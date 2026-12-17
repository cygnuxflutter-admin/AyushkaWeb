import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../../../data/models/gaushala_model.dart';
import '../../../data/models/role_model.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../user_controller.dart';

/// Full-screen mobile page for creating a new User.
class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  final UserController controller = Get.find<UserController>();

  late final Rxn<RoleModel> _selectedRole;
  late final Rxn<GaushalaModel> _selectedGaushala;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _usernameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();

    _selectedRole = Rxn<RoleModel>();

    final sessionService = Get.find<GaushalaSessionService>();
    final defaultG = sessionService.getUserDefaultGaushala() ?? sessionService.selectedGaushala.value;
    GaushalaModel? initialGaushala;
    if (defaultG != null && controller.gaushalas.isNotEmpty) {
      initialGaushala = controller.gaushalas.firstWhereOrNull((g) => g.id == defaultG.id) ?? defaultG;
    }
    _selectedGaushala = Rxn<GaushalaModel>(initialGaushala);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedGaushala.value == null) {
      CustomSnackbar.showError(
        title: 'Gaushala Required',
        message: 'Please select a gaushala for this user.',
      );
      return;
    }
    if (_selectedRole.value == null) {
      CustomSnackbar.showError(
        title: 'Role Required',
        message: 'Please assign a role to this user.',
      );
      return;
    }

    final success = await controller.createUser(
      name: _nameController.text.trim(),
      username: _usernameController.text.trim(),
      emailId: _emailController.text.trim(),
      password: _passwordController.text,
      roleId: _selectedRole.value!.id,
      gaushalaId: _selectedGaushala.value!.id,
      isActive: true,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'User Created',
        message: 'User "${_nameController.text.trim()}" created successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Add New User',
        icon: PhosphorIconsRegular.userPlus,
        headerIconColor: AppColors.primary,
        subtitle: 'Create a new user account with credentials, role, and branch assignment.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create User',
        onSave: _handleSave,
        children: [
          // Full Name
          CustomTextField(
            controller: _nameController,
            label: 'Full Name *',
            hint: 'e.g. Ramesh Patel',
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Full name is required';
              if (val.trim().length < 2) return 'Name must be at least 2 characters';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Username
          CustomTextField(
            controller: _usernameController,
            label: 'Username *',
            hint: 'e.g. ramesh_p',
            prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Username is required';
              if (val.trim().length < 3) return 'Username must be at least 3 characters';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Email
          CustomTextField(
            controller: _emailController,
            label: 'Email Address *',
            hint: 'e.g. ramesh@farm.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Email is required';
              if (!GetUtils.isEmail(val.trim())) return 'Please enter a valid email address';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Password
          CustomTextField(
            controller: _passwordController,
            label: 'Initial Password *',
            hint: 'Minimum 6 characters',
            isPassword: true,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            validator: (val) {
              if (val == null || val.isEmpty) return 'Password is required';
              if (val.length < 6) return 'Password must be at least 6 characters';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Role Selector
          Obx(() {
            return CustomDropdownSearch<RoleModel>(
              label: 'Assigned Role',
              isRequired: true,
              hint: 'Select Role',
              prefixIcon: Icons.badge_outlined,
              selectedItem: _selectedRole.value,
              items: controller.roles.toList(),
              itemAsString: (r) => r.roleName,
              compareFn: (r1, r2) => r1.id == r2.id,
              searchable: true,
              searchHint: 'Search role...',
              onChanged: (sel) => _selectedRole.value = sel,
              validator: (sel) => sel == null ? 'Role is required' : null,
            );
          }),
          const SizedBox(height: 16),

          // Gaushala Selector
          Obx(() {
            return CustomDropdownSearch<GaushalaModel>(
              label: 'Assigned Gaushala',
              isRequired: true,
              hint: 'Select Gaushala',
              prefixIcon: Icons.storefront_outlined,
              selectedItem: _selectedGaushala.value,
              items: controller.gaushalas.toList(),
              itemAsString: (g) => g.gaushalaName,
              compareFn: (g1, g2) => g1.id == g2.id,
              searchable: true,
              searchHint: 'Search gaushala...',
              onChanged: (sel) => _selectedGaushala.value = sel,
              validator: (sel) => sel == null ? 'Gaushala is required' : null,
            );
          }),
        ],
      ),
    );
  }
}
