import 'package:carteira_educada/domain/rules/report_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nome do relatório vem do arquivo, sem extensão', () {
    expect(reportNameFromFile('Plano 2027.json'), 'Plano 2027');
    expect(reportNameFromFile('plano.v2.JSON.txt'), 'plano.v2');
    expect(reportNameFromFile('.json'), 'Relatório importado');
  });

  test('nome repetido ganha sufixo', () {
    expect(uniqueReportName('Casa', ['Outro']), 'Casa');
    expect(uniqueReportName('Casa', ['casa', 'Casa (2)']), 'Casa (3)');
  });

  test('nome do arquivo exportado não tem caracteres proibidos', () {
    expect(reportFileName('Casa 1/2: "novo"'), 'Casa 1-2- -novo-.json');
  });
}
