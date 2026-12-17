import '../../../data/models/cow_model.dart';

/// Comprehensive table column definitions for the Cattle Registry (24 Columns).
enum CowTableColumn {
  name(
    key: 'name',
    label: 'NAME',
    exportLabel: 'Name',
    defaultWidth: 105,
    numeric: false,
  ),
  tag(
    key: 'tag',
    label: 'TAG #',
    exportLabel: 'Tag Number',
    defaultWidth: 100,
    numeric: false,
  ),
  type(
    key: 'type',
    label: 'TYPE',
    exportLabel: 'Type',
    defaultWidth: 150,
    numeric: false,
  ),
  sex(
    key: 'sex',
    label: 'SEX',
    exportLabel: 'Sex',
    defaultWidth: 95,
    numeric: false,
  ),
  breed(
    key: 'breed',
    label: 'BREED',
    exportLabel: 'Breed',
    defaultWidth: 110,
    numeric: false,
  ),
  gaushala(
    key: 'gaushala',
    label: 'GAUSHALA',
    exportLabel: 'Gaushala',
    defaultWidth: 150,
    numeric: false,
  ),
  dob(
    key: 'dob',
    label: 'DOB (YY-MM-DD)',
    exportLabel: 'DOB (YY-MM-DD)',
    defaultWidth: 130,
    numeric: false,
  ),
  age(
    key: 'age',
    label: 'AGE',
    exportLabel: 'Age',
    defaultWidth: 90,
    numeric: false,
  ),
  damTag(
    key: 'dam_tag',
    label: 'DAM #',
    exportLabel: 'Dam #',
    defaultWidth: 100,
    numeric: false,
  ),
  damName(
    key: 'dam_name',
    label: 'DAM NAME',
    exportLabel: 'Dam Name',
    defaultWidth: 110,
    numeric: false,
  ),
  sireTag(
    key: 'sire_tag',
    label: 'SIRE #',
    exportLabel: 'Sire #',
    defaultWidth: 100,
    numeric: false,
  ),
  sireName(
    key: 'sire_name',
    label: 'SIRE NAME',
    exportLabel: 'Sire Name',
    defaultWidth: 110,
    numeric: false,
  ),
  calvings(
    key: 'calvings',
    label: 'વેતર (CALVINGS)',
    exportLabel: 'Calvings (વેતર)',
    defaultWidth: 130,
    numeric: true,
  ),
  lastCalvingDate(
    key: 'last_calving_date',
    label: 'છેલ્લી વિયાણની તારીખ',
    exportLabel: 'Last Calving Date',
    defaultWidth: 145,
    numeric: false,
  ),
  calvingDuration(
    key: 'calving_duration',
    label: 'વિયાણનો સમય (YY-MM-DD)',
    exportLabel: 'Calving Duration (YY-MM-DD)',
    defaultWidth: 155,
    numeric: false,
  ),
  calf(
    key: 'calf',
    label: 'વાછરડું',
    exportLabel: 'Calf',
    defaultWidth: 110,
    numeric: false,
  ),
  falitDate(
    key: 'falit_date',
    label: 'ફલિત તારીખ',
    exportLabel: 'Falit Date',
    defaultWidth: 130,
    numeric: false,
  ),
  pregnancyDuration(
    key: 'pregnancy_duration',
    label: 'ગાભણનો સમય (YY-MM-DD)',
    exportLabel: 'Pregnancy Duration (YY-MM-DD)',
    defaultWidth: 155,
    numeric: false,
  ),
  pregnant(
    key: 'pregnant',
    label: 'PREGNANT',
    exportLabel: 'Pregnant',
    defaultWidth: 120,
    numeric: false,
  ),
  milking(
    key: 'milking',
    label: 'MILKING',
    exportLabel: 'Milking',
    defaultWidth: 115,
    numeric: false,
  ),
  lastMating(
    key: 'last_mating',
    label: 'LAST MATING',
    exportLabel: 'Last Mating',
    defaultWidth: 120,
    numeric: false,
  ),
  shed(
    key: 'shed',
    label: 'SHED',
    exportLabel: 'Shed',
    defaultWidth: 110,
    numeric: false,
  ),
  status(
    key: 'status',
    label: 'STATUS',
    exportLabel: 'Status',
    defaultWidth: 100,
    numeric: false,
  ),
  notes(
    key: 'notes',
    label: 'NOTES',
    exportLabel: 'Notes',
    defaultWidth: 140,
    numeric: false,
  );

  final String key;
  final String label;
  final String exportLabel;
  final double defaultWidth;
  final bool numeric;

  const CowTableColumn({
    required this.key,
    required this.label,
    required this.exportLabel,
    required this.defaultWidth,
    required this.numeric,
  });

  /// Extract display value for a given cow model
  String getValue(CowModel cow) {
    switch (this) {
      case CowTableColumn.name:
        return cow.columnName;
      case CowTableColumn.tag:
        return cow.columnTag;
      case CowTableColumn.type:
        return cow.columnType;
      case CowTableColumn.sex:
        return cow.columnSex;
      case CowTableColumn.breed:
        return cow.columnBreed;
      case CowTableColumn.gaushala:
        return cow.columnGaushala;
      case CowTableColumn.dob:
        return cow.columnDob;
      case CowTableColumn.age:
        return cow.columnAge;
      case CowTableColumn.damTag:
        return cow.columnDamTag;
      case CowTableColumn.damName:
        return cow.columnDamName;
      case CowTableColumn.sireTag:
        return cow.columnSireTag;
      case CowTableColumn.sireName:
        return cow.columnSireName;
      case CowTableColumn.calvings:
        return cow.columnCalvings;
      case CowTableColumn.lastCalvingDate:
        return cow.columnLastCalvingDate;
      case CowTableColumn.calvingDuration:
        return cow.columnCalvingDuration;
      case CowTableColumn.calf:
        return cow.columnCalf;
      case CowTableColumn.falitDate:
        return cow.columnFalitDate;
      case CowTableColumn.pregnancyDuration:
        return cow.columnPregnancyDuration;
      case CowTableColumn.pregnant:
        return cow.columnPregnant;
      case CowTableColumn.milking:
        return cow.columnMilking;
      case CowTableColumn.lastMating:
        return cow.columnLastMating;
      case CowTableColumn.shed:
        return cow.columnShed;
      case CowTableColumn.status:
        return cow.columnStatus;
      case CowTableColumn.notes:
        return cow.columnNotes;
    }
  }
}
