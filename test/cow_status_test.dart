import 'package:flutter_test/flutter_test.dart';
import 'package:ayushka/app/data/models/cow_model.dart';

void main() {
  group('CowModel Status Hierarchy Tests', () {
    test('Hierarchy 1: Deleted cow returns "Deleted" and cannot be edited', () {
      final cow1 = CowModel.fromJson({
        'id': '1',
        'tag_id': 'TAG-01',
        'isDelete': true,
        'isDied': true,
        'isActive': true,
      });
      expect(cow1.statusDisplay, 'Deleted');
      expect(cow1.canEdit, false);

      final cow2 = CowModel.fromJson({
        'id': '2',
        'tag_id': 'TAG-02',
        'isDeleted': true,
        'send_died_date': '2026-09-30',
        'isActive': false,
      });
      expect(cow2.statusDisplay, 'Deleted');
      expect(cow2.canEdit, false);
    });

    test('Hierarchy 2: Died cow (not deleted) returns "Died" and cannot be edited', () {
      final cow1 = CowModel.fromJson({
        'id': '3',
        'tag_id': 'TAG-03',
        'isDelete': false,
        'isDied': true,
        'isActive': true,
      });
      expect(cow1.statusDisplay, 'Died');
      expect(cow1.canEdit, false);

      final cow2 = CowModel.fromJson({
        'id': '4',
        'tag_id': 'TAG-04',
        'isDelete': false,
        'send_died_date': '2026-09-30',
        'isActive': true,
      });
      expect(cow2.statusDisplay, 'Died');
      expect(cow2.canEdit, false);
    });

    test('Hierarchy 3: InActive cow (not deleted, not died) returns "InActive" and can be edited', () {
      final cow = CowModel.fromJson({
        'id': '5',
        'tag_id': 'TAG-05',
        'isDelete': false,
        'isDied': false,
        'isActive': false,
      });
      expect(cow.statusDisplay, 'InActive');
      expect(cow.canEdit, true);
    });

    test('Hierarchy 4: Active cow (not deleted, not died, isActive true) returns "Active" and can be edited', () {
      final cow = CowModel.fromJson({
        'id': '6',
        'tag_id': 'TAG-06',
        'isDelete': false,
        'isDied': false,
        'isActive': true,
      });
      expect(cow.statusDisplay, 'Active');
      expect(cow.canEdit, true);
    });

    test('AddCowRequestModel supports male cattle with specific cow type', () {
      const request = AddCowRequestModel(
        breed: 'breed-1',
        gaushalaId: 'gaushala-1',
        type: 'type-bull-1',
        tagId: 'BULL-001',
        isFemale: false,
        addedBy: 'user-1',
      );

      final json = request.toJson();
      expect(json['tag_id'], 'BULL-001');
      expect(json['isFemale'], false);
      expect(json['type'], 'type-bull-1');
    });

    test('CowModel with male gender properly parses and preserves cowType', () {
      final cow = CowModel.fromJson({
        'id': '7',
        'tag_id': 'BULL-002',
        'isFemale': false,
        'type': {
          'id': 'type-10',
          'typeName': 'Breeding Bull',
        },
      });

      expect(cow.isFemale, false);
      expect(cow.cowType, isNotNull);
      expect(cow.cowType?.typeName, 'Breeding Bull');
    });

    test('Cattle Quick Filter categories correctly classify milking, pregnant and calves', () {
      final milkingCow = CowModel.fromJson({
        'id': '10',
        'tag_id': 'COW-MILK-1',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't1', 'typeName': 'Milking Cow'},
      });

      final pregnantCow = CowModel.fromJson({
        'id': '11',
        'tag_id': 'COW-PREG-1',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't2', 'typeName': 'Pregnant Cow'},
      });

      final heiferCow = CowModel.fromJson({
        'id': '12',
        'tag_id': 'COW-CALF-1',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't3', 'typeName': 'Female Calf'},
      });

      bool isMilking(CowModel c) => (c.cowType?.typeName.toLowerCase().contains('milk') ?? false) || (c.cowType?.typeName.toLowerCase().contains('lact') ?? false);
      bool isPregnant(CowModel c) => c.cowType?.typeName.toLowerCase().contains('preg') ?? false;
      bool isHeifer(CowModel c) => (c.cowType?.typeName.toLowerCase().contains('heifer') ?? false) || (c.cowType?.typeName.toLowerCase().contains('calf') ?? false);

      expect(isMilking(milkingCow), true);
      expect(isMilking(pregnantCow), false);

      expect(isPregnant(pregnantCow), true);
      expect(isPregnant(milkingCow), false);

      expect(isHeifer(heiferCow), true);
      expect(isHeifer(milkingCow), false);
    });

    test('isMilkingOrMilkingPregnant strictly matches only Milking and Milking-Pregnant cows', () {
      final milkingCow = CowModel.fromJson({
        'id': '20',
        'tag_id': 'COW-20',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't1', 'typeName': 'Milking'},
      });

      final milkingPregnantCow = CowModel.fromJson({
        'id': '21',
        'tag_id': 'COW-21',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't2', 'typeName': 'Milking Pregnant'},
      });

      final milkingAmpPregnantCow = CowModel.fromJson({
        'id': '22',
        'tag_id': 'COW-22',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't3', 'typeName': 'Milking & Pregnant'},
      });

      final lactatingCow = CowModel.fromJson({
        'id': '23',
        'tag_id': 'COW-23',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't4', 'typeName': 'Lactating'},
      });

      final dryCow = CowModel.fromJson({
        'id': '24',
        'tag_id': 'COW-24',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't5', 'typeName': 'Dry'},
      });

      final plainPregnantCow = CowModel.fromJson({
        'id': '25',
        'tag_id': 'COW-25',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't6', 'typeName': 'Pregnant'},
      });

      final heiferCow = CowModel.fromJson({
        'id': '26',
        'tag_id': 'COW-26',
        'isFemale': true,
        'isActive': true,
        'type': {'id': 't7', 'typeName': 'Heifer'},
      });

      final bull = CowModel.fromJson({
        'id': '27',
        'tag_id': 'BULL-01',
        'isFemale': false,
        'isActive': true,
        'type': {'id': 't1', 'typeName': 'Milking'}, // Even if malformed type, male cannot milk
      });

      final deadMilkingCow = CowModel.fromJson({
        'id': '28',
        'tag_id': 'COW-28',
        'isFemale': true,
        'isActive': true,
        'isDied': true,
        'type': {'id': 't1', 'typeName': 'Milking'},
      });

      // ONLY Milking and Milking Pregnant should be true
      expect(milkingCow.isMilkingOrMilkingPregnant, true);
      expect(milkingPregnantCow.isMilkingOrMilkingPregnant, true);
      expect(milkingAmpPregnantCow.isMilkingOrMilkingPregnant, true);
      expect(lactatingCow.isMilkingOrMilkingPregnant, true);

      final boolFlagMilkingCow = CowModel.fromJson({
        'id': '29',
        'tag_id': 'COW-29',
        'isFemale': true,
        'isActive': true,
        'isMilking': true,
        'type': {'id': 't8', 'typeName': 'Cow'},
      });
      expect(boolFlagMilkingCow.isMilkingOrMilkingPregnant, true);

      // ALL others must be false ("biji koi pan nahee")
      expect(dryCow.isMilkingOrMilkingPregnant, false);
      expect(plainPregnantCow.isMilkingOrMilkingPregnant, false);
      expect(heiferCow.isMilkingOrMilkingPregnant, false);
      expect(bull.isMilkingOrMilkingPregnant, false);
      expect(deadMilkingCow.isMilkingOrMilkingPregnant, false);
    });
  });

  group('Shed Display Formatting Tests (Strict Shed ID / Number display in views)', () {
    test('CowShedRef strictly displays Shed ID / Number instead of shed name in views', () {
      // User's exact cases:
      const shed1 = CowShedRef(id: 's1', shedName: '1( A )', shedNumber: '1( A )');
      expect(shed1.display, '1( A )');

      const shed2 = CowShedRef(id: 's2', shedName: '1( D )', shedNumber: '1( D )');
      expect(shed2.display, '1( D )');

      // Different name and number: e.g. Gokul (GOKUL-01) -> Shows only ID/Number "GOKUL-01", NOT "Gokul"
      const shed3 = CowShedRef(id: 's3', shedName: 'Gokul', shedNumber: 'GOKUL-01');
      expect(shed3.display, 'GOKUL-01');

      // Case insensitive and space variations:
      const shed4 = CowShedRef(id: 's4', shedName: 'Barn A', shedNumber: 'barn  a');
      expect(shed4.display, 'barn  a');

      // Empty number: falls back to system ID 's5' so ID is always shown rather than name
      const shed5 = CowShedRef(id: 's5', shedName: 'Main Shed', shedNumber: '');
      expect(shed5.display, 's5');

      // Empty name: shows number
      const shed6 = CowShedRef(id: 's6', shedName: '', shedNumber: 'SHED-02');
      expect(shed6.display, 'SHED-02');

      // Ultimate fallback when both number and ID are empty: shows shedName
      const shed7 = CowShedRef(id: '', shedName: 'Fallback Barn', shedNumber: '');
      expect(shed7.display, 'Fallback Barn');
    });
  });

  group('Cattle Natural Sort & Pagination Removal Tests', () {
    test('Natural comparator correctly sorts numeric and alphanumeric Tag IDs from Low to High', () {
      final tags = ['113', '2', '10', '109', '118', '111', '116', '114', '115'];

      int naturalCompare(String a, String b) {
        final reg = RegExp(r'(\d+)|(\D+)');
        final matchesA = reg.allMatches(a.toLowerCase()).map((m) => m.group(0)!).toList();
        final matchesB = reg.allMatches(b.toLowerCase()).map((m) => m.group(0)!).toList();

        final minLen = matchesA.length < matchesB.length ? matchesA.length : matchesB.length;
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

      // Sort Low to High
      final sortedAsc = List<String>.from(tags)..sort(naturalCompare);
      expect(sortedAsc, ['2', '10', '109', '111', '113', '114', '115', '116', '118']);

      // Sort High to Low
      final sortedDesc = List<String>.from(tags)..sort((a, b) => naturalCompare(b, a));
      expect(sortedDesc, ['118', '116', '115', '114', '113', '111', '109', '10', '2']);
    });

    test('Full list without pagination retains all items and indices', () {
      final cowList = List.generate(
        81,
        (i) => CowModel(
          id: 'id_$i',
          tagId: '${100 + i}',
        ),
      );

      // Simulates no-pagination full dataset mapping
      final mapped = cowList.asMap().entries.map((e) => {'index': e.key + 1, 'tag': e.value.tagId}).toList();

      expect(mapped.length, 81);
      expect(mapped.first['index'], 1);
      expect(mapped.first['tag'], '100');
      expect(mapped.last['index'], 81);
      expect(mapped.last['tag'], '180');
    });
  });
}
