import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../../../data/models/medical_item_model.dart';
import '../medical_stock_controller.dart';

/// Full-screen mobile page for registering a new Medicine in Medicine Master.
class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key});

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _minStockController;
  late final TextEditingController _manufacturerController;
  late final TextEditingController _descriptionController;

  String _selectedCategory = MedicalItemCategory.tablet.code;
  String _selectedUnit = MedicalItemUnit.piece.code;

  final MedicalStockController controller = Get.find<MedicalStockController>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _codeController = TextEditingController();
    _minStockController = TextEditingController(text: '20');
    _manufacturerController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _minStockController.dispose();
    _manufacturerController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    final code = _codeController.text.trim().toUpperCase();
    final minStock = double.tryParse(_minStockController.text.trim()) ?? 20.0;
    final manufacturer = _manufacturerController.text.trim();
    final description = _descriptionController.text.trim();

    final success = await controller.createMedicine(
      itemName: name,
      itemCode: code,
      category: _selectedCategory,
      unit: _selectedUnit,
      minStockAlert: minStock,
      manufacturer: manufacturer,
      description: description,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MobileEditScaffold(
        title: 'New Medicine SKU',
        icon: PhosphorIconsRegular.pill,
        headerIconColor: AppColors.primary,
        subtitle: 'Register veterinary medicine, formulation, packaging, and stock alert.',
        formKey: _formKey,
        isSaving: controller.isLoading.value,
        saveText: 'Save Medicine',
        onSave: _handleSave,
        children: [
          // Name
          CustomTextField(
            label: 'Medicine Name *',
            hint: 'e.g. Oxytetracycline 20% LA',
            controller: _nameController,
            prefixIcon: const Icon(PhosphorIconsRegular.pill, size: 18),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Medicine name is required';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Code
          CustomTextField(
            label: 'Item Code / SKU',
            hint: 'e.g. MED-OXY-100',
            controller: _codeController,
            isUpperCase: true,
            prefixIcon: const Icon(PhosphorIconsRegular.barcode, size: 18),
          ),
          const SizedBox(height: 16),

          // Manufacturer
          CustomTextField(
            label: 'Manufacturer / Brand',
            hint: 'e.g. Zydus, Virbac, Intas',
            controller: _manufacturerController,
            prefixIcon: const Icon(PhosphorIconsRegular.buildings, size: 18),
          ),
          const SizedBox(height: 16),

          // Category
          CustomDropdownSearch<MedicalItemCategory>(
            label: 'Formulation / Category *',
            isRequired: true,
            prefixIcon: PhosphorIconsRegular.tag,
            hint: 'Select formulation',
            selectedItem: MedicalItemCategory.fromCode(_selectedCategory),
            items: MedicalItemCategory.values,
            itemAsString: (cat) => '${cat.label} (${cat.code.toUpperCase()})',
            onChanged: (cat) {
              if (cat != null) {
                setState(() => _selectedCategory = cat.code);
              }
            },
          ),
          const SizedBox(height: 16),

          // Unit
          CustomDropdownSearch<MedicalItemUnit>(
            label: 'Unit of Measure *',
            isRequired: true,
            prefixIcon: PhosphorIconsRegular.scales,
            hint: 'Select unit',
            selectedItem: MedicalItemUnit.fromCode(_selectedUnit),
            items: MedicalItemUnit.values,
            itemAsString: (unit) => '${unit.label} (${unit.code})',
            onChanged: (unit) {
              if (unit != null) {
                setState(() => _selectedUnit = unit.code);
              }
            },
          ),
          const SizedBox(height: 16),

          // Min stock alert
          CustomTextField(
            label: 'Minimum Stock Alert Threshold *',
            hint: 'e.g. 20',
            controller: _minStockController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
            prefixIcon: const Icon(PhosphorIconsRegular.warningCircle, size: 18),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Threshold required';
              if (double.tryParse(v.trim()) == null) return 'Must be a number';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Description
          CustomTextField(
            label: 'Description & Storage Notes',
            hint: 'Usage instructions, temperature requirement, shelf details...',
            controller: _descriptionController,
            maxLines: 2,
            prefixIcon: const Icon(PhosphorIconsRegular.article, size: 18),
          ),
        ],
      ),
    );
  }
}
