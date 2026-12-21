/// Response models for GET /api/v1/cows/pregnant-report
class CowPregnantReportModel {
  final String gaushalaId;
  final String gaushalaName;
  final String date;
  final String displayDate;
  final CowPregnantReportFilters? filters;
  final int totalCows;
  final List<ShedReportGroup> sheds;
  final List<CowPregnantReportRow> rows;

  const CowPregnantReportModel({
    this.gaushalaId = '',
    this.gaushalaName = '',
    this.date = '',
    this.displayDate = '',
    this.filters,
    this.totalCows = 0,
    this.sheds = const [],
    this.rows = const [],
  });

  factory CowPregnantReportModel.fromJson(Map<String, dynamic> json) {
    final List<ShedReportGroup> parsedSheds = [];
    if (json['sheds'] is List) {
      for (final s in json['sheds'] as List) {
        if (s is Map) {
          parsedSheds.add(
            ShedReportGroup.fromJson(Map<String, dynamic>.from(s)),
          );
        }
      }
    }

    final List<CowPregnantReportRow> parsedRows = [];
    if (json['rows'] is List) {
      for (final r in json['rows'] as List) {
        if (r is Map) {
          parsedRows.add(
            CowPregnantReportRow.fromJson(Map<String, dynamic>.from(r)),
          );
        }
      }
    }

    return CowPregnantReportModel(
      gaushalaId: json['gaushalaId']?.toString() ?? '',
      gaushalaName: json['gaushalaName']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      displayDate:
          json['displayDate']?.toString() ?? json['date']?.toString() ?? '',
      filters: json['filters'] is Map
          ? CowPregnantReportFilters.fromJson(
              Map<String, dynamic>.from(json['filters'] as Map),
            )
          : null,
      totalCows: _toInt(json['totalCows']) != 0
          ? _toInt(json['totalCows'])
          : parsedRows.length,
      sheds: parsedSheds,
      rows: parsedRows,
    );
  }
}

class CowPregnantReportFilters {
  final String isMilking;
  final String isPregnant;
  final CowReportShedInfo? shed;

  const CowPregnantReportFilters({
    this.isMilking = 'all',
    this.isPregnant = 'all',
    this.shed,
  });

  factory CowPregnantReportFilters.fromJson(Map<String, dynamic> json) {
    return CowPregnantReportFilters(
      isMilking: _normalizeFilterValue(json['isMilking']),
      isPregnant: _normalizeFilterValue(json['isPregnant']),
      shed: json['shed'] is Map
          ? CowReportShedInfo.fromJson(
              Map<String, dynamic>.from(json['shed'] as Map),
            )
          : null,
    );
  }

  static String _normalizeFilterValue(dynamic value) {
    final v = value?.toString().trim().toLowerCase();
    if (v == 'true' || v == 'false' || v == 'all') {
      return v!;
    }
    return 'all';
  }
}

class CowReportTypeInfo {
  final String id;
  final String typeName;

  const CowReportTypeInfo({
    this.id = '',
    this.typeName = '',
  });

  factory CowReportTypeInfo.fromJson(Map<String, dynamic> json) {
    return CowReportTypeInfo(
      id: (json['_id'] ?? json['id'])?.toString() ?? '',
      typeName: (json['typeName'] ?? json['name'])?.toString() ?? '',
    );
  }
}

class CowReportShedInfo {
  final String id;
  final String shedName;
  final String shedNumber;

  const CowReportShedInfo({
    this.id = '',
    this.shedName = '',
    this.shedNumber = '',
  });

  factory CowReportShedInfo.fromJson(Map<String, dynamic> json) {
    return CowReportShedInfo(
      id: (json['_id'] ?? json['id'])?.toString() ?? '',
      shedName: (json['shedName'] ?? json['name'])?.toString() ?? '',
      shedNumber: (json['shedNumber'] ?? json['number'])?.toString() ?? '',
    );
  }
}

