import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../../../data/models/gaushala_model.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../type_controller.dart';

/// Full-screen mobile page for creating a new Cattle Type.
class AddTypeScreen extends StatefulWidget {
  const AddTypeScreen({super.key});

  @override
  State<AddTypeScreen> createState() => _AddTypeScreenState();
}

class _AddTypeScreenState extends State<AddTypeScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final TypeController controller = Get.find<TypeController>();
  late final Rxn<GaushalaModel> _selectedGaushala;
  final RxString _selectedTag = 'both'.obs;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();

    if (controller.gaushalas.isEmpty) {
      controller.fetchGaushalas();
    }

    final sessionService = Get.find<GaushalaSessionService>();
    GaushalaModel? defaultGaushala = sessionService.selectedGaushala.value ?? sessionService.getUserDefaultGaushala();
    if (defaultGaushala != null && controller.gaushalas.isNotEmpty) {
      defaultGaushala = controller.gaushalas.firstWhereOrNull((g) => g.id == defaultGaushala!.id) ?? defaultGaushala;
    }
    if (defaultGaushala == null && controller.gaushalas.isNotEmpty) {
      defaultGaushala = controller.gaushalas.first;
    }
    _selectedGaushala = Rxn<GaushalaModel>(defaultGaushala);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedGaushala.value == null) {
      CustomSnackbar.showError(
        title: 'Validation Error',
        message: 'Please select a Gaushala for this type.',
      );
      return;
    }

    final name = _nameController.text.trim();
    final success = await controller.createType(
      name,
      gaushalaId: _selectedGaushala.value!.id,
      tag: _selectedTag.value,
      showSnackbar: false,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Type Created',
        message: 'Type "$name" was added successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(
      () => MobileEditScaffold(
        title: 'Add New Type',
        icon: PhosphorIconsRegular.tag,
        headerIconColor: AppColors.primary,
        subtitle: 'Define a category for organizing cattle (e.g. Milking, Dry, Heifer)',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Type',
        onSave: _handleSave,
        children: [
          // Gaushala Selector
          Obx(() {
            return CustomDropdownSearch<GaushalaModel>(
              label: 'Assigned Gaushala',
              isRequired: true,
              enabled: controller.isSuperAdmin,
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
          const SizedBox(height: 16),

          // Type Name
          CustomTextField(
            controller: _nameController,
            label: 'Type Name *',
            hint: 'e.g. Milking, Dry, Pregnant',
            prefixIcon: const Icon(Icons.label_outline_rounded, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Type name is required';
              }
              if (val.trim().length < 2) {
                return 'Type name must be at least 2 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Applicable Gender / Tag
          const Text(
            'Applicable Gender / Tag *',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          controller.buildTagSelector(_selectedTag, isDark: isDark),
        ],
      ),
    );
  }
}
