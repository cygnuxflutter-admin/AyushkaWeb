/// Complete API Response for GET /api/v1/milk/matrix
class MilkMatrixResponseModel {
  final bool success;
  final String message;
  final MilkMatrixData data;

  const MilkMatrixResponseModel({
    this.success = false,
    this.message = '',
    required this.data,
  });

  factory MilkMatrixResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : (json['data'] is Map
              ? Map<String, dynamic>.from(json['data'] as Map)
              : <String, dynamic>{});

    return MilkMatrixResponseModel(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      data: MilkMatrixData.fromJson(rawData),
    );
  }
}

/// Milk Production Matrix Data Payload
class MilkMatrixData {
  final String startDate;
  final String endDate;
  final int totalDays;
  final List<String> dates;
  final List<MilkMatrixColumn> columns;
  final List<MilkMatrixRow> rows;
  final MilkMatrixSummary summary;

  const MilkMatrixData({
    this.startDate = '',
    this.endDate = '',
    this.totalDays = 0,
    this.dates = const [],
    this.columns = const [],
    this.rows = const [],
    this.summary = const MilkMatrixSummary(),
  });

  factory MilkMatrixData.fromJson(Map<String, dynamic> json) {
    final List<String> parsedDates = [];
    if (json['dates'] is List) {
      for (final d in json['dates'] as List) {
        if (d != null) parsedDates.add(d.toString());
      }
    }

    final List<MilkMatrixColumn> parsedCols = [];
    if (json['columns'] is List) {
      for (final c in json['columns'] as List) {
        if (c is Map) {
          parsedCols.add(
            MilkMatrixColumn.fromJson(Map<String, dynamic>.from(c)),
          );
        }
      }
    }

    final List<MilkMatrixRow> parsedRows = [];
    if (json['rows'] is List) {
      for (final r in json['rows'] as List) {
        if (r is Map) {
          parsedRows.add(MilkMatrixRow.fromJson(Map<String, dynamic>.from(r)));
        }
      }
    }

    // Parse summary or compute fallback from rows
    MilkMatrixSummary parsedSummary;
    if (json['summary'] is Map) {
      parsedSummary = MilkMatrixSummary.fromJson(
        Map<String, dynamic>.from(json['summary'] as Map),
        fallbackDates: parsedDates,
        fallbackRows: parsedRows,
      );
    } else {
      parsedSummary = MilkMatrixSummary.computeFromRows(
        parsedRows,
        parsedDates,
      );
    }

    return MilkMatrixData(
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      totalDays: _toInt(json['totalDays']) != 0
          ? _toInt(json['totalDays'])
          : parsedDates.length,
      dates: parsedDates,
      columns: parsedCols,
      rows: parsedRows,
      summary: parsedSummary,
    );
  }

  MilkMatrixData copyWith({
    String? startDate,
    String? endDate,
    int? totalDays,
    List<String>? dates,
    List<MilkMatrixColumn>? columns,
    List<MilkMatrixRow>? rows,
    MilkMatrixSummary? summary,
  }) {
    return MilkMatrixData(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalDays: totalDays ?? this.totalDays,
      dates: dates ?? this.dates,
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      summary: summary ?? this.summary,
    );
  }
}

/// Column definition for a specific date in the matrix
class MilkMatrixColumn {
  final String date;
  final String displayDate;
  final List<String> shifts;

  const MilkMatrixColumn({
    this.date = '',
    this.displayDate = '',
    this.shifts = const ['morning', 'evening'],
  });

  factory MilkMatrixColumn.fromJson(Map<String, dynamic> json) {
    final List<String> sList = [];
    if (json['shifts'] is List) {
      for (final s in json['shifts'] as List) {
        if (s != null) sList.add(s.toString());
      }
    }
    return MilkMatrixColumn(
      date: json['date']?.toString() ?? '',
      displayDate:
          json['displayDate']?.toString() ?? json['date']?.toString() ?? '',
      shifts: sList.isNotEmpty ? sList : const ['morning', 'evening'],
    );
  }
}

