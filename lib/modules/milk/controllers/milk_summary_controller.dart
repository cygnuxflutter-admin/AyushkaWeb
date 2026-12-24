import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:ayushka/app/core/widgets/custom_snackbar.dart';
import 'package:ayushka/app/data/services/gaushala_session_service.dart';
import 'package:ayushka/app/data/services/session_manager.dart';
import 'package:ayushka/app/data/services/storage_service.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/user_model.dart';
import '../models/milk_ledger_column.dart';
import '../models/milk_matrix_model.dart';
import '../services/milk_api_service.dart';
import '../utils/milk_matrix_pdf_exporter.dart';

/// Controller for Milk Summary (Filtered) Matrix Screen
class MilkSummaryController extends GetxController {
  MilkSummaryController({
    MilkApiService? apiService,
    GaushalaSessionService? gaushalaService,
    StorageService? storageService,
  }) : _apiService =
           apiService ??
           (Get.isRegistered<MilkApiService>()
               ? Get.find<MilkApiService>()
               : Get.put(MilkApiService())),
       _gaushalaService =
           gaushalaService ??
           (Get.isRegistered<GaushalaSessionService>()
               ? Get.find<GaushalaSessionService>()
               : Get.put(GaushalaSessionService())),
       _storageService =
           storageService ??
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
  // Presets: 'today', 'yesterday', '7_days', '15_days', '30_days', 'this_month', 'custom'
  final RxString selectedPreset = 'today'.obs;

  final Rx<DateTime> startDate = DateTime.now().obs;
  final Rx<DateTime> endDate = DateTime.now().obs;

  String get startDateFormatted =>
      DateFormat('yyyy-MM-dd').format(startDate.value);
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
    matrixViewMode.value = matrixViewMode.value == 'all_shifts'
        ? 'total_only'
        : 'all_shifts';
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
    // Default to Today
    applyPreset('today', fetchAfter: false);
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
        message:
            'Date range cannot exceed 30 days (Selected $diffDays days). Please select a range of 30 days or fewer.',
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
    final String? normalized = (shedNumber == null || shedNumber.trim().isEmpty)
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

      await _loadPreviousDayData(res);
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
  // PREVIOUS DAY (YESTERDAY) COMPARISON DATA
  // ---------------------------------------------------------------------------
  /// Rows of the day before today, keyed by cow. Null when they could not be loaded.
  final Rxn<Map<String, MilkMatrixRow>> previousDayRows =
      Rxn<Map<String, MilkMatrixRow>>();

