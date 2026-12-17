import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ayushka/modules/milk/models/milk_matrix_model.dart';
import 'package:ayushka/modules/milk/utils/milk_matrix_excel_exporter.dart';

class _ParsedSheet {
  final String xml;
  final Map<String, String> cells;
  final Map<String, String> rawNumericCells;

  _ParsedSheet({
    required this.xml,
    required this.cells,
    required this.rawNumericCells,
  });

  String cellText(String ref) => cells[ref] ?? '';

  double? cellNumber(String ref) => double.tryParse(rawNumericCells[ref] ?? '');
}

_ParsedSheet _parseSheet1(List<int> xlsxBytes) {
  final archive = ZipDecoder().decodeBytes(xlsxBytes);

  final List<String> sharedStrings = <String>[];
  final ssFile = archive.files.firstWhere(
    (f) => f.name == 'xl/sharedStrings.xml',
    orElse: () => ArchiveFile.bytes('empty', const <int>[]),
  );
  if (ssFile.size > 0) {
    final ssXml = utf8.decode(ssFile.content as List<int>);
    final siMatches = RegExp(
      r'<si>(.*?)</si>',
      dotAll: true,
    ).allMatches(ssXml);
    for (final si in siMatches) {
      final tMatches = RegExp(
        r'<t[^>]*>(.*?)</t>',
        dotAll: true,
      ).allMatches(si.group(1) ?? '');
      final buffer = StringBuffer();
      for (final t in tMatches) {
        buffer.write(
          (t.group(1) ?? '')
              .replaceAll('&amp;', '&')
              .replaceAll('&lt;', '<')
              .replaceAll('&gt;', '>')
              .replaceAll('&quot;', '"')
              .replaceAll('&apos;', "'"),
        );
      }
      sharedStrings.add(buffer.toString());
    }
  }

  final sheetFile = archive.files.firstWhere(
    (f) => f.name == 'xl/worksheets/sheet1.xml',
  );
  final sheetXml = utf8.decode(sheetFile.content as List<int>);

  final Map<String, String> cells = <String, String>{};
  final Map<String, String> rawNumbers = <String, String>{};

  final cellMatches = RegExp(
    r'<c\b([^>]*)>(?:<v>([^<]*)</v>|<is><t>([^<]*)</t></is>)?</c>',
    dotAll: true,
  ).allMatches(sheetXml);

  for (final m in cellMatches) {
    final attrs = m.group(1) ?? '';
    final refMatch = RegExp(r'\br="([A-Z]+\d+)"').firstMatch(attrs);
    if (refMatch == null) continue;
    final ref = refMatch.group(1)!;
    final typeMatch = RegExp(r'\bt="([^"]+)"').firstMatch(attrs);
    final type = typeMatch?.group(1);
    final rawVal = m.group(2) ?? m.group(3) ?? '';

    if (type == 's') {
      final idx = int.tryParse(rawVal);
      if (idx != null && idx >= 0 && idx < sharedStrings.length) {
        cells[ref] = sharedStrings[idx];
      }
    } else if (type == 'inlineStr' || type == 'str') {
      cells[ref] = rawVal;
    } else {
      cells[ref] = rawVal;
      if (rawVal.isNotEmpty) {
        rawNumbers[ref] = rawVal;
      }
    }
  }

  return _ParsedSheet(
    xml: sheetXml,
    cells: cells,
    rawNumericCells: rawNumbers,
  );
}

List<MilkMatrixRow> _generateSampleRows(int count, {String date = '2026-12-15'}) {
  // Deliberately unsorted order (lowest/middle/highest interleaved)
  return List<MilkMatrixRow>.generate(count, (index) {
    final int tagNum = index + 1;
    // Varying yields so highest/lowest are non-trivial and deterministic
    final double morning = ((index * 7 + 3) % 50) / 10.0 + 0.5;
    final double evening = ((index * 5 + 2) % 45) / 10.0 + 0.3;
    final double total = morning + evening;
    return MilkMatrixRow(
      cowId: 'cow_$tagNum',
      cattleId: tagNum.toString().padLeft(3, '0'),
      tagId: tagNum.toString(),
      calfName: 'Cow_$tagNum',
      totalMilk: total,
      entries: <String, MilkMatrixShiftEntry>{
        date: MilkMatrixShiftEntry(
          morning: morning,
          evening: evening,
          total: total,
        ),
      },
    );
  });
}

