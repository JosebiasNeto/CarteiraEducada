import '../models/models.dart';

/// Nome do relatório criado a partir de um arquivo: o nome dele sem extensão.
String reportNameFromFile(String fileName) {
  final name = fileName
      .replaceFirst(RegExp(r'(\.(json|txt))+$', caseSensitive: false), '')
      .trim();
  return name.isEmpty ? 'Relatório importado' : name;
}

/// Se o nome já existe, acrescenta um número: "Casa", "Casa (2)", "Casa (3)".
String uniqueReportName(String name, Iterable<String> existing) {
  final taken = {for (final e in existing) e.toLowerCase()};
  var unique = name;
  for (var n = 2; taken.contains(unique.toLowerCase()); n++) {
    unique = '$name ($n)';
  }
  return unique;
}

/// Nome sugerido para o arquivo exportado, sem caracteres que os sistemas de
/// arquivos recusam.
String reportFileName(String reportName) {
  final safe = reportName
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '-')
      .trim();
  return '${safe.isEmpty ? defaultReportName : safe}.json';
}
