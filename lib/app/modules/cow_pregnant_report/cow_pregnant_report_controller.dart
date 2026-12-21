import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/custom_snackbar.dart';
import 'cow_pregnant_report_pdf_exporter.dart';
import '../../data/models/cow_pregnant_report_model.dart';
import '../../data/models/shed_model.dart';
import '../../data/models/user_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/gaushala_session_service.dart';
import '../../data/services/storage_service.dart';
import '../../routes/app_routes.dart';

/// Controller for "Cattle Type & Pregnant Report" (Shed-wise Pregnant Cattle List)
class CowPregnantReportController extends GetxController {
  CowPregnantReportController({
    ApiService? apiService,
    GaushalaSessionService? gaushalaService,
    StorageService? storageService,
  })  : _apiService = apiService ?? Get.find<ApiService>(),
        _gaushalaService = gaushalaService ?? Get.find<GaushalaSessionService>(),
        _storageService = storageService ?? Get.find<StorageService>();

  final ApiService _apiService;
  final GaushalaSessionService _gaushalaService;
  final StorageService _storageService;

  UserModel? get currentUser => _storageService.getUser();
  String get currentGaushalaId => _gaushalaService.selectedGaushalaId;
  String get currentGaushalaName => _gaushalaService.selectedGaushalaName;

  // ---------------------------------------------------------------------------
  // FILTER STATE
  // ---------------------------------------------------------------------------
  final RxString selectedIsMilking = 'all'.obs; // 'all' | 'true' | 'false'
  final RxString selectedIsPregnant = 'all'.obs; // 'all' | 'true' | 'false'
  final RxnString selectedShedNumber = RxnString();
  final Rx<DateTime> selectedDate = DateTime.now().obs;

  /// 'shed_wise' (default) | 'combined'
  final RxString viewMode = 'shed_wise'.obs;

  String get selectedDateFormatted =>
      DateFormat('yyyy-MM-dd').format(selectedDate.value);

  String get selectedDateDisplay =>
      DateFormat('dd-MM-yyyy').format(selectedDate.value);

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
  final RxString errorMessage = ''.obs;
  final Rxn<CowPregnantReportModel> reportData =
      Rxn<CowPregnantReportModel>();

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

  // ---------------------------------------------------------------------------
  // LIFECYCLE
  // ---------------------------------------------------------------------------
  Worker? _gaushalaWorker;

  @override
  void onInit() {
    super.onInit();
    loadFiltersAndReport();

    _gaushalaWorker = ever(_gaushalaService.selectedGaushala, (_) {
      selectedIsMilking.value = 'all';
      selectedIsPregnant.value = 'all';
      selectedShedNumber.value = null;
      loadFiltersAndReport();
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
  Future<void> loadFiltersAndReport() async {
    await Future.wait([
      fetchSheds(),
      fetchReport(),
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
      final sorted = List<ShedModel>.from(list)
        ..sort((a, b) => _naturalCompare(a.display, b.display));
      availableSheds.assignAll(sorted);
    } catch (_) {
      availableSheds.clear();
    }
  }

  Future<void> fetchReport() async {
    if (currentGaushalaId.isEmpty) {
      reportData.value = const CowPregnantReportModel();
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _apiService.fetchCowPregnantReport(
        gaushalaId: currentGaushalaId,
        isMilking: selectedIsMilking.value,
        isPregnant: selectedIsPregnant.value,
        shedNumber: selectedShedNumber.value,
        date: selectedDateFormatted,
      );
      reportData.value = res;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      errorMessage.value = msg;
      reportData.value = null;
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // FILTER ACTIONS (AUTO-RELOAD REPORT)
  // ---------------------------------------------------------------------------
  String _normalizeBooleanFilter(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == 'true' || normalized == 'false' || normalized == 'all') {
      return normalized!;
    }
    return 'all';
  }

  void setIsMilking(String value) {
    final normalized = _normalizeBooleanFilter(value);
    if (selectedIsMilking.value == normalized) return;
    selectedIsMilking.value = normalized;
    fetchReport();
  }

  void setIsPregnant(String value) {
    final normalized = _normalizeBooleanFilter(value);
    if (selectedIsPregnant.value == normalized) return;
    selectedIsPregnant.value = normalized;
    fetchReport();
  }

  void setShedNumber(String? shedNumber) {
    final normalized = (shedNumber == null || shedNumber.trim().isEmpty)
        ? null
        : shedNumber.trim();
    if (selectedShedNumber.value == normalized) return;
    selectedShedNumber.value = normalized;
    fetchReport();
  }

  void setDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final current = DateTime(
      selectedDate.value.year,
      selectedDate.value.month,
      selectedDate.value.day,
    );
    if (normalized == current) return;
    selectedDate.value = normalized;
    fetchReport();
  }

  void resetToToday() {
    final now = DateTime.now();
    setDate(DateTime(now.year, now.month, now.day));
  }

  void setViewMode(String mode) {
    viewMode.value = mode;
  }

  void clearFilters() {
    selectedIsMilking.value = 'all';
    selectedIsPregnant.value = 'all';
    selectedShedNumber.value = null;
    final now = DateTime.now();
    selectedDate.value = DateTime(now.year, now.month, now.day);
    fetchReport();
  }

  // ---------------------------------------------------------------------------
  // PDF EXPORT
  // ---------------------------------------------------------------------------
  Future<void> exportPdf() async {
    final data = reportData.value;
    if (data == null || (data.sheds.isEmpty && data.rows.isEmpty)) {
      CustomSnackbar.showWarning(
        title: 'No Data to Export',
        message: 'There are no records for the selected filters to export.',
      );
      return;
    }

    isExporting.value = true;
    try {
      await CowPregnantReportPdfExporter.exportToPdf(
        report: data,
        selectedIsMilking: selectedIsMilking.value,
        selectedIsPregnant: selectedIsPregnant.value,
        selectedShedLabel: selectedShedNumber.value,
      );

      CustomSnackbar.showSuccess(
        title: 'PDF Downloaded',
        message: 'Pregnant Cattle Report (.pdf) exported to your downloads.',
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

  static int _naturalCompare(String a, String b) {
    final reg = RegExp(r'(\d+)|(\D+)');
    final matchesA =
        reg.allMatches(a.toLowerCase()).map((m) => m.group(0)!).toList();
    final matchesB =
        reg.allMatches(b.toLowerCase()).map((m) => m.group(0)!).toList();

    final minLen =
        matchesA.length < matchesB.length ? matchesA.length : matchesB.length;
    for (int i = 0; i < minLen; i++) {
      final numA = int.tryParse(matchesA[i]);
      final numB = int.tryParse(matchesB[i]);
      if (numA != null && numB != null) {
        final cmp = numA.compareTo(numB);
        if (cmp != 0) return cmp;
      } else {
        final cmp = matchesA[i].compareTo(matchesB[i]);
        if (cmp != 0) return cmp;
      }
    }
    return matchesA.length.compareTo(matchesB.length);
  }
}
