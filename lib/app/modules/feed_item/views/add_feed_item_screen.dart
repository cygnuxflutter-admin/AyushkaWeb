import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_dropdown_search.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/mobile_edit_scaffold.dart';
import '../../../data/models/feed_item_model.dart';
import '../../../data/models/gaushala_model.dart';
import '../../../data/services/gaushala_session_service.dart';
import '../feed_item_controller.dart';

/// Full-screen mobile page for creating a new Feed Item.
class AddFeedItemScreen extends StatefulWidget {
  const AddFeedItemScreen({super.key});

  @override
  State<AddFeedItemScreen> createState() => _AddFeedItemScreenState();
}

class _AddFeedItemScreenState extends State<AddFeedItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _initialStockController;
  late final TextEditingController _minStockController;
  late final TextEditingController _descController;

  final Rx<FeedItemCategory> _selectedCat = FeedItemCategory.greenFodder.obs;
  final Rx<FeedItemUnit> _selectedUnit = FeedItemUnit.kg.obs;
  final RxBool _isActive = true.obs;
  late final Rxn<GaushalaModel> _selectedGaushala;

  final FeedItemController controller = Get.find<FeedItemController>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _codeController = TextEditingController();
    _initialStockController = TextEditingController(text: '0');
    _minStockController = TextEditingController(text: '100');
    _descController = TextEditingController();

    final sessionService = Get.find<GaushalaSessionService>();
    final defaultG = sessionService.getUserDefaultGaushala() ?? sessionService.selectedGaushala.value;
    final targetGaushalaId = (controller.isSuperAdmin ? controller.selectedGaushalaFilter.value : null) ??
        defaultG?.id ??
        sessionService.selectedGaushalaId;
    _selectedGaushala = Rxn<GaushalaModel>(controller.findGaushala(targetGaushalaId) ?? defaultG);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _initialStockController.dispose();
    _minStockController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final double initStock = double.tryParse(_initialStockController.text.trim()) ?? 0.0;
    final double minStock = double.tryParse(_minStockController.text.trim()) ?? 50.0;

    final gId = _selectedGaushala.value?.id ?? Get.find<GaushalaSessionService>().selectedGaushalaId;
    if (gId.isEmpty) {
      CustomSnackbar.showWarning(
        title: 'Gaushala Required',
        message: 'Please select a valid gaushala.',
      );
      return;
    }

    final success = await controller.createFeedItem(
      itemName: _nameController.text.trim(),
      itemCode: _codeController.text.trim().isEmpty ? null : _codeController.text.trim(),
      category: _selectedCat.value.code,
      unit: _selectedUnit.value.code,
      initialStock: initStock,
      minStockAlert: minStock,
      description: _descController.text.trim(),
      gaushalaId: gId,
      isActive: _isActive.value,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Feed Item Created',
        message: 'Feed item "${_nameController.text.trim()}" created successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(
      () => MobileEditScaffold(
        title: 'Add Feed Item',
        icon: PhosphorIconsRegular.grains,
        headerIconColor: AppColors.primary,
        subtitle: 'Register feed stock, grain, fodder, or nutritional supplement.',
        formKey: _formKey,
        isSaving: controller.isSubmitting.value,
        saveText: 'Create Feed Item',
        onSave: _handleSave,
        children: [
          // Gaushala Selector
          Obx(() {
            return CustomDropdownSearch<GaushalaModel>(
              label: 'Assigned Gaushala',
              enabled: controller.isSuperAdmin,
              hint: 'All Gaushalas',
              prefixIcon: Icons.storefront_outlined,
              selectedItem: _selectedGaushala.value,
              items: controller.gaushalas.toList(),
              itemAsString: (g) => g.gaushalaName,
              compareFn: (g1, g2) => g1.id == g2.id,
              searchable: true,
              searchHint: 'Search gaushala...',
              onChanged: (sel) => _selectedGaushala.value = sel,
            );
          }),
          const SizedBox(height: 16),

          // Name
          CustomTextField(
            label: 'Feed Item Name *',
            hint: 'e.g. Green Fodder, Corn Silage, Cotton Cake',
            controller: _nameController,
            prefixIcon: const Icon(PhosphorIconsRegular.grains, size: 18),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Item name is required';
              if (v.trim().length < 2) return 'Item name must be at least 2 characters';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Code
          CustomTextField(
            label: 'Item Code / SKU',
            hint: 'e.g. FEED-GF-01 (Auto-generated if blank)',
            controller: _codeController,
            isUpperCase: true,
            prefixIcon: const Icon(PhosphorIconsRegular.barcode, size: 18),
          ),
          const SizedBox(height: 16),

          // Category Dropdown
          Obx(() {
            return CustomDropdownSearch<FeedItemCategory>(
              label: 'Category *',
              hint: 'Select Category',
              prefixIcon: Icons.category_outlined,
              selectedItem: _selectedCat.value,
              items: FeedItemCategory.values,
              itemAsString: (c) => c.label,
              compareFn: (c1, c2) => c1 == c2,
              onChanged: (c) {
                if (c != null) _selectedCat.value = c;
              },
            );
          }),
          const SizedBox(height: 16),

          // Unit Dropdown
          Obx(() {
            return CustomDropdownSearch<FeedItemUnit>(
              label: 'Unit of Measure *',
              hint: 'Select Unit',
              prefixIcon: Icons.straighten_rounded,
              selectedItem: _selectedUnit.value,
              items: FeedItemUnit.values,
              itemAsString: (u) => '${u.label} (${u.code})',
              compareFn: (u1, u2) => u1 == u2,
              onChanged: (u) {
                if (u != null) _selectedUnit.value = u;
              },
            );
          }),
          const SizedBox(height: 16),

          // Initial Stock
          CustomTextField(
            label: 'Initial Stock Available',
            hint: '0',
            controller: _initialStockController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
            prefixIcon: const Icon(PhosphorIconsRegular.stack, size: 18),
          ),
          const SizedBox(height: 16),

          // Min Stock Alert
          CustomTextField(
            label: 'Min Stock Alert Level *',
            hint: '100',
            controller: _minStockController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
            prefixIcon: const Icon(PhosphorIconsRegular.warningCircle, size: 18),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Min stock level is required';
              if (double.tryParse(v.trim()) == null) return 'Enter a valid number';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Description
          CustomTextField(
            label: 'Description / Notes',
            hint: 'Storage location, quality parameters, supplier notes...',
            controller: _descController,
            maxLines: 2,
            prefixIcon: const Icon(Icons.notes_rounded, size: 18),
          ),
          const SizedBox(height: 16),

          // Status Toggle
          Obx(
            () => SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Active In Inventory',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              subtitle: Text(
                _isActive.value ? 'Item available for transactions' : 'Item archived / inactive',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
              ),
              value: _isActive.value,
              activeTrackColor: AppColors.primary,
              onChanged: (val) => _isActive.value = val,
            ),
          ),
        ],
      ),
    );
  }
}
