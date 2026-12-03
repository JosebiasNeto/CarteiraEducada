import 'dart:convert';

import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/domain/rules/backup_import.dart';
import 'package:carteira_educada/domain/rules/backup_schema.dart';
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
  months: [MonthRecord(monthKey: dec)],
  entries: [],
  investmentMoves: [],
);

/// Novembro fechado, dezembro aberto, um cartão, um salário e um aluguel.
final _sample = BackupData(
  appVersion: backupAppVersion,
  exportedAt: DateTime(2026, 12, 15),
  settings: const {
    settingFirstMonth: '202611',
    settingInitialInvestment: '100000',
    'lastBackupAt': '2026-12-01T00:00:00.000',
  },
  cards: const [
    CreditCard(
      id: 1,
      nickname: 'Roxinho',
      lastDigits: '1234',
      goalCents: 100000,
      paymentDay: 10,
    ),
  ],
  recurringItems: const [
    RecurringItem(
      id: 1,
      kind: FlowKind.income,
      name: 'Salário',
      amountCents: 500000,
      day: 5,
    ),
    RecurringItem(
      id: 2,
      kind: FlowKind.expense,
      name: 'Aluguel',
      amountCents: 200000,
      day: 10,
    ),
  ],
  annualItems: const [],
  months: [
    MonthRecord(
      monthKey: nov,
      closedAt: DateTime(2026, 12, 1),
      investmentDeltaCents: 200000,
      closingBalanceCents: 300000,
    ),
    const MonthRecord(monthKey: dec),
  ],
  entries: [..._monthEntries(nov, 1), ..._monthEntries(dec, 4)],
  investmentMoves: const [],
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
    day: 5,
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
    day: 10,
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
    day: 10,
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
      expect(json['versaoFormato'], 2);
      expect(json['instrucoesParaIA'], contains('comoDevolverUmArquivo'));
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
          contains('diaPagamento'),
        ),
      );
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
      expect(plan.warnings, isEmpty);
    });
  });

  group('importação v2', () {
    test('o arquivo exportado vira um relatório idêntico', () {
      final plan = _import(encodeBackupJson(_sample));
      expect(backupRows(plan.data), backupRows(_sample));
      expect(plan.reopened, isEmpty);
      expect(plan.warnings, isEmpty);
    });

    test('leva o nome do relatório no arquivo', () {
      final json = _exported(_import(encodeBackupJson(_sample)).data);
      expect(json['nomeRelatorio'], 'Teste');
      expect(_import(json).warnings, isEmpty);
    });

    test('dia alterado só no lançamento sobrevive', () {
      final json = _exported(_sample);
      json['lancamentos']['itens'][4]['dia'] = 22;
      final entry = _import(json).data.entries.singleWhere((e) => e.id == 5);
      expect(entry.day, 22);
    });

    test('cartão novo da IA entra no mês atual, sem tocar no mês fechado', () {
      final json = _exported(_sample);
      (json['cartoes']['itens'] as List).add({
        'apelido': 'Azul',
        'metaCentavos': 50000,
        'diaPagamento': 20,
      });
      final plan = _import(json);
      final card = plan.data.cards.last;
      expect(card.validFrom, dec);
      final invoices = plan.data.entries.where((e) => e.name == 'Azul');
      expect(invoices.single.monthKey, dec);
      expect(invoices.single.plannedCents, 50000);
      expect(plan.reopened, isEmpty);
    });

    test('lançamento do arquivo prevalece sobre o item fixo', () {
      final json = _exported(_sample);
      json['despesasFixas']['itens'][0]['valorCentavos'] = 220000;
      final rent = _import(json).data.entries.where((e) => e.name == 'Aluguel');
      expect(rent.map((e) => e.plannedCents), [200000, 200000]);
    });

    test('lançamento de item fixo que não veio vira avulso', () {
      final json = _exported(_sample);
      json['despesasFixas']['itens'] = <Object>[];
      final plan = _import(json);
      final rent = plan.data.entries.where((e) => e.name == 'Aluguel');
      expect(rent.map((e) => e.source), everyElement(EntrySource.oneOff));
      expect(rent, hasLength(2));
      expect(plan.reopened, isEmpty);
    });

    test('mudar um mês fechado reabre o mês', () {
      final json = _exported(_sample);
      json['lancamentos']['itens'][1]['valorRealCentavos'] = 190000;
      final plan = _import(json);
      expect(plan.reopened, [nov]);
      expect(plan.data.months.first.isClosed, isFalse);
    });

    test('lançamento em mês futuro cria o mês com os itens fixos', () {
      final json = _exported(_sample);
      (json['lancamentos']['itens'] as List).add({
        'id': null,
        'mes': '2027-01',
        'tipo': 'despesa',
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
        '{"investimento": {"valores": {"valorInicialCentavos": 100000}}, '
        '"dicas": ["x"], "configuracoes": {"primeiroMes": "2026-11", "cor": 1}}'
        '\n```',
      );
      // Seção ausente fica vazia: nada vem de outro relatório.
      expect(plan.data.cards, isEmpty);
      expect(plan.data.entries, isEmpty);
      expect(plan.data.settings[settingInitialInvestment], '100000');
      expect(plan.warnings, contains(contains('"dicas"')));
      expect(plan.warnings, contains(contains('"cor"')));
      expect(plan.warnings, contains(contains('"Cartões" não veio')));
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
          'diaPagamento': 20,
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
        ({'diaPagamento': 32}, 'diaPagamento'),
        ({'apelido': ' '}, 'apelido'),
        ({'ultimosDigitos': '1234567812345678'}, 'ultimosDigitos'),
        ({'validoDesde': '2026-13'}, 'validoDesde'),
      ]) {
        final message = _error(card(changes));
        expect(message, contains('"$field"'), reason: '$changes');
        expect(message, contains('Cartões, item 1'));
      }
    });

    test('lista todos os erros de uma vez', () {
      final message = _error(card({'metaCentavos': 1.5, 'diaPagamento': 0}));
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

    test('recusa lançamento duplicado, primeiro mês futuro e vigência', () {
      final json = _exported(_sample);
      json['lancamentos']['itens'][1]['mes'] = '2026-12';
      expect(_error(json), contains('mesOrigem'));
      expect(
        _error({
          'configuracoes': {
            'valores': {'primeiroMes': '2027-01'},
          },
        }),
        contains('futuro'),
      );
      final versions = _exported(_sample);
      versions['cartoes']['itens'][0]['versoesAnteriores'] = [
        {'apelido': 'Roxinho', 'metaCentavos': 1, 'diaPagamento': 1},
      ];
      expect(_error(versions), contains('versoesAnteriores'));
    });

    test('recusa JSON cortado, outro app, versão futura e arquivo vazio', () {
      final text = encodeBackupJson(_sample);
      _error(text.substring(0, text.length ~/ 2));
      _error('');
      _error('{"invalido": true}');
      _error('{"app": "outro", "cartoes": []}');
      _error('{"app": "carteira_educada", "versaoFormato": 2}');
      expect(
        _error('{"app": "carteira_educada", "versaoFormato": 3, "cartoes": []}'),
        contains('Atualize o app'),
      );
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

    test('continua recusando v1 incompleto', () {
      expect(_error(legacy(2)..remove('cards')), contains('cards'));
    });
  });
}
