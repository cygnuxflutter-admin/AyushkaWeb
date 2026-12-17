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
import '../shed_controller.dart';

/// Full-screen mobile page for creating a new Shed.
class AddShedScreen extends StatefulWidget {
  const AddShedScreen({super.key});

  @override
  State<AddShedScreen> createState() => _AddShedScreenState();
}

class _AddShedScreenState extends State<AddShedScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _numberController;
  final ShedController controller = Get.find<ShedController>();
  late final Rxn<GaushalaModel> _selectedGaushala;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _numberController = TextEditingController();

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
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedGaushala.value == null) {
      CustomSnackbar.showError(
        title: 'Validation Error',
        message: 'Please select a Gaushala for this shed.',
      );
      return;
    }

    final name = _nameController.text.trim();
    final number = _numberController.text.trim().toUpperCase();
    final success = await controller.createShed(
      shedName: name,
      shedNumber: number,
      gaushalaId: _selectedGaushala.value!.id,
      showSnackbar: false,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Shed Created',
        message: 'Shed "$name" ($number) was added successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'Add New Shed',
        icon: PhosphorIconsRegular.warehouse,
        headerIconColor: AppColors.primary,
        subtitle: 'Define a cattle housing shed or barn unit in the farm.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Shed',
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

          // Shed Name
          CustomTextField(
            controller: _nameController,
            label: 'Shed Name *',
            hint: 'e.g. North Shed, Milking Barn A',
            prefixIcon: const Icon(Icons.warehouse_outlined, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Shed name is required';
              }
              if (val.trim().length < 2) {
                return 'Shed name must be at least 2 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Shed Number / Code
          CustomTextField(
            controller: _numberController,
            label: 'Shed Number / Code *',
            hint: 'e.g. SHED-001, SH-A1',
            isUpperCase: true,
            prefixIcon: const Icon(Icons.tag_rounded, size: 20),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Shed number is required';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
