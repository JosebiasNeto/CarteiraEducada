import { MutationDoc } from '../domain/types.js';

/**
 * Calcula o fechamento transitivo de mutações que precisam ser desfeitas juntas
 * quando o usuário desfaz `targetMutationId`, garantindo ordem reversa estrita (`seq` decrescente).
 *
 * Exemplo: se M1 criou `card:nubank` e M3 atualizou a fatura desse cartão
 * (`dependsOnEntities: ['card:nubank']`), desfazer M1 retorna `[M3, M1]`.
 */
export function computeUndoCascade(
  mutations: MutationDoc[],
  targetMutationId: string,
): MutationDoc[] {
  const target = mutations.find((m) => m.id === targetMutationId);
  if (!target) {
    throw new Error(`Mutação "${targetMutationId}" não encontrada.`);
  }
  if (target.status !== 'applied') {
    throw new Error(`Mutação "${targetMutationId}" já foi desfeita.`);
  }

  const applied = mutations
    .filter((m) => m.status === 'applied' && m.seq >= target.seq)
    .sort((a, b) => a.seq - b.seq);

  const affectedEntities = new Set<string>([target.entityKey, ...(target.touches ?? [])]);
  const selected = new Map<string, MutationDoc>();
  selected.set(target.id, target);

  for (const m of applied) {
    if (m.id === target.id) continue;
    const touches = m.touches ?? [];
    const touchesAffected =
      affectedEntities.has(m.entityKey) ||
      m.dependsOnEntities.some((dep) => affectedEntities.has(dep)) ||
      touches.some((t) => affectedEntities.has(t));
    if (touchesAffected) {
      selected.set(m.id, m);
      affectedEntities.add(m.entityKey);
      for (const t of touches) {
        affectedEntities.add(t);
      }
    }
  }

  return [...selected.values()].sort((a, b) => b.seq - a.seq);
}
