# Guia de Roteiro — Carteira Educada Reels

Cada vídeo explica uma regra prática do **Carteira Educada** mostrando a **tela real do app reagindo ao vivo** com números 100% calculados por `appEngine.ts` em **45 a 55 segundos** (~115 a 150 palavras).

## Regra de ouro

- Sempre que a narração falar de um valor, meta, fatura, receita, despesa ou projeção, o `AppPhoneFrame` na tela deve estar na aba real correspondente (`Início`, `Mês atual`, `Mês base` ou `Investimentos`) mostrando exatamente o estado e o resultado que o usuário verá no app.

## Estrutura em 4 blocos

1. **Gancho (0–4s):** pergunta direta sobre o erro comum, já mostrando a aba real do app.
2. **Problema / Mito (4–15s):** compara na interface real por que a prática comum engana.
3. **Demonstração ao vivo no app (15–42s):** simulação passo a passo com números redondos recalculados pelo `appEngine.ts` (ex.: meta vs fatura aberta, estouro, pagamento real).
4. **Fechamento + CTA (42–55s):** regra resumida e convite para seguir `@carteiraeducada`.

## Padrão do arquivo `videos/roteiros/<slug>.md`

O script `generate_voiceover.py` extrai exatamente o texto da seção `## Locução`:

```markdown
# Título da pauta

## Locução

Texto corrido exato que será falado pela voz neural.

## Legenda Instagram

Texto curto da legenda com hashtags (#carteiraeducada #educacaofinanceira).

## Cenas

1. **gancho:** Tela e ação exata no app.
```
