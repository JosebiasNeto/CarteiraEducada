import 'package:carteira_educada/domain/models/ai_models.dart';
import 'package:carteira_educada/domain/rules/undo_cascade.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AiMutation m({
    required String id,
    required int seq,
    required String entityKey,
    List<String> dependsOn = const [],
    MutationStatus status = MutationStatus.applied,
  }) => AiMutation(
    id: id,
    seq: seq,
    createdAt: DateTime(2026, 12, 17, 10, seq),
    toolName: 'tool_$id',
    clientName: 'Claude',
    summary: 'Ação $id',
    entityKey: entityKey,
    dependsOnEntities: dependsOn,
    status: status,
  );

  group('computeUndoCascade', () {
    test('retorna apenas a mutação folha quando nada depende dela', () {
      final list = [
        m(id: 'm1', seq: 1, entityKey: 'card:nubank'),
        m(
          id: 'm2',
          seq: 2,
          entityKey: 'entry:fatura-nubank',
          dependsOn: const ['card:nubank'],
        ),
      ];

      final cascade = computeUndoCascade(list, 'm2');
      expect(cascade.map((e) => e.id).toList(), ['m2']);
    });

    test('cascateia cartão -> fatura -> item em ordem reversa de seq', () {
      final list = [
        m(id: 'm1', seq: 1, entityKey: 'card:nubank'),
        m(id: 'm2', seq: 2, entityKey: 'recurring:salario'),
        m(
          id: 'm3',
          seq: 3,
          entityKey: 'entry:fatura-nubank',
          dependsOn: const ['card:nubank'],
        ),
        m(
          id: 'm4',
          seq: 4,
          entityKey: 'recurring:streaming',
          dependsOn: const ['card:nubank'],
        ),
        m(
          id: 'm5',
          seq: 5,
          entityKey: 'entry:ajuste-fatura',
          dependsOn: const ['entry:fatura-nubank'],
        ),
      ];

      final cascade = computeUndoCascade(list, 'm1');
      expect(cascade.map((e) => e.id).toList(), ['m5', 'm4', 'm3', 'm1']);
    });

    test('ignora mutações já desfeitas ou id inexistente', () {
      final list = [
        m(id: 'm1', seq: 1, entityKey: 'card:nubank'),
        m(
          id: 'm2',
          seq: 2,
          entityKey: 'entry:fatura',
          dependsOn: const ['card:nubank'],
          status: MutationStatus.undone,
        ),
      ];

      expect(computeUndoCascade(list, 'm1').map((e) => e.id), ['m1']);
      expect(computeUndoCascade(list, 'm2'), isEmpty);
      expect(computeUndoCascade(list, 'inexistente'), isEmpty);
    });
  });
}
