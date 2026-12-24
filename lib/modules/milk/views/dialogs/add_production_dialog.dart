import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../app/core/utils/responsive_layout.dart';
import '../../../../app/core/values/app_colors.dart';
import '../../../../app/core/widgets/adaptive_dialog_frame.dart';
import '../../../../app/core/widgets/custom_button.dart';
import '../../../../app/core/widgets/custom_dropdown_search.dart';
import '../../../../app/core/widgets/custom_snackbar.dart';
import '../../../../app/core/widgets/custom_text_field.dart';
import '../../../../app/core/widgets/header_user_profile_badge.dart';
import '../../../../app/core/widgets/logout_confirmation_dialog.dart';
import '../../../../app/data/models/cow_model.dart';
import '../../../../app/data/models/worker_model.dart';
import '../../../../app/modules/dashboard/widgets/web_sidebar.dart';
import '../../controllers/milk_controller.dart';
import '../../models/milk_production_model.dart';

enum ProductionEntryMode { single, bulk }

/// Modal dialog for recording Milk Production (supports Single Cow Entry & Bulk Shift Entry)
class AddProductionDialog extends StatefulWidget {
  final ProductionEntryMode initialMode;
  final String? initialShift;

  /// Renders the form as a whole page instead of a dialog: there is nothing to
  /// close or cancel back to, and the app bar carries the sign-out action.
  final bool standalone;

  const AddProductionDialog({
    super.key,
    this.initialMode = ProductionEntryMode.single,
    this.initialShift,
    this.standalone = false,
  });

  static Future<void> show(BuildContext context, {ProductionEntryMode mode = ProductionEntryMode.single, String? shift}) async {
    await showAppAdaptiveDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AddProductionDialog(initialMode: mode, initialShift: shift),
    );
  }

  @override
  State<AddProductionDialog> createState() => _AddProductionDialogState();
}

class _AddProductionDialogState extends State<AddProductionDialog> {
  final MilkController _controller = Get.find<MilkController>();
  late ProductionEntryMode _currentMode;

  final _formKey = GlobalKey<FormState>();

  late DateTime _selectedDate;
  late String _shift;

  // Single Entry Form Controllers
  CowModel? _selectedCow;
  WorkerModel? _selectedWorker;
  final TextEditingController _qtyCtrl = TextEditingController();
  final TextEditingController _remarksCtrl = TextEditingController();

  // Bulk Entry State
  WorkerModel? _bulkDefaultWorker;
  final Map<String, BulkProductionEntryItem> _bulkItems = {};
  final Map<String, TextEditingController> _bulkQtyControllers = {};
  final TextEditingController _bulkSearchCtrl = TextEditingController();
  String _bulkSearchFilter = '';

  bool _isSubmitting = false;
  int _formResetKey = 0;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
    _selectedDate = _controller.selectedDate.value;
    final shiftVal = widget.initialShift ?? _controller.productionShift.value;
    _shift = (shiftVal == 'all' || shiftVal.isEmpty) ? 'morning' : shiftVal;

    _initializeBulkEntries();
    if (_controller.activeCows.isEmpty && !_controller.isLoadingAuxData.value) {
      Future.microtask(() => _controller.fetchAuxData());
    }

