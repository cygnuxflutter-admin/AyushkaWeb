import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:ayushka/app/core/widgets/custom_snackbar.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import 'package:ayushka/app/routes/app_routes.dart';
import '../models/milk_matrix_model.dart';
import '../services/milk_api_service.dart';
import '../utils/milk_matrix_pdf_exporter.dart';

/// Controller for Milk Summary (Filtered) Matrix Screen
class MilkSummaryController extends GetxController {
  MilkSummaryController({
    MilkApiService? apiService,
    GaushalaSessionService? gaushalaService,
    StorageService? storageService,
  })  : _apiService = apiService ??
            (Get.isRegistered<MilkApiService>()
                ? Get.find<MilkApiService>()
                : Get.put(MilkApiService())),
        _gaushalaService = gaushalaService ??
            (Get.isRegistered<GaushalaSessionService>()
                ? Get.find<GaushalaSessionService>()
                : Get.put(GaushalaSessionService())),
        _storageService = storageService ??
            (Get.isRegistered<StorageService>()
                ? Get.find<StorageService>()
                : Get.put(StorageService()));

  final MilkApiService _apiService;
  final GaushalaSessionService _gaushalaService;
  final StorageService _storageService;

  UserModel? get currentUser => _storageService.getUser();
  String get currentGaushalaId => _gaushalaService.selectedGaushalaId;
  String get currentGaushalaName => _gaushalaService.selectedGaushalaName;

  // ---------------------------------------------------------------------------
  // DATE RANGE SELECTION & VALIDATION
  // ---------------------------------------------------------------------------
  // Presets: '7_days', '15_days', '30_days', 'custom'
  final RxString selectedPreset = '7_days'.obs;

  final Rx<DateTime> startDate = DateTime.now().subtract(const Duration(days: 6)).obs;
  final Rx<DateTime> endDate = DateTime.now().obs;

  String get startDateFormatted => DateFormat('yyyy-MM-dd').format(startDate.value);
  String get endDateFormatted => DateFormat('yyyy-MM-dd').format(endDate.value);

  String get dateRangeDisplay {
    final s = DateFormat('dd MMM yyyy').format(startDate.value);
    final e = DateFormat('dd MMM yyyy').format(endDate.value);
    final days = endDate.value.difference(startDate.value).inDays + 1;
    return '$s – $e ($days days)';
  }

  // ---------------------------------------------------------------------------
  // DATA & STATE
  // ---------------------------------------------------------------------------
  final RxBool isLoading = false.obs;
  final RxBool isExporting = false.obs;
  final RxString errorMessage = ''.obs;

  final Rxn<MilkMatrixData> rawMatrixData = Rxn<MilkMatrixData>();
  final RxString searchQuery = ''.obs;

  // ---------------------------------------------------------------------------
  // SHED NUMBER FILTER
  // ---------------------------------------------------------------------------
  final RxnString selectedShedNumber = RxnString();
  final RxList<ShedModel> availableSheds = <ShedModel>[].obs;
  final RxBool isLoadingSheds = false.obs;

  // ---------------------------------------------------------------------------
  // VIEW MODES & DISPLAY OPTIONS (HORIZ / VERTICAL SCROLL REDUCTION)
  // ---------------------------------------------------------------------------
  /// 'all_shifts' (Morning, Evening, Total) | 'total_only' (Daily Total only - fits 7 days on screen)
  final RxString matrixViewMode = 'all_shifts'.obs;

  bool get isDailyTotalOnly => matrixViewMode.value == 'total_only';

  void setMatrixViewMode(String mode) {
    matrixViewMode.value = mode;
  }

  void toggleMatrixViewMode() {
    matrixViewMode.value = matrixViewMode.value == 'all_shifts' ? 'total_only' : 'all_shifts';
  }

  /// Toggle for KPI metric cards to save vertical screen space
  final RxBool showKpiCards = true.obs;

  void toggleKpiCards() {
    showKpiCards.value = !showKpiCards.value;
  }

