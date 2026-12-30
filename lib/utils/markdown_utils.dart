/// Make user text safe inside a Markdown table cell: a pipe would start a new
/// column and a line break would end the row.
String markdownCell(String? text) {
  final cell = (text ?? '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(r'\', r'\\')
      .replaceAll('|', r'\|');
  return cell.isEmpty ? '-' : cell;
}