/// A cow's milk production row across the matrix dates
class MilkMatrixRow {
  final String cowId;
  final String cattleId;
  final String tagId;
  final String calfName;
  final double totalMilk;
  final Map<String, MilkMatrixShiftEntry> entries;

  const MilkMatrixRow({
    this.cowId = '',
    this.cattleId = '',
    this.tagId = '',
    this.calfName = '',
    this.totalMilk = 0.0,
    this.entries = const {},
  });

  factory MilkMatrixRow.fromJson(Map<String, dynamic> json) {
    final Map<String, MilkMatrixShiftEntry> entryMap = {};
    if (json['entries'] is Map) {
      final rawEntries = json['entries'] as Map;
      rawEntries.forEach((key, val) {
        if (val is Map) {
          entryMap[key.toString()] = MilkMatrixShiftEntry.fromJson(
            Map<String, dynamic>.from(val),
          );
        }
      });
    }

    final double rawTotal = _toDouble(json['totalMilk']);
    final double computedTotal = rawTotal > 0
        ? rawTotal
        : entryMap.values.fold(0.0, (acc, e) => acc + e.total);

    return MilkMatrixRow(
      cowId: json['cowId']?.toString() ?? json['_id']?.toString() ?? '',
      cattleId: json['cattleId']?.toString() ?? '',
      tagId: json['tag_id']?.toString() ?? json['tagId']?.toString() ?? '',
      calfName:
          json['calf_name']?.toString() ?? json['calfName']?.toString() ?? '',
      totalMilk: computedTotal,
      entries: entryMap,
    );
  }

  /// Get entry for a specific date, returning a zero-value entry if not present
  MilkMatrixShiftEntry getEntryForDate(String date) {
    return entries[date] ?? const MilkMatrixShiftEntry();
  }

  /// Average morning / evening / total across [dates].
  /// Each shift is averaged only over the days on which that shift recorded milk,
  /// so days with no milk do not pull the average down.
  MilkMatrixShiftEntry getAverageEntry(List<String> dates) {
    return MilkMatrixShiftEntry.averageOf(dates.map(getEntryForDate));
  }

  /// Checks if row matches a search keyword (cattleId, tagId, or calfName)
  bool matchesSearch(String query) {
    if (query.trim().isEmpty) return true;
    final q = query.trim().toLowerCase();
    return cattleId.toLowerCase().contains(q) ||
        tagId.toLowerCase().contains(q) ||
        calfName.toLowerCase().contains(q);
  }

  /// Calculates day-over-day variance between today (latest) and yesterday (previous)
  double getDailyVariance(String todayDate, String yesterdayDate) {
    final t = getEntryForDate(todayDate).total;
    final y = getEntryForDate(yesterdayDate).total;
    return t - y;
  }

  /// Formats day-over-day variance: e.g. "+ ( 0.66 )" or "- ( 23.00 )"
  String formatDailyVariance(String todayDate, String yesterdayDate) {
    final diff = getDailyVariance(todayDate, yesterdayDate);
    if (diff > 0) {
      return '+ ( ${diff.toStringAsFixed(2)} )';
    } else if (diff < 0) {
      return '- ( ${diff.abs().toStringAsFixed(2)} )';
    } else {
      return '0.00';
    }
  }
}

/// Daily morning, evening, and total milk entry
class MilkMatrixShiftEntry {
  final double morning;
  final double evening;
  final double total;

  const MilkMatrixShiftEntry({
    this.morning = 0.0,
    this.evening = 0.0,
    this.total = 0.0,
  });

  factory MilkMatrixShiftEntry.fromJson(Map<String, dynamic> json) {
    final m = _toDouble(json['morning']);
    final e = _toDouble(json['evening']);
    final rawTotal = _toDouble(json['total']);
    return MilkMatrixShiftEntry(
      morning: m,
      evening: e,
      total: rawTotal > 0 ? rawTotal : (m + e),
    );
  }

