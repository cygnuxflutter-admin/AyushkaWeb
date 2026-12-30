import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/utils/file_download_helper.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../data/models/cow_pregnant_report_model.dart';
import '../../data/models/cow_reproduction_report_models.dart';
import '../../data/models/shed_model.dart';
import '../../data/models/user_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/gaushala_session_service.dart';
import '../../data/services/session_manager.dart';
import '../../data/services/storage_service.dart';
import 'cow_reproduction_report_pdf_exporter.dart';
import 'reproduction_report_table.dart';

/// Controller for Female Cow Reproduction Reports (All-in-One, Pregnancy, Delivery, Abortion).
class CowReproductionReportController extends GetxController {
  CowReproductionReportController({
    ApiService? apiService,
    GaushalaSessionService? gaushalaService,
    StorageService? storageService,
  })  : _apiService = apiService ?? Get.find<ApiService>(),
        _gaushalaService =
            gaushalaService ?? Get.find<GaushalaSessionService>(),
        _storageService = storageService ?? Get.find<StorageService>();

  final ApiService _apiService;
  final GaushalaSessionService _gaushalaService;
  final StorageService _storageService;

  UserModel? get currentUser => _storageService.getUser();
  String get currentGaushalaId => _gaushalaService.selectedGaushalaId;
  String get currentGaushalaName => _gaushalaService.selectedGaushalaName;

  // ---------------------------------------------------------------------------
  // TAB & SHELL STATE
  // ---------------------------------------------------------------------------
  /// 0: All-in-One, 1: Pregnancy, 2: Delivery, 3: Abortion
  final RxInt currentTabIndex = 0.obs;
  final RxBool isSidebarCollapsed = false.obs;

  void toggleSidebar() => isSidebarCollapsed.toggle();

  Future<void> logout() => SessionManager.logout();

  // ---------------------------------------------------------------------------
  // FILTER STATE
  // ---------------------------------------------------------------------------
  final RxnString selectedShedId = RxnString();
  final RxnString selectedShedNumber = RxnString();
  final RxString selectedIsMilking = 'all'.obs; // 'all' | 'true' | 'false'
  final RxString selectedIsPregnant = 'all'.obs; // 'all' | 'true' | 'false'
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rxn<DateTime> startDate = Rxn<DateTime>();
  final Rxn<DateTime> endDate = Rxn<DateTime>();
  final RxString cowSearchQuery = ''.obs;
  final RxBool groupByShed = false.obs;

  String get selectedDateFormatted =>
      DateFormat('yyyy-MM-dd').format(selectedDate.value);

  String? get startDateFormatted => startDate.value != null
      ? DateFormat('yyyy-MM-dd').format(startDate.value!)
      : null;

  String? get endDateFormatted => endDate.value != null
      ? DateFormat('yyyy-MM-dd').format(endDate.value!)
      : null;

  // ---------------------------------------------------------------------------
  // MASTER LISTS (SHEDS)
  // ---------------------------------------------------------------------------
  final RxList<ShedModel> availableSheds = <ShedModel>[].obs;
  final RxBool isLoadingFilters = false.obs;

  // ---------------------------------------------------------------------------
  // REPORT DATA & LOADING STATE
  // ---------------------------------------------------------------------------
  final RxBool isLoading = false.obs;
  final RxBool isExporting = false.obs;
  final RxBool isLoadingCowDetail = false.obs;
  final RxString errorMessage = ''.obs;

  final Rxn<ReproductionReportResponse> reproductionReport =
      Rxn<ReproductionReportResponse>();
  final Rxn<CowPregnantReportModel> pregnantReport =
      Rxn<CowPregnantReportModel>();
  final Rxn<DeliveryReportResponse> deliveryReport =
      Rxn<DeliveryReportResponse>();
  final Rxn<AbortionReportResponse> abortionReport =
      Rxn<AbortionReportResponse>();

  Worker? _gaushalaWorker;

  @override
  void onInit() {
    super.onInit();
    _loadSavedColumns();
    loadFiltersAndCurrentReport();

    _gaushalaWorker = ever(_gaushalaService.selectedGaushala, (_) {
      selectedShedId.value = null;
      selectedShedNumber.value = null;
      selectedIsMilking.value = 'all';
      selectedIsPregnant.value = 'all';
      loadFiltersAndCurrentReport();
    });
  }

