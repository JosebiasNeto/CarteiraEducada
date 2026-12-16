import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/rules/ai_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const dec = MonthKey(2026, 12);

  test('defaultAiPromptMode sugere guidedSetup quando o relatório está vazio', () {
    expect(defaultAiPromptMode(isEmptyReport: true), AiPromptMode.guidedSetup);
    expect(defaultAiPromptMode(isEmptyReport: false), AiPromptMode.general);
  });

  test('todos os modos geram prompt com regras de cartão vs caixa e omissão', () {
    for (final mode in AiPromptMode.values) {
      final prompt = buildAiPrompt(
        mode,
        reportName: 'Casa',
        today: dec,
        isEmptyReport: mode == AiPromptMode.guidedSetup,
        inlineJson: false,
      );
      expect(prompt, contains('Casa'));
      expect(prompt, contains('2026-12'));
      expect(prompt, contains('instrucoesParaIA'));
      expect(prompt, contains('assinaturas recorrentes'));
      expect(prompt, contains('centavos'));
      expect(prompt, contains('nomeRelatorio'));
    }
  });

  test('buildPromptWithJson anexa o JSON em bloco ```json```', () {
    final full = buildPromptWithJson(
      AiPromptMode.creditCardBill,
      reportName: 'Casa',
      today: dec,
      isEmptyReport: false,
      jsonContent: '{"app":"carteira_educada"}',
    );
    expect(full, contains('faturas de cartão de crédito'));
    expect(full, contains('```json\n{"app":"carteira_educada"}\n```'));
  });
}
