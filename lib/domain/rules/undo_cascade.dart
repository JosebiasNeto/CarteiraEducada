import '../models/ai_models.dart';

/// Calcula, em ordem reversa (`seq` decrescente), todas as mutações que devem
/// ser desfeitas juntas quando o usuário desfaz [targetMutationId].
///
/// Exemplo: se a mutação 1 criou `card:nubank` e a mutação 3 lançou uma fatura
/// com `dependsOnEntities: ['card:nubank']`, desfazer a mutação 1 retorna
/// `[mutação 3, mutação 1]`.
List<AiMutation> computeUndoCascade(
  List<AiMutation> mutations,
  String targetMutationId,
) {
  final target = mutations.where((m) => m.id == targetMutationId).firstOrNull;
  if (target == null || !target.isApplied) {
    return const [];
  }

  final applied =
      mutations.where((m) => m.isApplied && m.seq >= target.seq).toList()
        ..sort((a, b) => a.seq.compareTo(b.seq));

  final affectedEntities = <String>{target.entityKey};
  final selected = <String, AiMutation>{target.id: target};

  for (final m in applied) {
    if (m.id == target.id) continue;
    final touchesAffected =
        affectedEntities.contains(m.entityKey) ||
        m.dependsOnEntities.any(affectedEntities.contains);
    if (touchesAffected) {
      selected[m.id] = m;
      affectedEntities.add(m.entityKey);
    }
  }

  final result = selected.values.toList()
    ..sort((a, b) => b.seq.compareTo(a.seq));
  return result;
}
