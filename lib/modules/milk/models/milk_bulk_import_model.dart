// Models for Milk Bulk Excel Import response and error reporting.

class MilkBulkImportResult {
  final bool success;
  final String message;
  final int totalRows;
  final int importedCount;
  final int failedCount;
  final List<MilkImportRecordItem> imported;
  final List<MilkImportErrorItem> errors;

  const MilkBulkImportResult({
    this.success = true,
    this.message = '',
    this.totalRows = 0,
    this.importedCount = 0,
    this.failedCount = 0,
    this.imported = const [],
    this.errors = const [],
  });

  factory MilkBulkImportResult.fromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'] ?? json;
    final Map<String, dynamic> data = rawData is Map<String, dynamic>
        ? rawData
        : (rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{});

    final rawImported = data['imported'];
    final List<MilkImportRecordItem> importedList = [];
    if (rawImported is List) {
      for (final item in rawImported) {
        if (item is Map) {
          importedList.add(MilkImportRecordItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawErrors = data['errors'];
    final List<MilkImportErrorItem> errorsList = [];
    if (rawErrors is List) {
      for (final item in rawErrors) {
        if (item is Map) {
          errorsList.add(MilkImportErrorItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    int importedCount = 0;
    final rawImportedCount = data['importedCount'] ?? data['imported_count'] ?? data['count'];
    if (rawImportedCount != null) {
      importedCount = _toInt(rawImportedCount);
    } else {
      importedCount = importedList.length;
    }

    int failedCount = 0;
    final rawFailedCount = data['failedCount'] ?? data['failed_count'] ?? data['errorsCount'];
    if (rawFailedCount != null) {
      failedCount = _toInt(rawFailedCount);
    } else {
      failedCount = errorsList.length;
    }

    int totalRows = 0;
    final rawTotalRows = data['totalRows'] ?? data['total_rows'] ?? data['total'];
    if (rawTotalRows != null) {
      totalRows = _toInt(rawTotalRows);
    } else {
      totalRows = importedCount + failedCount;
    }

    final message = json['message']?.toString() ??
        data['message']?.toString() ??
        'Import completed: $importedCount records imported successfully, $failedCount rows failed';

    return MilkBulkImportResult(
      success: json['success'] == true,
      message: message,
      totalRows: totalRows,
      importedCount: importedCount,
      failedCount: failedCount,
      imported: importedList,
      errors: errorsList,
    );
  }

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString()) ?? 0;
  }
}

class MilkImportRecordItem {
  final int row;
  final String tagId;
  final String date;
  final String shift;
  final double quantity;

  const MilkImportRecordItem({
    required this.row,
    required this.tagId,
    required this.date,
    required this.shift,
    required this.quantity,
  });

  factory MilkImportRecordItem.fromJson(Map<String, dynamic> json) {
    return MilkImportRecordItem(
      row: int.tryParse(json['row']?.toString() ?? '0') ?? 0,
      tagId: json['tag_id']?.toString() ?? json['tagId']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      shift: json['shift']?.toString() ?? '',
      quantity: double.tryParse(json['quantity']?.toString() ?? '0.0') ?? 0.0,
    );
  }
}

class MilkImportErrorItem {
  final int row;
  final String tagId;
  final String error;

  const MilkImportErrorItem({
    required this.row,
    required this.tagId,
    required this.error,
  });

  factory MilkImportErrorItem.fromJson(Map<String, dynamic> json) {
    return MilkImportErrorItem(
      row: int.tryParse(json['row']?.toString() ?? '0') ?? 0,
      tagId: json['tag_id']?.toString() ??
          json['tagId']?.toString() ??
          json['cattleTag']?.toString() ??
          json['cattle_tag']?.toString() ??
          json['tag']?.toString() ??
          '-',
      error: json['error']?.toString() ??
          json['message']?.toString() ??
          json['reason']?.toString() ??
          'Validation or database error',
    );
  }
}
