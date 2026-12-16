import 'dart:convert';
import 'dart:io';

import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/domain/rules/backup_import.dart';
import 'package:carteira_educada/domain/rules/backup_schema.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

const _empty = BackupData(
  appVersion: backupAppVersion,
  settings: {settingFirstMonth: '202612', settingInitialInvestment: '0'},
  recurringItems: [],
  annualItems: [],
  cards: [],
  months: [dec],
  entries: [],
  investmentMoves: [],
);

/// Novembro e dezembro, um cartão, um salário e um aluguel.
final _sample = BackupData(
  appVersion: backupAppVersion,
  exportedAt: DateTime(2026, 12, 15),
  settings: const {
    settingFirstMonth: '202611',
    settingInitialInvestment: '100000',
    settingMonthlyGoal: '50000',
    settingAnnualRate: '1200',
    'lastBackupAt': '2026-12-01T00:00:00.000',
  },
  cards: const [
    CreditCard(
      id: 1,
      nickname: 'Roxinho',
      lastDigits: '1234',
      goalCents: 100000,
    ),
  ],
  recurringItems: const [
    RecurringItem(
      id: 1,
      kind: FlowKind.income,
      name: 'Salário',
      amountCents: 500000,
    ),
    RecurringItem(
      id: 2,
      kind: FlowKind.expense,
      name: 'Aluguel',
      amountCents: 200000,
    ),
  ],
  annualItems: const [],
  months: const [nov, dec],
  entries: [..._monthEntries(nov, 1), ..._monthEntries(dec, 4)],
  investmentMoves: const [
    InvestmentMove(id: 1, monthKey: nov, amountCents: 7500),
    InvestmentMove(id: 2, monthKey: dec, amountCents: -900, note: 'FII'),
  ],
);

List<MonthEntry> _monthEntries(MonthKey month, int firstId) => [
  MonthEntry(
    id: firstId,
    monthKey: month,
    kind: EntryKind.income,
    source: EntrySource.recurring,
    sourceId: 1,
    name: 'Salário',
    baseCents: 500000,
    plannedCents: 500000,
  ),
  MonthEntry(
    id: firstId + 1,
    monthKey: month,
    kind: EntryKind.expense,
    source: EntrySource.recurring,
    sourceId: 2,
    name: 'Aluguel',
    baseCents: 200000,
    plannedCents: 200000,
  ),
  MonthEntry(
    id: firstId + 2,
    monthKey: month,
    kind: EntryKind.card,
    source: EntrySource.card,
    sourceId: 1,
    name: 'Roxinho •1234',
    baseCents: 100000,
    plannedCents: 100000,
    goalCents: 100000,
  ),
];

Map<String, dynamic> _exported(BackupData d) =>
    jsonDecode(encodeBackupJson(d)) as Map<String, dynamic>;

ReportImport _import(Object json) {
  final result = parseAndValidateBackup(
    json is String ? json : jsonEncode(json),
    today: dec,
  );
  if (result is BackupParseFailure) fail(result.message);
  final ok = result as BackupParseSuccess;
  return planReport(
    name: 'Teste',
    incoming: ok.data,
    today: dec,
    warnings: ok.warnings,
  );
}

String _error(Object json) {
  final result = parseAndValidateBackup(
    json is String ? json : jsonEncode(json),
    today: dec,
  );
  expect(result, isA<BackupParseFailure>());
  return (result as BackupParseFailure).message;
}

