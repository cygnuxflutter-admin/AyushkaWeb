import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../breed_controller.dart';

/// Full-screen mobile page for adding a new cattle breed.
class AddBreedScreen extends StatefulWidget {
  const AddBreedScreen({super.key});

  @override
  State<AddBreedScreen> createState() => _AddBreedScreenState();
}

class _AddBreedScreenState extends State<AddBreedScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final BreedController controller = Get.find<BreedController>();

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
    final success = await controller.createBreed(name, showSnackbar: false);
    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Breed Created',
        message: 'Breed "$name" was added successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Add New Breed',
        icon: PhosphorIconsRegular.dna,
        headerIconColor: AppColors.primary,
        subtitle: 'Register a new cattle breed type in the system.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Breed',
        onSave: _handleSave,
        children: [
          CustomTextField(
            controller: _nameController,
            label: 'Breed Name *',
            hint: 'e.g. Gir, Kankrej, Sahiwal, Red Sindhi',
            prefixIcon: const Icon(PhosphorIconsRegular.cow, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Breed name is required';
              }
              if (val.trim().length < 2) {
                return 'Breed name must be at least 2 characters';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
