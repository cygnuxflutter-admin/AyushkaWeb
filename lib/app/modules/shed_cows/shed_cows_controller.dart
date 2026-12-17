import 'dart:async';
import 'package:get/get.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../data/models/cow_model.dart';
import '../../data/models/gaushala_model.dart';
import '../../data/models/shed_model.dart';
import '../../data/models/user_model.dart';
import '../../data/services/api_service.dart';
import '../../data/services/gaushala_session_service.dart';
import '../../data/services/storage_service.dart';
import '../../routes/app_routes.dart';

/// Controller managing the Shed-to-Cows navigation module for Mobile & Tablet.
/// Fetches shed list from GET /sheds, cattle from GET /cows, and links them on tap.
class ShedCowsController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final StorageService _storageService = Get.find<StorageService>();
  final GaushalaSessionService _gaushalaService = Get.find<GaushalaSessionService>();

  // State Observables
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  final RxBool isLoadingSheds = false.obs;
  final RxBool isLoadingCows = false.obs;
  final RxBool isRefreshing = false.obs;

  // Master Lists
  final RxList<ShedModel> sheds = <ShedModel>[].obs;
  final RxList<CowModel> allGaushalaCows = <CowModel>[].obs;

  // Live Count Metrics by Shed ID
  final RxMap<String, int> cowCountByShed = <String, int>{}.obs;
  final RxMap<String, int> femaleCountByShed = <String, int>{}.obs;
  final RxMap<String, int> maleCountByShed = <String, int>{}.obs;
  final RxInt unassignedCowsCount = 0.obs;

  // Search & Filter for Sheds Screen
  final RxString searchShedQuery = ''.obs;

  // Selected Shed State for Cow List Screen
  final Rxn<ShedModel> selectedShed = Rxn<ShedModel>();
  final RxList<CowModel> selectedShedCows = <CowModel>[].obs;
  final RxString searchCowQuery = ''.obs;
  final RxString selectedGenderFilter = 'all'.obs; // 'all', 'female', 'male'

  String? get currentGaushalaId => _gaushalaService.selectedGaushalaId;
  String get currentGaushalaName => _gaushalaService.selectedGaushalaName;

  Worker? _gaushalaWorker;

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _storageService.getUser();

    // Handle incoming argument if passed directly (e.g. from existing shed screen)
    final args = Get.arguments;
    if (args is ShedModel) {
      selectedShed.value = args;
    } else if (args is Map && args['shed'] is ShedModel) {
      selectedShed.value = args['shed'] as ShedModel;
    }

    loadData(showLoading: true);

    // Listen to global gaushala change
    _gaushalaWorker = ever<GaushalaModel?>(_gaushalaService.selectedGaushala, (newG) {
      if (newG != null && newG.id.isNotEmpty) {
        loadData(showLoading: true);
      }
    });
  }

  @override
  void onClose() {
    _gaushalaWorker?.dispose();
    super.onClose();
  }

  /// Initial full sync: loads sheds and all gaushala cows to compute per-shed statistics
  Future<void> loadData({bool showLoading = false}) async {
    final gId = currentGaushalaId;
    if (gId == null || gId.trim().isEmpty) return;

    if (showLoading) {
      isLoadingSheds.value = true;
    }

    try {
      // 1. Fetch Sheds List from GET /sheds
      final shedsFuture = _apiService.getSheds(gaushalaId: gId);

      // 2. Fetch Cows List from GET /cows
      final cowsFuture = _apiService.getCows(gaushalaId: gId);

      final results = await Future.wait([shedsFuture, cowsFuture]);

      final fetchedSheds = results[0] as List<ShedModel>;
      final cowResponse = results[1] as CowListResponse;

      sheds.assignAll(fetchedSheds);
      allGaushalaCows.assignAll(cowResponse.allCows);

      _recalculateShedStatistics();

      // If a shed is currently selected, refresh its cows too
      if (selectedShed.value != null) {
        _refreshCowsForSelectedShed();
      }
    } catch (e) {
      CustomSnackbar.showError(
        title: 'Loading Failed',
        message: 'Could not fetch sheds and cattle data. Please check connection.',
      );
    } finally {
      isLoadingSheds.value = false;
      isRefreshing.value = false;
    }
  }

  /// Pull-to-refresh handler
  Future<void> refreshData() async {
    isRefreshing.value = true;
    await loadData(showLoading: false);
  }

  /// Calculates real-time cattle metrics grouped by shed
  void _recalculateShedStatistics() {
    final Map<String, int> totalMap = {};
    final Map<String, int> femaleMap = {};
    final Map<String, int> maleMap = {};
    int unassigned = 0;

    // Filter only active / alive cows
    final activeCows = allGaushalaCows.where((c) => !c.isDelete && !c.isDead).toList();

    for (final cow in activeCows) {
      final cowShed = cow.shed;
      if (cowShed == null || cowShed.id.trim().isEmpty) {
        unassigned++;
        continue;
      }

      // Try matching by shed ID first
      ShedModel? matchedShed = sheds.firstWhereOrNull((s) => s.id == cowShed.id);

      // Fallback: match by shedNumber or shedName
      if (matchedShed == null && cowShed.shedNumber.isNotEmpty) {
        matchedShed = sheds.firstWhereOrNull(
          (s) => s.shedNumber.toUpperCase() == cowShed.shedNumber.toUpperCase(),
        );
      }
      if (matchedShed == null && cowShed.shedName.isNotEmpty) {
        matchedShed = sheds.firstWhereOrNull(
          (s) => s.shedName.toLowerCase() == cowShed.shedName.toLowerCase(),
        );
      }

      final targetKey = matchedShed?.id ?? cowShed.id;
      totalMap[targetKey] = (totalMap[targetKey] ?? 0) + 1;

      if (cow.isFemale) {
        femaleMap[targetKey] = (femaleMap[targetKey] ?? 0) + 1;
      } else {
        maleMap[targetKey] = (maleMap[targetKey] ?? 0) + 1;
      }
    }

    cowCountByShed.assignAll(totalMap);
    femaleCountByShed.assignAll(femaleMap);
    maleCountByShed.assignAll(maleMap);
    unassignedCowsCount.value = unassigned;
  }

  /// Helper to get cow count for a specific shed
  int getCowCount(String shedId) => cowCountByShed[shedId] ?? 0;
  int getFemaleCount(String shedId) => femaleCountByShed[shedId] ?? 0;
  int getMaleCount(String shedId) => maleCountByShed[shedId] ?? 0;

  /// Filtered sheds based on search query
  List<ShedModel> get filteredSheds {
    final query = searchShedQuery.value.trim().toLowerCase();
    if (query.isEmpty) return sheds;

    return sheds.where((s) {
      final nameMatches = s.shedName.toLowerCase().contains(query);
      final numberMatches = s.shedNumber.toLowerCase().contains(query);
      final idMatches = s.id.toLowerCase().contains(query);
      return nameMatches || numberMatches || idMatches;
    }).toList();
  }

  /// Triggered when user taps on a shed card
  /// Fetches cows for this shed and opens the shed cow list screen
  Future<void> onSelectShed(ShedModel shed) async {
    selectedShed.value = shed;
    searchCowQuery.value = '';
    selectedGenderFilter.value = 'all';

    // Immediate UI feedback from cached allGaushalaCows
    _refreshCowsForSelectedShed();

    // Navigate to Shed Cows List screen
    Get.toNamed(AppRoutes.shedCowList, arguments: shed);

    // Concurrently fetch fresh data specifically for this shed from GET /cows API
    await fetchCowsForSelectedShed();
  }

  /// Populates selectedShedCows from local state
  void _refreshCowsForSelectedShed() {
    final shed = selectedShed.value;
    if (shed == null) return;

    final matching = allGaushalaCows.where((c) {
      if (c.isDelete || c.isDead) return false;
      return isCowInShed(c, shed);
    }).toList();

    selectedShedCows.assignAll(matching);
  }

  /// Fetches fresh cows directly from GET /cows API for the active shed
  Future<void> fetchCowsForSelectedShed() async {
    final shed = selectedShed.value;
    final gId = currentGaushalaId;
    if (shed == null || gId == null || gId.isEmpty) return;

    isLoadingCows.value = true;
    try {
      final response = await _apiService.getCows(
        gaushalaId: gId,
        shedId: shed.id,
      );

      // Filter and ensure accuracy
      final matching = response.allCows.where((c) {
        if (c.isDelete || c.isDead) return false;
        return isCowInShed(c, shed);
      }).toList();

      selectedShedCows.assignAll(matching);
    } catch (_) {
      // Fallback to locally cached cows
      _refreshCowsForSelectedShed();
    } finally {
      isLoadingCows.value = false;
    }
  }

  /// Checks whether a cow belongs to a shed
  bool isCowInShed(CowModel c, ShedModel shed) {
    if (c.shed == null) return false;

    // 1. Direct ID match
    if (c.shed!.id.isNotEmpty && shed.id.isNotEmpty && c.shed!.id == shed.id) {
      return true;
    }

    // 2. Shed Number match (case-insensitive)
    if (c.shed!.shedNumber.isNotEmpty && shed.shedNumber.isNotEmpty &&
        c.shed!.shedNumber.trim().toUpperCase() == shed.shedNumber.trim().toUpperCase()) {
      return true;
    }

    // 3. Shed Name match (case-insensitive)
    if (c.shed!.shedName.isNotEmpty && shed.shedName.isNotEmpty &&
        c.shed!.shedName.trim().toLowerCase() == shed.shedName.trim().toLowerCase()) {
      return true;
    }

    return false;
  }

  /// Filtered cows for the selected shed view
  List<CowModel> get filteredSelectedShedCows {
    final query = searchCowQuery.value.trim().toLowerCase();
    final gender = selectedGenderFilter.value;

    return selectedShedCows.where((cow) {
      // Gender filter
      if (gender == 'female' && !cow.isFemale) return false;
      if (gender == 'male' && cow.isFemale) return false;

      // Search text query filter
      if (query.isNotEmpty) {
        final tagMatches = cow.tagId.toLowerCase().contains(query);
        final nameMatches = (cow.calfName ?? '').toLowerCase().contains(query);
        final breedMatches = (cow.breed?.breedName ?? '').toLowerCase().contains(query);
        final typeMatches = (cow.cowType?.typeName ?? '').toLowerCase().contains(query);
        if (!tagMatches && !nameMatches && !breedMatches && !typeMatches) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  /// Stats for the currently selected shed
  int get selectedShedTotalCount => selectedShedCows.length;
  int get selectedShedFemaleCount => selectedShedCows.where((c) => c.isFemale).length;
  int get selectedShedMaleCount => selectedShedCows.where((c) => !c.isFemale).length;

  /// Open comprehensive cow details
  void openCowDetails(CowModel cow) {
    Get.toNamed(AppRoutes.cowDetails, arguments: {'cow': cow});
  }
}
