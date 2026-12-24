import 'cow_pregnant_report_model.dart';

int _parseInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

bool _parseBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == '1' || lower == 'yes') return true;
    if (lower == 'false' || lower == '0' || lower == 'no') return false;
  }
  return fallback;
}

String _str(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}

List<T> _parseList<T>(dynamic value, T Function(Map<String, dynamic>) mapper) {
  if (value is! List) return const [];
  final List<T> result = [];
  for (final item in value) {
    if (item is Map) {
      result.add(mapper(_asMap(item)));
    }
  }
  return result;
}

String formatShedGroupTitle(String shedNumber, String shedName) {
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

// =============================================================================
// 1. FEMALE COW DELIVERY REPORT (GET /api/v1/cows/delivery-report)
// =============================================================================

class DeliveryReportResponse {
  final String gaushalaId;
  final String gaushalaName;
  final String date;
  final String displayDate;
  final CowPregnantReportFilters? filters;
  final int totalCows;
  final int totalDeliveries;
  final List<DeliveryReportShedGroup> sheds;
  final List<DeliveryReportRow> rows;

  const DeliveryReportResponse({
    this.gaushalaId = '',
    this.gaushalaName = '',
    this.date = '',
    this.displayDate = '',
    this.filters,
    this.totalCows = 0,
    this.totalDeliveries = 0,
    this.sheds = const [],
    this.rows = const [],
  });

  factory DeliveryReportResponse.fromJson(Map<String, dynamic> json) {
    final parsedRows = _parseList(json['rows'], DeliveryReportRow.fromJson);
    final parsedSheds = _parseList(
      json['sheds'],
      DeliveryReportShedGroup.fromJson,
    );
    final rawTotalCows = _parseInt(json['totalCows']);
    return DeliveryReportResponse(
      gaushalaId: _str(json['gaushalaId']),
      gaushalaName: _str(json['gaushalaName']),
      date: _str(json['date']),
      displayDate: _str(json['displayDate'], _str(json['date'])),
      filters: json['filters'] is Map
          ? CowPregnantReportFilters.fromJson(_asMap(json['filters']))
          : null,
      totalCows: rawTotalCows != 0 ? rawTotalCows : parsedRows.length,
      totalDeliveries: _parseInt(json['totalDeliveries']),
      sheds: parsedSheds,
      rows: parsedRows,
    );
  }
}

class DeliveryReportShedGroup {
  final String shedId;
  final String shedName;
  final String shedNumber;
  final int totalCows;
  final List<DeliveryReportRow> rows;

  const DeliveryReportShedGroup({
    this.shedId = '',
    this.shedName = '',
    this.shedNumber = '',
    this.totalCows = 0,
    this.rows = const [],
  });

  factory DeliveryReportShedGroup.fromJson(Map<String, dynamic> json) {
    final parsedRows = _parseList(json['rows'], DeliveryReportRow.fromJson);
    final rawTotal = _parseInt(json['totalCows']);
    return DeliveryReportShedGroup(
      shedId: _str(json['shedId'] ?? json['_id'] ?? json['id']),
      shedName: _str(json['shedName']),
      shedNumber: _str(json['shedNumber']),
      totalCows: rawTotal != 0 ? rawTotal : parsedRows.length,
      rows: parsedRows,
    );
  }

  String get displayTitle => formatShedGroupTitle(shedNumber, shedName);
}

class DeliveryReportRow {
  final int slNo;
  final String cowId;
  final String tagId;
  final String cattleId;
  final String calfName;
  final CowReportTypeInfo? type;
  final CowReportShedInfo? shed;
  final String breedingStatus;
  /// Deliveries inside the selected date range.
  final int totalDeliveries;

  /// All deliveries of the cow, whatever the date range.
  final int vetar;
  final String lastDeliveryDate;
  final String deliveryTime;
  final List<DeliveryEventItem> deliveries;
  final List<DeliveryCalfItem> calves;

  const DeliveryReportRow({
    this.slNo = 0,
    this.cowId = '',
    this.tagId = '',
    this.cattleId = '',
    this.calfName = '',
    this.type,
    this.shed,
    this.breedingStatus = '',
    this.totalDeliveries = 0,
    this.vetar = 0,
    this.lastDeliveryDate = '',
    this.deliveryTime = '',
    this.deliveries = const [],
    this.calves = const [],
  });

  factory DeliveryReportRow.fromJson(Map<String, dynamic> json) {
    return DeliveryReportRow(
      slNo: _parseInt(json['slNo']),
      cowId: _str(json['cowId'] ?? json['_id'] ?? json['id']),
      tagId: _str(json['tag_id'] ?? json['tagId']),
      cattleId: _str(json['cattleId']),
      calfName: _str(json['calf_name'] ?? json['calfName'] ?? json['name']),
      type: json['type'] is Map
          ? CowReportTypeInfo.fromJson(_asMap(json['type']))
          : null,
      shed: json['shed'] is Map
          ? CowReportShedInfo.fromJson(_asMap(json['shed']))
          : null,
      breedingStatus: _str(json['breedingStatus']),
      totalDeliveries: _parseInt(json['totalDeliveries']),
      vetar: _parseInt(json['vetar'] ?? json['totalDeliveries']),
      lastDeliveryDate: _str(json['lastDeliveryDate']),
      deliveryTime: _str(json['deliveryTime']),
      deliveries: _parseList(json['deliveries'], DeliveryEventItem.fromJson),
      calves: _parseList(json['calves'], DeliveryCalfItem.fromJson),
    );
  }
}

class DeliveryEventItem {
  final String matingId;
  final String matingDate;
  final String matingType;
  final String pdDate;
  final String actualCalvingDate;
  final String remarks;

  const DeliveryEventItem({
    this.matingId = '',
    this.matingDate = '',
    this.matingType = '',
    this.pdDate = '',
    this.actualCalvingDate = '',
    this.remarks = '',
  });

  factory DeliveryEventItem.fromJson(Map<String, dynamic> json) {
    return DeliveryEventItem(
      matingId: _str(json['matingId'] ?? json['_id'] ?? json['id']),
      matingDate: _str(json['matingDate']),
      matingType: _str(json['matingType']),
      pdDate: _str(json['pdDate']),
      actualCalvingDate: _str(json['actualCalvingDate']),
      remarks: _str(json['remarks']),
    );
  }
}

class DeliveryCalfItem {
  final String calfId;
  final String tagId;
  final String calfName;
  final String dob;
  final String gender;
  final bool isDied;

  const DeliveryCalfItem({
    this.calfId = '',
    this.tagId = '',
    this.calfName = '',
    this.dob = '',
    this.gender = '',
    this.isDied = false,
  });

  factory DeliveryCalfItem.fromJson(Map<String, dynamic> json) {
    return DeliveryCalfItem(
      calfId: _str(json['calfId'] ?? json['_id'] ?? json['id']),
      tagId: _str(json['tag_id'] ?? json['tagId']),
      calfName: _str(json['calf_name'] ?? json['calfName']),
      dob: _str(json['dob']),
      gender: _str(json['gender']),
      isDied: _parseBool(json['isDied']),
    );
  }
}

// =============================================================================
// 2. FEMALE COW ABORTION REPORT (GET /api/v1/cows/abortion-report)
// =============================================================================

class AbortionReportResponse {
  final String gaushalaId;
  final String gaushalaName;
  final String date;
  final String displayDate;
  final CowPregnantReportFilters? filters;
  final int totalCows;
  final int totalAbortions;
  final List<AbortionReportShedGroup> sheds;
  final List<AbortionReportRow> rows;

  const AbortionReportResponse({
    this.gaushalaId = '',
    this.gaushalaName = '',
    this.date = '',
    this.displayDate = '',
    this.filters,
    this.totalCows = 0,
    this.totalAbortions = 0,
    this.sheds = const [],
    this.rows = const [],
  });

  factory AbortionReportResponse.fromJson(Map<String, dynamic> json) {
    final parsedRows = _parseList(json['rows'], AbortionReportRow.fromJson);
    final parsedSheds = _parseList(
      json['sheds'],
      AbortionReportShedGroup.fromJson,
    );
    final rawTotalCows = _parseInt(json['totalCows']);
    return AbortionReportResponse(
      gaushalaId: _str(json['gaushalaId']),
      gaushalaName: _str(json['gaushalaName']),
      date: _str(json['date']),
      displayDate: _str(json['displayDate'], _str(json['date'])),
      filters: json['filters'] is Map
          ? CowPregnantReportFilters.fromJson(_asMap(json['filters']))
          : null,
      totalCows: rawTotalCows != 0 ? rawTotalCows : parsedRows.length,
      totalAbortions: _parseInt(json['totalAbortions']),
      sheds: parsedSheds,
      rows: parsedRows,
    );
  }
}

class AbortionReportShedGroup {
  final String shedId;
  final String shedName;
  final String shedNumber;
  final int totalCows;
  final List<AbortionReportRow> rows;

  const AbortionReportShedGroup({
    this.shedId = '',
    this.shedName = '',
    this.shedNumber = '',
    this.totalCows = 0,
    this.rows = const [],
  });

  factory AbortionReportShedGroup.fromJson(Map<String, dynamic> json) {
    final parsedRows = _parseList(json['rows'], AbortionReportRow.fromJson);
    final rawTotal = _parseInt(json['totalCows']);
    return AbortionReportShedGroup(
      shedId: _str(json['shedId'] ?? json['_id'] ?? json['id']),
      shedName: _str(json['shedName']),
      shedNumber: _str(json['shedNumber']),
      totalCows: rawTotal != 0 ? rawTotal : parsedRows.length,
      rows: parsedRows,
    );
  }

  String get displayTitle => formatShedGroupTitle(shedNumber, shedName);
}

class AbortionReportRow {
  final int slNo;
  final String cowId;
  final String tagId;
  final String cattleId;
  final String calfName;
  final CowReportTypeInfo? type;
  final CowReportShedInfo? shed;
  final String breedingStatus;
  final int totalAbortions;
  final String lastAbortionDate;
  final String lastAbortionReason;
  final List<AbortionEventItem> abortions;

  const AbortionReportRow({
    this.slNo = 0,
    this.cowId = '',
    this.tagId = '',
    this.cattleId = '',
    this.calfName = '',
    this.type,
    this.shed,
    this.breedingStatus = '',
    this.totalAbortions = 0,
    this.lastAbortionDate = '',
    this.lastAbortionReason = '',
    this.abortions = const [],
  });

  factory AbortionReportRow.fromJson(Map<String, dynamic> json) {
    return AbortionReportRow(
      slNo: _parseInt(json['slNo']),
      cowId: _str(json['cowId'] ?? json['_id'] ?? json['id']),
      tagId: _str(json['tag_id'] ?? json['tagId']),
      cattleId: _str(json['cattleId']),
      calfName: _str(json['calf_name'] ?? json['calfName'] ?? json['name']),
      type: json['type'] is Map
          ? CowReportTypeInfo.fromJson(_asMap(json['type']))
          : null,
      shed: json['shed'] is Map
          ? CowReportShedInfo.fromJson(_asMap(json['shed']))
          : null,
      breedingStatus: _str(json['breedingStatus']),
      totalAbortions: _parseInt(json['totalAbortions']),
      lastAbortionDate: _str(json['lastAbortionDate']),
      lastAbortionReason: _str(json['lastAbortionReason']),
      abortions: _parseList(json['abortions'], AbortionEventItem.fromJson),
    );
  }
}

class AbortionEventItem {
  final String matingId;
  final String matingDate;
  final String matingType;
  final String pdDate;
  final String abortionDate;
  final String abortionReason;
  final String remarks;

  const AbortionEventItem({
    this.matingId = '',
    this.matingDate = '',
    this.matingType = '',
    this.pdDate = '',
    this.abortionDate = '',
    this.abortionReason = '',
    this.remarks = '',
  });

  factory AbortionEventItem.fromJson(Map<String, dynamic> json) {
    return AbortionEventItem(
      matingId: _str(json['matingId'] ?? json['_id'] ?? json['id']),
      matingDate: _str(json['matingDate']),
      matingType: _str(json['matingType']),
      pdDate: _str(json['pdDate']),
      abortionDate: _str(json['abortionDate']),
      abortionReason: _str(json['abortionReason']),
      remarks: _str(json['remarks']),
    );
  }
}

// =============================================================================
// 3. COMBINED REPRODUCTION REPORT (GET /api/v1/cows/reproduction-report)
// =============================================================================

class ReproductionReportResponse {
  final String gaushalaId;
  final String gaushalaName;
  final String date;
  final String displayDate;
  final CowPregnantReportFilters? filters;
  final int totalCows;
  final ReproductionSummary summary;
  final List<ReproductionReportShedGroup> sheds;
  final List<ReproductionReportRow> rows;

  const ReproductionReportResponse({
    this.gaushalaId = '',
    this.gaushalaName = '',
    this.date = '',
    this.displayDate = '',
    this.filters,
    this.totalCows = 0,
    this.summary = const ReproductionSummary(),
    this.sheds = const [],
    this.rows = const [],
  });

  factory ReproductionReportResponse.fromJson(Map<String, dynamic> json) {
    final parsedRows = _parseList(json['rows'], ReproductionReportRow.fromJson);
    final parsedSheds = _parseList(
      json['sheds'],
      ReproductionReportShedGroup.fromJson,
    );
    final rawTotalCows = _parseInt(json['totalCows']);
    return ReproductionReportResponse(
      gaushalaId: _str(json['gaushalaId']),
      gaushalaName: _str(json['gaushalaName']),
      date: _str(json['date']),
      displayDate: _str(json['displayDate'], _str(json['date'])),
      filters: json['filters'] is Map
          ? CowPregnantReportFilters.fromJson(_asMap(json['filters']))
          : null,
      totalCows: rawTotalCows != 0 ? rawTotalCows : parsedRows.length,
      summary: json['summary'] is Map
          ? ReproductionSummary.fromJson(_asMap(json['summary']))
          : const ReproductionSummary(),
      sheds: parsedSheds,
      rows: parsedRows,
    );
  }
}

class ReproductionSummary {
  final int currentlyPregnant;
  final int totalDeliveries;
  final int totalAbortions;

  const ReproductionSummary({
    this.currentlyPregnant = 0,
    this.totalDeliveries = 0,
    this.totalAbortions = 0,
  });

  factory ReproductionSummary.fromJson(Map<String, dynamic> json) {
    return ReproductionSummary(
      currentlyPregnant: _parseInt(json['currentlyPregnant']),
      totalDeliveries: _parseInt(json['totalDeliveries']),
      totalAbortions: _parseInt(json['totalAbortions']),
    );
  }
}

class ReproductionReportShedGroup {
  final String shedId;
  final String shedName;
  final String shedNumber;
  final int totalCows;
  final List<ReproductionReportRow> rows;

  const ReproductionReportShedGroup({
    this.shedId = '',
    this.shedName = '',
    this.shedNumber = '',
    this.totalCows = 0,
    this.rows = const [],
  });

  factory ReproductionReportShedGroup.fromJson(Map<String, dynamic> json) {
    final parsedRows = _parseList(json['rows'], ReproductionReportRow.fromJson);
    final rawTotal = _parseInt(json['totalCows']);
    return ReproductionReportShedGroup(
      shedId: _str(json['shedId'] ?? json['_id'] ?? json['id']),
      shedName: _str(json['shedName']),
      shedNumber: _str(json['shedNumber']),
      totalCows: rawTotal != 0 ? rawTotal : parsedRows.length,
      rows: parsedRows,
    );
  }

  String get displayTitle => formatShedGroupTitle(shedNumber, shedName);
}

class ReproductionReportRow {
  final int slNo;
  final String cowId;
  final String tagId;
  final String cattleId;
  final String calfName;
  final CowReportTypeInfo? type;
  final CowReportShedInfo? shed;
  final String breedingStatus;

  /// All deliveries of the cow, including older ones without a date.
  final int vetar;
  final ReproductionPregnancyInfo pregnancy;
  final ReproductionDeliveryInfo delivery;
  final ReproductionAbortionInfo abortion;

  const ReproductionReportRow({
    this.slNo = 0,
    this.cowId = '',
    this.tagId = '',
    this.cattleId = '',
    this.calfName = '',
    this.type,
    this.shed,
    this.breedingStatus = '',
    this.vetar = 0,
    this.pregnancy = const ReproductionPregnancyInfo(),
    this.delivery = const ReproductionDeliveryInfo(),
    this.abortion = const ReproductionAbortionInfo(),
  });

  factory ReproductionReportRow.fromJson(Map<String, dynamic> json) {
    return ReproductionReportRow(
      slNo: _parseInt(json['slNo']),
      cowId: _str(json['cowId'] ?? json['_id'] ?? json['id']),
      tagId: _str(json['tag_id'] ?? json['tagId']),
      cattleId: _str(json['cattleId']),
      calfName: _str(json['calf_name'] ?? json['calfName'] ?? json['name']),
      type: json['type'] is Map
          ? CowReportTypeInfo.fromJson(_asMap(json['type']))
          : null,
      shed: json['shed'] is Map
          ? CowReportShedInfo.fromJson(_asMap(json['shed']))
          : null,
      breedingStatus: _str(json['breedingStatus']),
      vetar: _parseInt(json['vetar'] ??
          (json['delivery'] is Map
              ? _asMap(json['delivery'])['totalDeliveries']
              : null)),
      pregnancy: json['pregnancy'] is Map
          ? ReproductionPregnancyInfo.fromJson(_asMap(json['pregnancy']))
          : const ReproductionPregnancyInfo(),
      delivery: json['delivery'] is Map
          ? ReproductionDeliveryInfo.fromJson(_asMap(json['delivery']))
          : const ReproductionDeliveryInfo(),
      abortion: json['abortion'] is Map
          ? ReproductionAbortionInfo.fromJson(_asMap(json['abortion']))
          : const ReproductionAbortionInfo(),
    );
  }
}

class ReproductionPregnancyInfo {
  final bool isPregnant;
  final String matingId;
  final String matingDate;
  final String pdDate;
  final String expectedCalvingDate;
  final String pregTime;

  /// Elapsed YY-MM-DD since the last pregnancy began, pregnant now or not.
  final String lastPregnancyTime;
  final int totalPregnancies;
  final List<ReproductionPregnancyHistoryItem> history;

  const ReproductionPregnancyInfo({
    this.isPregnant = false,
    this.matingId = '',
    this.matingDate = '',
    this.pdDate = '',
    this.expectedCalvingDate = '',
    this.pregTime = '',
    this.lastPregnancyTime = '',
    this.totalPregnancies = 0,
    this.history = const [],
  });

  factory ReproductionPregnancyInfo.fromJson(Map<String, dynamic> json) {
    return ReproductionPregnancyInfo(
      isPregnant: _parseBool(json['isPregnant']),
      matingId: _str(json['matingId']),
      matingDate: _str(json['matingDate']),
      pdDate: _str(json['pdDate']),
      expectedCalvingDate: _str(json['expectedCalvingDate']),
      pregTime: _str(json['pregTime']),
      lastPregnancyTime:
          _str(json['lastPregnancyTime'] ?? json['pregTime']),
      totalPregnancies: _parseInt(json['totalPregnancies']),
      history: _parseList(
        json['history'],
        ReproductionPregnancyHistoryItem.fromJson,
      ),
    );
  }
}

class ReproductionPregnancyHistoryItem {
  final String matingId;
  final String matingDate;
  final String pdDate;
  final String status;
  final String expectedCalvingDate;
  final String remarks;

  const ReproductionPregnancyHistoryItem({
    this.matingId = '',
    this.matingDate = '',
    this.pdDate = '',
    this.status = '',
    this.expectedCalvingDate = '',
    this.remarks = '',
  });

  factory ReproductionPregnancyHistoryItem.fromJson(Map<String, dynamic> json) {
    return ReproductionPregnancyHistoryItem(
      matingId: _str(json['matingId'] ?? json['_id'] ?? json['id']),
      matingDate: _str(json['matingDate']),
      pdDate: _str(json['pdDate']),
      status: _str(json['status']),
      expectedCalvingDate: _str(json['expectedCalvingDate']),
      remarks: _str(json['remarks']),
    );
  }
}

class ReproductionDeliveryInfo {
  final int totalDeliveries;
  final String lastDeliveryDate;
  final String deliveryTime;
  final List<DeliveryEventItem> deliveries;
  final List<DeliveryCalfItem> calves;

  const ReproductionDeliveryInfo({
    this.totalDeliveries = 0,
    this.lastDeliveryDate = '',
    this.deliveryTime = '',
    this.deliveries = const [],
    this.calves = const [],
  });

  factory ReproductionDeliveryInfo.fromJson(Map<String, dynamic> json) {
    return ReproductionDeliveryInfo(
      totalDeliveries: _parseInt(json['totalDeliveries']),
      lastDeliveryDate: _str(json['lastDeliveryDate']),
      deliveryTime: _str(json['deliveryTime']),
      deliveries: _parseList(json['deliveries'], DeliveryEventItem.fromJson),
      calves: _parseList(json['calves'], DeliveryCalfItem.fromJson),
    );
  }
}

class ReproductionAbortionInfo {
  final int totalAbortions;
  final String lastAbortionDate;
  final String lastAbortionReason;
  final List<AbortionEventItem> abortions;

  const ReproductionAbortionInfo({
    this.totalAbortions = 0,
    this.lastAbortionDate = '',
    this.lastAbortionReason = '',
    this.abortions = const [],
  });

  factory ReproductionAbortionInfo.fromJson(Map<String, dynamic> json) {
    return ReproductionAbortionInfo(
      totalAbortions: _parseInt(json['totalAbortions']),
      lastAbortionDate: _str(json['lastAbortionDate']),
      lastAbortionReason: _str(json['lastAbortionReason']),
      abortions: _parseList(json['abortions'], AbortionEventItem.fromJson),
    );
  }
}
