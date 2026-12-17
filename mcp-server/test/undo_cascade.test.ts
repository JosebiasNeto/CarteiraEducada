import { describe, expect, it } from 'vitest';
import { MutationDoc } from '../src/domain/types.js';
import { computeUndoCascade } from '../src/engine/undo_cascade.js';

function makeMut(overrides: Partial<MutationDoc> & { id: string; seq: number; entityKey: string }): MutationDoc {
  return {
    createdAt: '2026-12-17T10:00:00.000Z',
    toolName: 'test_tool',
    clientName: 'Claude',
    summary: overrides.id,
    dependsOnEntities: [],
    ops: [],
    status: 'applied',
    undoneAt: null,
    undoneByRootId: null,
    ...overrides,
  };
}

describe('computeUndoCascade', () => {
  it('desfaz em cascata ordenada (seq decrescente) e preserva entidades independentes', () => {
    const m1 = makeMut({ id: 'm1', seq: 1, entityKey: 'card:nubank' });
    const m2 = makeMut({ id: 'm2', seq: 2, entityKey: 'recurring:aluguel' });
    const m3 = makeMut({
      id: 'm3',
      seq: 3,
      entityKey: 'entry:202612:card:nubank',
      dependsOnEntities: ['card:nubank'],
    });
    const m4 = makeMut({
      id: 'm4',
      seq: 4,
      entityKey: 'entry:202701:card:nubank',
      dependsOnEntities: ['card:nubank'],
    });
    const m5 = makeMut({
      id: 'm5',
      seq: 5,
      entityKey: 'entry:202612:card:nubank',
      dependsOnEntities: ['entry:202612:card:nubank'],
    });

    const cascade = computeUndoCascade([m1, m2, m3, m4, m5], 'm1');
    expect(cascade.map((m) => m.id)).toEqual(['m5', 'm4', 'm3', 'm1']);
  });

  it('desfazer apenas a fatura não desfaz a criação do cartão', () => {
    const m1 = makeMut({ id: 'm1', seq: 1, entityKey: 'card:nubank' });
    const m2 = makeMut({
      id: 'm2',
      seq: 2,
      entityKey: 'entry:202612:card:nubank',
      dependsOnEntities: ['card:nubank'],
    });
    const cascade = computeUndoCascade([m1, m2], 'm2');
    expect(cascade.map((m) => m.id)).toEqual(['m2']);
  });

  it('recusa mutação inexistente ou já desfeita', () => {
    const m1 = makeMut({ id: 'm1', seq: 1, entityKey: 'card:nubank', status: 'undone' });
    expect(() => computeUndoCascade([m1], 'nao_existe')).toThrow();
    expect(() => computeUndoCascade([m1], 'm1')).toThrow();
  });
});
