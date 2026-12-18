import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide MultipartFile, FormData;
import 'package:intl/intl.dart';
import 'package:ayushka/app/data/models/cow_model.dart';
import 'package:ayushka/app/data/models/notification_model.dart';
import 'package:ayushka/app/data/models/shed_model.dart';
import 'package:ayushka/app/data/models/worker_model.dart';
import 'package:ayushka/app/data/services/api_service.dart';
import '../models/fridge_stock_model.dart';
import '../models/milk_bulk_import_model.dart';
import '../models/milk_daily_summary_model.dart';
import '../models/milk_disposal_model.dart';
import '../models/milk_distribution_model.dart';
import '../models/milk_production_model.dart';
import '../models/milk_matrix_model.dart';
import '../utils/milk_excel_import_parser.dart';
import '../utils/milk_template_excel_generator.dart';

/// Centralized API service for the Milk Production & Distribution module.
/// Interacts with the backend REST endpoints under `/milk/*` using the existing ApiService Dio client.
class MilkApiService extends GetxService {
  final ApiService _apiService = Get.find<ApiService>();

  // ---------------------------------------------------------------------------
  // 1. DAILY BALANCE SHEET & SUMMARY
  // ---------------------------------------------------------------------------

  /// GET /api/v1/milk/daily-summary?gaushalaId={id}&date={YYYY-MM-DD}
  Future<MilkDailySummaryModel> getDailySummary({
    required String gaushalaId,
    required String date,
  }) async {
    try {
      final response = await _apiService.get(
        '/milk/daily-summary',
        queryParameters: {
          'gaushalaId': gaushalaId.trim(),
          'date': date.trim(),
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic payload = raw['data'] ?? raw;
        if (payload is Map) {
          return MilkDailySummaryModel.fromJson(Map<String, dynamic>.from(payload));
        }
      }
      return const MilkDailySummaryModel();
    } on DioException catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getDailySummary DioException: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getDailySummary Exception: $e');
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // 2. MILK PRODUCTION (COW-WISE & SHIFT-WISE)
  // ---------------------------------------------------------------------------

  /// GET /api/v1/milk/production?gaushalaId={id}&date={date}&shift={morning|evening}&page={page}&limit={limit}
  Future<MilkProductionPaginatedResult> getProductionList({
    required String gaushalaId,
    required String date,
    String? shift,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final Map<String, dynamic> query = {
        'gaushalaId': gaushalaId.trim(),
        'date': date.trim(),
        'page': page,
        'limit': limit,
      };

      if (shift != null && shift.isNotEmpty && shift.toLowerCase() != 'all') {
        query['shift'] = shift.trim().toLowerCase();
      }

      final response = await _apiService.get(
        '/milk/production',
        queryParameters: query,
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;

        List<MilkProductionModel> items = [];
        int total = 0;
        int currentPage = page;
        int currentLimit = limit;
        int totalPages = 1;

        if (dataField is Map) {
          final map = Map<String, dynamic>.from(dataField);
          final listRaw = map['items'] ?? map['productions'] ?? map['records'] ?? map['data'];
          if (listRaw is List) {
            items = listRaw.map((e) => MilkProductionModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          }
          total = _toInt(map['total'] ?? map['totalItems'] ?? map['count'] ?? items.length);
          currentPage = _toInt(map['page'] ?? map['currentPage'] ?? page);
          currentLimit = _toInt(map['limit'] ?? limit);
          totalPages = _toInt(map['totalPages'] ?? ((total / currentLimit).ceil() <= 0 ? 1 : (total / currentLimit).ceil()));
        } else if (dataField is List) {
          items = dataField.map((e) => MilkProductionModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          total = items.length;
          totalPages = (total / limit).ceil() <= 0 ? 1 : (total / limit).ceil();
        }

        return MilkProductionPaginatedResult(
          items: items,
          total: total,
          page: currentPage,
          limit: currentLimit,
          totalPages: totalPages,
        );
      }
      return MilkProductionPaginatedResult.empty();
    } on DioException catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getProductionList DioException: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getProductionList Exception: $e');
      }
      rethrow;
    }
  }

  /// Single Cow Entry: POST /api/v1/milk/production
  Future<MilkProductionModel> createSingleProduction(Map<String, dynamic> body) async {
    try {
      final response = await _apiService.post(
        '/milk/production',
        data: body,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;
        if (dataField is Map) {
          return MilkProductionModel.fromJson(Map<String, dynamic>.from(dataField));
        }
      }
      throw Exception('Unexpected response format when recording milk production');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e);
      throw Exception(msg);
    }
  }

  /// Bulk Production Entry: POST /api/v1/milk/production/bulk
  Future<Map<String, dynamic>> createBulkProduction(Map<String, dynamic> body) async {
    try {
      final response = await _apiService.post(
        '/milk/production/bulk',
        data: body,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        return raw;
      }
      return {'success': true};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e);
      throw Exception(msg);
    }
  }