  bool get isZero => morning == 0 && evening == 0 && total == 0;

  /// Averages each shift only over the entries where that shift is above zero.
  static MilkMatrixShiftEntry averageOf(
    Iterable<MilkMatrixShiftEntry> entries,
  ) {
    double mSum = 0, eSum = 0, tSum = 0;
    int mDays = 0, eDays = 0, tDays = 0;
    for (final e in entries) {
      if (e.morning > 0) {
        mSum += e.morning;
        mDays++;
      }
      if (e.evening > 0) {
        eSum += e.evening;
        eDays++;
      }
      if (e.total > 0) {
        tSum += e.total;
        tDays++;
      }
    }
    return MilkMatrixShiftEntry(
      morning: mDays == 0 ? 0.0 : mSum / mDays,
      evening: eDays == 0 ? 0.0 : eSum / eDays,
      total: tDays == 0 ? 0.0 : tSum / tDays,
    );
  }
}

/// Summary metrics for the filtered date range
class MilkMatrixSummary {
  final int totalCows;
  final double totalMilk;
  final Map<String, MilkMatrixShiftEntry> dayWiseTotals;

  const MilkMatrixSummary({
    this.totalCows = 0,
    this.totalMilk = 0.0,
    this.dayWiseTotals = const {},
  });

  factory MilkMatrixSummary.fromJson(
    Map<String, dynamic> json, {
    List<String> fallbackDates = const [],
    List<MilkMatrixRow> fallbackRows = const [],
  }) {
    final Map<String, MilkMatrixShiftEntry> dayTotals = {};
    if (json['dayWiseTotals'] is Map) {
      final rawDayWise = json['dayWiseTotals'] as Map;
      rawDayWise.forEach((key, val) {
        if (val is Map) {
          dayTotals[key.toString()] = MilkMatrixShiftEntry.fromJson(
            Map<String, dynamic>.from(val),
          );
        }
      });
    }

    // If day totals were missing, calculate them from rows
    if (dayTotals.isEmpty &&
        fallbackDates.isNotEmpty &&
        fallbackRows.isNotEmpty) {
      for (final date in fallbackDates) {
        double mSum = 0;
        double eSum = 0;
        for (final row in fallbackRows) {
          final entry = row.getEntryForDate(date);
          mSum += entry.morning;
          eSum += entry.evening;
        }
        dayTotals[date] = MilkMatrixShiftEntry(
          morning: mSum,
          evening: eSum,
          total: mSum + eSum,
        );
      }
    }

    final rawCows = _toInt(json['totalCows']);
    final rawTotalMilk = _toDouble(json['totalMilk']);

    return MilkMatrixSummary(
      totalCows: rawCows > 0 ? rawCows : fallbackRows.length,
      totalMilk: rawTotalMilk > 0
          ? rawTotalMilk
          : fallbackRows.fold(0.0, (acc, r) => acc + r.totalMilk),
      dayWiseTotals: dayTotals,
    );
  }

  factory MilkMatrixSummary.computeFromRows(
    List<MilkMatrixRow> rows,
    List<String> dates,
  ) {
    final Map<String, MilkMatrixShiftEntry> dayTotals = {};
    for (final date in dates) {
      double mSum = 0;
      double eSum = 0;
      for (final row in rows) {
        final entry = row.getEntryForDate(date);
        mSum += entry.morning;
        eSum += entry.evening;
      }
      dayTotals[date] = MilkMatrixShiftEntry(
        morning: mSum,
        evening: eSum,
        total: mSum + eSum,
      );
    }

    final double totalMilk = rows.fold(0.0, (acc, r) => acc + r.totalMilk);

    return MilkMatrixSummary(
      totalCows: rows.length,
      totalMilk: totalMilk,
      dayWiseTotals: dayTotals,
    );
  }