  // ---------------------------------------------------------------------------
  // SORTING CONFIG
  // ---------------------------------------------------------------------------
  final Rx<MilkMatrixSortConfig> sortConfig = const MilkMatrixSortConfig(
    columnType: MilkSortColumnType.cow,
    direction: SortDirection.ascending,
  ).obs;

  // ---------------------------------------------------------------------------
  // LIFECYCLE
  // ---------------------------------------------------------------------------
  Worker? _gaushalaWorker;

  @override
  void onInit() {
    super.onInit();
    // Default to last 7 days
    applyPreset('7_days', fetchAfter: false);
    fetchSheds();
    fetchMatrixData();

    // Listen to Gaushala changes
    _gaushalaWorker = ever(_gaushalaService.selectedGaushala, (_) {
      selectedShedNumber.value = null;
      fetchSheds();
      fetchMatrixData();
    });
  }

  @override
  void onClose() {
    _gaushalaWorker?.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // PRESET & DATE RANGE ACTIONS
  // ---------------------------------------------------------------------------
  void applyPreset(String preset, {bool fetchAfter = true}) {
    selectedPreset.value = preset;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (preset == 'today') {
      startDate.value = today;
      endDate.value = today;
    } else if (preset == 'yesterday') {
      final yesterday = today.subtract(const Duration(days: 1));
      startDate.value = yesterday;
      endDate.value = yesterday;
    } else if (preset == '7_days') {
      startDate.value = today.subtract(const Duration(days: 6));
      endDate.value = today;
    } else if (preset == '15_days') {
      startDate.value = today.subtract(const Duration(days: 14));
      endDate.value = today;
    } else if (preset == '30_days') {
      startDate.value = today.subtract(const Duration(days: 29));
      endDate.value = today;
    } else if (preset == 'this_month') {
      startDate.value = DateTime(today.year, today.month, 1);
      endDate.value = today;
    }

    if (fetchAfter) {
      fetchMatrixData();
    }
  }

  bool get canShiftNext {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return endDate.value.isBefore(today);
  }

  void shiftPreviousPeriod() {
    final diffDays = endDate.value.difference(startDate.value).inDays + 1;
    startDate.value = startDate.value.subtract(Duration(days: diffDays));
    endDate.value = endDate.value.subtract(Duration(days: diffDays));
    selectedPreset.value = 'custom';
    fetchMatrixData();
  }

  void shiftNextPeriod() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diffDays = endDate.value.difference(startDate.value).inDays + 1;

    DateTime newEnd = endDate.value.add(Duration(days: diffDays));
    DateTime newStart = startDate.value.add(Duration(days: diffDays));

    if (newEnd.isAfter(today)) {
      newEnd = today;
      newStart = today.subtract(Duration(days: diffDays - 1));
    }

    startDate.value = newStart;
    endDate.value = newEnd;
    selectedPreset.value = 'custom';
    fetchMatrixData();
  }

  /// Sets custom date range with strict validation:
  /// - Both start and end dates are mandatory
  /// - startDate <= endDate
  /// - Date range cannot exceed 30 days
  bool setCustomDateRange(DateTime start, DateTime end) {
    // Normalize to date only
    final normalizedStart = DateTime(start.year, start.month, start.day);
    final normalizedEnd = DateTime(end.year, end.month, end.day);

    // 2. startDate <= endDate
    if (normalizedStart.isAfter(normalizedEnd)) {
      CustomSnackbar.showError(
        title: 'Invalid Date Range',
        message: 'Start date must be earlier than or equal to End date.',
      );
      return false;
    }

    // 3. Max 30 days range
    final diffDays = normalizedEnd.difference(normalizedStart).inDays + 1;
    if (diffDays > 30) {
      CustomSnackbar.showWarning(
        title: 'Date Range Exceeded',
        message: 'Date range cannot exceed 30 days (Selected $diffDays days). Please select a range of 30 days or fewer.',
      );
      return false;
    }

    selectedPreset.value = 'custom';
    startDate.value = normalizedStart;
    endDate.value = normalizedEnd;

    fetchMatrixData();
    return true;
  }

