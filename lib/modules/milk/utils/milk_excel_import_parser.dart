import 'dart:convert';
import 'package:archive/archive.dart';

/// Lightweight, cross-platform Excel (.xlsx) and CSV (.csv) reader for milk production records.
class MilkExcelImportParser {
  MilkExcelImportParser._();

  /// Parses rows from either .xlsx, .xls, or .csv into normalized row maps.
  static List<Map<String, String>> parseRecords({
    required List<int> fileBytes,
    required String fileName,
  }) {
    final lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.csv')) {
      return _parseCsv(fileBytes);
    }
    return _parseXlsx(fileBytes);
  }

  /// Parses plain CSV bytes into row dictionaries
  static List<Map<String, String>> _parseCsv(List<int> fileBytes) {
    final text = utf8.decode(fileBytes, allowMalformed: true);
    final lines = const LineSplitter().convert(text);
    if (lines.isEmpty) return [];

    final List<String> headers = _splitCsvLine(lines.first).map((h) => _normalizeHeader(h)).toList();
    final List<Map<String, String>> rows = [];

    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      final values = _splitCsvLine(line);
      final Map<String, String> row = {'__row__': (i + 1).toString()};
      for (int h = 0; h < headers.length; h++) {
        if (h < values.length) {
          row[headers[h]] = values[h].trim();
        }
      }
      if (row.containsKey('tag_id') || row.containsKey('quantity')) {
        rows.add(row);
      }
    }
    return rows;
  }

  static List<String> _splitCsvLine(String line) {
    final List<String> result = [];
    final StringBuffer sb = StringBuffer();
    bool insideQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        insideQuotes = !insideQuotes;
      } else if (char == ',' && !insideQuotes) {
        result.add(sb.toString().trim());
        sb.clear();
      } else {
        sb.write(char);
      }
    }
    result.add(sb.toString().trim());
    return result;
  }

  /// Parses .xlsx spreadsheet openxml structure
  static List<Map<String, String>> _parseXlsx(List<int> fileBytes) {
    try {
      final archive = ZipDecoder().decodeBytes(fileBytes);

      // 1. Read shared strings if present
      final List<String> sharedStrings = [];
      final sharedStringsFile = archive.firstWhereOrNull((f) => f.name.contains('sharedStrings.xml'));
      if (sharedStringsFile != null) {
        final xml = utf8.decode(sharedStringsFile.content as List<int>, allowMalformed: true);
        final matches = RegExp(r'<si>(?:.*?<t[^>]*>(.*?)</t>.*?</si>|<t[^>]*>(.*?)</t>)', dotAll: true).allMatches(xml);
        for (final m in matches) {
          final text = m.group(1) ?? m.group(2) ?? '';
          sharedStrings.add(_decodeXml(text));
        }
      }

      // 2. Read sheet1 (ensure we don't pick .rels)
      final sheetFile = archive.firstWhereOrNull((f) =>
          f.name.endsWith('/sheet1.xml') || f.name == 'xl/worksheets/sheet1.xml');
      if (sheetFile == null) return [];

      final sheetXml = utf8.decode(sheetFile.content as List<int>, allowMalformed: true);

      // Extract all <row r="X">...</row>
      final rowMatches = RegExp(r'<row[^>]*\br="(\d+)"[^>]*>(.*?)</row>', dotAll: true).allMatches(sheetXml);

      final Map<String, String> colToHeader = {};
      final List<Map<String, String>> rows = [];

      for (final rowMatch in rowMatches) {
        final rowNum = rowMatch.group(1) ?? '1';
        final rowContent = rowMatch.group(2) ?? '';

        // Extract cells with any attribute ordering: <c r="A1" t="s" s="1"><v>0</v></c>
        final cellMatches = RegExp(r'<c\b([^>]*)>(?:<v>([^<]*)</v>|<is><t>([^<]*)</t></is>)?</c>', dotAll: true).allMatches(rowContent);

        final Map<String, String> cellValues = {};
        for (final cellMatch in cellMatches) {
          final attrs = cellMatch.group(1) ?? '';
          final rawVal = cellMatch.group(2) ?? cellMatch.group(3) ?? '';

          final colMatch = RegExp(r'\br="([A-Z]+)\d+"').firstMatch(attrs);
          if (colMatch == null) continue;
          final col = colMatch.group(1)!;

          final typeMatch = RegExp(r'\bt="([^"]+)"').firstMatch(attrs);
          final type = typeMatch?.group(1);

          String value = rawVal;
          if (type == 's') {
            final idx = int.tryParse(rawVal);
            if (idx != null && idx >= 0 && idx < sharedStrings.length) {
              value = sharedStrings[idx];
            }
          }
          cellValues[col] = _decodeXml(value).trim();
        }

        if (rowNum == '1') {
          // Header row
          cellValues.forEach((col, val) {
            colToHeader[col] = _normalizeHeader(val);
          });
        } else {
          // Data row
          final Map<String, String> row = {'__row__': rowNum};
          cellValues.forEach((col, val) {
            final header = colToHeader[col] ?? col;
            row[header] = val;
          });
          if (row.containsKey('tag_id') || row.containsKey('quantity')) {
            rows.add(row);
          }
        }
      }

      return rows;
    } catch (_) {
      return [];
    }
  }

  static String _normalizeHeader(String raw) {
    final clean = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    if (clean.contains('work')) return 'worker';
    if (clean.contains('tag')) return 'tag_id';
    if (clean.contains('qty') || clean.contains('quant') || clean.contains('liter') || clean.contains('yield')) return 'quantity';
    if (clean.contains('milk') && !clean.contains('work')) return 'quantity';
    if (clean.contains('shift')) return 'shift';
    if (clean.contains('date')) return 'date';
    if (clean.contains('name') || clean.contains('calf')) return 'name';
    if (clean.contains('remark')) return 'remarks';
    if (clean.contains('gaushala')) return 'gaushala';
    return clean;
  }

  static String _decodeXml(String val) {
    return val
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
  }
}

extension _IterableExt<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