  MilkMatrixShiftEntry getDayTotal(String date) {
    return dayWiseTotals[date] ?? const MilkMatrixShiftEntry();
  }

  /// Calculates day-over-day summary variance between today (latest) and yesterday (previous)
  double getDailyVariance(String todayDate, String yesterdayDate) {
    final t = getDayTotal(todayDate).total;
    final y = getDayTotal(yesterdayDate).total;
    return t - y;
  }

  /// Formats summary variance: e.g. "+ ( 0.66 )" or "- ( 23.00 )"
  String formatDailyVariance(String todayDate, String yesterdayDate) {
    final diff = getDailyVariance(todayDate, yesterdayDate);
    if (diff > 0) {
      return '+ ( ${diff.toStringAsFixed(2)} )';
    } else if (diff < 0) {
      return '- ( ${diff.abs().toStringAsFixed(2)} )';
    } else {
      return '0.00';
    }
  }
}

// ---------------------------------------------------------------------------
// SORTING DEFINITIONS & UTILS
// ---------------------------------------------------------------------------

enum MilkSortColumnType {
  cow,
  tag,
  totalMilk,
  dateMorning,
  dateEvening,
  dateTotal,
  dailyVariance,
  averageMorning,
  averageEvening,
  averageTotal,
  previousDayMorning,
  previousDayEvening,
  previousDayTotal,
}

enum SortDirection { ascending, descending, none }

class MilkMatrixSortConfig {
  final MilkSortColumnType columnType;
  final String? date; // Used when sorting by a specific date
  final SortDirection direction;

  const MilkMatrixSortConfig({
    this.columnType = MilkSortColumnType.cow,
    this.date,
    this.direction = SortDirection.ascending,
  });

  bool isCurrent({required MilkSortColumnType type, String? targetDate}) {
    if (columnType != type) return false;
    if (date != null || targetDate != null) {
      return date == targetDate;
    }
    return true;
  }

  String get indicator {
    switch (direction) {
      case SortDirection.ascending:
        return '▲';
      case SortDirection.descending:
        return '▼';
      case SortDirection.none:
        return '⇅';
    }
  }

  MilkMatrixSortConfig copyWith({
    MilkSortColumnType? columnType,
    String? date,
    SortDirection? direction,
  }) {
    return MilkMatrixSortConfig(
      columnType: columnType ?? this.columnType,
      date: date ?? this.date,
      direction: direction ?? this.direction,
    );
  }
}

/// Natural alphanumeric comparator:
/// "001" vs "03" vs "05" vs "10" sorts correctly numerically
int naturalCompare(String a, String b) {
  final reg = RegExp(r'(\d+)|(\D+)');
  final matchesA = reg
      .allMatches(a.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  final matchesB = reg
      .allMatches(b.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();

  final minLen = matchesA.length < matchesB.length
      ? matchesA.length
      : matchesB.length;
  for (int i = 0; i < minLen; i++) {
    final tokenA = matchesA[i];
    final tokenB = matchesB[i];

    final numA = int.tryParse(tokenA);
    final numB = int.tryParse(tokenB);

    if (numA != null && numB != null) {
      final cmp = numA.compareTo(numB);
      if (cmp != 0) return cmp;
    } else {
      final cmp = tokenA.compareTo(tokenB);
      if (cmp != 0) return cmp;
    }
  }
  return matchesA.length.compareTo(matchesB.length);
}

// ---------------------------------------------------------------------------
// TYPE PARSING HELPERS
// ---------------------------------------------------------------------------

double _toDouble(dynamic val) {
  if (val == null) return 0.0;
  if (val is num) return val.toDouble();
  return double.tryParse(val.toString().replaceAll(',', '')) ?? 0.0;
}

int _toInt(dynamic val) {
  if (val == null) return 0;
  if (val is num) return val.toInt();
  return int.tryParse(val.toString().replaceAll(',', '')) ?? 0;
}