  // ---------------------------------------------------------------------------
  // SHEDS FETCH & FILTER ACTIONS
  // ---------------------------------------------------------------------------
  Future<void> fetchSheds() async {
    isLoadingSheds.value = true;
    try {
      final List<ShedModel> sheds = await _apiService.getSheds(
        gaushalaId: currentGaushalaId.isNotEmpty ? currentGaushalaId : null,
      );
      final List<ShedModel> sorted = List<ShedModel>.from(sheds)
        ..sort((a, b) => naturalCompare(a.display, b.display));
      availableSheds.assignAll(sorted);
    } catch (_) {
      availableSheds.clear();
    } finally {
      isLoadingSheds.value = false;
    }
  }

  void setShedNumber(String? shedNumber) {
    final String? normalized =
        (shedNumber == null || shedNumber.trim().isEmpty)
            ? null
            : shedNumber.trim();
    if (selectedShedNumber.value == normalized) return;
    selectedShedNumber.value = normalized;
    fetchMatrixData();
  }

  void clearShedFilter() {
    setShedNumber(null);
  }

  // ---------------------------------------------------------------------------
  // FETCH MATRIX DATA FROM BACKEND
  // ---------------------------------------------------------------------------
  Future<void> fetchMatrixData() async {
    // Final validation guard before fetching
    final diffDays = endDate.value.difference(startDate.value).inDays + 1;
    if (diffDays > 30) {
      errorMessage.value = 'Date range cannot exceed 30 days.';
      return;
    }
    if (startDate.value.isAfter(endDate.value)) {
      errorMessage.value = 'Start date must be on or before end date.';
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _apiService.getMilkMatrix(
        startDate: startDateFormatted,
        endDate: endDateFormatted,
        gaushalaId: currentGaushalaId.isNotEmpty ? currentGaushalaId : null,
        includeAllCows: true,
        shedNumber: selectedShedNumber.value,
      );

      rawMatrixData.value = res;
    } catch (e) {
      final cleanMsg = e.toString().replaceFirst('Exception: ', '');
      errorMessage.value = cleanMsg;
      CustomSnackbar.showError(
        title: 'Failed to Fetch Matrix',
        message: cleanMsg,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // SORTING CONTROLLER LOGIC
  // ---------------------------------------------------------------------------
  void toggleSort(MilkSortColumnType type, {String? targetDate}) {
    final current = sortConfig.value;

    if (current.isCurrent(type: type, targetDate: targetDate)) {
      if (current.direction == SortDirection.ascending) {
        sortConfig.value = current.copyWith(direction: SortDirection.descending);
      } else if (current.direction == SortDirection.descending) {
        sortConfig.value = current.copyWith(direction: SortDirection.ascending);
      } else {
        sortConfig.value = current.copyWith(direction: SortDirection.ascending);
      }
    } else {
      final bool defaultDesc = (type == MilkSortColumnType.totalMilk ||
          type == MilkSortColumnType.dailyVariance ||
          type == MilkSortColumnType.dateMorning ||
          type == MilkSortColumnType.dateEvening ||
          type == MilkSortColumnType.dateTotal);

      sortConfig.value = MilkMatrixSortConfig(
        columnType: type,
        date: targetDate,
        direction: defaultDesc ? SortDirection.descending : SortDirection.ascending,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // COMPUTED FILTERED & SORTED ROWS
  // ---------------------------------------------------------------------------
  List<MilkMatrixRow> get filteredAndSortedRows {
    final data = rawMatrixData.value;
    if (data == null) return const [];

    // 1. Search Filter
    List<MilkMatrixRow> list = data.rows.where((row) => row.matchesSearch(searchQuery.value)).toList();

    // 2. Multi-column Sort
    final sort = sortConfig.value;
    final isAsc = sort.direction == SortDirection.ascending;

    list.sort((a, b) {
      int cmp = 0;
      switch (sort.columnType) {
        case MilkSortColumnType.cow:
          cmp = naturalCompare(a.cattleId, b.cattleId);
          break;
        case MilkSortColumnType.tag:
          final numA = int.tryParse(a.tagId);
          final numB = int.tryParse(b.tagId);
          if (numA != null && numB != null) {
            cmp = numA.compareTo(numB);
          } else {
            cmp = naturalCompare(a.tagId, b.tagId);
          }
          break;
        case MilkSortColumnType.totalMilk:
          cmp = a.totalMilk.compareTo(b.totalMilk);
          break;
        case MilkSortColumnType.dateMorning:
          final valA = a.getEntryForDate(sort.date ?? '').morning;
          final valB = b.getEntryForDate(sort.date ?? '').morning;
          cmp = valA.compareTo(valB);
          break;
        case MilkSortColumnType.dateEvening:
          final valA = a.getEntryForDate(sort.date ?? '').evening;
          final valB = b.getEntryForDate(sort.date ?? '').evening;
          cmp = valA.compareTo(valB);
          break;
        case MilkSortColumnType.dateTotal:
          final valA = a.getEntryForDate(sort.date ?? '').total;
          final valB = b.getEntryForDate(sort.date ?? '').total;
          cmp = valA.compareTo(valB);
          break;
        case MilkSortColumnType.dailyVariance:
          if (hasVarianceComparison) {
            final valA = a.getDailyVariance(latestDate!, previousDate!);
            final valB = b.getDailyVariance(latestDate!, previousDate!);
            cmp = valA.compareTo(valB);
          }
          break;
      }
      return isAsc ? cmp : -cmp;
    });

    return list;
  }

  // ---------------------------------------------------------------------------
  // COMPUTED SUMMARY (REACTS TO SEARCH FILTER)
  // ---------------------------------------------------------------------------
  MilkMatrixSummary get activeSummary {
    final data = rawMatrixData.value;
    if (data == null) return const MilkMatrixSummary();

    // If search filter is active, recompute summary for visible rows
    if (searchQuery.value.trim().isNotEmpty) {
      return MilkMatrixSummary.computeFromRows(filteredAndSortedRows, data.dates);
    }

    return data.summary;
  }

  // ---------------------------------------------------------------------------
  // KPI METRICS
  // ---------------------------------------------------------------------------
  int get activeCowCount => filteredAndSortedRows.length;

  double get totalProductionLiters => activeSummary.totalMilk;

  double get dailyAverageProduction {
    final days = rawMatrixData.value?.dates.length ?? 0;
    if (days == 0) return 0.0;
    return totalProductionLiters / days;
  }

  double get averagePerCow {
    if (activeCowCount == 0) return 0.0;
    return totalProductionLiters / activeCowCount;
  }

  String get peakProductionDay {
    final data = rawMatrixData.value;
    if (data == null || data.dates.isEmpty) return '-';

    String peakDate = data.dates.first;
    double maxTotal = -1.0;

    for (final d in data.dates) {
      final total = activeSummary.getDayTotal(d).total;
      if (total > maxTotal) {
        maxTotal = total;
        peakDate = d;
      }
    }

    if (maxTotal <= 0) return '-';
    try {
      final dt = DateTime.parse(peakDate);
      return '${DateFormat('dd MMM').format(dt)} (${maxTotal.toStringAsFixed(1)}L)';
    } catch (_) {
      return '$peakDate (${maxTotal.toStringAsFixed(1)}L)';
    }
  }

  // ---------------------------------------------------------------------------
  // DAY-OVER-DAY VARIANCE (TODAY VS YESTERDAY / BEFORE VS AFTER)
  // ---------------------------------------------------------------------------
  List<String> get sortedChronologicalDates {
    final dList = rawMatrixData.value?.dates ?? const [];
    return List<String>.from(dList)..sort();
  }

  String? get latestDate {
    final sorted = sortedChronologicalDates;
    return sorted.isNotEmpty ? sorted.last : null;
  }

  String? get previousDate {
    final sorted = sortedChronologicalDates;
    return sorted.length >= 2 ? sorted[sorted.length - 2] : null;
  }

  bool get hasVarianceComparison => latestDate != null && previousDate != null;

  String get latestDateDisplay {
    if (latestDate == null) return '';
    try {
      return DateFormat('dd MMM').format(DateTime.parse(latestDate!));
    } catch (_) {
      return latestDate!;
    }
  }

  String get previousDateDisplay {
    if (previousDate == null) return '';
    try {
      return DateFormat('dd MMM').format(DateTime.parse(previousDate!));
    } catch (_) {
      return previousDate!;
    }
  }

  double get todayTotalYield => latestDate != null ? activeSummary.getDayTotal(latestDate!).total : 0.0;
  double get yesterdayTotalYield => previousDate != null ? activeSummary.getDayTotal(previousDate!).total : 0.0;

  double get dayOverDayVariance => todayTotalYield - yesterdayTotalYield;

  String get dayOverDayVarianceFormatted {
    if (!hasVarianceComparison) return '-';
    final diff = dayOverDayVariance;
    if (diff > 0) {
      return '+ ( ${diff.toStringAsFixed(2)} )';
    } else if (diff < 0) {
      return '- ( ${diff.abs().toStringAsFixed(2)} )';
    } else {
      return '0.00';
    }
  }

  // ---------------------------------------------------------------------------
  // CLIENT-SIDE PDF EXPORT
  // ---------------------------------------------------------------------------
  final RxBool exportIncludeMorning = true.obs;
  final RxBool exportIncludeEvening = false.obs;

  void toggleExportMorning() {
    exportIncludeMorning.value = !exportIncludeMorning.value;
  }

  void toggleExportEvening() {
    exportIncludeEvening.value = !exportIncludeEvening.value;
  }

  String? get selectedShedName {
    final String? num = selectedShedNumber.value?.trim();
    if (num == null || num.isEmpty) return null;
    final ShedModel? match = availableSheds.firstWhereOrNull(
      (s) => s.shedNumber.trim() == num || s.display == num,
    );
    if (match != null) {
      final String name = match.shedName.trim();
      if (name.isNotEmpty) return name;
      return match.display;
    }
    return num;
  }

  Future<void> exportToPdf() async {
    if (!exportIncludeMorning.value && !exportIncludeEvening.value) {
      CustomSnackbar.showWarning(
        title: 'Select Shift',
        message: 'Please select at least one shift (Morning or Evening) to download the report.',
      );
      return;
    }

    final data = rawMatrixData.value;
    if (data == null || filteredAndSortedRows.isEmpty) {
      CustomSnackbar.showWarning(
        title: 'No Data to Export',
        message: 'There are no records in the selected date range to export.',
      );
      return;
    }

    isExporting.value = true;
    try {
      await MilkMatrixPdfExporter.exportToPdf(
        rows: filteredAndSortedRows,
        dates: data.dates,
        summary: activeSummary,
        startDate: startDateFormatted,
        endDate: endDateFormatted,
        gaushalaName: currentGaushalaName,
        shedNumber: selectedShedNumber.value,
        shedName: selectedShedName,
        includeMorning: exportIncludeMorning.value,
        includeEvening: exportIncludeEvening.value,
        searchQuery: searchQuery.value,
      );

      CustomSnackbar.showSuccess(
        title: 'Export Successful',
        message: 'Milk Summary (.pdf) exported directly to your downloads.',
      );
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Export Failed',
        message: 'Could not generate PDF report: $e',
      );
    } finally {
      isExporting.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // NAVIGATION & SHELL HELPERS
  // ---------------------------------------------------------------------------
  final RxBool isSidebarCollapsed = false.obs;

  void toggleSidebar() {
    isSidebarCollapsed.value = !isSidebarCollapsed.value;
  }

  void logout() async {
    await _storageService.clearAll();
    Get.offAllNamed(AppRoutes.auth);
  }
}