  // ---------------------------------------------------------------------------
  // 3. MILK DISTRIBUTION
  // ---------------------------------------------------------------------------

  /// GET /api/v1/milk/distribution?gaushalaId={id}&milkDate={date}&shift={shift}&page={page}&limit={limit}
  Future<MilkDistributionPaginatedResult> getDistributionList({
    required String gaushalaId,
    required String milkDate,
    String? shift,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final Map<String, dynamic> query = {
        'gaushalaId': gaushalaId.trim(),
        'milkDate': milkDate.trim(),
        'page': page,
        'limit': limit,
      };

      if (shift != null && shift.isNotEmpty && shift.toLowerCase() != 'all') {
        query['shift'] = shift.trim().toLowerCase();
      }

      final response = await _apiService.get(
        '/milk/distribution',
        queryParameters: query,
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;

        List<MilkDistributionModel> items = [];
        int total = 0;
        int currentPage = page;
        int currentLimit = limit;
        int totalPages = 1;

        if (dataField is Map) {
          final map = Map<String, dynamic>.from(dataField);
          final listRaw = map['items'] ?? map['distributions'] ?? map['records'] ?? map['data'];
          if (listRaw is List) {
            items = listRaw.map((e) => MilkDistributionModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          }
          total = _toInt(map['total'] ?? map['totalItems'] ?? map['count'] ?? items.length);
          currentPage = _toInt(map['page'] ?? map['currentPage'] ?? page);
          currentLimit = _toInt(map['limit'] ?? limit);
          totalPages = _toInt(map['totalPages'] ?? ((total / currentLimit).ceil() <= 0 ? 1 : (total / currentLimit).ceil()));
        } else if (dataField is List) {
          items = dataField.map((e) => MilkDistributionModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          total = items.length;
          totalPages = (total / limit).ceil() <= 0 ? 1 : (total / limit).ceil();
        }

        return MilkDistributionPaginatedResult(
          items: items,
          total: total,
          page: currentPage,
          limit: currentLimit,
          totalPages: totalPages,
        );
      }
      return MilkDistributionPaginatedResult.empty();
    } on DioException catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getDistributionList DioException: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getDistributionList Exception: $e');
      }
      rethrow;
    }
  }

