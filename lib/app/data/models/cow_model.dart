/// Model representing the Add Cow API request body for POST /api/v1/cows.
class AddCowRequestModel {
  final String breed;
  final String gaushalaId;
  final String type;
  final String? shedId;
  final String tagId;
  final String? dob;
  final String? calfName;
  final bool isFemale;
  final bool isMilking;
  final bool isPregnant;
  final String addedBy;
  final num calfWeight;
  final String avatarUrl;
  final String? damId;
  final String? sairId;
  final String? deliveryTime;
  final String? sendDiedDate;
  final String? purchaseDate;
  final String? remark;

  const AddCowRequestModel({
    required this.breed,
    required this.gaushalaId,
    required this.type,
    this.shedId,
    required this.tagId,
    this.dob,
    this.calfName,
    required this.isFemale,
    this.isMilking = false,
    this.isPregnant = false,
    required this.addedBy,
    this.calfWeight = 0,
    this.avatarUrl = '',
    this.damId,
    this.sairId,
    this.deliveryTime,
    this.sendDiedDate,
    this.purchaseDate,
    this.remark,
  });

  Map<String, dynamic> toJson() {
    return {
      'breed': breed,
      'gaushala_id': gaushalaId,
      'type': type,
      'tag_id': tagId.trim().toUpperCase(),
      'isFemale': isFemale,
      'isMilking': isFemale ? isMilking : false,
      'isPregnant': isFemale ? isPregnant : false,
      'addedBy': addedBy,
      'calf_weight': calfWeight,
      'avatarUrl': avatarUrl,
      if (shedId != null && shedId!.isNotEmpty) 'shed_id': shedId,
      if (dob != null && dob!.isNotEmpty) 'dob': dob,
      if (calfName != null && calfName!.isNotEmpty) 'calf_name': calfName,
      if (damId != null && damId!.isNotEmpty) 'dam_id': damId,
      if (sairId != null && sairId!.isNotEmpty) 'sair_id': sairId,
      if (deliveryTime != null && deliveryTime!.isNotEmpty) 'delivery_time': deliveryTime,
      'send_died_date': sendDiedDate ?? '',
      if (purchaseDate != null && purchaseDate!.isNotEmpty) 'purchase_date': purchaseDate,
      if (remark != null && remark!.isNotEmpty) 'remark': remark,
    };
  }
}

/// Model representing the Shed Transfer API request body for POST /api/v1/cows/shed-transfer.
class ShedTransferRequestModel {
  final String gaushalaId;
  final List<String> cowIds;
  final String toShedId;
  final String reason;
  final String transferDate;

  const ShedTransferRequestModel({
    required this.gaushalaId,
    required this.cowIds,
    required this.toShedId,
    required this.reason,
    required this.transferDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'gaushalaId': gaushalaId,
      'cow_ids': cowIds,
      'to_shed_id': toShedId,
      'reason': reason,
      'transferDate': transferDate,
    };
  }

