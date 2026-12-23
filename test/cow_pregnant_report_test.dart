import 'package:flutter_test/flutter_test.dart';

import 'package:ayushka/app/data/models/cow_pregnant_report_model.dart';

const Map<String, dynamic> _samplePayload = {
  'gaushalaId': 'g1',
  'gaushalaName': 'ayushka_navsari',
  'date': '2026-12-17',
  'displayDate': '17-12-2026',
  'filters': {
    'isMilking': 'true',
    'isPregnant': 'true',
    'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
  },
  'totalCows': 2,
  'sheds': [
    {
      'shedId': 's1',
      'shedName': 'Shed 1',
      'shedNumber': '1',
      'totalCows': 2,
      'rows': [
        {
          'slNo': 1,
          'cowId': 'c1',
          'tag_id': '2',
          'cattleId': '2',
          'calf_name': 'Gauri',
          'type': {'_id': 't1', 'typeName': 'milking & pregnent'},
          'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
          'breedingStatus': 'PREGNANT',
          'pregDate': '2026-02-14',
          'pregTime': '00-10-03',
        },
        {
          'slNo': 2,
          'cowId': 'c2',
          'tag_id': '14',
          'cattleId': '14',
          'calf_name': 'Nandini',
          'type': {'_id': 't3', 'typeName': 'dry & pregnent'},
          'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
          'breedingStatus': 'PREGNANT',
          'pregDate': '2026-03-01',
          'pregTime': '',
        },
      ],
    },
  ],
  'rows': [
    {
      'slNo': 1,
      'cowId': 'c1',
      'tag_id': '2',
      'cattleId': '2',
      'type': {'_id': 't1', 'typeName': 'milking & pregnent'},
      'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
      'breedingStatus': 'PREGNANT',
      'pregDate': '2026-02-14',
      'pregTime': '00-10-03',
    },
    {
      'slNo': 2,
      'cowId': 'c2',
      'tag_id': '14',
      'cattleId': '14',
      'type': {'_id': 't3', 'typeName': 'dry & pregnent'},
      'shed': {'_id': 's1', 'shedName': 'Shed 1', 'shedNumber': '1'},
      'breedingStatus': 'PREGNANT',
      'pregDate': '2026-03-01',
      'pregTime': '',
    },
  ],
};

void main() {
  test('CowPregnantReportModel parses sheds, rows and filters', () {
    final model = CowPregnantReportModel.fromJson(_samplePayload);
    expect(model.gaushalaName, 'ayushka_navsari');
    expect(model.displayDate, '17-12-2026');
    expect(model.filters?.isMilking, 'true');
    expect(model.filters?.isPregnant, 'true');
    expect(model.totalCows, 2);
    expect(model.sheds.length, 1);
    expect(model.sheds.first.displayTitle, 'Shed 1');
    expect(model.sheds.first.rows.length, 2);
    expect(model.sheds.first.rows[0].cattleId, '2');
    expect(model.sheds.first.rows[0].pregTime, '00-10-03');
    expect(model.sheds.first.rows[0].type?.typeName, 'milking & pregnent');
    expect(model.sheds.first.rows[1].pregTime, '');
  });
}