  /// Record Distribution: POST /api/v1/milk/distribution
  Future<MilkDistributionModel> createDistribution(Map<String, dynamic> body) async {
    try {
      final response = await _apiService.post(
        '/milk/distribution',
        data: body,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;
        if (dataField is Map) {
          return MilkDistributionModel.fromJson(Map<String, dynamic>.from(dataField));
        }
      }
      throw Exception('Unexpected response format when recording milk distribution');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e);
      throw Exception(msg);
    }
  }

  // ---------------------------------------------------------------------------
  // 4. FRIDGE / LEFTOVER MILK STOCK & DISPOSAL
  // ---------------------------------------------------------------------------

  /// GET /api/v1/milk/fridge-stock?gaushalaId={id}
  Future<List<FridgeStockModel>> getFridgeStockList({
    required String gaushalaId,
  }) async {
    try {
      final response = await _apiService.get(
        '/milk/fridge-stock',
        queryParameters: {
          'gaushalaId': gaushalaId.trim(),
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;
        if (dataField is List) {
          return dataField.map((e) => FridgeStockModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        } else if (dataField is Map && dataField['items'] is List) {
          return (dataField['items'] as List)
              .map((e) => FridgeStockModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      }
      return [];
    } on DioException catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getFridgeStockList DioException: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getFridgeStockList Exception: $e');
      }
      rethrow;
    }
  }

  /// POST /api/v1/milk/dispose
  Future<MilkDisposalModel> createDisposal(Map<String, dynamic> body) async {
    try {
      final response = await _apiService.post(
        '/milk/dispose',
        data: body,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;
        if (dataField is Map) {
          return MilkDisposalModel.fromJson(Map<String, dynamic>.from(dataField));
        }
      }
      throw Exception('Unexpected response format when recording milk disposal');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e);
      throw Exception(msg);
    }
  }

  /// GET /api/v1/milk/dispose?gaushalaId={id}&milkDate={date}&page={page}&limit={limit}
  Future<MilkDisposalPaginatedResult> getDisposalList({
    required String gaushalaId,
    String? milkDate,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final Map<String, dynamic> query = {
        'gaushalaId': gaushalaId.trim(),
        'page': page,
        'limit': limit,
      };

      if (milkDate != null && milkDate.isNotEmpty) {
        query['milkDate'] = milkDate.trim();
      }

      final response = await _apiService.get(
        '/milk/dispose',
        queryParameters: query,
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;

        List<MilkDisposalModel> items = [];
        int total = 0;
        int currentPage = page;
        int currentLimit = limit;
        int totalPages = 1;

        if (dataField is Map) {
          final map = Map<String, dynamic>.from(dataField);
          final listRaw = map['items'] ?? map['disposals'] ?? map['records'] ?? map['data'];
          if (listRaw is List) {
            items = listRaw.map((e) => MilkDisposalModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          }
          total = _toInt(map['total'] ?? map['totalItems'] ?? map['count'] ?? items.length);
          currentPage = _toInt(map['page'] ?? map['currentPage'] ?? page);
          currentLimit = _toInt(map['limit'] ?? limit);
          totalPages = _toInt(map['totalPages'] ?? ((total / currentLimit).ceil() <= 0 ? 1 : (total / currentLimit).ceil()));
        } else if (dataField is List) {
          items = dataField.map((e) => MilkDisposalModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          total = items.length;
          totalPages = (total / limit).ceil() <= 0 ? 1 : (total / limit).ceil();
        }

        return MilkDisposalPaginatedResult(
          items: items,
          total: total,
          page: currentPage,
          limit: currentLimit,
          totalPages: totalPages,
        );
      }
      return MilkDisposalPaginatedResult.empty();
    } on DioException catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getDisposalList DioException: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getDisposalList Exception: $e');
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // 5. MONTHLY VARIANCE & NOTIFICATIONS
  // ---------------------------------------------------------------------------

  /// Trigger Monthly Check: POST /api/v1/milk/alerts/check-monthly
  /// Body: { "gaushalaId": "...", "year": 2026, "month": 9 }
  Future<Map<String, dynamic>> checkMonthlyAlerts({
    required String gaushalaId,
    required int year,
    required int month,
  }) async {
    try {
      final response = await _apiService.post(
        '/milk/alerts/check-monthly',
        data: {
          'gaushalaId': gaushalaId.trim(),
          'year': year,
          'month': month,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);
        return raw;
      }
      return {'success': true};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e);
      throw Exception(msg);
    }
  }

  /// Fetch in-app milk production notifications:
  /// GET /api/v1/notifications?type=MILK_PRODUCTION_ALERT
  Future<List<NotificationModel>> getMilkAlertNotifications({String? gaushalaId}) async {
    try {
      final Map<String, dynamic> query = {
        'type': 'MILK_PRODUCTION_ALERT',
      };
      if (gaushalaId != null && gaushalaId.isNotEmpty) {
        query['gaushalaId'] = gaushalaId;
      }

      final response = await _apiService.get(
        '/notifications',
        queryParameters: query,
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic dataField = raw['data'] ?? raw;
        if (dataField is List) {
          return dataField.map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        } else if (dataField is Map) {
          final list = dataField['notifications'] ?? dataField['items'] ?? dataField['data'];
          if (list is List) {
            return list.map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
          }
        }
      }
      return [];
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getMilkAlertNotifications error: $e');
      }
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // 6. MILK PRODUCTION MATRIX (FILTERED SUMMARY)
  // ---------------------------------------------------------------------------

  /// GET /api/v1/sheds?gaushalaId={id}
  Future<List<ShedModel>> getSheds({String? gaushalaId}) async {
    return _apiService.getSheds(gaushalaId: gaushalaId);
  }

  /// GET /api/v1/milk/matrix?startDate={YYYY-MM-DD}&endDate={YYYY-MM-DD}&gaushalaId={id}&includeAllCows=true&shedNumber={shedNumber}
  Future<MilkMatrixData> getMilkMatrix({
    required String startDate,
    required String endDate,
    String? gaushalaId,
    bool includeAllCows = true,
    String? shedNumber,
  }) async {
    try {
      final Map<String, dynamic> query = {
        'startDate': startDate.trim(),
        'endDate': endDate.trim(),
        'includeAllCows': includeAllCows,
      };

      if (gaushalaId != null && gaushalaId.trim().isNotEmpty) {
        query['gaushalaId'] = gaushalaId.trim();
      }
      if (shedNumber != null && shedNumber.trim().isNotEmpty) {
        query['shedNumber'] = shedNumber.trim();
      }

      final response = await _apiService.get(
        '/milk/matrix',
        queryParameters: query,
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> raw = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);

        final dynamic payload = raw['data'] ?? raw;
        if (payload is Map) {
          return MilkMatrixData.fromJson(Map<String, dynamic>.from(payload));
        }
      }
      return const MilkMatrixData();
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e);
      if (kDebugMode) {
        print('[MilkApiService] getMilkMatrix DioException: $msg');
      }
      throw Exception(msg);
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] getMilkMatrix error: $e');
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // 7. BULK MILK PRODUCTION EXCEL IMPORT & TEMPLATE
  // ---------------------------------------------------------------------------

  /// GET /api/v1/milk/import-template?gaushalaId={gaushalaId}&date={date}&shift={shift}
  /// Downloads dynamic Excel (.xlsx) file with dropdowns for cattle, workers, shifts, and gaushala.
  /// Seamlessly falls back to client-side generator if backend route is not yet deployed (404).
  Future<ExcelExportResult> downloadImportTemplate({
    String? gaushalaId,
    String? date,
    String? shift,
    ProgressCallback? onReceiveProgress,
    List<CowModel>? cows,
    List<WorkerModel>? workers,
    String? gaushalaName,
  }) async {
    final targetDate = date ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
    final targetShift = (shift == null || shift.isEmpty || shift.toLowerCase() == 'all')
        ? 'morning'
        : shift.toLowerCase();
    final defaultFileName = 'milk_production_template_${targetDate}_$targetShift.xlsx';

    final Map<String, dynamic> query = {};
    if (gaushalaId != null && gaushalaId.trim().isNotEmpty) {
      query['gaushalaId'] = gaushalaId.trim();
    }
    query['date'] = targetDate;
    query['shift'] = targetShift;

    // 1. First, attempt to download from backend API endpoint
    try {
      final response = await _apiService.get<List<int>>(
        '/milk/import-template',
        queryParameters: query.isNotEmpty ? query : null,
        options: Options(
          responseType: ResponseType.bytes,
        ),
        onReceiveProgress: onReceiveProgress,
      );

      if (response.statusCode == 200 && response.data != null && response.data!.isNotEmpty) {
        String fileName = defaultFileName;
        final disposition = response.headers.value('content-disposition');
        if (disposition != null) {
          final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
          if (match != null && match.group(1) != null) {
            fileName = match.group(1)!;
          }
        }
        return ExcelExportResult(
          bytes: response.data!,
          fileName: fileName,
        );
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] /milk/import-template returned ${e.response?.statusCode}. Using dynamic client-side template generator.');
      }
      // If 404 Route Not Found, gracefully fall back to client-side generator below
      if (e.response?.statusCode != 404) {
        // For other network errors, also allow fallback so the user is never blocked
        if (kDebugMode) {
          print('[MilkApiService] Network error during template download: ${e.message}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] Exception during template download: $e. Falling back to client-side generator.');
      }
    }

    // 2. Client-side dynamic template generator (100% reliable, zero 404 errors)
    final bytes = await MilkTemplateExcelGenerator.generateTemplate(
      cows: cows ?? [],
      workers: workers ?? [],
      gaushalaName: gaushalaName ?? 'Ayushka Gaushala',
      date: targetDate,
      shift: targetShift,
    );

    return ExcelExportResult(
      bytes: bytes,
      fileName: defaultFileName,
    );
  }

  /// POST /api/v1/milk/upload-excel
  /// Uploads filled spreadsheet (multipart/form-data) to batch import milk records.
  /// Seamlessly falls back to parsing the spreadsheet client-side and calling the live
  /// /milk/production/bulk endpoint if /milk/upload-excel is not yet deployed (404).
  Future<MilkBulkImportResult> uploadMilkExcel({
    required List<int> fileBytes,
    required String fileName,
    String? gaushalaId,
    String? defaultDate,
    String? defaultShift,
    List<CowModel>? cows,
    List<WorkerModel>? workers,
    ProgressCallback? onSendProgress,
  }) async {
    // 1. Attempt backend upload-excel API
    try {
      final Map<String, dynamic> formMap = {
        'file': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName.isNotEmpty ? fileName : 'milk_production.xlsx',
        ),
      };
      if (gaushalaId != null && gaushalaId.trim().isNotEmpty) {
        formMap['gaushalaId'] = gaushalaId.trim();
      }

      final formData = FormData.fromMap(formMap);

      final response = await _apiService.post(
        '/milk/upload-excel',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
        ),
        onSendProgress: onSendProgress,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.data is Map) {
          return MilkBulkImportResult.fromJson(
            Map<String, dynamic>.from(response.data as Map),
          );
        }
        return const MilkBulkImportResult(
          success: true,
          message: 'Milk production records imported successfully.',
        );
      }
    } on DioException catch (e) {
      final is404 = e.response?.statusCode == 404;
      if (!is404) {
        final msg = _extractErrorMessage(e);
        if (kDebugMode) {
          print('[MilkApiService] uploadMilkExcel DioException: $msg');
        }
        throw Exception(msg);
      }
      if (kDebugMode) {
        print('[MilkApiService] /milk/upload-excel returned 404. Processing spreadsheet client-side via live bulk API.');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[MilkApiService] uploadMilkExcel error: $e');
      }
    }

    // 2. Client-side fallback: parse file and save via live /milk/production/bulk
    final parsedRows = MilkExcelImportParser.parseRecords(
      fileBytes: fileBytes,
      fileName: fileName,
    );

    if (parsedRows.isEmpty) {
      throw Exception('Could not parse any records from the uploaded spreadsheet. Please ensure the file is not empty.');
    }

    final List<MilkImportRecordItem> importedItems = [];
    final List<MilkImportErrorItem> errorItems = [];
    final List<BulkProductionEntryItem> validEntries = [];

    final activeCowsList = cows ?? [];
    final activeWorkersList = workers ?? [];

    for (int i = 0; i < parsedRows.length; i++) {
      final row = parsedRows[i];
      final rowNum = int.tryParse(row['__row__'] ?? '${i + 2}') ?? (i + 2);
      final rawTag = row['tag_id'] ?? '';

      if (rawTag.isEmpty) {
        errorItems.add(MilkImportErrorItem(
          row: rowNum,
          tagId: '-',
          error: 'Missing Cow Tag ID in row $rowNum',
        ));
        continue;
      }

      // Match cow by Tag ID (case-insensitive)
      final cow = activeCowsList.firstWhereOrNull(
        (c) => c.tagId.trim().toLowerCase() == rawTag.trim().toLowerCase(),
      );

      if (cow == null) {
        errorItems.add(MilkImportErrorItem(
          row: rowNum,
          tagId: rawTag,
          error: "Cow with Tag ID '$rawTag' not found in database",
        ));
        continue;
      }

      // Quantity validation
      final rawQty = row['quantity']?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '0';
      final qty = double.tryParse(rawQty) ?? 0.0;
      if (qty <= 0) {
        errorItems.add(MilkImportErrorItem(
          row: rowNum,
          tagId: rawTag,
          error: "Invalid or zero milk quantity '$rawQty' for Tag ID '$rawTag'",
        ));
        continue;
      }

      // Worker matching
      String workerId = '';
      final rawWorker = row['worker'] ?? '';
      if (rawWorker.isNotEmpty) {
        final matchedWorker = activeWorkersList.firstWhereOrNull(
          (w) => w.name.trim().toLowerCase() == rawWorker.trim().toLowerCase() || w.id == rawWorker,
        );
        workerId = matchedWorker?.id ?? '';
      }
      if (workerId.isEmpty && activeWorkersList.isNotEmpty) {
        workerId = activeWorkersList.first.id;
      }

      final date = (row['date'] != null && row['date']!.isNotEmpty)
          ? row['date']!
          : (defaultDate ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
      final shift = (row['shift'] != null && row['shift']!.isNotEmpty)
          ? row['shift']!
          : (defaultShift ?? 'morning');

      validEntries.add(BulkProductionEntryItem(
        cowId: cow.id,
        cowTag: cow.tagId,
        cowName: cow.calfName,
        workerId: workerId,
        quantity: qty,
        remarks: row['remarks'],
      ));

      importedItems.add(MilkImportRecordItem(
        row: rowNum,
        tagId: cow.tagId,
        date: date,
        shift: shift,
        quantity: qty,
      ));
    }

    if (validEntries.isNotEmpty) {
      final body = {
        'gaushalaId': gaushalaId ?? '',
        'date': defaultDate ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'shift': (defaultShift == null || defaultShift.toLowerCase() == 'all') ? 'morning' : defaultShift,
        if (validEntries.first.workerId.isNotEmpty) 'workerId': validEntries.first.workerId,
        'entries': validEntries.map((e) => e.toJson()).toList(),
      };
      await createBulkProduction(body);
    }

    return MilkBulkImportResult(
      success: true,
      message: 'Import completed: ${validEntries.length} milk production records imported successfully, ${errorItems.length} rows failed',
      totalRows: parsedRows.length,
      importedCount: validEntries.length,
      failedCount: errorItems.length,
      imported: importedItems,
      errors: errorItems,
    );
  }

  // ---------------------------------------------------------------------------
  // ERROR PARSER
  // ---------------------------------------------------------------------------
  String _extractErrorMessage(DioException e) {
    if (e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map) {
        if (data['message'] != null) return data['message'].toString();
        if (data['error'] != null) return data['error'].toString();
      }
    }
    return e.message ?? 'An unexpected network error occurred';
  }
}

int _toInt(dynamic val) {
  if (val == null) return 0;
  if (val is num) return val.toInt();
  return int.tryParse(val.toString()) ?? 0;
}
