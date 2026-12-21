import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xls;
import '../../../core/utils/file_download_helper.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../data/models/cow_model.dart';
import '../cow_controller.dart';
import '../models/cow_table_column.dart';

/// Full interactive Excel Export Preview Dialog matching user design:
/// - Live search inside preview
/// - Total row toggle & Borders toggle
/// - Dynamic column selector (Columns 24/24) with 1-click header removal (x)
/// - Page setup options (Landscape/Portrait, A4/Letter, Document Title)
/// - Remove (X) selected rows & Reset (X) removed rows
/// - Client-side Excel (.xlsx) generator using Syncfusion XlsIO + FileDownloadHelper
class ExcelExportPreviewDialog extends StatefulWidget {
  final CowController controller;

  const ExcelExportPreviewDialog({
    super.key,
    required this.controller,
  });

  static Future<void> show({
    required BuildContext context,
    required CowController controller,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss Excel Preview',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (ctx, anim1, anim2) => ExcelExportPreviewDialog(controller: controller),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<ExcelExportPreviewDialog> createState() => _ExcelExportPreviewDialogState();
}

class _ExcelExportPreviewDialogState extends State<ExcelExportPreviewDialog> {
  // Virtualized Scroll Controllers
  late final ScrollController _horizontalScrollController;
  late final ScrollController _verticalScrollController;

  // Column configuration
  late List<CowTableColumn> _activeColumns;

  // Selected row IDs for batch exclusion
  final Set<String> _selectedRowIds = <String>{};

  // Excluded row IDs from export
  final Set<String> _removedRowIds = <String>{};

  // Live filter inside preview
  String _previewSearchQuery = '';
  final TextEditingController _previewSearchController = TextEditingController();

  // Toggles
  bool _includeTotalRow = true;
  bool _showBorders = true;

  // Page setup state
  String _documentTitle = 'Cow Records';
  String _pageOrientation = 'Landscape'; // 'Landscape' | 'Portrait'
  String _pageSize = 'A4'; // 'A4' | 'Letter'

  // Sorting
  CowTableColumn? _sortColumn;
  bool _isSortAscending = true;

  // Generating state
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _verticalScrollController = ScrollController();
    // Default all 24 columns in order
    _activeColumns = List<CowTableColumn>.from(CowTableColumn.values);
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    _verticalScrollController.dispose();
    _previewSearchController.dispose();
    super.dispose();
  }

  /// Base cows dataset from the controller's current filters
  List<CowModel> get _baseCows => widget.controller.filteredCows;

  /// Cows to be exported (excluding removed IDs)
  List<CowModel> get _exportableCows {
    return _baseCows.where((c) => !_removedRowIds.contains(c.id)).toList();
  }

  /// Cows displayed in preview table (after search and sorting)
  List<CowModel> get _displayedPreviewCows {
    var list = _exportableCows;

    // Search filter
    if (_previewSearchQuery.trim().isNotEmpty) {
      final q = _previewSearchQuery.trim().toLowerCase();
      list = list.where((c) {
        if (c.tagId.toLowerCase().contains(q)) return true;
        if (c.calfName?.toLowerCase().contains(q) == true) return true;
        if (c.breed?.breedName.toLowerCase().contains(q) == true) return true;
        if (c.gaushala?.gaushalaName.toLowerCase().contains(q) == true) return true;
        if (c.cowType?.typeName.toLowerCase().contains(q) == true) return true;
        if (c.columnShed.toLowerCase().contains(q)) return true;
        return false;
      }).toList();
    }

    // Sort
    if (_sortColumn != null) {
      final col = _sortColumn!;
      final asc = _isSortAscending;
      list = List<CowModel>.from(list)..sort((a, b) {
        final valA = col.getValue(a);
        final valB = col.getValue(b);
        if (col.numeric) {
          final numA = num.tryParse(valA) ?? 0;
          final numB = num.tryParse(valB) ?? 0;
          return asc ? numA.compareTo(numB) : numB.compareTo(numA);
        }
        return asc ? valA.compareTo(valB) : valB.compareTo(valA);
      });
    }

    return list;
  }

  void _toggleColumn(CowTableColumn col) {
    setState(() {
      if (_activeColumns.contains(col)) {
        if (_activeColumns.length > 1) {
          _activeColumns.remove(col);
        } else {
          CustomSnackbar.showWarning(
            title: 'Minimum Column',
            message: 'At least one column must remain visible in the export.',
          );
        }
      } else {
        // Insert back maintaining original order
        final all = CowTableColumn.values;
        _activeColumns.add(col);
        _activeColumns.sort((a, b) => all.indexOf(a).compareTo(all.indexOf(b)));
      }
    });
  }

  void _removeColumn(CowTableColumn col) {
    if (_activeColumns.length <= 1) {
      CustomSnackbar.showWarning(
        title: 'Minimum Column',
        message: 'At least one column must remain in the export table.',
      );
      return;
    }
    setState(() {
      _activeColumns.remove(col);
    });
  }

  void _toggleRowSelect(String cowId) {
    setState(() {
      if (_selectedRowIds.contains(cowId)) {
        _selectedRowIds.remove(cowId);
      } else {
        _selectedRowIds.add(cowId);
      }
    });
  }

  void _toggleSelectAll() {
    setState(() {
      final currentVisible = _displayedPreviewCows.map((c) => c.id).toSet();
      final allSelected = currentVisible.isNotEmpty && currentVisible.every(_selectedRowIds.contains);
      if (allSelected) {
        _selectedRowIds.removeAll(currentVisible);
      } else {
        _selectedRowIds.addAll(currentVisible);
      }
    });
  }

  void _removeSelectedRows() {
    if (_selectedRowIds.isEmpty) return;
    final count = _selectedRowIds.length;
    setState(() {
      _removedRowIds.addAll(_selectedRowIds);
      _selectedRowIds.clear();
    });
    CustomSnackbar.showInfo(
      title: 'Rows Excluded',
      message: '$count record(s) removed from this export.',
    );
  }

  void _resetRemovedRows() {
    if (_removedRowIds.isEmpty) return;
    final count = _removedRowIds.length;
    setState(() {
      _removedRowIds.clear();
      _selectedRowIds.clear();
    });
    CustomSnackbar.showSuccess(
      title: 'Rows Restored',
      message: 'All $count previously removed record(s) restored.',
    );
  }

  void _onSort(CowTableColumn col) {
    setState(() {
      if (_sortColumn == col) {
        _isSortAscending = !_isSortAscending;
      } else {
        _sortColumn = col;
        _isSortAscending = true;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // EXCEL GENERATION & AUTOMATED DOWNLOAD
  // ---------------------------------------------------------------------------
  Future<void> _generateAndDownloadExcel() async {
    final cowsToExport = _exportableCows;
    if (cowsToExport.isEmpty) {
      CustomSnackbar.showWarning(
        title: 'No Records',
        message: 'No records available to export with current selection.',
      );
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final workbook = xls.Workbook();
      final sheet = workbook.worksheets[0];
      sheet.name = 'Cow Records';

      // Sheet name
      sheet.name = 'Cow Records';

      final totalColumns = _activeColumns.length + 1; // +1 for Sr No
      const greenHeaderColor = '#384C28';
      const greenLightColor = '#EDF2E8';
      const borderLineColor = '#D1D5DB';

      // -----------------------------------------------------------------------
      // Row 1: Title Banner ("Cow Records", "$count records", "Generated ...")
      // -----------------------------------------------------------------------
      final titleRange = sheet.getRangeByIndex(1, 1, 1, totalColumns);
      titleRange.merge();
      final nowFormatted = DateFormat('dd MMM yyyy').format(DateTime.now());
      titleRange.setText('$_documentTitle  |  ${cowsToExport.length} Records  |  Generated $nowFormatted');
      titleRange.cellStyle.backColor = greenHeaderColor;
      titleRange.cellStyle.fontColor = '#FFFFFF';
      titleRange.cellStyle.fontSize = 13;
      titleRange.cellStyle.bold = true;
      titleRange.cellStyle.hAlign = xls.HAlignType.left;
      titleRange.cellStyle.vAlign = xls.VAlignType.center;
      sheet.setRowHeightInPixels(1, 38);

      // -----------------------------------------------------------------------
      // Row 2: Table Column Headers
      // -----------------------------------------------------------------------
      const headerRowIndex = 2;
      sheet.setRowHeightInPixels(headerRowIndex, 30);

      // Sr No
      final srHeader = sheet.getRangeByIndex(headerRowIndex, 1);
      srHeader.setText('Sr No');
      srHeader.cellStyle.backColor = '#15803D';
      srHeader.cellStyle.fontColor = '#FFFFFF';
      srHeader.cellStyle.fontSize = 10;
      srHeader.cellStyle.bold = true;
      srHeader.cellStyle.hAlign = xls.HAlignType.center;
      srHeader.cellStyle.vAlign = xls.VAlignType.center;
      sheet.setColumnWidthInPixels(1, 65);

      for (int c = 0; c < _activeColumns.length; c++) {
        final col = _activeColumns[c];
        final colIndex = c + 2;
        final cell = sheet.getRangeByIndex(headerRowIndex, colIndex);
        cell.setText(col.exportLabel);
        cell.cellStyle.backColor = '#15803D';
        cell.cellStyle.fontColor = '#FFFFFF';
        cell.cellStyle.fontSize = 10;
        cell.cellStyle.bold = true;
        cell.cellStyle.hAlign = col.numeric ? xls.HAlignType.right : xls.HAlignType.left;
        cell.cellStyle.vAlign = xls.VAlignType.center;
        sheet.setColumnWidthInPixels(colIndex, col.defaultWidth.toInt() + 10);
      }

      // -----------------------------------------------------------------------
      // Data Rows
      // -----------------------------------------------------------------------
      int currentRow = 3;
      for (int i = 0; i < cowsToExport.length; i++) {
        final cow = cowsToExport[i];
        sheet.setRowHeightInPixels(currentRow, 24);
        final isEven = i % 2 == 1;
        final rowBgColor = isEven ? '#F9FAFB' : '#FFFFFF';

        // Sr No cell
        final srCell = sheet.getRangeByIndex(currentRow, 1);
        srCell.setNumber(i + 1);
        srCell.cellStyle.backColor = rowBgColor;
        srCell.cellStyle.fontSize = 9.5;
        srCell.cellStyle.hAlign = xls.HAlignType.center;
        srCell.cellStyle.vAlign = xls.VAlignType.center;
        if (_showBorders) {
          srCell.cellStyle.borders.all.lineStyle = xls.LineStyle.thin;
          srCell.cellStyle.borders.all.color = borderLineColor;
        }

        // Column cells
        for (int c = 0; c < _activeColumns.length; c++) {
          final col = _activeColumns[c];
          final colIndex = c + 2;
          final cell = sheet.getRangeByIndex(currentRow, colIndex);
          final rawValue = col.getValue(cow);

          if (col.numeric) {
            final numVal = num.tryParse(rawValue);
            if (numVal != null) {
              cell.setNumber(numVal.toDouble());
              cell.cellStyle.hAlign = xls.HAlignType.right;
            } else {
              cell.setText(rawValue);
              cell.cellStyle.hAlign = xls.HAlignType.center;
            }
          } else {
            cell.setText(rawValue);
            cell.cellStyle.hAlign = xls.HAlignType.left;
          }

          cell.cellStyle.backColor = rowBgColor;
          cell.cellStyle.fontSize = 9.5;
          cell.cellStyle.vAlign = xls.VAlignType.center;
          if (_showBorders) {
            cell.cellStyle.borders.all.lineStyle = xls.LineStyle.thin;
            cell.cellStyle.borders.all.color = borderLineColor;
          }
        }
        currentRow++;
      }

      // -----------------------------------------------------------------------
      // Optional Total Row
      // -----------------------------------------------------------------------
      if (_includeTotalRow) {
        sheet.setRowHeightInPixels(currentRow, 28);
        final totalRowRange = sheet.getRangeByIndex(currentRow, 1, currentRow, totalColumns);
        totalRowRange.cellStyle.backColor = greenLightColor;
        totalRowRange.cellStyle.bold = true;
        totalRowRange.cellStyle.fontSize = 10;
        totalRowRange.cellStyle.vAlign = xls.VAlignType.center;

        final firstCell = sheet.getRangeByIndex(currentRow, 1, currentRow, 2);
        firstCell.merge();
        firstCell.setText('Total: ${cowsToExport.length} Cattle');
        firstCell.cellStyle.hAlign = xls.HAlignType.left;

        if (_showBorders) {
          for (int c = 1; c <= totalColumns; c++) {
            final cell = sheet.getRangeByIndex(currentRow, c);
            cell.cellStyle.borders.all.lineStyle = xls.LineStyle.thin;
            cell.cellStyle.borders.all.color = borderLineColor;
          }
        }

        // Summary metrics
        final milkingCount = cowsToExport.where((c) => c.columnMilking == 'Milking').length;
        final pregnantCount = cowsToExport.where((c) => c.columnPregnant == 'Pregnant').length;
        final dryCount = cowsToExport.where((c) => c.columnMilking == 'Dry').length;

        final summaryCell = sheet.getRangeByIndex(currentRow, 3, currentRow, totalColumns);
        summaryCell.merge();
        summaryCell.setText('Milking: $milkingCount  |  Pregnant: $pregnantCount  |  Dry: $dryCount');
        summaryCell.cellStyle.hAlign = xls.HAlignType.right;
      }

      // Save as stream and download
      final List<int> bytes = workbook.saveAsStream();
      workbook.dispose();

      final safeDocName = _documentTitle.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
      final fileName = '${safeDocName}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';

      await FileDownloadHelper.download(
        bytes: bytes,
        fileName: fileName,
      );

      CustomSnackbar.showSuccess(
        title: 'Excel Downloaded',
        message: '$fileName (${widget.controller.formatBytes(bytes.length)}) saved successfully.',
      );

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Export Failed',
        message: 'Could not generate Excel spreadsheet: $e',
      );
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // PAGE SETUP MODAL
  // ---------------------------------------------------------------------------
  void _openPageSetupDialog() {
    final titleCtrl = TextEditingController(text: _documentTitle);
    String tempOrientation = _pageOrientation;
    String tempPageSize = _pageSize;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              title: const Row(
                children: [
                  Icon(PhosphorIconsRegular.slidersHorizontal, size: 20, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Page & Sheet Setup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Document Header Title', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Sheet Orientation', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Landscape')),
                            selected: tempOrientation == 'Landscape',
                            onSelected: (val) {
                              if (val) setDlgState(() => tempOrientation = 'Landscape');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Portrait')),
                            selected: tempOrientation == 'Portrait',
                            onSelected: (val) {
                              if (val) setDlgState(() => tempOrientation = 'Portrait');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Paper Size', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('A4')),
                            selected: tempPageSize == 'A4',
                            onSelected: (val) {
                              if (val) setDlgState(() => tempPageSize = 'A4');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Letter')),
                            selected: tempPageSize == 'Letter',
                            onSelected: (val) {
                              if (val) setDlgState(() => tempPageSize = 'Letter');
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: () {
                    setState(() {
                      if (titleCtrl.text.trim().isNotEmpty) {
                        _documentTitle = titleCtrl.text.trim();
                      }
                      _pageOrientation = tempOrientation;
                      _pageSize = tempPageSize;
                    });
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Save Setup', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // COLUMNS SELECTOR DROPDOWN / MODAL
  // ---------------------------------------------------------------------------
  void _openColumnsSelectorDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setColState) {
            final all = CowTableColumn.values;
            final isAllSelected = _activeColumns.length == all.length;

            return AlertDialog(
              backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(PhosphorIconsRegular.columns, size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Columns (${_activeColumns.length}/${all.length})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      setColState(() {
                        setState(() {
                          if (isAllSelected) {
                            _activeColumns = [CowTableColumn.name, CowTableColumn.tag];
                          } else {
                            _activeColumns = List<CowTableColumn>.from(all);
                          }
                        });
                      });
                    },
                    child: Text(isAllSelected ? 'Deselect All' : 'Select All'),
                  ),
                ],
              ),
              content: SizedBox(
                width: 440,
                height: 480,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: all.length,
                  itemBuilder: (ctx, index) {
                    final col = all[index];
                    final isChecked = _activeColumns.contains(col);
                    return CheckboxListTile(
                      dense: true,
                      value: isChecked,
                      title: Text(col.exportLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      subtitle: Text(col.label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                      onChanged: (val) {
                        setColState(() {
                          _toggleColumn(col);
                        });
                      },
                    );
                  },
                ),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Done', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // MAIN BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final maxAvailWidth = (screenWidth - 32).clamp(260.0, 1400.0);
    final maxAvailHeight = (screenHeight - 32).clamp(280.0, 850.0);
    final dialogWidth = (screenWidth * 0.94).clamp(260.0, maxAvailWidth);
    final dialogHeight = (screenHeight * 0.90).clamp(280.0, maxAvailHeight);

    final displayedCows = _displayedPreviewCows;
    final exportableTotal = _exportableCows.length;
    final removedCount = _removedRowIds.length;
    final selectedCount = _selectedRowIds.length;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.16),
              blurRadius: 36,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          children: [
            // -----------------------------------------------------------------
            // Top Toolbar matching Image 4
            // -----------------------------------------------------------------
            _buildTopToolbar(context, isDark, selectedCount, removedCount),
            const Divider(height: 1, thickness: 1, color: Color(0xFF1E293B)),

            // -----------------------------------------------------------------
            // Preview Container with Green Card Header
            // -----------------------------------------------------------------
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      // Green Header Banner
                      _buildGreenBanner(exportableTotal),

                      // Preview Table
                      Expanded(
                        child: displayedCows.isEmpty
                            ? _buildEmptyState(isDark)
                            : _buildPreviewTable(displayedCows, isDark),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TOP TOOLBAR
  // ---------------------------------------------------------------------------
  Widget _buildTopToolbar(BuildContext context, bool isDark, int selectedCount, int removedCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Scrollable left tools if screen space is tight
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Search in preview input
                  SizedBox(
                    width: 240,
                    child: TextField(
                      controller: _previewSearchController,
                      onChanged: (val) => setState(() => _previewSearchQuery = val),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search in preview...',
                        hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textSecondaryLight),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        suffixIcon: _previewSearchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 16),
                                onPressed: () {
                                  _previewSearchController.clear();
                                  setState(() => _previewSearchQuery = '');
                                },
                              )
                            : null,
                        isDense: true,
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // 2. Toggle: Total row
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.8,
                        child: Switch(
                          value: _includeTotalRow,
                          activeThumbColor: AppColors.primary,
                          activeTrackColor: AppColors.primary.withValues(alpha: 0.35),
                          onChanged: (val) => setState(() => _includeTotalRow = val),
                        ),
                      ),
                      const Text('Total row', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(width: 10),

                  // 3. Toggle: Borders
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.8,
                        child: Switch(
                          value: _showBorders,
                          activeThumbColor: AppColors.primary,
                          activeTrackColor: AppColors.primary.withValues(alpha: 0.35),
                          onChanged: (val) => setState(() => _showBorders = val),
                        ),
                      ),
                      const Text('Borders', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(width: 12),

                  // 4. Columns Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(PhosphorIconsRegular.columns, size: 16),
                    label: Text('Columns (${_activeColumns.length}/24)', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    onPressed: _openColumnsSelectorDialog,
                  ),
                  const SizedBox(width: 10),

                  // 5. Page setup Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(PhosphorIconsRegular.article, size: 16),
                    label: const Text('Page setup', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    onPressed: _openPageSetupDialog,
                  ),
                  const SizedBox(width: 10),

                  // 6. Remove (X) Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: selectedCount > 0 ? Colors.redAccent : Colors.grey,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(PhosphorIconsRegular.trash, size: 16),
                    label: Text('Remove ($selectedCount)', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    onPressed: selectedCount > 0 ? _removeSelectedRows : null,
                  ),
                  const SizedBox(width: 10),

                  // 7. Reset (X) Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: removedCount > 0 ? AppColors.primary : Colors.grey,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise, size: 16),
                    label: Text('Reset ($removedCount)', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    onPressed: removedCount > 0 ? _resetRemovedRows : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 8. Download Excel (.xlsx) Action Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: _isGenerating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(PhosphorIconsRegular.fileArrowDown, size: 18),
            label: Text(
              _isGenerating ? 'Exporting...' : 'Download Excel',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            onPressed: _isGenerating ? null : _generateAndDownloadExcel,
          ),
          const SizedBox(width: 10),

          // Close modal button
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 22),
            tooltip: 'Close Preview',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // GREEN HEADER BANNER
  // ---------------------------------------------------------------------------
  Widget _buildGreenBanner(int totalRecords) {
    final nowStr = DateFormat('dd MMM yyyy').format(DateTime.now());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.primary, // Ayushka Brand Primary Deep Forest Olive (#384C28)
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _documentTitle,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$totalRecords records',
                  style: const TextStyle(
                    color: Color(0xFFD4E2CA), // Soft brand leaf sage tint
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Generated $nowStr',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PREVIEW TABLE
  // ---------------------------------------------------------------------------
  Widget _buildPreviewTable(List<CowModel> cows, bool isDark) {
    const double checkboxColWidth = 44.0;
    const double srNoColWidth = 55.0;

    // Accurate calculation matching the exact sum of table row cells
    final totalColsWidth = checkboxColWidth +
        srNoColWidth +
        _activeColumns.fold<double>(
          0.0,
          (prev, col) => prev + col.defaultWidth,
        );

    final allVisibleIds = cows.map((c) => c.id).toSet();
    final isAllSelected = allVisibleIds.isNotEmpty && allVisibleIds.every(_selectedRowIds.contains);

    return Scrollbar(
      controller: _horizontalScrollController,
      thumbVisibility: true,
      trackVisibility: true,
      child: SingleChildScrollView(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: totalColsWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------------------------------------------------------------
              // Table Header Row with Checkbox, Sr No, and Column Headers (with 'x')
              // ---------------------------------------------------------------
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                      width: 1.0,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    // Checkbox column
                    SizedBox(
                      width: checkboxColWidth,
                      child: Center(
                        child: Checkbox(
                          value: isAllSelected,
                          activeColor: AppColors.primary,
                          onChanged: (_) => _toggleSelectAll(),
                        ),
                      ),
                    ),
                    // Sr No
                    SizedBox(
                      width: srNoColWidth,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Text(
                          'Sr No',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white70 : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                    // Active Columns with sort arrows and 'x' remove button
                    ..._activeColumns.map((col) {
                      final isSorted = _sortColumn == col;
                      return SizedBox(
                        width: col.defaultWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                          child: Row(
                            children: [
                              // Column label & sort
                              Expanded(
                                child: InkWell(
                                  onTap: () => _onSort(col),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          col.exportLabel,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: isSorted
                                                ? AppColors.primary
                                                : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        isSorted
                                            ? (_isSortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                                            : PhosphorIconsRegular.arrowsDownUp,
                                        size: 13,
                                        color: isSorted ? AppColors.primary : Colors.grey.shade500,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // 'x' Remove column button
                              InkWell(
                                onTap: () => _removeColumn(col),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.all(2.0),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 13,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // ---------------------------------------------------------------
              // High-Performance Virtualized Table Data Rows via ListView.builder
              // ---------------------------------------------------------------
              Expanded(
                child: Scrollbar(
                  controller: _verticalScrollController,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _verticalScrollController,
                    itemCount: cows.length,
                    itemExtent: 40.0,
                    itemBuilder: (context, index) {
                      final cow = cows[index];
                      final isSelected = _selectedRowIds.contains(cow.id);
                      final isEven = index % 2 == 1;

                      Color rowBg;
                      if (isSelected) {
                        rowBg = AppColors.primary.withValues(alpha: 0.12);
                      } else if (isEven) {
                        rowBg = isDark ? const Color(0xFF1E293B).withValues(alpha: 0.4) : const Color(0xFFF8FAFC);
                      } else {
                        rowBg = isDark ? Colors.transparent : Colors.white;
                      }

                      return Container(
                        height: 40.0,
                        decoration: BoxDecoration(
                          color: rowBg,
                          border: Border(
                            bottom: BorderSide(
                              color: _showBorders
                                  ? (isDark ? const Color(0xFF334155).withValues(alpha: 0.6) : const Color(0xFFE2E8F0))
                                  : Colors.transparent,
                              width: 0.8,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            // Row Checkbox
                            SizedBox(
                              width: checkboxColWidth,
                              child: Center(
                                child: Checkbox(
                                  value: isSelected,
                                  activeColor: AppColors.primary,
                                  onChanged: (_) => _toggleRowSelect(cow.id),
                                ),
                              ),
                            ),
                            // Sr No
                            SizedBox(
                              width: srNoColWidth,
                              child: Center(
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ),
                            // Columns
                            ..._activeColumns.map((col) {
                              final val = col.getValue(cow);
                              return Container(
                                width: col.defaultWidth,
                                height: 40.0,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                alignment: col.numeric ? Alignment.centerRight : Alignment.centerLeft,
                                decoration: BoxDecoration(
                                  border: _showBorders
                                      ? Border(
                                          right: BorderSide(
                                            color: isDark ? const Color(0xFF334155).withValues(alpha: 0.4) : const Color(0xFFE2E8F0),
                                            width: 0.8,
                                          ),
                                        )
                                      : null,
                                ),
                                child: Text(
                                  val,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: col == CowTableColumn.name || col == CowTableColumn.tag ? FontWeight.w600 : FontWeight.normal,
                                    fontFamily: col == CowTableColumn.tag || col == CowTableColumn.dob ? 'monospace' : null,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // ---------------------------------------------------------------
              // Bottom Total Row (if enabled)
              // ---------------------------------------------------------------
              if (_includeTotalRow)
                Container(
                  height: 38.0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Total: ${cows.length} Records',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.primaryLight : AppColors.primary,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          'Milking: ${cows.where((c) => c.columnMilking == 'Milking').length}   |   Pregnant: ${cows.where((c) => c.columnPregnant == 'Pregnant').length}   |   Dry: ${cows.where((c) => c.columnMilking == 'Dry').length}',
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(PhosphorIconsRegular.magnifyingGlass, size: 36, color: AppColors.textSecondaryLight),
            const SizedBox(height: 12),
            const Text(
              'No records match preview filters',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try clearing search keywords or restoring excluded rows.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
            ),
            const SizedBox(height: 14),
            if (_removedRowIds.isNotEmpty)
              CustomButton(
                text: 'Restore All Rows',
                icon: PhosphorIconsRegular.arrowCounterClockwise,
                width: 160,
                height: 36,
                onPressed: _resetRemovedRows,
              ),
          ],
        ),
      ),
    );
  }
}