void main() {
  group('MilkMatrixExcelExporter - Side-by-Side A4 Report Tests', () {
    test('Sorts descending by Morning + Evening without mutating input list', () {
      final rows = <MilkMatrixRow>[
        const MilkMatrixRow(
          cattleId: '001',
          tagId: '10',
          totalMilk: 5.0,
          entries: {
            '2026-12-15': MilkMatrixShiftEntry(morning: 2.0, evening: 3.0, total: 5.0),
          },
        ),
        const MilkMatrixRow(
          cattleId: '002',
          tagId: '36',
          totalMilk: 13.24,
          entries: {
            '2026-12-15': MilkMatrixShiftEntry(morning: 6.04, evening: 7.2, total: 13.24),
          },
        ),
        const MilkMatrixRow(
          cattleId: '003',
          tagId: '80',
          totalMilk: 0.07,
          entries: {
            '2026-12-15': MilkMatrixShiftEntry(morning: 0.02, evening: 0.05, total: 0.07),
          },
        ),
      ];

      final originalOrder = rows.map((r) => r.tagId).toList();

      final bytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      // Original input list must remain untouched
      expect(rows.map((r) => r.tagId).toList(), originalOrder);

      final parsed = _parseSheet1(bytes);
      expect(parsed.cellText('A1'), 'Gaushala 1');
      expect(parsed.cellText('A2'), 'Sr No');
      expect(parsed.cellText('B2'), 'Tag\nNumber');
      expect(parsed.cellText('C2'), '15-12-26\nMorning');
      expect(parsed.cellText('D2'), '15-12-26\nEvening');
      expect(parsed.cellText('F2'), 'Sr No');
      expect(parsed.cellText('G2'), 'Tag\nNumber');
      expect(parsed.cellText('H2'), '15-12-26\nMorning');
      expect(parsed.cellText('I2'), '15-12-26\nEvening');

      // Highest producer first (Tag 36: 13.24), lowest producer last (Tag 80: 0.07)
      expect(parsed.cellNumber('A3'), 1);
      expect(parsed.cellText('B3'), '36');
      expect(parsed.cellNumber('C3'), closeTo(6.04, 0.001));
      expect(parsed.cellNumber('D3'), closeTo(7.2, 0.001));

      expect(parsed.cellNumber('A4'), 2);
      expect(parsed.cellText('B4'), '10');

      expect(parsed.cellNumber('A5'), 3);
      expect(parsed.cellText('B5'), '80');
      expect(parsed.cellNumber('C5'), closeTo(0.02, 0.001));
      expect(parsed.cellNumber('D5'), closeTo(0.05, 0.001));

      // Row 6 is blank spacer; Row 7 is Total under Right Table (F7..I7)
      expect(parsed.cellText('F7'), 'Total');
      expect(parsed.cellNumber('H7'), closeTo(8.06, 0.001));
      expect(parsed.cellNumber('I7'), closeTo(10.25, 0.001));
    });

    test('Handles fewer than 35 records (12 records) on a single A4 page', () {
      final rows = _generateSampleRows(12);
      final bytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      final parsed = _parseSheet1(bytes);

      // Left table rows 3..14 populated with Sr No 1..12
      expect(parsed.cellNumber('A3'), 1);
      expect(parsed.cellNumber('A14'), 12);
      // Right table data cells remain empty
      expect(parsed.cellText('F3'), '');
      expect(parsed.cellText('F14'), '');
      // No rowBreaks needed for <= 70 records
      expect(parsed.xml.contains('<rowBreaks'), false);
      // Total at row 16 (14 + 1 spacer + 1)
      expect(parsed.cellText('F16'), 'Total');
    });

    test('Handles exactly 35 records in left table on a single page', () {
      final rows = _generateSampleRows(35);
      final bytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      final parsed = _parseSheet1(bytes);
      expect(parsed.cellNumber('A3'), 1);
      expect(parsed.cellNumber('A37'), 35);
      expect(parsed.cellText('F3'), '');
      expect(parsed.xml.contains('<rowBreaks'), false);
      expect(parsed.cellText('F39'), 'Total');
    });

    test('Handles 60 records (35 left + 25 right) and 70 records (35 left + 35 right)', () {
      // 60 records (matches reference sheet count)
      final rows60 = _generateSampleRows(60);
      final bytes60 = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows60,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      final parsed60 = _parseSheet1(bytes60);
      expect(parsed60.cellNumber('A3'), 1);
      expect(parsed60.cellNumber('A37'), 35);
      expect(parsed60.cellNumber('F3'), 36);
      expect(parsed60.cellNumber('F27'), 60);
      // Rows 28..37 on right side are blank aligned cells
      expect(parsed60.cellText('F28'), '');
      expect(parsed60.cellText('F37'), '');
      expect(parsed60.cellText('F39'), 'Total');
      expect(parsed60.xml.contains('<rowBreaks'), false);

      // 70 records
      final rows70 = _generateSampleRows(70);
      final bytes70 = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows70,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      final parsed70 = _parseSheet1(bytes70);
      expect(parsed70.cellNumber('A3'), 1);
      expect(parsed70.cellNumber('A37'), 35);
      expect(parsed70.cellNumber('F3'), 36);
      expect(parsed70.cellNumber('F37'), 70);
      expect(parsed70.cellText('F39'), 'Total');
      expect(parsed70.xml.contains('<rowBreaks'), false);
    });

    test('Handles > 70 records (85 and 152 records) with repeated headers and page breaks', () {
      final rows85 = _generateSampleRows(85);
      final bytes85 = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows85,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      final parsed85 = _parseSheet1(bytes85);
      // Page 1: Title at row 1, headers at row 2, data rows 3..37 (Sr No 1..35 & 36..70)
      expect(parsed85.cellNumber('A3'), 1);
      expect(parsed85.cellNumber('A37'), 35);
      expect(parsed85.cellNumber('F3'), 36);
      expect(parsed85.cellNumber('F37'), 70);

      // Manual page break right after row 37
      expect(parsed85.xml.contains('<rowBreaks count="1" manualBreakCount="1"><brk id="37" max="16383" man="1"/></rowBreaks>'), true);

      // Page 2 repeats title at row 38, headers at row 39, data rows 40..54 (Sr No 71..85)
      expect(parsed85.cellText('A38'), 'Gaushala 1');
      expect(parsed85.cellText('A39'), 'Sr No');
      expect(parsed85.cellText('F39'), 'Sr No');
      expect(parsed85.cellNumber('A40'), 71);
      expect(parsed85.cellNumber('A54'), 85);
      expect(parsed85.cellText('F40'), '');

      // Verify accurate total across all 85 cows
      double expectedMorning = 0;
      double expectedEvening = 0;
      for (final r in rows85) {
        final e = r.getEntryForDate('2026-12-15');
        expectedMorning += e.morning;
        expectedEvening += e.evening;
      }
      expect(parsed85.cellText('F56'), 'Total');
      expect(parsed85.cellNumber('H56'), closeTo(expectedMorning, 0.01));
      expect(parsed85.cellNumber('I56'), closeTo(expectedEvening, 0.01));

      // 152 records -> 3 pages (2 page breaks: after row 37 and row 74)
      final rows152 = _generateSampleRows(152);
      final bytes152 = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows152,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );
      final parsed152 = _parseSheet1(bytes152);
      expect(
        parsed152.xml.contains(
          '<rowBreaks count="2" manualBreakCount="2"><brk id="37" max="16383" man="1"/><brk id="74" max="16383" man="1"/></rowBreaks>',
        ),
        true,
      );
      // Page 3 starts at row 75 (title), row 76 (headers), rows 77..88 (Sr No 141..152)
      expect(parsed152.cellText('A75'), 'Gaushala 1');
      expect(parsed152.cellNumber('A77'), 141);
      expect(parsed152.cellNumber('A88'), 152);
      expect(parsed152.cellText('F90'), 'Total');
    });

    test('Respects date range, shift filter (morning/evening/all), and search filter', () {
      final rows = <MilkMatrixRow>[
        const MilkMatrixRow(
          cattleId: '001',
          tagId: '101',
          calfName: 'Gauri',
          entries: {
            '2026-12-14': MilkMatrixShiftEntry(morning: 3.0, evening: 2.0, total: 5.0),
            '2026-12-15': MilkMatrixShiftEntry(morning: 4.0, evening: 1.0, total: 5.0),
          },
        ),
        const MilkMatrixRow(
          cattleId: '002',
          tagId: '102',
          calfName: 'Nandini',
          entries: {
            '2026-12-14': MilkMatrixShiftEntry(morning: 1.0, evening: 6.0, total: 7.0),
            '2026-12-15': MilkMatrixShiftEntry(morning: 2.0, evening: 5.0, total: 7.0),
          },
        ),
      ];

      // 1. Multi-day range, All shifts: Cow 102 (3+11=14) > Cow 101 (7+3=10)
      final allBytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-14', '2026-12-15'],
        startDate: '2026-12-14',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );
      final allParsed = _parseSheet1(allBytes);
      expect(allParsed.cellText('C2'), '14-12-26 to\n15-12-26\nMorning');
      expect(allParsed.cellText('D2'), '14-12-26 to\n15-12-26\nEvening');
      expect(allParsed.cellText('B3'), '102');
      expect(allParsed.cellNumber('C3'), 3.0);
      expect(allParsed.cellNumber('D3'), 11.0);
      expect(allParsed.cellText('B4'), '101');
      expect(allParsed.cellNumber('C4'), 7.0);
      expect(allParsed.cellNumber('D4'), 3.0);
      expect(allParsed.cellNumber('H6'), 10.0);
      expect(allParsed.cellNumber('I6'), 14.0);

      // 2. Morning shift filter only: Cow 101 (7.0) > Cow 102 (3.0), evening = 0
      final morningBytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-14', '2026-12-15'],
        startDate: '2026-12-14',
        endDate: '2026-12-15',
        shiftFilter: 'morning',
      );
      final morningParsed = _parseSheet1(morningBytes);
      expect(morningParsed.cellText('B3'), '101');
      expect(morningParsed.cellNumber('C3'), 7.0);
      expect(morningParsed.cellNumber('D3'), 0.0);
      expect(morningParsed.cellNumber('H6'), 10.0);
      expect(morningParsed.cellNumber('I6'), 0.0);

      // 3. Evening shift filter only: Cow 102 (11.0) > Cow 101 (3.0), morning = 0
      final eveningBytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-14', '2026-12-15'],
        startDate: '2026-12-14',
        endDate: '2026-12-15',
        shiftFilter: 'evening',
      );
      final eveningParsed = _parseSheet1(eveningBytes);
      expect(eveningParsed.cellText('B3'), '102');
      expect(eveningParsed.cellNumber('C3'), 0.0);
      expect(eveningParsed.cellNumber('D3'), 11.0);
      expect(eveningParsed.cellNumber('H6'), 0.0);
      expect(eveningParsed.cellNumber('I6'), 14.0);

      // 4. Search filter ("Gauri"): only Cow 101
      final searchBytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        searchQuery: 'gauri',
      );
      final searchParsed = _parseSheet1(searchBytes);
      expect(searchParsed.cellText('B3'), '101');
      expect(searchParsed.cellText('B4'), '');
      expect(searchParsed.cellNumber('H5'), 4.0);
      expect(searchParsed.cellNumber('I5'), 1.0);
    });

    test('Configures A4 Portrait print setup, horizontal centering, and readable fonts', () {
      final rows = _generateSampleRows(10);
      final bytes = MilkMatrixExcelExporter.generateExcelBytes(
        rows: rows,
        dates: const ['2026-12-15'],
        startDate: '2026-12-15',
        endDate: '2026-12-15',
        gaushalaName: 'Gaushala 1',
      );

      final archive = ZipDecoder().decodeBytes(bytes);
      final sheetXml = utf8.decode(
        archive.files.firstWhere((f) => f.name == 'xl/worksheets/sheet1.xml').content as List<int>,
      );
      final stylesXml = utf8.decode(
        archive.files.firstWhere((f) => f.name == 'xl/styles.xml').content as List<int>,
      );

      expect(sheetXml.contains('<pageSetUpPr fitToPage="1"/>'), true);
      expect(sheetXml.contains('horizontalCentered="1"'), true);
      expect(
        sheetXml.contains('<pageSetup paperSize="9" orientation="portrait" fitToWidth="1" fitToHeight="0"/>'),
        true,
      );

      // Verify larger readable font sizes (14pt title, 11pt headers/data)
      expect(RegExp(r'val="14(?:\.0)?"').hasMatch(stylesXml), true);
      expect(RegExp(r'val="11(?:\.0)?"').hasMatch(stylesXml), true);
    });
  });
}