class ShedReportGroup {
  final String shedId;
  final String shedName;
  final String shedNumber;
  final int totalCows;
  final List<CowPregnantReportRow> rows;

  const ShedReportGroup({
    this.shedId = '',
    this.shedName = '',
    this.shedNumber = '',
    this.totalCows = 0,
    this.rows = const [],
  });

  factory ShedReportGroup.fromJson(Map<String, dynamic> json) {
    final List<CowPregnantReportRow> parsedRows = [];
    if (json['rows'] is List) {
      for (final r in json['rows'] as List) {
        if (r is Map) {
          parsedRows.add(
            CowPregnantReportRow.fromJson(Map<String, dynamic>.from(r)),
          );
        }
      }
    }

    return ShedReportGroup(
      shedId: (json['shedId'] ?? json['_id'] ?? json['id'])?.toString() ?? '',
      shedName: json['shedName']?.toString() ?? '',
      shedNumber: json['shedNumber']?.toString() ?? '',
      totalCows: _toInt(json['totalCows']) != 0
          ? _toInt(json['totalCows'])
          : parsedRows.length,
      rows: parsedRows,
    );
  }

  String get displayTitle {
    final num = shedNumber.trim();
    final name = shedName.trim();
    if (num.isNotEmpty &&
        name.isNotEmpty &&
        name.toUpperCase() != num.toUpperCase() &&
        name.toUpperCase() != 'SHED $num'.toUpperCase()) {
      return 'Shed $num - $name';
    }
    if (num.isNotEmpty) return 'Shed $num';
    if (name.isNotEmpty) return name;
    return 'Unassigned Shed';
  }
}

class CowPregnantReportRow {
  final int slNo;
  final String cowId;
  final String tagId;
  final String cattleId;
  final String calfName;
  final CowReportTypeInfo? type;
  final CowReportShedInfo? shed;
  final String breedingStatus;
  final String pregDate;
  final String pregTime;

  const CowPregnantReportRow({
    this.slNo = 0,
    this.cowId = '',
    this.tagId = '',
    this.cattleId = '',
    this.calfName = '',
    this.type,
    this.shed,
    this.breedingStatus = '',
    this.pregDate = '',
    this.pregTime = '',
  });

  factory CowPregnantReportRow.fromJson(Map<String, dynamic> json) {
    return CowPregnantReportRow(
      slNo: _toInt(json['slNo']),
      cowId: (json['cowId'] ?? json['_id'] ?? json['id'])?.toString() ?? '',
      tagId: (json['tag_id'] ?? json['tagId'])?.toString() ?? '',
      cattleId: json['cattleId']?.toString() ?? '',
      calfName: (json['calf_name'] ?? json['calfName'])?.toString() ?? '',
      type: json['type'] is Map
          ? CowReportTypeInfo.fromJson(
              Map<String, dynamic>.from(json['type'] as Map),
            )
          : null,
      shed: json['shed'] is Map
          ? CowReportShedInfo.fromJson(
              Map<String, dynamic>.from(json['shed'] as Map),
            )
          : null,
      breedingStatus: json['breedingStatus']?.toString() ?? '',
      pregDate: json['pregDate']?.toString() ?? '',
      pregTime: json['pregTime']?.toString() ?? '',
    );
  }

  String get displayCattleId {
    if (cattleId.trim().isNotEmpty) return cattleId.trim();
    if (tagId.trim().isNotEmpty) return tagId.trim();
    return '-';
  }

  String get displayPregTime =>
      pregTime.trim().isNotEmpty ? pregTime.trim() : '-';

  String get displayTypeName =>
      (type != null && type!.typeName.trim().isNotEmpty)
          ? type!.typeName.trim()
          : '-';

  String get displayPregDate =>
      pregDate.trim().isNotEmpty ? pregDate.trim() : '-';
}

int _toInt(dynamic val) {
  if (val == null) return 0;
  if (val is num) return val.toInt();
  return int.tryParse(val.toString().replaceAll(',', '')) ?? 0;
}