void main() {
  group('exportação', () {
    test('sem dados, traz todas as seções com a descrição dos campos', () {
      final json = _exported(_empty);
      expect(json['app'], backupAppId);
      expect(json['versaoFormato'], 3);
      final ai = json['instrucoesParaIA'] as Map<String, dynamic>;
      expect(
        ai.keys,
        containsAll([
          'arquiteturaDoCarteiraEducada',
          'comoMontarComFaturaDeCartao',
          'comoMontarComExtratoBancario',
          'comoMontarEmConversaDoZero',
          'comoDevolverUmArquivo',
        ]),
      );
      expect(
        jsonEncode(ai['comoMontarComFaturaDeCartao']),
        contains('assinaturas recorrentes'),
      );
      for (final s in backupSections) {
        final section = json[s.key] as Map<String, dynamic>;
        expect(section['descricao'], isNotEmpty, reason: s.key);
        expect(section['comoCadastrar'], isNotEmpty, reason: s.key);
        expect(
          (section['campos'] as Map).keys,
          s.fields.map((f) => f.key),
          reason: s.key,
        );
        expect(section, contains(s.rowsKey), reason: s.key);
      }
      final cards = json['cartoes'] as Map<String, dynamic>;
      expect(cards['itens'], isEmpty);
      expect(
        cards['campos'],
        allOf(
          contains('apelido'),
          contains('ultimosDigitos'),
          contains('metaCentavos'),
        ),
      );
      // O dia do pagamento saiu do formato na 0.7.4.
      expect(cards['campos'], isNot(contains('diaPagamento')));
      expect(jsonEncode(json), isNot(contains('"dia"')));
    });

    test('todo registro exportado só usa campos descritos no catálogo', () {
      final rows = backupRows(_sample);
      for (final s in backupSections) {
        for (final row in rows[s.key]!) {
          expect(row.keys.toSet(), s.fields.map((f) => f.key).toSet());
        }
      }
    });

    test('os exemplos do arquivo são importáveis', () {
      final json = _exported(_empty);
      for (final s in backupSections.where((s) => s.example != null)) {
        (json[s.key] as Map)['itens'] = [s.example];
      }
      final plan = _import(json);
      expect(plan.data.cards.single.goalCents, 150000);
      expect(plan.data.recurringItems, hasLength(2));
      expect(plan.data.investmentMoves.single.amountCents, 7500);
      expect(
        plan.data.entries.map((e) => e.name),
        containsAll(['Freela', 'Presente de Natal']),
      );
      expect(plan.warnings, isEmpty);
    });
  });

  group('importação v3', () {
    test('o arquivo exportado vira um relatório idêntico', () {
      final plan = _import(encodeBackupJson(_sample));
      expect(backupRows(plan.data), backupRows(_sample));
      expect(plan.warnings, isEmpty);
    });

    test('cartão em despesas fixas vai para os cartões, com aviso', () {
      final json = _exported(_sample);
      final fixed = (json['despesasFixas'] as Map)['itens'] as List;
      fixed.add({'id': 9, 'nome': 'Cartão Azul', 'valorCentavos': 80000, 'dia': 8});
      ((json['despesasDosMeses'] as Map)['itens'] as List).add({
        'mes': '2026-11',
        'origem': 'itemFixo',
        'origemId': 9,
        'nome': 'Cartão Azul',
        'valorPrevistoCentavos': 80000,
        'valorRealCentavos': 70000,
        'situacao': 'executado',
      });
      final plan = _import(json);
      expect(plan.warnings.single, contains('"Cartão Azul"'));
      expect(plan.data.cards.map((c) => c.nickname), ['Roxinho', 'Cartão Azul']);
      expect(plan.data.recurringItems.map((r) => r.name), ['Salário', 'Aluguel']);
      final invoices = plan.data.entries.where((e) => e.name == 'Cartão Azul');
      expect(invoices.map((e) => (e.monthKey, e.kind, e.valueCents)), [
        (nov, EntryKind.card, 70000),
        (dec, EntryKind.card, 80000),
      ]);
      final rows = backupRows(plan.data);
      expect(rows['despesasDosMeses']!.map((r) => r['nome']).toSet(), {'Aluguel'});
      expect(rows['faturasDosMeses'], hasLength(4));
    });

    test('arquivo antigo com o dia do pagamento ainda é lido, sem aviso', () {
      final json = _exported(_sample);
      final rent = (json['despesasFixas'] as Map)['itens'][0] as Map;
      rent['dia'] = 10;
      ((json['cartoes'] as Map)['itens'][0] as Map)['diaPagamento'] = 15;
      for (final m in (json['rendimentosEPrejuizos'] as Map)['itens'] as List) {
        (m as Map)['dia'] = 20;
      }
      final plan = _import(json);
      expect(plan.warnings, isEmpty);
      expect(backupRows(plan.data), backupRows(_sample));
    });

    test('leva o nome do relatório no arquivo e preserva na leitura', () {
      final exportedText = encodeBackupJson(_import(encodeBackupJson(_sample)).data);
      final json = jsonDecode(exportedText) as Map<String, dynamic>;
      expect(json['nomeRelatorio'], 'Teste');
      final parsed = parseAndValidateBackup(exportedText, today: dec);
      expect((parsed as BackupParseSuccess).data.reportName, 'Teste');
      expect(_import(json).warnings, isEmpty);
    });

    test('extrai o JSON principal mesmo com texto e exemplo antes', () {
      final raw = encodeBackupJson(_sample);
      final response = '''
Claro! Aqui está um mini exemplo do que ajustei:
```json
{"exemplo": 123}
```

Agora sim, o relatório completo:
```json
$raw
```
''';
      final parsed = parseAndValidateBackup(response, today: dec);
      expect(parsed, isA<BackupParseSuccess>());
      final ok = parsed as BackupParseSuccess;
      expect(ok.data.cards.single.nickname, 'Roxinho');
    });

    test('cartão novo com fatura em faturasDosMeses entra sem avisos nem duplicação', () {
      final json = _exported(_empty);
      (json['cartoes']['itens'] as List).add({
        'id': 1,
        'apelido': 'Nubank',
        'ultimosDigitos': '1234',
        'metaCentavos': 250000,
        'validoDesde': '2026-12',
      });
      (json['faturasDosMeses']['itens'] as List).add({
        'mes': '2026-12',
        'cartaoId': 1,
        'nome': 'Nubank •1234',
        'valorAtualCentavos': 234050,
        'situacao': 'previsto',
        'observacao': 'Assinaturas + parcelas',
      });
      final plan = _import(json);
      expect(plan.warnings, isEmpty);
      expect(plan.data.cards.single.nickname, 'Nubank');
      final invoices = plan.data.entries.where((e) => e.kind == EntryKind.card);
      expect(invoices, hasLength(1));
      expect(invoices.single.goalCents, 250000);
      expect(invoices.single.actualCents, 234050);
    });

    test('item ajustado só no mês sobrevive à importação', () {
      final json = _exported(_sample);
      final rent = json['despesasDosMeses']['itens'][1] as Map;
      rent['valorRealCentavos'] = 190000;
      final entry = _import(json).data.entries.singleWhere(
        (e) => e.actualCents == 190000,
      );
      expect(entry.monthKey, dec);
    });

    test('cartão novo da IA entra no mês atual, sem tocar nos anteriores', () {
      final json = _exported(_sample);
      (json['cartoes']['itens'] as List).add({
        'apelido': 'Azul',
        'metaCentavos': 50000,
      });
      final plan = _import(json);
      final card = plan.data.cards.last;
      expect(card.validFrom, dec);
      final invoices = plan.data.entries.where((e) => e.name == 'Azul');
      expect(invoices.single.monthKey, dec);
      expect(invoices.single.plannedCents, 50000);
    });

    test('mudar o item fixo muda o previsto do mês atual em diante', () {
      final json = _exported(_sample);
      json['despesasFixas']['itens'][0]['valorCentavos'] = 220000;
      final rent = _import(json).data.entries.where((e) => e.name == 'Aluguel');
      expect(rent.map((e) => e.plannedCents), [200000, 220000]);
    });

    test('o que foi executado ou ajustado não segue o item fixo', () {
      final json = _exported(_sample);
      json['despesasFixas']['itens'][0]['valorCentavos'] = 220000;
      json['despesasDosMeses']['itens'][1]['situacao'] = 'executado';
      final rent = _import(json).data.entries.where((e) => e.name == 'Aluguel');
      expect(rent.map((e) => e.plannedCents), [200000, 200000]);
      expect(rent.last.isDone, isTrue);
    });

    test('item fixo retirado sai do previsto; o passado vira avulso', () {
      final json = _exported(_sample);
      json['despesasFixas']['itens'] = <Object>[];
      final rent = _import(json).data.entries.where((e) => e.name == 'Aluguel');
      expect(rent.single.monthKey, nov);
      expect(rent.single.source, EntrySource.oneOff);
    });

    test('lançamento em mês futuro cria o mês com os itens fixos', () {
      final json = _exported(_sample);
      (json['despesasDosMeses']['itens'] as List).add({
        'mes': '2027-01',
        'nome': 'Viagem',
        'valorPrevistoCentavos': 300000,
      });
      final plan = _import(json);
      final january = plan.data.entries.where((e) => e.monthKey == jan);
      expect(january, hasLength(4));
    });

    test('tolera seções ausentes, campos extras e texto em volta do JSON', () {
      final plan = _import(
        'Aqui está o arquivo:\n```json\n'
        '{"investimentoInicial": {"valores": {"valorCentavos": 100000, '
        '"mes": "2026-11"}}, "dicas": ["x"], "projecao": {"cor": 1}}'
        '\n```',
      );
      // Seção ausente fica vazia: nada vem de outro relatório.
      expect(plan.data.cards, isEmpty);
      expect(plan.data.entries, isEmpty);
      expect(plan.data.settings[settingInitialInvestment], '100000');
      expect(plan.warnings, contains(contains('"dicas"')));
      expect(plan.warnings, contains(contains('"cor"')));
      expect(plan.warnings, contains(contains('"Cartões (mês base)" não veio')));
    });

    test('despesa num cartão que não existe vai para o caixa, com aviso', () {
      final json = _exported(_sample);
      json['despesasFixas']['itens'][0]['pagoNoCartaoId'] = 99;
      final plan = _import(json);
      expect(plan.data.recurringItems.last.paidWithCardId, isNull);
      expect(plan.warnings.single, contains('Aluguel'));
    });

    test('histórico de valores vai e volta', () {
      final json = _exported(_sample);
      final rent = json['despesasFixas']['itens'][0] as Map<String, dynamic>;
      rent['versoesAnteriores'] = [
        {'nome': 'Aluguel', 'valorCentavos': 200000, 'validoAte': '2026-12'},
      ];
      rent['validoDesde'] = '2027-01';
      rent['valorCentavos'] = 230000;
      final item = _import(json).data.recurringItems.last;
      expect(item.at(dec)!.amountCents, 200000);
      expect(item.at(jan)!.amountCents, 230000);
    });
  });

  group('erros da IA', () {
    Map<String, Object?> card(Map<String, Object?> changes) => {
      'cartoes': [
        {
          'apelido': 'Azul',
          'metaCentavos': 50000,
          ...changes,
        },
      ],
    };

    test('valores e tipos inválidos são recusados com o nome do campo', () {
      for (final (changes, field) in [
        ({'metaCentavos': 1500.5}, 'metaCentavos'),
        ({'metaCentavos': 1500.0}, 'metaCentavos'),
        ({'metaCentavos': 'R\$ 500,00'}, 'metaCentavos'),
        ({'metaCentavos': -1}, 'metaCentavos'),
        ({'metaCentavos': null}, 'metaCentavos'),
        ({'apelido': ' '}, 'apelido'),
        ({'ultimosDigitos': '1234567812345678'}, 'ultimosDigitos'),
        ({'validoDesde': '2026-13'}, 'validoDesde'),
      ]) {
        final message = _error(card(changes));
        expect(message, contains('"$field"'), reason: '$changes');
        expect(message, contains('Cartões (mês base), item 1'));
      }
    });

    test('lista todos os erros de uma vez', () {
      final message = _error(card({'metaCentavos': 1.5, 'apelido': ' '}));
      expect(message.split('\n'), hasLength(2));
    });

    test('recusa id repetido, "..." na lista e fatura avulsa', () {
      final json = _exported(_sample);
      final fixed = json['despesasFixas']['itens'] as List;
      fixed.add({...fixed.first as Map, 'id': 1});
      expect(_error(json), contains('repetido'));
      expect(_error({'cartoes': ['...']}), contains('não é um registro'));
      expect(
        _error({
          'lancamentos': [
            {
              'mes': '2026-12',
              'tipo': 'fatura',
              'nome': 'Azul',
              'valorPrevistoCentavos': 1,
            },
          ],
        }),
        contains('criadas pelo app'),
      );
    });

    test('recusa item duplicado, valor inicial futuro e vigência', () {
      final json = _exported(_sample);
      json['despesasDosMeses']['itens'][0]['mes'] = '2026-12';
      expect(_error(json), contains('mesOrigem'));
      expect(
        _error({
          'investimentoInicial': {
            'valores': {'mes': '2027-01'},
          },
        }),
        contains('futuro'),
      );
      final versions = _exported(_sample);
      versions['cartoes']['itens'][0]['versoesAnteriores'] = [
        {'apelido': 'Roxinho', 'metaCentavos': 1},
      ];
      expect(_error(versions), contains('versoesAnteriores'));
    });

    test('recusa JSON cortado, outro app, versão futura e arquivo vazio', () {
      final text = encodeBackupJson(_sample);
      _error(text.substring(0, text.length ~/ 2));
      _error('');
      _error('{"invalido": true}');
      _error('{"app": "outro", "cartoes": []}');
      _error('{"app": "carteira_educada", "versaoFormato": 3}');
      expect(
        _error('{"app": "carteira_educada", "versaoFormato": 4, "cartoes": []}'),
        contains('Atualize o app'),
      );
    });
  });

  group('importação v2 (app 0.5.0 a 0.6.1)', () {
    Map<String, dynamic> file() =>
        jsonDecode(File('test/fixtures/backup_0_6_1.json').readAsStringSync())
            as Map<String, dynamic>;

    test('arquivo real da 0.6.1 entra inteiro, com o mesmo investido', () {
      final plan = _import(file());
      final data = plan.data;
      expect(plan.warnings, isEmpty);
      expect(data.cards.single.label, 'Roxinho •1234');
      expect(data.recurringItems, hasLength(4));
      expect(data.annualItems.single.name, 'IPVA');
      expect(data.months, [nov, dec, jan]);
      expect(data.entries, hasLength(17));

      final ledger = InvestmentLedger(
        settings: AppSettings(
          firstMonth: MonthKey.fromInt(
            int.parse(data.settings[settingFirstMonth]!),
          ),
          initialInvestmentCents: int.parse(
            data.settings[settingInitialInvestment]!,
          ),
        ),
        entries: data.entries,
        moves: data.investmentMoves,
      );
      expect(ledger.balanceAtEndOf(nov), 1217500);
      expect(ledger.balanceAtEndOf(dec), 1217500);

      final invoice = data.entries.singleWhere((e) => e.actualCents == 35000);
      expect((invoice.kind, invoice.goalCents), (EntryKind.card, 100000));
      final moved = data.entries.singleWhere((e) => e.isMoved);
      expect((moved.name, moved.referenceMonthKey), ('Aluguel', dec));
    });

    test('depois de convertido, vai e volta no formato v3', () {
      final data = _import(file()).data;
      final again = _import(encodeBackupJson(data));
      expect(backupRows(again.data), backupRows(data));
    });

    test('o arquivo prevalece sobre o item fixo, como antes', () {
      final json = file();
      json['despesasFixas']['itens'][0]['valorCentavos'] = 1;
      final rent = _import(json).data.entries.where((e) => e.name == 'Aluguel');
      expect(rent.map((e) => e.plannedCents), everyElement(200000));
    });

    test('recusa tipo desconhecido', () {
      final json = file();
      json['lancamentos']['itens'][0]['tipo'] = 'outro';
      expect(_error(json), contains('"tipo"'));
    });
  });

  group('importação v1 (app 0.3.0 e 0.4.0)', () {
    Map<String, Object?> legacy(int schema) => {
      'app': 'carteira_educada',
      'schemaVersion': schema,
      'appVersion': '0.4.0',
      'exportedAt': '2026-12-01T10:00:00.000',
      'settings': {
        'firstMonth': '202612',
        'initialInvestmentCents': '250000',
        'onboardingCompleted': 'true',
      },
      'recurringItems': [
        {
          'id': 7,
          'kind': 'income',
          'name': 'Salário',
          'amountCents': 500000,
          'day': 5,
          'versions': [
            {
              'id': 3,
              'itemId': 7,
              'name': 'Salário',
              'amountCents': 500000,
              'day': 5,
            },
          ],
        },
      ],
      'annualItems': <Object>[],
      'cards': [
        {
          'id': 4,
          'nickname': 'Verde',
          'lastDigits': '9876',
          'goalCents': 80000,
          'paymentDay': 12,
        },
      ],
      'months': [
        {'monthKey': 202612, 'generatedAt': '2026-12-01T00:00:00.000'},
      ],
      'entries': [
        {
          'id': 1,
          'monthKey': 202612,
          'referenceMonthKey': 202612,
          'kind': 'income',
          'source': 'recurring',
          'sourceId': 7,
          'name': 'Salário',
          'baseCents': 500000,
          'plannedCents': 500000,
          'status': 'done',
          'day': 5,
        },
      ],
      'investmentMoves': <Object>[],
    };

    test('aceita os dois esquemas antigos', () {
      for (final schema in [1, 2]) {
        final plan = _import(legacy(schema));
        expect(plan.data.cards.single.label, 'Verde •9876');
        expect(plan.data.settings[settingInitialInvestment], '250000');
        // Depois de importado, exporta e volta no formato novo.
        final again = _import(encodeBackupJson(plan.data));
        expect(again.data.cards.single.label, 'Verde •9876');
        expect(again.data.entries, hasLength(plan.data.entries.length));
      }
    });

    test('o previsto de um mês fechado vira executado', () {
      final json = legacy(2);
      ((json['months']! as List).single as Map)['closedAt'] =
          '2026-12-31T00:00:00.000';
      ((json['entries']! as List).single as Map)['status'] = 'pending';
      expect(_import(json).data.entries.first.isDone, isTrue);
    });

    test('continua recusando v1 incompleto', () {
      expect(_error(legacy(2)..remove('cards')), contains('cards'));
    });
  });
}