  /// The day before today (yyyy-MM-dd), independent of the selected range.
  String get previousDayDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateFormat(
      'yyyy-MM-dd',
    ).format(today.subtract(const Duration(days: 1)));
  }

  String get previousDayDisplay {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(previousDayDate));
    } catch (_) {
      return previousDayDate;
    }
  }

  static String _rowKey(MilkMatrixRow row) => row.cowId.isNotEmpty
      ? row.cowId
      : (row.cattleId.isNotEmpty ? row.cattleId : row.tagId);

  /// Uses the main response when it already covers the previous day,
  /// otherwise fetches that single day with the same filters.
  Future<void> _loadPreviousDayData(MilkMatrixData mainData) async {
    // The comparison columns are only offered for a date range.
    if (mainData.dates.length < 2) {
      previousDayRows.value = null;
      return;
    }
    final String day = previousDayDate;
    MilkMatrixData? source;
    if (mainData.dates.contains(day)) {
      source = mainData;
    } else {
      try {
        source = await _apiService.getMilkMatrix(
          startDate: day,
          endDate: day,
          gaushalaId: currentGaushalaId.isNotEmpty ? currentGaushalaId : null,
          includeAllCows: true,
          shedNumber: selectedShedNumber.value,
        );
      } catch (_) {
        source = null;
      }
    }
    previousDayRows.value = source == null
        ? null
        : {for (final r in source.rows) _rowKey(r): r};
  }

  /// Previous-day entry for a cow, or null if that day's data is unavailable.
  MilkMatrixShiftEntry? previousDayEntryFor(MilkMatrixRow row) {
    final map = previousDayRows.value;
    if (map == null) return null;
    return map[_rowKey(row)]?.getEntryForDate(previousDayDate) ??
        const MilkMatrixShiftEntry();
  }

  /// Previous-day totals across the currently visible (filtered) rows.
  MilkMatrixShiftEntry? get previousDayTotals {
    if (previousDayRows.value == null) return null;
    double m = 0, e = 0, t = 0;
    for (final row in filteredAndSortedRows) {
      final entry = previousDayEntryFor(row)!;
      m += entry.morning;
      e += entry.evening;
      t += entry.total;
    }
    return MilkMatrixShiftEntry(morning: m, evening: e, total: t);
  }

  /// Herd-level average per day across the selected range (days with milk only).
  MilkMatrixShiftEntry get averageDayTotals {
    final dates = rawMatrixData.value?.dates ?? const <String>[];
    final summary = activeSummary;
    return MilkMatrixShiftEntry.averageOf(dates.map(summary.getDayTotal));
  }

  // ---------------------------------------------------------------------------
  // SORTING CONTROLLER LOGIC
  // ---------------------------------------------------------------------------
  void toggleSort(MilkSortColumnType type, {String? targetDate}) {
    final current = sortConfig.value;

    if (current.isCurrent(type: type, targetDate: targetDate)) {
      if (current.direction == SortDirection.ascending) {
        sortConfig.value = current.copyWith(
          direction: SortDirection.descending,
        );
      } else if (current.direction == SortDirection.descending) {
        sortConfig.value = current.copyWith(direction: SortDirection.ascending);
      } else {
        sortConfig.value = current.copyWith(direction: SortDirection.ascending);
      }
    } else {
      // Every milk column starts highest-first; Cow and Tag start A-Z.
      final bool defaultDesc =
          type != MilkSortColumnType.cow && type != MilkSortColumnType.tag;

      sortConfig.value = MilkMatrixSortConfig(
        columnType: type,
        date: targetDate,
        direction: defaultDesc
            ? SortDirection.descending
            : SortDirection.ascending,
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
    List<MilkMatrixRow> list = data.rows
        .where((row) => row.matchesSearch(searchQuery.value))
        .toList();

    // 2. Multi-column Sort
    final sort = sortConfig.value;
    final isAsc = sort.direction == SortDirection.ascending;

    // Average / previous-day values are computed once per cow, not per comparison.
    final bool byAverage =
        sort.columnType == MilkSortColumnType.averageMorning ||
        sort.columnType == MilkSortColumnType.averageEvening ||
        sort.columnType == MilkSortColumnType.averageTotal;
    final bool byPreviousDay =
        sort.columnType == MilkSortColumnType.previousDayMorning ||
        sort.columnType == MilkSortColumnType.previousDayEvening ||
        sort.columnType == MilkSortColumnType.previousDayTotal;
    final Map<MilkMatrixRow, MilkMatrixShiftEntry> entryCache = {
      if (byAverage)
        for (final row in list) row: row.getAverageEntry(data.dates),
      if (byPreviousDay)
        for (final row in list)
          row: previousDayEntryFor(row) ?? const MilkMatrixShiftEntry(),
    };
    double cached(MilkMatrixRow row, MilkLedgerShift shift) =>
        MilkLedgerColumn.shiftValue(
          entryCache[row] ?? const MilkMatrixShiftEntry(),
          shift,
        );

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
        case MilkSortColumnType.averageMorning:
        case MilkSortColumnType.previousDayMorning:
          cmp = cached(
            a,
            MilkLedgerShift.morning,
          ).compareTo(cached(b, MilkLedgerShift.morning));
          break;
        case MilkSortColumnType.averageEvening:
        case MilkSortColumnType.previousDayEvening:
          cmp = cached(
            a,
            MilkLedgerShift.evening,
          ).compareTo(cached(b, MilkLedgerShift.evening));
          break;
        case MilkSortColumnType.averageTotal:
        case MilkSortColumnType.previousDayTotal:
          cmp = cached(
            a,
            MilkLedgerShift.total,
          ).compareTo(cached(b, MilkLedgerShift.total));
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
      return MilkMatrixSummary.computeFromRows(
        filteredAndSortedRows,
        data.dates,
      );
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

  double get todayTotalYield =>
      latestDate != null ? activeSummary.getDayTotal(latestDate!).total : 0.0;
  double get yesterdayTotalYield => previousDate != null
      ? activeSummary.getDayTotal(previousDate!).total
      : 0.0;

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
  // ---------------------------------------------------------------------------
  // COLUMN SELECTION (PREVIEW + PDF)
  // ---------------------------------------------------------------------------
  /// Keys of columns the user has unticked in the Columns menu.
  final RxSet<String> hiddenColumnKeys = <String>{}.obs;

  static const List<MilkLedgerShift> _allShifts = [
    MilkLedgerShift.morning,
    MilkLedgerShift.evening,
    MilkLedgerShift.total,
  ];

  static String _pdfDate(String rawDate) {
    try {
      return DateFormat('dd-MM-yy').format(DateTime.parse(rawDate));
    } catch (_) {
      return rawDate;
    }
  }

  /// Short label of the dates the Average covers, e.g. "21-23 Dec",
  /// "28 Nov-03 Dec", "30 Dec 26-02 Jan 27" or "21 Dec".
  String get averageRangeLabel {
    final sorted = sortedChronologicalDates;
    if (sorted.isEmpty) return '';
    try {
      final first = DateTime.parse(sorted.first);
      final last = DateTime.parse(sorted.last);
      if (first == last) return DateFormat('dd MMM').format(first);
      if (first.year != last.year) {
        return '${DateFormat('dd MMM yy').format(first)}-${DateFormat('dd MMM yy').format(last)}';
      }
      if (first.month != last.month) {
        return '${DateFormat('dd MMM').format(first)}-${DateFormat('dd MMM').format(last)}';
      }
      return '${DateFormat('dd').format(first)}-${DateFormat('dd MMM').format(last)}';
    } catch (_) {
      return '${sorted.first} to ${sorted.last}';
    }
  }

  static String _menuDate(String rawDate) {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(rawDate));
    } catch (_) {
      return rawDate;
    }
  }

  /// Every column the preview can show right now, in table order.
  /// Daily Totals mode offers only the Total column of each date group.
  List<MilkLedgerColumn> get availableColumns {
    final data = rawMatrixData.value;
    if (data == null) return const [];
    final dates = data.dates;
    final shifts = isDailyTotalOnly
        ? const [MilkLedgerShift.total]
        : _allShifts;

    final cols = <MilkLedgerColumn>[
      const MilkLedgerColumn(
        key: MilkLedgerColumn.cowKey,
        group: 'Cow details',
        label: 'Cow',
        pdfHeader: 'Cow',
      ),
      const MilkLedgerColumn(
        key: MilkLedgerColumn.tagKey,
        group: 'Cow details',
        label: 'Tag Number',
        pdfHeader: 'Tag\nNumber',
      ),
    ];

    for (final date in dates) {
      for (final shift in shifts) {
        cols.add(
          MilkLedgerColumn(
            key: MilkLedgerColumn.dateKey(date, shift),
            group: _menuDate(date),
            label: MilkLedgerColumn.shiftLabel(shift),
            pdfHeader:
                '${_pdfDate(date)}\n${MilkLedgerColumn.shiftLabel(shift)}',
            shift: shift,
            valueOf: (row) =>
                MilkLedgerColumn.shiftValue(row.getEntryForDate(date), shift),
          ),
        );
      }
    }

    // Average and the previous-day comparison only make sense for a
    // date range; a single day already shows everything in its own columns.
    if (dates.length < 2) return cols;

    for (final shift in shifts) {
      cols.add(
        MilkLedgerColumn(
          key: MilkLedgerColumn.averageKey(shift),
          group: 'Average ($averageRangeLabel, ${dates.length} days)',
          label: MilkLedgerColumn.shiftLabel(shift),
          // Three lines so the date range fits the narrow PDF column at full size.
          pdfHeader:
              'Average\n$averageRangeLabel\n${MilkLedgerColumn.shiftLabel(shift)}',
          shift: shift,
          valueOf: (row) =>
              MilkLedgerColumn.shiftValue(row.getAverageEntry(dates), shift),
        ),
      );
    }

    if (previousDayRows.value != null) {
      final prevDate = previousDayDate;
      for (final shift in shifts) {
        cols.add(
          MilkLedgerColumn(
            key: MilkLedgerColumn.previousDayKey(shift),
            group: '$previousDayDisplay (vs Avg)',
            label: MilkLedgerColumn.shiftLabel(shift),
            pdfHeader:
                '${_pdfDate(prevDate)}\n${MilkLedgerColumn.shiftLabel(shift)}',
            shift: shift,
            valueOf: (row) => MilkLedgerColumn.shiftValue(
              previousDayEntryFor(row) ?? const MilkMatrixShiftEntry(),
              shift,
            ),
            // Same colouring as the preview: previous day vs the range average.
            compareOf: (row) =>
                MilkLedgerColumn.shiftValue(row.getAverageEntry(dates), shift),
            totalCompareValue: MilkLedgerColumn.shiftValue(
              averageDayTotals,
              shift,
            ),
          ),
        );
      }
    }

    return cols;
  }

  /// Columns that are available and ticked, in table order.
  List<MilkLedgerColumn> get visibleColumns =>
      availableColumns.where((c) => !hiddenColumnKeys.contains(c.key)).toList();

  Set<String> get visibleColumnKeys => visibleColumns.map((c) => c.key).toSet();

  bool isColumnHidden(String key) => hiddenColumnKeys.contains(key);

  void toggleColumn(String key) {
    if (hiddenColumnKeys.contains(key)) {
      hiddenColumnKeys.remove(key);
    } else {
      hiddenColumnKeys.add(key);
    }
  }

  void showAllColumns() => hiddenColumnKeys.clear();

  void hideAllColumns() =>
      hiddenColumnKeys.addAll(availableColumns.map((c) => c.key));

  /// Whether every available column of [shift] is ticked (drives the Morning/Evening shortcuts).
  bool isShiftSelected(MilkLedgerShift shift) {
    final keys = availableColumns
        .where((c) => c.shift == shift)
        .map((c) => c.key)
        .toList();
    if (keys.isEmpty) return false;
    return keys.every((k) => !hiddenColumnKeys.contains(k));
  }

  /// Shortcut: ticks or unticks every Morning (or Evening) column at once.
  void toggleShiftColumns(MilkLedgerShift shift) {
    final keys = availableColumns
        .where((c) => c.shift == shift)
        .map((c) => c.key);
    if (isShiftSelected(shift)) {
      hiddenColumnKeys.addAll(keys);
    } else {
      hiddenColumnKeys.removeAll(keys);
    }
  }

  int get pdfMaxDataColumns => MilkMatrixPdfExporter.maxDataColumns(
    includeCow: !isColumnHidden(MilkLedgerColumn.cowKey),
    includeTag: !isColumnHidden(MilkLedgerColumn.tagKey),
  );

  int get selectedDataColumnCount =>
      visibleColumns.where((c) => !c.isIdentity).length;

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
    final data = rawMatrixData.value;
    if (data == null || filteredAndSortedRows.isEmpty) {
      CustomSnackbar.showWarning(
        title: 'No Data to Export',
        message: 'There are no records in the selected date range to export.',
      );
      return;
    }

    final visible = visibleColumns;
    final dataColumns = visible.where((c) => !c.isIdentity).toList();
    if (dataColumns.isEmpty) {
      CustomSnackbar.showWarning(
        title: 'Select Columns',
        message:
            'Please select at least one milk column from "Columns" to download the report.',
      );
      return;
    }

    final bool includeCow = visible.any(
      (c) => c.key == MilkLedgerColumn.cowKey,
    );
    final bool includeTag = visible.any(
      (c) => c.key == MilkLedgerColumn.tagKey,
    );
    // Too many columns for side by side -> the exporter prints one full-width table instead.
    final bool sideBySide = MilkMatrixPdfExporter.fitsSideBySide(
      dataColumnCount: dataColumns.length,
      includeCow: includeCow,
      includeTag: includeTag,
    );

    // Sort like before: by the first Morning column, else the first Evening column.
    int sortIndex = dataColumns.indexWhere(
      (c) => c.shift == MilkLedgerShift.morning,
    );
    if (sortIndex < 0) {
      sortIndex = dataColumns.indexWhere(
        (c) => c.shift == MilkLedgerShift.evening,
      );
    }
    if (sortIndex < 0) sortIndex = 0;

    isExporting.value = true;
    try {
      await MilkMatrixPdfExporter.exportColumnsToPdf(
        rows: filteredAndSortedRows,
        columns: [
          for (final c in dataColumns)
            MilkPdfColumn(
              header: c.pdfHeader,
              valueOf: c.valueOf!,
              compareOf: c.compareOf,
              totalCompareValue: c.totalCompareValue,
            ),
        ],
        includeCow: includeCow,
        includeTag: includeTag,
        sortColumnIndex: sortIndex,
        startDate: startDateFormatted,
        endDate: endDateFormatted,
        gaushalaName: currentGaushalaName,
        shedNumber: selectedShedNumber.value,
        shedName: selectedShedName,
        searchQuery: searchQuery.value,
      );

      CustomSnackbar.showSuccess(
        title: 'Export Successful',
        message: sideBySide
            ? 'Milk Summary (.pdf) exported directly to your downloads.'
            : 'Milk Summary (.pdf) exported as a single table (too many columns for side by side).',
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

  Future<void> logout() => SessionManager.logout();
}