  factory ShedTransferRequestModel.fromJson(Map<String, dynamic> json) {
    return ShedTransferRequestModel(
      gaushalaId: json['gaushalaId'] as String? ?? '',
      cowIds: (json['cow_ids'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      toShedId: json['to_shed_id'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      transferDate: json['transferDate'] as String? ?? '',
    );
  }
}


/// Model representing a Cow returned from the backend API responses.
class CowModel {
  final String id;
  final String tagId;
  final String? calfName;
  final bool isFemale;
  final bool isMilking;
  final bool isPregnant;
  final bool isDeleted;
  final bool isDied;
  final bool isActive;
  final num calfWeight;
  final String? avatarUrl;
  final String? dob;
  final String? deliveryTime;
  final String? sendDiedDate;
  final String? purchaseDate;
  final String? remark;

  // Additional 24-column cattle registry fields
  final int? calvings;
  final String? lastCalvingDate;
  final String? calvingDuration;
  final String? calfStatus;
  final String? breedingDate;
  final String? pregnancyDuration;
  final String? pregnancyStatus;
  final String? milkingStatus;
  final String? lastMating;
  final String? notes;
  final Map<String, dynamic>? rawJson;

  // Helper getters
  bool get isDelete => isDeleted;
  bool get isDead => isDied || (sendDiedDate != null && sendDiedDate!.trim().isNotEmpty);
  bool get canEdit => !isDelete && !isDeleted && !isDead && !isDied;
  bool get canTransferShed => isActive && canEdit;

  // ---------------------------------------------------------------------------
  // 24 Column Display Getters (matching the cattle registry views & export)
  // ---------------------------------------------------------------------------
  String get columnName => (calfName?.trim().isNotEmpty == true) ? calfName!.trim() : tagId;
  String get columnTag => tagId;
  String get columnType => cowType?.typeName.isNotEmpty == true ? cowType!.typeName : '—';
  String get columnSex => isFemale ? 'Female' : 'Male';
  String get columnBreed => breed?.breedName.isNotEmpty == true ? breed!.breedName : 'Gir';
  String get columnGaushala => gaushala?.gaushalaName.isNotEmpty == true ? gaushala!.gaushalaName : '—';
  String get columnDob => formatYYMMDD(dob);
  String get columnAge => calculateAgeString(dob);
  String get columnDamTag => (dam?.tagId.isNotEmpty == true) ? dam!.tagId : '—';
  String get columnDamName => (dam?.name?.isNotEmpty == true) ? dam!.name! : '—';
  String get columnSireTag => (sire?.tagId.isNotEmpty == true) ? sire!.tagId : '—';
  String get columnSireName => (sire?.name?.isNotEmpty == true) ? sire!.name! : '—';
  String get columnCalvings => calvings != null ? '$calvings' : ((deliveryTime != null && deliveryTime!.isNotEmpty) ? '1' : '—');
  String get columnLastCalvingDate => formatYYMMDD(lastCalvingDate ?? deliveryTime);
  String get columnCalvingDuration => calculateElapsedDuration(lastCalvingDate ?? deliveryTime, durationOverride: calvingDuration);
  String get columnCalf => calfStatus?.isNotEmpty == true ? calfStatus! : '—';
  String get columnFalitDate => formatYYMMDD(breedingDate);
  String get columnPregnancyDuration => calculateElapsedDuration(breedingDate, durationOverride: pregnancyDuration);
  String get columnPregnant {
    if (!isFemale) return '—';
    return isPregnant ? 'Pregnant' : 'Non-Pregnant';
  }
  String get columnMilking {
    if (!isFemale) return '—';
    return isMilking ? 'Milking' : 'Non-Milking';
  }
  String get columnLastMating => lastMating?.isNotEmpty == true ? lastMating! : '—';
  String get columnShed {
    if (shed == null) return '—';
    final sNum = shed!.shedNumber.trim();
    if (sNum.isNotEmpty) return sNum;
    final sId = shed!.id.trim();
    if (sId.isNotEmpty) return sId;
    final sDisplay = shed!.display.trim();
    return sDisplay.isNotEmpty ? sDisplay : '—';
  }
  String get columnStatus {
    if (isDelete || isDeleted) return 'deleted';
    if (isDied || isDead) return 'died';
    if (!isActive) return 'inactive';
    return 'active';
  }
  String get columnNotes => (notes?.isNotEmpty == true) ? notes! : ((remark?.isNotEmpty == true) ? remark! : '—');

  static String formatYYMMDD(dynamic dateInput) {
    if (dateInput == null) return '—';
    DateTime? dt;
    if (dateInput is DateTime) {
      dt = dateInput;
    } else if (dateInput is String) {
      final s = dateInput.trim();
      if (s.isEmpty || s == '—' || s == '-') return '—';
      dt = DateTime.tryParse(s);
      if (dt == null) {
        final parts = s.split(RegExp(r'[-/.]'));
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            dt = DateTime.tryParse('${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}');
          } else if (parts[2].length == 4) {
            dt = DateTime.tryParse('${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}');
          } else if (parts[0].length == 2 && parts[2].length == 2) {
            dt = DateTime.tryParse('20${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}');
          }
        }
      }
    }
    if (dt == null) return dateInput.toString();
    final y = (dt.year % 100).toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String calculateElapsedDuration(dynamic dateInput, {dynamic durationOverride, DateTime? toDate}) {
    if (durationOverride != null && durationOverride.toString().trim().isNotEmpty && durationOverride.toString().trim() != '—') {
      return durationOverride.toString().trim();
    }
    if (dateInput == null) return '—';
    DateTime? fromDate;
    if (dateInput is DateTime) {
      fromDate = dateInput;
    } else if (dateInput is String) {
      final s = dateInput.trim();
      if (s.isEmpty || s == '—' || s == '-') return '—';
      fromDate = DateTime.tryParse(s);
      if (fromDate == null) {
        final parts = s.split(RegExp(r'[-/.]'));
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            fromDate = DateTime.tryParse('${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}');
          } else if (parts[2].length == 4) {
            fromDate = DateTime.tryParse('${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}');
          } else if (parts[0].length == 2 && parts[2].length == 2) {
            fromDate = DateTime.tryParse('20${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}');
          }
        }
      }
    }
    if (fromDate == null) return '—';
    final target = toDate ?? DateTime.now();
    if (fromDate.isAfter(target)) return '00-00-00';

    int years = target.year - fromDate.year;
    int months = target.month - fromDate.month;
    int days = target.day - fromDate.day;

    if (days < 0) {
      months -= 1;
      final prevMonth = DateTime(target.year, target.month, 0);
      days += prevMonth.day;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    final yStr = years.toString().padLeft(2, '0');
    final mStr = months.toString().padLeft(2, '0');
    final dStr = days.toString().padLeft(2, '0');
    return '$yStr-$mStr-$dStr';
  }

  static String calculateAgeString(String? dobString, {DateTime? targetDate}) {
    if (dobString == null || dobString.trim().isEmpty) return '—';
    final s = dobString.trim();
    DateTime? dob = DateTime.tryParse(s);
    if (dob == null) {
      final parts = s.split(RegExp(r'[-/.]'));
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          dob = DateTime.tryParse('${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}');
        } else if (parts[2].length == 4) {
          dob = DateTime.tryParse('${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}');
        } else if (parts[0].length == 2 && parts[2].length == 2) {
          dob = DateTime.tryParse('20${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}');
        }
      }
    }
    if (dob == null) return '—';
    final now = targetDate ?? DateTime.now();
    if (dob.isAfter(now)) return '0 yrs';
    final diffDays = now.difference(dob).inDays;
    final years = diffDays ~/ 365;
    if (years > 0) return '$years yrs';
    final months = (diffDays % 365) ~/ 30;
    if (months > 0) return '$months mos';
    return '$diffDays days';
  }

  /// Returns true if this cow is currently lactating / in milk production stage:
  /// - Only living, non-deleted, active female cows
  /// - Classified as "Milking" or "Milking Pregnant" (or variations like "Lactating", "દોઝણી", "દૂધ આપતી", "दुधारू")
  bool get isMilkingOrMilkingPregnant {
    if (!isFemale || isDeleted || isDelete || isDied || isDead || !isActive) {
      return false;
    }
    if (isMilking) {
      return true;
    }
    final status = (milkingStatus ?? '').trim().toLowerCase();
    if (status == 'milking' || status == 'yes' || status == 'true' || status == 'lactating') {
      return true;
    }
    final type = (cowType?.typeName ?? '').trim().toLowerCase();
    final tag = (cowType?.tag ?? '').trim().toLowerCase();

    // Must match milking or milking pregnant
    return type.contains('milk') ||
        type.contains('lact') ||
        type.contains('દોઝણી') ||
        type.contains('દૂધ') ||
        type.contains('दुधारू') ||
        tag.contains('milk') ||
        tag.contains('lact');
  }

  /// Status hierarchy:
  /// 1. Delete -> "Deleted"
  /// 2. Died -> "Died"
  /// 3. InActive -> "InActive"
  /// 4. Active -> "Active"
  String get statusDisplay {
    if (isDelete || isDeleted) {
      return 'Deleted';
    }
    if (isDied || isDead) {
      return 'Died';
    }
    if (!isActive) {
      return 'InActive';
    }
    return 'Active';
  }

  // Nested populated references
  final CowBreedRef? breed;
  final CowGaushalaRef? gaushala;
  final CowTypeRef? cowType;
  final CowShedRef? shed;
  final CowUserRef? addedBy;
  final CowParentRef? dam;
  final CowParentRef? sire;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CowModel({
    required this.id,
    required this.tagId,
    this.calfName,
    this.isFemale = true,
    this.isMilking = false,
    this.isPregnant = false,
    this.isDeleted = false,
    this.isDied = false,
    this.isActive = true,
    this.calfWeight = 0,
    this.avatarUrl,
    this.dob,
    this.deliveryTime,
    this.sendDiedDate,
    this.purchaseDate,
    this.remark,
    this.calvings,
    this.lastCalvingDate,
    this.calvingDuration,
    this.calfStatus,
    this.breedingDate,
    this.pregnancyDuration,
    this.pregnancyStatus,
    this.milkingStatus,
    this.lastMating,
    this.notes,
    this.rawJson,
    this.breed,
    this.gaushala,
    this.cowType,
    this.shed,
    this.addedBy,
    this.dam,
    this.sire,
    this.createdAt,
    this.updatedAt,
  });

  static bool _parseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      if (v == 'true' || v == '1' || v == 'yes') return true;
      if (v == 'false' || v == '0' || v == 'no') return false;
    }
    return defaultValue;
  }

  factory CowModel.fromJson(Map<String, dynamic> json) {
    final bool parsedIsDeleted = _parseBool(json['isDelete']) ||
        _parseBool(json['isDeleted']) ||
        _parseBool(json['is_delete']) ||
        _parseBool(json['is_deleted']) ||
        (json['status'] != null && json['status'].toString().trim().toLowerCase() == 'deleted');

    final bool hasDiedDate = (json['send_died_date'] != null && json['send_died_date'].toString().trim().isNotEmpty) ||
        (json['sendDiedDate'] != null && json['sendDiedDate'].toString().trim().isNotEmpty);

    final bool parsedIsDied = _parseBool(json['isDied']) ||
        _parseBool(json['is_died']) ||
        _parseBool(json['isDead']) ||
        (json['status'] != null &&
            (json['status'].toString().trim().toLowerCase() == 'died' ||
                json['status'].toString().trim().toLowerCase() == 'death' ||
                json['status'].toString().trim().toLowerCase() == 'deceased')) ||
        hasDiedDate;

    final bool parsedIsActive = json['isActive'] != null
        ? _parseBool(json['isActive'], defaultValue: true)
        : (json['is_active'] != null
            ? _parseBool(json['is_active'], defaultValue: true)
            : (json['status'] != null && json['status'].toString().trim().toLowerCase() == 'inactive' ? false : true));

    final bool parsedIsFemale = () {
      final raw = json['isFemale'] ?? json['is_female'];
      if (raw != null) {
        return _parseBool(raw, defaultValue: true);
      }
      final gender = (json['gender'] ?? json['sex'])?.toString().trim().toLowerCase();
      if (gender != null && gender.isNotEmpty) {
        if (gender == 'male' || gender == 'm' || gender == 'bull') return false;
        if (gender == 'female' || gender == 'f' || gender == 'cow') return true;
      }
      return true;
    }();

    final bool parsedIsMilking = parsedIsFemale
        ? _parseBool(json['isMilking'] ?? json['is_milking'], defaultValue: false)
        : false;
    final bool parsedIsPregnant = parsedIsFemale
        ? _parseBool(json['isPregnant'] ?? json['is_pregnant'], defaultValue: false)
        : false;

    return CowModel(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      tagId: (json['tag_id'] as String? ?? '').toUpperCase(),
      calfName: json['calf_name'] as String?,
      isFemale: parsedIsFemale,
      isMilking: parsedIsMilking,
      isPregnant: parsedIsPregnant,
      isDeleted: parsedIsDeleted,
      isDied: parsedIsDied,
      isActive: parsedIsActive,
      calfWeight: json['calf_weight'] as num? ?? 0,
      avatarUrl: json['avatarUrl'] as String?,
      dob: json['dob'] as String?,
      deliveryTime: json['delivery_time'] as String?,
      sendDiedDate: json['send_died_date'] as String?,
      purchaseDate: json['purchase_date'] as String?,
      remark: json['remark'] as String?,
      breed: json['breed'] is Map
          ? CowBreedRef.fromJson(Map<String, dynamic>.from(json['breed'] as Map))
          : null,
      gaushala: json['gaushala_id'] is Map
          ? CowGaushalaRef.fromJson(Map<String, dynamic>.from(json['gaushala_id'] as Map))
          : null,
      cowType: () {
        final raw = json['type'] ?? json['cowType'] ?? json['cow_type'];
        if (raw is Map) {
          return CowTypeRef.fromJson(Map<String, dynamic>.from(raw));
        } else if (raw is String && raw.trim().isNotEmpty) {
          return CowTypeRef(id: '', typeName: raw.trim());
        }
        return null;
      }(),
      shed: () {
        final rawShed = json['shed_id'] ?? json['shed'] ?? json['shedId'];
        if (rawShed is Map) {
          return CowShedRef.fromJson(Map<String, dynamic>.from(rawShed));
        } else if (rawShed is String && rawShed.trim().isNotEmpty) {
          final clean = rawShed.trim();
          return CowShedRef(id: clean, shedName: '', shedNumber: clean);
        }
        return null;
      }(),
      addedBy: json['addedBy'] is Map
          ? CowUserRef.fromJson(Map<String, dynamic>.from(json['addedBy'] as Map))
          : null,
      dam: json['dam_id'] is Map
          ? CowParentRef.fromJson(Map<String, dynamic>.from(json['dam_id'] as Map))
          : null,
      sire: json['sair_id'] is Map
          ? CowParentRef.fromJson(Map<String, dynamic>.from(json['sair_id'] as Map))
          : null,
      calvings: () {
        final val = json['calvings'] ?? json['calving_count'] ?? json['vetar'];
        if (val is num) return val.toInt();
        if (val != null) return int.tryParse(val.toString());
        return null;
      }(),
      lastCalvingDate: (json['last_calving_date'] ?? json['lastCalvingDate'] ?? json['delivery_time'])?.toString(),
      calvingDuration: (json['calving_duration'] ?? json['calvingDuration'] ?? json['delivery_duration'])?.toString(),
      calfStatus: (json['calf_status'] ?? json['calfStatus'] ?? json['calf_gender'] ?? json['calf'])?.toString(),
      breedingDate: (json['falit_date'] ?? json['breeding_date'] ?? json['insemination_date'] ?? json['mating_date'] ?? json['breedingDate'])?.toString(),
      pregnancyDuration: (json['pregnancy_duration'] ?? json['pregnancyDuration'] ?? json['gestation_duration'] ?? json['gabhan_time'])?.toString(),
      pregnancyStatus: (json['pregnancy_status'] ?? json['pregnancyStatus'] ?? json['pregnant'])?.toString(),
      milkingStatus: (json['milking_status'] ?? json['milkingStatus'] ?? json['milking'])?.toString(),
      lastMating: (json['last_mating'] ?? json['lastMating'])?.toString(),
      notes: (json['notes'] ?? json['note'] ?? json['remark'])?.toString(),
      rawJson: json,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'tag_id': tagId,
      if (calfName != null) 'calf_name': calfName,
      'isFemale': isFemale,
      'isMilking': isFemale ? isMilking : false,
      'isPregnant': isFemale ? isPregnant : false,
      'isDeleted': isDeleted,
      'isDied': isDied,
      'isActive': isActive,
      'calf_weight': calfWeight,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (dob != null) 'dob': dob,
      if (deliveryTime != null) 'delivery_time': deliveryTime,
      if (sendDiedDate != null) 'send_died_date': sendDiedDate,
      if (purchaseDate != null) 'purchase_date': purchaseDate,
      if (remark != null) 'remark': remark,
      if (calvings != null) 'calvings': calvings,
      if (lastCalvingDate != null) 'last_calving_date': lastCalvingDate,
      if (calvingDuration != null) 'calving_duration': calvingDuration,
      if (calfStatus != null) 'calf_status': calfStatus,
      if (breedingDate != null) 'breeding_date': breedingDate,
      if (pregnancyDuration != null) 'pregnancy_duration': pregnancyDuration,
      if (pregnancyStatus != null) 'pregnancy_status': pregnancyStatus,
      if (milkingStatus != null) 'milking_status': milkingStatus,
      if (lastMating != null) 'last_mating': lastMating,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  CowModel copyWith({
    String? id,
    String? tagId,
    String? calfName,
    bool? isFemale,
    bool? isMilking,
    bool? isPregnant,
    bool? isDeleted,
    bool? isDied,
    bool? isActive,
    num? calfWeight,
    String? avatarUrl,
    String? dob,
    String? deliveryTime,
    String? sendDiedDate,
    String? purchaseDate,
    String? remark,
    int? calvings,
    String? lastCalvingDate,
    String? calvingDuration,
    String? calfStatus,
    String? breedingDate,
    String? pregnancyDuration,
    String? pregnancyStatus,
    String? milkingStatus,
    String? lastMating,
    String? notes,
    Map<String, dynamic>? rawJson,
    CowBreedRef? breed,
    CowGaushalaRef? gaushala,
    CowTypeRef? cowType,
    CowShedRef? shed,
    CowUserRef? addedBy,
    CowParentRef? dam,
    CowParentRef? sire,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CowModel(
      id: id ?? this.id,
      tagId: tagId ?? this.tagId,
      calfName: calfName ?? this.calfName,
      isFemale: isFemale ?? this.isFemale,
      isMilking: isMilking ?? this.isMilking,
      isPregnant: isPregnant ?? this.isPregnant,
      isDeleted: isDeleted ?? this.isDeleted,
      isDied: isDied ?? this.isDied,
      isActive: isActive ?? this.isActive,
      calfWeight: calfWeight ?? this.calfWeight,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      dob: dob ?? this.dob,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      sendDiedDate: sendDiedDate ?? this.sendDiedDate,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      remark: remark ?? this.remark,
      calvings: calvings ?? this.calvings,
      lastCalvingDate: lastCalvingDate ?? this.lastCalvingDate,
      calvingDuration: calvingDuration ?? this.calvingDuration,
      calfStatus: calfStatus ?? this.calfStatus,
      breedingDate: breedingDate ?? this.breedingDate,
      pregnancyDuration: pregnancyDuration ?? this.pregnancyDuration,
      pregnancyStatus: pregnancyStatus ?? this.pregnancyStatus,
      milkingStatus: milkingStatus ?? this.milkingStatus,
      lastMating: lastMating ?? this.lastMating,
      notes: notes ?? this.notes,
      rawJson: rawJson ?? this.rawJson,
      breed: breed ?? this.breed,
      gaushala: gaushala ?? this.gaushala,
      cowType: cowType ?? this.cowType,
      shed: shed ?? this.shed,
      addedBy: addedBy ?? this.addedBy,
      dam: dam ?? this.dam,
      sire: sire ?? this.sire,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CowModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Nested breed reference in cow response.
class CowBreedRef {
  final String id;
  final String breedName;

  const CowBreedRef({required this.id, required this.breedName});

  factory CowBreedRef.fromJson(Map<String, dynamic> json) {
    return CowBreedRef(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      breedName: json['breedName'] as String? ?? '',
    );
  }
}

/// Nested gaushala reference in cow response.
class CowGaushalaRef {
  final String id;
  final String gaushalaName;

  const CowGaushalaRef({required this.id, required this.gaushalaName});

  factory CowGaushalaRef.fromJson(Map<String, dynamic> json) {
    return CowGaushalaRef(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      gaushalaName: json['gaushalaName'] as String? ?? '',
    );
  }
}

/// Nested type reference in cow response.
class CowTypeRef {
  final String id;
  final String typeName;
  final String? tag;
  final bool? isFemale;
  final bool? isMale;

  const CowTypeRef({
    required this.id,
    required this.typeName,
    this.tag,
    this.isFemale,
    this.isMale,
  });

  factory CowTypeRef.fromJson(Map<String, dynamic> json) {
    return CowTypeRef(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      typeName: (json['typeName'] ?? json['name'] ?? json['type'] ?? json['title']) as String? ?? '',
      tag: (json['tag'] ?? json['code'] ?? json['slug'])?.toString(),
      isFemale: json['isFemale'] is bool ? json['isFemale'] as bool : null,
      isMale: json['isMale'] is bool ? json['isMale'] as bool : null,
    );
  }
}

/// Nested shed reference in cow response.
class CowShedRef {
  final String id;
  final String shedName;
  final String shedNumber;

  const CowShedRef({required this.id, required this.shedName, required this.shedNumber});

  factory CowShedRef.fromJson(Map<String, dynamic> json) {
    return CowShedRef(
      id: (json['_id'] ?? json['id'] ?? json['shedId'] ?? json['shed_id'])?.toString() ?? '',
      shedName: (json['shedName'] ?? json['shed_name'] ?? json['name'])?.toString() ?? '',
      shedNumber: ((json['shedNumber'] ?? json['shed_number'] ?? json['number'] ?? json['code'])?.toString() ?? '').toUpperCase(),
    );
  }

  /// Returns the Shed ID for display: prefers shedNumber (shed code/number ID), falls back to system ID, then shedName.
  /// Strictly avoids showing shed name in views when an ID or code is available.
  String get display {
    final cleanNumber = shedNumber.trim();
    if (cleanNumber.isNotEmpty) return cleanNumber;

    final cleanId = id.trim();
    if (cleanId.isNotEmpty) return cleanId;

    return shedName.trim();
  }
}

/// Nested user reference in cow response.
class CowUserRef {
  final String id;
  final String name;
  final String username;

  const CowUserRef({required this.id, required this.name, required this.username});

  factory CowUserRef.fromJson(Map<String, dynamic> json) {
    return CowUserRef(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      name: json['name'] as String? ?? '',
      username: json['username'] as String? ?? '',
    );
  }
}

/// Nested parent cow reference (dam/sire) in cow response.
class CowParentRef {
  final String id;
  final String tagId;
  final String? name;

  const CowParentRef({required this.id, required this.tagId, this.name});

  factory CowParentRef.fromJson(Map<String, dynamic> json) {
    return CowParentRef(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      tagId: (json['tag_id'] as String? ?? json['tagId'] ?? '').toString().toUpperCase(),
      name: (json['calf_name'] ?? json['name'] ?? json['calfName'])?.toString(),
    );
  }
}

/// Statistics counts returned by GET /api/v1/cows.
class CowCounts {
  final int total;
  final int female;
  final int male;
  final int cow;
  final int bull;

  const CowCounts({
    this.total = 0,
    this.female = 0,
    this.male = 0,
    this.cow = 0,
    this.bull = 0,
  });

  factory CowCounts.fromJson(Map<String, dynamic> json) {
    return CowCounts(
      total: (json['total'] as num?)?.toInt() ?? 0,
      female: (json['female'] as num?)?.toInt() ?? 0,
      male: (json['male'] as num?)?.toInt() ?? 0,
      cow: (json['cow'] as num?)?.toInt() ?? 0,
      bull: (json['bull'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'total': total,
    'female': female,
    'male': male,
    'cow': cow,
    'bull': bull,
  };
}

/// Response model for GET /api/v1/cows list endpoint.
class CowListResponse {
  final int total;
  final int femaleCount;
  final int maleCount;
  final CowCounts counts;
  final List<CowModel> female;
  final List<CowModel> male;
  final List<CowModel> allCows;

  const CowListResponse({
    this.total = 0,
    this.femaleCount = 0,
    this.maleCount = 0,
    this.counts = const CowCounts(),
    this.female = const [],
    this.male = const [],
    this.allCows = const [],
  });

  /// Living, active registered herd (excluding soft-deleted and deceased cattle)
  List<CowModel> get liveCows => allCows.where((c) => !c.isDelete && !c.isDeleted && !c.isDead && !c.isDied).toList();
  int get activeTotal => liveCows.length;
  int get activeFemaleCount => liveCows.where((c) => c.isFemale).length;
  int get activeMaleCount => liveCows.where((c) => !c.isFemale).length;

  factory CowListResponse.fromJson(Map<String, dynamic> json) {
    final countsMap = json['counts'] is Map
        ? Map<String, dynamic>.from(json['counts'] as Map)
        : <String, dynamic>{};
    final counts = CowCounts.fromJson(countsMap);

    final List<CowModel> femaleList = [];
    if (json['female'] is List) {
      for (final item in json['female'] as List) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          if (!map.containsKey('isFemale') && !map.containsKey('is_female') && !map.containsKey('gender')) {
            map['isFemale'] = true;
          }
          final model = CowModel.fromJson(map);
          femaleList.add(!model.isFemale ? model.copyWith(isFemale: true) : model);
        }
      }
    }

    final List<CowModel> maleList = [];
    if (json['male'] is List) {
      for (final item in json['male'] as List) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          if (!map.containsKey('isFemale') && !map.containsKey('is_female') && !map.containsKey('gender')) {
            map['isFemale'] = false;
          }
          final model = CowModel.fromJson(map);
          maleList.add(model.isFemale ? model.copyWith(isFemale: false) : model);
        }
      }
    }

    final List<CowModel> directCows = [];
    if (json['cows'] is List) {
      for (final item in json['cows'] as List) {
        if (item is Map) {
          directCows.add(CowModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final List<CowModel> combined = [
      ...femaleList,
      ...maleList,
      ...directCows,
    ];

    final resolvedFemales = femaleList.isNotEmpty ? femaleList : combined.where((c) => c.isFemale).toList();
    final resolvedMales = maleList.isNotEmpty ? maleList : combined.where((c) => !c.isFemale).toList();

    return CowListResponse(
      total: (json['total'] as num?)?.toInt() ?? combined.length,
      femaleCount: (json['femaleCount'] as num?)?.toInt() ?? resolvedFemales.length,
      maleCount: (json['maleCount'] as num?)?.toInt() ?? resolvedMales.length,
      counts: counts,
      female: resolvedFemales,
      male: resolvedMales,
      allCows: combined,
    );
  }
}

