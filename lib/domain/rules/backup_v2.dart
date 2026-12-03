/// Converte o arquivo v2 (app 0.5.0 a 0.6.1) para a estrutura v3, antes da
/// validação. Só leitura: as exportações novas usam o formato v3.
library;

const _removedSections = [
  'configuracoes',
  'investimento',
  'meses',
  'lancamentos',
  'rendimentos',
];

/// Tem alguma seção que só existia no formato v2.
bool isBackupV2(Map<String, Object?> decoded) =>
    _removedSections.any(decoded.containsKey);

/// O que não dá para converter entra em `errors`. Valores inválidos passam
/// adiante e são recusados pela validação do v3.
Map<String, Object?> upgradeBackupV2(
  Map<String, Object?> old,
  List<String> errors,
) {
  final closedMonths = {
    for (final m in _rows(old, 'meses', errors))
      if (m['fechadoEm'] != null) _monthOf(m),
  };
  final incomes = <Map<String, Object?>>[];
  final expenses = <Map<String, Object?>>[];
  final invoices = <Map<String, Object?>>[];

  for (final row in _rows(old, 'lancamentos', errors)) {
    final situation = row['situacao'] ?? 'previsto';
    final entry = {...row}
      ..remove('id')
      ..remove('tipo')
      ..['situacao'] = switch (situation) {
        // O previsto de um mês fechado já tinha entrado no investimento.
        'previsto' when closedMonths.contains(_monthOf(row)) => 'executado',
        'confirmado' => 'executado',
        'naoOcorreu' => 'removido',
        _ => situation,
      };
    switch (row['tipo']) {
      case 'receita':
        incomes.add(entry..remove('metaCentavos')..remove('pagoNoCartaoId'));
      case 'despesa':
        expenses.add(entry..remove('metaCentavos'));
      case 'fatura' when row['origem'] == 'cartao':
        invoices.add({
          for (final key in const [
            'mes',
            'mesOrigem',
            'nome',
            'valorPrevistoCentavos',
            'situacao',
            'dia',
            'observacao',
          ])
            key: entry[key],
          'cartaoId': row['origemId'],
          'metaCentavos': row['metaCentavos'] ?? row['valorPrevistoCentavos'],
          'valorAtualCentavos': row['valorRealCentavos'],
        });
      case 'fatura':
        errors.add(
          'Lançamentos ("${row['nome']}"): tipo "fatura" só combina com origem '
          '"cartao". As faturas são criadas pelo app.',
        );
      default:
        errors.add(
          'Lançamentos ("${row['nome']}"): "tipo" deve ser um destes: receita, '
          'despesa, fatura.',
        );
    }
  }

  return {
    for (final MapEntry(:key, :value) in old.entries)
      if (!_removedSections.contains(key)) key: value,
    'investimentoInicial': {
      'valorCentavos': _values(old, 'investimento')['valorInicialCentavos'],
      'mes': _values(old, 'configuracoes')['primeiroMes'],
    },
    'metaInvestimento': const <String, Object?>{},
    'projecao': const <String, Object?>{},
    'receitasDosMeses': incomes,
    'despesasDosMeses': expenses,
    'faturasDosMeses': invoices,
    'rendimentosEPrejuizos': [
      for (final row in _rows(old, 'rendimentos', errors))
        {...row}..remove('id'),
    ],
  };
}

/// O mês como `202612`, aceitando `"2026-12"` e `202612`.
String _monthOf(Map<String, Object?> row) =>
    '${row['mes']}'.replaceFirst('-', '');

Map<String, Object?> _values(Map<String, Object?> old, String key) {
  final section = old[key];
  if (section is! Map<String, Object?>) return const {};
  final values = section['valores'];
  return values is Map<String, Object?> ? values : section;
}

/// Os itens da seção, com ou sem o cabeçalho ("itens").
List<Map<String, Object?>> _rows(
  Map<String, Object?> old,
  String key,
  List<String> errors,
) {
  final section = old[key];
  final rows = section is Map<String, Object?> ? section['itens'] : section;
  if (rows == null) return const [];
  if (rows is List<Object?> && rows.every((r) => r is Map<String, Object?>)) {
    return rows.cast<Map<String, Object?>>();
  }
  errors.add('Seção "$key": "itens" inválido.');
  return const [];
}
