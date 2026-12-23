/// Minimal RFC 4180 CSV reader and writer.
abstract final class Csv {
  static List<List<String>> parse(String input) {
    var s = input;
    if (s.startsWith('\uFEFF')) s = s.substring(1);
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    var fieldStarted = false;
    void endField() {
      row.add(field.toString());
      field.clear();
      fieldStarted = false;
    }

    void endRow() {
      endField();
      if (!(row.length == 1 && row.first.isEmpty)) rows.add(row);
      row = <String>[];
    }

    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < s.length && s[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
        continue;
      }
      switch (ch) {
        case '"' when !fieldStarted:
          inQuotes = true;
          fieldStarted = true;
        case ',':
          endField();
        case '\r':
          if (i + 1 < s.length && s[i + 1] == '\n') i++;
          endRow();
        case '\n':
          endRow();
        default:
          field.write(ch);
          fieldStarted = true;
      }
    }
    if (inQuotes) throw const FormatException('Unterminated quoted field');
    if (fieldStarted || field.isNotEmpty || row.isNotEmpty) endRow();
    return rows;
  }

  /// Cells starting with = + - @ are prefixed with an apostrophe so a
  /// spreadsheet never runs them as formulas.
  static String write(List<List<String>> rows) {
    String cell(String v) {
      var x = v;
      if (x.isNotEmpty && '=+-@'.contains(x[0])) x = "'$x";
      if (x.contains(RegExp(r'[",\n\r]'))) x = '"${x.replaceAll('"', '""')}"';
      return x;
    }

    return '${rows.map((r) => r.map(cell).join(',')).join('\r\n')}\r\n';
  }
}