  @override
  void onClose() {
    _gaushalaWorker?.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // DATA FETCHING
  // ---------------------------------------------------------------------------
  Future<void> loadFiltersAndCurrentReport() async {
    await Future.wait([
      fetchSheds(),
      fetchCurrentTabReport(),
    ]);
  }

  Future<void> fetchSheds() async {
    if (currentGaushalaId.isEmpty) {
      availableSheds.clear();
      return;
    }
    try {
      final list = await _apiService.getSheds(
        gaushalaId: currentGaushalaId,
      );
      availableSheds.assignAll(list);
    } catch (_) {
      availableSheds.clear();
    }
  }

  void setTab(int index) {
    if (currentTabIndex.value == index) return;
    currentTabIndex.value = index;
    fetchCurrentTabReport();
  }

  Future<void> fetchCurrentTabReport() async {
    if (currentGaushalaId.isEmpty) {
      reproductionReport.value = const ReproductionReportResponse();
      pregnantReport.value = const CowPregnantReportModel();
      deliveryReport.value = const DeliveryReportResponse();
      abortionReport.value = const AbortionReportResponse();
      errorMessage.value = 'Please select a Gaushala to view reports.';
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    try {
      switch (currentTabIndex.value) {
        case 0:
          reproductionReport.value =
              await _apiService.fetchCowReproductionReport(
            gaushalaId: currentGaushalaId,
            shedId: selectedShedId.value,
            shedNumber: selectedShedNumber.value,
            isMilking: selectedIsMilking.value,
            isPregnant: selectedIsPregnant.value,
            date: selectedDateFormatted,
          );
          break;
        case 1:
          pregnantReport.value = await _apiService.fetchCowPregnantReport(
            gaushalaId: currentGaushalaId,
            isMilking: selectedIsMilking.value,
            isPregnant: selectedIsPregnant.value,
            shedId: selectedShedId.value,
            shedNumber: selectedShedNumber.value,
            date: selectedDateFormatted,
          );
          break;
        case 2:
          deliveryReport.value = await _apiService.fetchCowDeliveryReport(
            gaushalaId: currentGaushalaId,
            shedId: selectedShedId.value,
            shedNumber: selectedShedNumber.value,
            isMilking: selectedIsMilking.value,
            isPregnant: selectedIsPregnant.value,
            date: selectedDateFormatted,
            startDate: startDateFormatted,
            endDate: endDateFormatted,
          );
          break;
        case 3:
          abortionReport.value = await _apiService.fetchCowAbortionReport(
            gaushalaId: currentGaushalaId,
            shedId: selectedShedId.value,
            shedNumber: selectedShedNumber.value,
            isMilking: selectedIsMilking.value,
            isPregnant: selectedIsPregnant.value,
            date: selectedDateFormatted,
            startDate: startDateFormatted,
            endDate: endDateFormatted,
          );
          break;
      }
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  /// Fetch complete reproduction detail for a single cow (used when clicking a row
  /// on Pregnancy, Delivery, or Abortion tabs).
  Future<ReproductionReportRow?> fetchSingleCowDetail(String cowId) async {
    if (cowId.trim().isEmpty) return null;
    isLoadingCowDetail.value = true;
    try {
      final res = await _apiService.fetchCowReproductionReport(
        gaushalaId: currentGaushalaId,
        cowId: cowId.trim(),
        date: selectedDateFormatted,
      );
      if (res.rows.isNotEmpty) {
        return res.rows.first;
      }
      if (res.sheds.isNotEmpty && res.sheds.first.rows.isNotEmpty) {
        return res.sheds.first.rows.first;
      }
      return null;
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Error',
        message: 'Failed to load cow reproduction details: $e',
      );
      return null;
    } finally {
      isLoadingCowDetail.value = false;
    }
  }

  /// Export Excel for Tab 2 (Pregnancy Report) using existing endpoint.
  Future<void> exportPregnantExcel() async {
    if (currentGaushalaId.isEmpty) return;
    isExporting.value = true;
    try {
      final res = await _apiService.exportCowPregnantReportExcel(
        gaushalaId: currentGaushalaId,
        isMilking: selectedIsMilking.value,
        isPregnant: selectedIsPregnant.value,
        shedId: selectedShedId.value,
        shedNumber: selectedShedNumber.value,
        date: selectedDateFormatted,
      );
      await FileDownloadHelper.download(
        bytes: res.bytes,
        fileName: res.fileName,
      );
      CustomSnackbar.showSuccess(
        title: 'Export Complete',
        message: 'Downloaded ${res.fileName}',
      );
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Export Failed',
        message: e.toString(),
      );
    } finally {
      isExporting.value = false;
    }
  }

  /// Download the current tab as a PDF: visible columns, current sort and cow
  /// search. Cows without a delivery / abortion are left out of those reports.
  Future<void> exportPdf() async {
    if (isExporting.value || isLoading.value) return;

    final tab = currentTab;
    final columns = visibleColumns;
    // After a failed load, the tab still holds data for older filters.
    final data = errorMessage.value.isEmpty
        ? currentReportData?.where((r) => r.hasRecord && matchesRow(r))
        : null;
    if (data == null || (data.sheds.isEmpty && data.rows.isEmpty)) {
      CustomSnackbar.showWarning(
        title: 'No Data to Export',
        message: 'There are no records for the selected filters to export.',
      );
      return;
    }
    if (columns.length > CowReproductionReportPdfExporter.maxColumns) {
      CustomSnackbar.showWarning(
        title: 'Too Many Columns',
        message:
            'Select up to ${CowReproductionReportPdfExporter.maxColumns} columns so the A4 PDF stays readable.',
      );
      return;
    }

    isExporting.value = true;
    try {
      await CowReproductionReportPdfExporter.exportToPdf(
        tab: tab,
        data: data,
        columns: columns,
        sort: currentSort,
        selectedIsMilking: selectedIsMilking.value,
        selectedIsPregnant: selectedIsPregnant.value,
        selectedShedLabel: selectedShedNumber.value,
        startDate: startDate.value,
        endDate: endDate.value,
        groupByShed: groupByShed.value,
      );
      CustomSnackbar.showSuccess(
        title: 'PDF Downloaded',
        message: '${tab.title} (.pdf) exported to your downloads.',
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
  // COLUMNS & SORTING (per tab)
  // ---------------------------------------------------------------------------
  /// Visible column ids by tab key. The choice is remembered on this device.
  final RxMap<String, List<String>> _visibleColumnIds =
      <String, List<String>>{}.obs;
  final RxMap<String, ReportSort?> _sorts = <String, ReportSort?>{
    for (final tab in ReportTab.all) tab.key: tab.defaultSort,
  }.obs;

  ReportTab get currentTab => ReportTab.all[currentTabIndex.value];
  ReportSort? get currentSort => _sorts[currentTab.key];

  List<ReportColumn> get visibleColumns {
    final tab = currentTab;
    final ids = _visibleColumnIds[tab.key] ?? tab.defaultColumnIds;
    return tab.columns.where((c) => ids.contains(c.id)).toList();
  }

  void _loadSavedColumns() {
    for (final tab in ReportTab.all) {
      final saved = _storageService.getReportColumns(tab.key);
      // The date columns were replaced by elapsed time. Ignore other ids that
      // no longer exist.
      const renamed = {
        'deliveryDate': 'deliveryTime',
        'pregnantDate': 'pregnantTime',
      };
      final valid = saved
          ?.map((id) => renamed[id] ?? id)
          .where((id) => tab.columns.any((c) => c.id == id))
          .toSet()
          .toList();
      if (valid != null && valid.isNotEmpty) _visibleColumnIds[tab.key] = valid;
    }
  }

  void _setVisibleColumns(List<String> ids) {
    final key = currentTab.key;
    _visibleColumnIds[key] = ids;
    _storageService.saveReportColumns(key, ids);
    // Don't keep sorting by a column the user can no longer see
    if (!ids.contains(_sorts[key]?.columnId)) _sorts[key] = null;
  }

  /// Shows or hides a column. The last visible column cannot be hidden.
  void toggleColumn(String columnId) {
    final ids = visibleColumns.map((c) => c.id).toList();
    if (!ids.remove(columnId)) ids.add(columnId);
    if (ids.isNotEmpty) _setVisibleColumns(ids);
  }

  void selectAllColumns() =>
      _setVisibleColumns(currentTab.columns.map((c) => c.id).toList());

  /// Hides every column except Cow ID, as one column always has to stay.
  void clearAllColumns() {
    final columns = currentTab.columns;
    final keep = columns.any((c) => c.id == ReportColumn.cowId.id)
        ? ReportColumn.cowId.id
        : columns.first.id;
    _setVisibleColumns([keep]);
  }

  void resetColumns() {
    final tab = currentTab;
    _setVisibleColumns(tab.defaultColumnIds);
    _sorts[tab.key] = tab.defaultSort;
  }

  /// Sorts ascending first, then flips on each further call.
  void toggleSort(String columnId) {
    final sort = currentSort;
    _sorts[currentTab.key] = ReportSort(
      columnId,
      ascending: sort?.columnId != columnId || !sort!.ascending,
    );
  }

  /// Data of the current tab, or null if it has not been loaded.
  ReportData? get currentReportData {
    switch (currentTabIndex.value) {
      case 0:
        final r = reproductionReport.value;
        return r == null ? null : ReportData.reproduction(r);
      case 1:
        final r = pregnantReport.value;
        return r == null ? null : ReportData.pregnancy(r);
      case 2:
        final r = deliveryReport.value;
        return r == null ? null : ReportData.delivery(r);
      default:
        final r = abortionReport.value;
        return r == null ? null : ReportData.abortion(r);
    }
  }

  bool matchesRow(ReportRowData r) =>
      matchesSearch(r.tagId, r.calfName, r.cattleId, r.cowId);

  // ---------------------------------------------------------------------------
  // FILTER ACTIONS
  // ---------------------------------------------------------------------------
  void setShed(ShedModel? shed) {
    selectedShedId.value = shed?.id;
    selectedShedNumber.value = shed?.shedNumber;
    fetchCurrentTabReport();
  }

  String _normalizeBooleanFilter(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == 'true' || normalized == 'false' || normalized == 'all') {
      return normalized!;
    }
    return 'all';
  }

  void setIsMilking(String? value) {
    final normalized = _normalizeBooleanFilter(value);
    if (selectedIsMilking.value == normalized) return;
    selectedIsMilking.value = normalized;
    fetchCurrentTabReport();
  }

  void setIsPregnant(String? value) {
    final normalized = _normalizeBooleanFilter(value);
    if (selectedIsPregnant.value == normalized) return;
    selectedIsPregnant.value = normalized;
    fetchCurrentTabReport();
  }

  void setDate(DateTime date) {
    selectedDate.value = DateTime(date.year, date.month, date.day);
    fetchCurrentTabReport();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    startDate.value =
        start != null ? DateTime(start.year, start.month, start.day) : null;
    endDate.value =
        end != null ? DateTime(end.year, end.month, end.day) : null;
    fetchCurrentTabReport();
  }

  void clearDateRange() {
    startDate.value = null;
    endDate.value = null;
    fetchCurrentTabReport();
  }

  void setCowSearchQuery(String query) {
    cowSearchQuery.value = query.trim();
  }

  void toggleGroupByShed(bool value) {
    groupByShed.value = value;
  }

  void clearAllFilters() {
    selectedShedId.value = null;
    selectedShedNumber.value = null;
    selectedIsMilking.value = 'all';
    selectedIsPregnant.value = 'all';
    final now = DateTime.now();
    selectedDate.value = DateTime(now.year, now.month, now.day);
    startDate.value = null;
    endDate.value = null;
    cowSearchQuery.value = '';
    fetchCurrentTabReport();
  }

  bool matchesSearch(String tagId, String calfName, String cattleId, String cowId) {
    final q = cowSearchQuery.value.toLowerCase();
    if (q.isEmpty) return true;
    return tagId.toLowerCase().contains(q) ||
        calfName.toLowerCase().contains(q) ||
        cattleId.toLowerCase().contains(q) ||
        cowId.toLowerCase().contains(q);
  }
}