    _bulkSearchCtrl.addListener(() {
      setState(() {
        _bulkSearchFilter = _bulkSearchCtrl.text.trim().toLowerCase();
      });
    });
  }

  void _initializeBulkEntries() {
    for (final cow in _controller.milkingCows) {
      if (!_bulkItems.containsKey(cow.id)) {
        _bulkItems[cow.id] = BulkProductionEntryItem(cowId: cow.id, cowTag: cow.tagId, cowName: cow.calfName, workerId: _bulkDefaultWorker?.id ?? '');
        _bulkQtyControllers[cow.id] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _remarksCtrl.dispose();
    _bulkSearchCtrl.dispose();
    for (final c in _bulkQtyControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyDefaultWorkerToAll(WorkerModel? worker) {
    setState(() {
      _bulkDefaultWorker = worker;
      if (worker != null) {
        for (final item in _bulkItems.values) {
          item.workerId = worker.id;
        }
      }
    });
  }

  double get _bulkTotalQuantity {
    double sum = 0.0;
    for (final item in _bulkItems.values) {
      sum += item.quantity;
    }
    return sum;
  }

  int get _bulkFilledCowsCount {
    return _bulkItems.values.where((item) => item.quantity > 0).length;
  }

  Future<void> _submitSingle() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCow == null) {
      CustomSnackbar.showWarning(title: 'Missing Cow', message: 'Please select a cow to record production.');
      return;
    }
    if (_selectedWorker == null) {
      CustomSnackbar.showWarning(title: 'Missing Worker', message: 'Please select the milking worker.');
      return;
    }

    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;

    setState(() => _isSubmitting = true);
    final success = await _controller.submitSingleProduction(
      date: DateFormat('yyyy-MM-dd').format(_selectedDate),
      shift: _shift,
      cowId: _selectedCow!.id,
      workerId: _selectedWorker!.id,
      quantity: qty,
      remarks: _remarksCtrl.text.trim(),
    );
    setState(() => _isSubmitting = false);

    if (success) {
      _clearSingleForm();
    }
  }

  void _clearSingleForm() {
    setState(() {
      _selectedCow = null;
      _selectedWorker = null;
      _qtyCtrl.clear();
      _remarksCtrl.clear();
      _formResetKey++;
    });
    _formKey.currentState?.reset();
  }

  Future<void> _submitBulk() async {
    final activeEntries = _bulkItems.values.where((e) => e.quantity > 0).toList();
    if (activeEntries.isEmpty) {
      CustomSnackbar.showWarning(title: 'No Quantities', message: 'Please enter milk quantity for at least one cow.');
      return;
    }

    // Ensure worker is assigned for every filled cow
    for (final entry in activeEntries) {
      if (entry.workerId.isEmpty && _bulkDefaultWorker != null) {
        entry.workerId = _bulkDefaultWorker!.id;
      }
      if (entry.workerId.isEmpty) {
        CustomSnackbar.showWarning(
          title: 'Missing Worker',
          message: 'Please assign a worker for Cow Tag ${entry.cowTag} or select a Default Worker.',
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    final success = await _controller.submitBulkProduction(
      date: DateFormat('yyyy-MM-dd').format(_selectedDate),
      shift: _shift,
      defaultWorkerId: _bulkDefaultWorker?.id,
      entries: activeEntries,
    );
    setState(() => _isSubmitting = false);

    if (success) {
      _clearBulkForm();
    }
  }

  void _clearBulkForm() {
    setState(() {
      _bulkDefaultWorker = null;
      for (final ctrl in _bulkQtyControllers.values) {
        ctrl.clear();
      }
      for (final item in _bulkItems.values) {
        item.quantity = 0.0;
        item.workerId = '';
      }
      _bulkSearchCtrl.clear();
      _formResetKey++;
    });
  }

  List<CowModel> get _filteredBulkCows {
    return _controller.milkingCows.where((c) {
      if (_bulkSearchFilter.isEmpty) return true;
      final tag = c.tagId.toLowerCase();
      final name = (c.calfName ?? '').toLowerCase();
      return tag.contains(_bulkSearchFilter) || name.contains(_bulkSearchFilter);
    }).toList();
  }

  /// The active gaushala's name, or null when only its raw id is known (the
  /// name could not be loaded), so an id is never shown as if it were a name.
  String? get _gaushalaLabel {
    final name = _controller.selectedGaushalaName.trim();
    if (name.isEmpty || name == 'Select Gaushala') return null;
    if (name == _controller.currentGaushalaId || RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(name)) return null;
    return name;
  }

  void _confirmLogout() {
    LogoutConfirmationDialog.show(
      context,
      currentUser: _controller.currentUser,
      onConfirm: _controller.logout,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isBulk = _currentMode == ProductionEntryMode.bulk;
    final double sidePadding = MediaQuery.of(context).size.width < 500 ? 16.0 : 24.0;
    final title = isBulk ? 'Bulk Milk Production' : 'Record Cow Milk Production';

    if (widget.standalone) {
      return _buildStandalonePage(isDark, isBulk, sidePadding);
    }

    // On phones the frame shows only the body and footer, so the mode, date
    // and shift controls scroll together with the form.
    if (ResponsiveLayout.isMobile(context)) {
      return AdaptiveDialogFrame(
        title: title,
        body: _buildScrollingContent(isDark, isBulk, sidePadding),
        footer: Padding(
          padding: EdgeInsets.all(sidePadding),
          child: _buildFooterActions(isBulk),
        ),
      );
    }

    final headerWidget = Padding(
      padding: EdgeInsets.all(sidePadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, isDark),
          const SizedBox(height: 16),
          _buildModeSwitcher(isDark),
          const SizedBox(height: 16),
          _buildDateAndShiftBar(isDark),
        ],
      ),
    );

    return AdaptiveDialogFrame(
      title: title,
      header: headerWidget,
      maxWidth: isBulk ? 960 : 580,
      maxHeight: isBulk ? 780 : 660,
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: sidePadding),
        child: isBulk ? _buildBulkBody(isDark) : _buildSingleBody(isDark),
      ),
      footer: Padding(
        padding: EdgeInsets.all(sidePadding),
        child: _buildFooterActions(isBulk),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STANDALONE PAGE (users who only record milk)
  // ---------------------------------------------------------------------------
  Widget _buildStandalonePage(bool isDark, bool isBulk, double sidePadding) {
    if (ResponsiveLayout.isDesktop(context)) {
      return _buildStandaloneDesktop(isDark, isBulk);
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: sidePadding,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Milk',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Obx(() {
              final gaushala = _gaushalaLabel;
              final userName = _controller.currentUser?.name.trim() ?? '';
              final subtitle = gaushala ?? userName;
              if (subtitle.isEmpty) return const SizedBox.shrink();
              return Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              );
            }),
          ],
        ),
        actions: [
          Obx(
            () => IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Reload cows and workers',
              onPressed: _controller.isLoadingAuxData.value ? null : _controller.fetchAuxData,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign Out',
            onPressed: _confirmLogout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isBulk ? 960 : 640),
              child: Column(
                children: [
                  Expanded(child: _buildScrollingContent(isDark, isBulk, sidePadding)),
                  Padding(
                    padding: EdgeInsets.all(sidePadding),
                    child: _buildFooterActions(isBulk),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Desktop web: the same shell as the other modules (sidebar, top bar and a
  /// content card), with the sidebar reduced to the single "Add Milk" entry.
  Widget _buildStandaloneDesktop(bool isDark, bool isBulk) {
    return Scaffold(
      body: Row(
        children: [
          Obx(
            () => WebSidebar(
              isCollapsed: _controller.isSidebarCollapsed.value,
              onToggle: _controller.toggleSidebar,
              currentUser: _controller.currentUser,
              onLogout: _controller.logout,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _buildDesktopTopBar(isDark),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(28.0),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isBulk ? 1080 : 760,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDesktopPageTitle(isDark),
                            const SizedBox(height: 20),
                            Flexible(child: _buildDesktopFormCard(isDark, isBulk)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTopBar(bool isDark) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Obx(
                () => IconButton(
                  icon: Icon(
                    _controller.isSidebarCollapsed.value ? Icons.menu_open_rounded : Icons.menu_rounded,
                    size: 22,
                  ),
                  tooltip: _controller.isSidebarCollapsed.value ? 'Expand Sidebar' : 'Collapse Sidebar',
                  onPressed: _controller.toggleSidebar,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'MILK',
                  style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                'Milk Production Entry',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          Row(
            children: [
              Obx(
                () => IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  tooltip: 'Reload cows and workers',
                  onPressed: _controller.isLoadingAuxData.value ? null : _controller.fetchAuxData,
                ),
              ),
              const SizedBox(width: 8),
              HeaderUserProfileBadge(user: _controller.currentUser),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopPageTitle(bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Text('Milk', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
            SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textSecondaryLight),
            SizedBox(width: 6),
            Text(
              'Add Milk',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Add Milk',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopFormCard(bool isDark, bool isBulk) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.drop, color: AppColors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isBulk ? 'Bulk Milk Production' : 'Record Cow Milk Production',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Obx(() {
                  final gaushala = _gaushalaLabel;
                  if (gaushala == null) return const SizedBox.shrink();
                  return Container(
                    constraints: const BoxConstraints(maxWidth: 260),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      gaushala,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(child: _buildScrollingContent(isDark, isBulk, 24)),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: _buildFooterActions(isBulk),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCROLLING CONTENT (phones and the standalone page)
  // ---------------------------------------------------------------------------
  /// Everything above the footer in one scroll view, so the form stays usable
  /// on short screens and while the keyboard is open. Rows stack when narrow.
  Widget _buildScrollingContent(bool isDark, bool isBulk, double sidePadding) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final narrow = width < 600;
        final controls = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildModeSwitcher(isDark),
            const SizedBox(height: 12),
            _buildDateAndShiftBar(isDark, stacked: width < 420),
          ],
        );

        if (!isBulk) {
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(sidePadding, 16, sidePadding, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                controls,
                const SizedBox(height: 16),
                _buildSingleForm(isDark),
              ],
            ),
          );
        }

        return Obx(() {
          // Cows and workers can still be loading when the page opens.
          _controller.activeCows.length;
          _controller.activeWorkers.length;
          final isLoading = _controller.isLoadingAuxData.value;
          _initializeBulkEntries();
          final filteredCows = _filteredBulkCows;

          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(sidePadding, 16, sidePadding, 10),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      controls,
                      const SizedBox(height: 16),
                      _buildBulkToolbar(stacked: narrow),
                      const SizedBox(height: 12),
                      _buildBulkStats(isDark, filteredCows.length, stacked: narrow),
                    ],
                  ),
                ),
              ),
              if (filteredCows.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        isLoading ? 'Loading cows...' : _bulkEmptyMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(sidePadding, 0, sidePadding, 16),
                  sliver: SliverList.separated(
                    itemCount: filteredCows.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    itemBuilder: (context, index) => _buildBulkRow(filteredCows[index], isDark, compact: narrow),
                  ),
                ),
            ],
          );
        });
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: const Icon(PhosphorIconsRegular.drop, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _currentMode == ProductionEntryMode.bulk ? 'Bulk Milk Production' : 'Record Cow Milk Production',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
                ),
                const SizedBox(height: 2),
                Text(
                  'Gaushala: ${_controller.selectedGaushalaName}',
                  style: TextStyle(fontSize: 12.5, color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                ),
              ],
            ),
          ],
        ),
        IconButton(onPressed: () => Get.back(), icon: const Icon(Icons.close_rounded), tooltip: 'Close'),
      ],
    );
  }

  Widget _buildModeSwitcher(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF263A1D) : const Color(0xFFEFF4EB), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                setState(() => _currentMode = ProductionEntryMode.single);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _currentMode == ProductionEntryMode.single ? (isDark ? AppColors.surfaceDark : Colors.white) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: _currentMode == ProductionEntryMode.single
                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 1))]
                      : null,
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_pin_rounded,
                        size: 16,
                        color: _currentMode == ProductionEntryMode.single
                            ? AppColors.primary
                            : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Single Cow Entry',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _currentMode == ProductionEntryMode.single ? FontWeight.bold : FontWeight.w500,
                          color: _currentMode == ProductionEntryMode.single
                              ? AppColors.primary
                              : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                setState(() {
                  _currentMode = ProductionEntryMode.bulk;
                  _initializeBulkEntries();
    if (_controller.activeCows.isEmpty && !_controller.isLoadingAuxData.value) {
      Future.microtask(() => _controller.fetchAuxData());
    }
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _currentMode == ProductionEntryMode.bulk ? (isDark ? AppColors.surfaceDark : Colors.white) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: _currentMode == ProductionEntryMode.bulk
                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 1))]
                      : null,
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.groups_rounded,
                        size: 16,
                        color: _currentMode == ProductionEntryMode.bulk
                            ? AppColors.primary
                            : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Bulk Shift Entry',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _currentMode == ProductionEntryMode.bulk ? FontWeight.bold : FontWeight.w500,
                          color: _currentMode == ProductionEntryMode.bulk
                              ? AppColors.primary
                              : (isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateAndShiftBar(bool isDark, {bool stacked = false}) {
    final dateButton = InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now());
        if (picked != null) {
          setState(() => _selectedDate = picked);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(PhosphorIconsRegular.calendar, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                DateFormat('dd MMM yyyy').format(_selectedDate),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );

    final shiftButtons = Row(
      children: [
        Expanded(
          child: _buildShiftButton(
            isDark,
            value: 'morning',
            label: 'Morning',
            icon: Icons.wb_sunny_rounded,
            color: const Color(0xFFE98324),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildShiftButton(
            isDark,
            value: 'evening',
            label: 'Evening',
            icon: Icons.nights_stay_rounded,
            color: AppColors.primary,
          ),
        ),
      ],
    );

    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [dateButton, const SizedBox(height: 10), shiftButtons],
      );
    }

    return Row(
      children: [
        Expanded(flex: 3, child: dateButton),
        const SizedBox(width: 12),
        Expanded(flex: 4, child: shiftButtons),
      ],
    );
  }

  Widget _buildShiftButton(
    bool isDark, {
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    final selected = _shift == value;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _shift = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          border: Border.all(
            color: selected ? color : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: selected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: selected ? color : Colors.grey),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? color : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SINGLE COW FORM BODY
  // ---------------------------------------------------------------------------
  Widget _buildSingleBody(bool isDark) {
    return SingleChildScrollView(child: _buildSingleForm(isDark));
  }

  Widget _buildSingleForm(bool isDark) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cow Dropdown
          Obx(() {
            final cows = _controller.milkingCows;
            final isLoadingCows = _controller.isLoadingAuxData.value && cows.isEmpty;
            return CustomDropdownSearch<CowModel>(
              key: ValueKey('cow_select_${_formResetKey}_${cows.length}'),
              label: 'Select Cow (Milking & Milking-Pregnant Only)',
              isRequired: true,
              hint: isLoadingCows ? 'Loading cows...' : 'Search cow tag or name...',
              searchable: true,
              items: cows,
              selectedItem: _selectedCow,
              itemAsString: (c) {
                final typeStr = (c.cowType?.typeName != null && c.cowType!.typeName.trim().isNotEmpty)
                    ? ' • ${c.cowType!.typeName}'
                    : '';
                return c.tagId.isNotEmpty
                    ? '${c.tagId}${c.calfName != null && c.calfName!.isNotEmpty ? " (${c.calfName})" : ""}$typeStr'
                    : c.id;
              },
              customItemBuilder: (context, cow, isDisabled, isSelected) {
                final typeName = cow.cowType?.typeName ?? 'Milking';
                final isPregnant = cow.isPregnant || typeName.toLowerCase().contains('preg') || typeName.toLowerCase().contains('ગાભણ');
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                color: isSelected
                    ? (isDark ? AppColors.primary.withValues(alpha: 0.15) : AppColors.primary.withValues(alpha: 0.08))
                    : Colors.transparent,
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isPregnant
                            ? (isDark ? const Color(0xFFEC4899).withValues(alpha: 0.15) : const Color(0xFFFCE7F3))
                            : AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsRegular.cow,
                        size: 16,
                        color: isPregnant ? const Color(0xFFEC4899) : AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cow.tagId.isNotEmpty
                                ? '${cow.tagId}${cow.calfName != null && cow.calfName!.isNotEmpty ? " (${cow.calfName})" : ""}'
                                : cow.id,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            typeName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isPregnant
                                  ? (isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D))
                                  : (isDark ? const Color(0xFF9ECE98) : const Color(0xFF2E7D32)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isPregnant
                            ? (isDark ? const Color(0xFF831843).withValues(alpha: 0.3) : const Color(0xFFFCE7F3))
                            : (isDark ? const Color(0xFF1B381A).withValues(alpha: 0.3) : const Color(0xFFE8F5E9)),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isPregnant ? 'Milking Pregnant' : 'Milking',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isPregnant
                              ? (isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D))
                              : (isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32)),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
              onChanged: (c) => setState(() => _selectedCow = c),
              prefixIcon: PhosphorIconsRegular.cow,
            );
          }),
          const SizedBox(height: 14),

          // Worker Dropdown
          Obx(() {
            final workers = _controller.activeWorkers.toList();
            return CustomDropdownSearch<WorkerModel>(
              key: ValueKey('worker_select_${_formResetKey}_${workers.length}'),
              label: 'Milking Worker / Reported By',
              isRequired: true,
              hint: 'Select farm worker...',
              searchable: true,
              items: workers,
              selectedItem: _selectedWorker,
              itemAsString: (w) => w.name,
              onChanged: (w) => setState(() => _selectedWorker = w),
              prefixIcon: Icons.badge_rounded,
            );
          }),
          const SizedBox(height: 14),

          // Quantity (L)
          CustomTextField(
            label: 'Milk Quantity (Liters)',
            hint: 'e.g. 12.5',
            controller: _qtyCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
            prefixIcon: const Icon(PhosphorIconsRegular.drop, size: 18),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Enter milk quantity';
              final n = double.tryParse(val.trim());
              if (n == null || n <= 0) return 'Enter valid quantity greater than 0';
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Remarks
          CustomTextField(
            label: 'Remarks (Optional)',
            hint: 'Any notes regarding milking, yield or health...',
            controller: _remarksCtrl,
            maxLines: 2,
            prefixIcon: const Icon(Icons.notes_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BULK COW SHIFT BODY
  // ---------------------------------------------------------------------------
  Widget _buildBulkBody(bool isDark) {
    _initializeBulkEntries();
    final filteredCows = _filteredBulkCows;

    return Column(
      children: [
        _buildBulkToolbar(),
        const SizedBox(height: 12),
        _buildBulkStats(isDark, filteredCows.length),
        const SizedBox(height: 10),

        // Cows Grid/Table
        Expanded(
          child: filteredCows.isEmpty
              ? Center(
                  child: Text(
                    _bulkEmptyMessage,
                    style: TextStyle(color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.separated(
                      itemCount: filteredCows.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      itemBuilder: (context, index) => _buildBulkRow(filteredCows[index], isDark),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  String get _bulkEmptyMessage =>
      _bulkSearchFilter.isEmpty ? 'No active cows found for this gaushala.' : 'No cows match "$_bulkSearchFilter".';

  /// Default worker picker and cow search: side by side, or stacked on phones.
  Widget _buildBulkToolbar({bool stacked = false}) {
    final workerField = CustomDropdownSearch<WorkerModel>(
      key: ValueKey('bulk_worker_$_formResetKey'),
      label: 'Default Worker (Applies to all cows)',
      hint: 'Select default worker...',
      items: _controller.activeWorkers,
      selectedItem: _bulkDefaultWorker,
      itemAsString: (w) => w.name,
      onChanged: _applyDefaultWorkerToAll,
      prefixIcon: Icons.badge_rounded,
    );
    final searchField = CustomTextField(
      label: 'Search Active Cows',
      hint: 'Filter by Tag or Name...',
      controller: _bulkSearchCtrl,
      prefixIcon: const Icon(Icons.search_rounded, size: 18),
    );

    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [workerField, const SizedBox(height: 12), searchField],
      );
    }

    return Row(
      children: [
        Expanded(flex: 4, child: workerField),
        const SizedBox(width: 14),
        Expanded(flex: 3, child: searchField),
      ],
    );
  }

  /// Live stats pill: cows shown, cows entered and running total.
  Widget _buildBulkStats(bool isDark, int shownCount, {bool stacked = false}) {
    final summary = Text(
      'Showing $shownCount milking cows (${_controller.milkingCows.length} milking/pregnant in Gaushala)',
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
    );
    final totals = Text.rich(
      TextSpan(
        style: TextStyle(fontSize: 13, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
        children: [
          const TextSpan(text: 'Entered: '),
          TextSpan(
            text: '$_bulkFilledCowsCount cows',
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const TextSpan(text: '  •  Total: '),
          TextSpan(
            text: '${_bulkTotalQuantity.toStringAsFixed(1)} Liters',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE98324)),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [summary, const SizedBox(height: 4), totals],
            )
          : Row(
              children: [
                Expanded(child: summary),
                const SizedBox(width: 12),
                totals,
              ],
            ),
    );
  }

  /// One cow in the bulk list. [compact] puts the worker picker on its own
  /// line so the row fits phones down to 320px wide.
  Widget _buildBulkRow(CowModel cow, bool isDark, {bool compact = false}) {
    final item = _bulkItems[cow.id]!;
    final qtyCtrl = _bulkQtyControllers[cow.id]!;

    final cowLabel = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          cow.tagId,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
        ),
        if (cow.calfName != null && cow.calfName!.isNotEmpty)
          Text(
            cow.calfName!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
          ),
      ],
    );

    final workerDropdown = DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: item.workerId.isNotEmpty ? item.workerId : (_bulkDefaultWorker?.id ?? ''),
        isExpanded: true,
        isDense: compact,
        hint: const Text('Worker', style: TextStyle(fontSize: 12)),
        items: [
          const DropdownMenuItem(
            value: '',
            child: Text('Default Worker', style: TextStyle(fontSize: 12)),
          ),
          ..._controller.activeWorkers.map(
            (w) => DropdownMenuItem(
              value: w.id,
              child: Text(w.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
        onChanged: (val) {
          setState(() {
            item.workerId = val ?? '';
          });
        },
      ),
    );

    final qtyField = TextField(
      controller: qtyCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        isDense: true,
        labelText: 'Qty (L)',
        labelStyle: const TextStyle(fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      onChanged: (val) {
        setState(() {
          item.quantity = double.tryParse(val.trim()) ?? 0.0;
        });
      },
    );

    final rowColor = item.quantity > 0 ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent;

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        color: rowColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: cowLabel),
                const SizedBox(width: 12),
                SizedBox(width: 116, child: qtyField),
              ],
            ),
            const SizedBox(height: 8),
            workerDropdown,
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: rowColor,
      child: Row(
        children: [
          SizedBox(width: 140, child: cowLabel),
          Expanded(flex: 3, child: workerDropdown),
          const SizedBox(width: 16),
          SizedBox(width: 130, child: qtyField),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FOOTER ACTIONS
  // ---------------------------------------------------------------------------
  Widget _buildFooterActions(bool isBulk) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 500;

    if (widget.standalone) {
      final saveButton = CustomButton(
        text: isBulk ? 'Save Bulk ($_bulkFilledCowsCount)' : 'Save Entry',
        icon: isBulk ? Icons.cloud_upload_rounded : Icons.check_rounded,
        isLoading: _isSubmitting,
        height: 46,
        width: isCompact ? double.infinity : 240,
        onPressed: isBulk ? _submitBulk : _submitSingle,
      );
      return isCompact ? saveButton : Align(alignment: Alignment.centerRight, child: saveButton);
    }

    if (isCompact) {
      return Row(
        children: [
          Expanded(
            flex: 1,
            child: CustomButton(text: 'Cancel', variant: ButtonVariant.outlined, height: 42, onPressed: _isSubmitting ? null : () => Get.back()),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: CustomButton(
              text: isBulk ? 'Save Bulk ($_bulkFilledCowsCount)' : 'Save Entry',
              icon: isBulk ? Icons.cloud_upload_rounded : Icons.check_rounded,
              isLoading: _isSubmitting,
              height: 42,
              onPressed: isBulk ? _submitBulk : _submitSingle,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        CustomButton(text: 'Cancel', variant: ButtonVariant.outlined, onPressed: _isSubmitting ? null : () => Get.back()),
        const SizedBox(width: 12),
        CustomButton(
          text: isBulk ? 'Save Bulk Entries ($_bulkFilledCowsCount)' : 'Save Production Entry',
          icon: isBulk ? Icons.cloud_upload_rounded : Icons.check_rounded,
          isLoading: _isSubmitting,
          onPressed: isBulk ? _submitBulk : _submitSingle,
        ),
      ],
    );
  }
}
