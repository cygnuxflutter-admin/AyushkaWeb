import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../gaushala_controller.dart';

/// Full-screen mobile page for adding a new Gaushala.
class AddGaushalaScreen extends StatefulWidget {
  const AddGaushalaScreen({super.key});

  @override
  State<AddGaushalaScreen> createState() => _AddGaushalaScreenState();
}

class _AddGaushalaScreenState extends State<AddGaushalaScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final GaushalaController controller = Get.find<GaushalaController>();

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
    final success = await controller.createGaushala(name, showSnackbar: false);
    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Gaushala Created',
        message: 'Gaushala "$name" was added successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Add New Gaushala',
        icon: PhosphorIconsRegular.barn,
        headerIconColor: AppColors.primary,
        subtitle: 'Register a new farm or gaushala unit in the system.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Gaushala',
        onSave: _handleSave,
        children: [
          CustomTextField(
            controller: _nameController,
            label: 'Gaushala Name *',
            hint: 'e.g. north_farm, ayushka_navsari',
            prefixIcon: const Icon(Icons.storefront_outlined, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Gaushala name is required';
              }
              if (val.trim().length < 2) {
                return 'Gaushala name must be at least 2 characters';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
