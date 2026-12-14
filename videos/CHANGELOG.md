# Changelog dos vídeos

## 2026-12-14 — Vídeo "pixel perfect": meta por cartão (rascunho para aprovação)

Só para o Neto aprovar; não publicado.

- **Saída:** `videos/out/pixel-perfect/meta-cartao-pixel-perfect.mp4` (1080x1920, 30 fps, H.264, 25 s, sem áudio). A pasta `out/` é ignorada pelo git: o MP4 fica só no disco.
- **Composição:** `MetaCartaoPixelPerfect` (`videos/src/pixel-perfect/MetaCartaoPixelPerfect.tsx`, registrada em `src/Root.tsx`).
- **Fluxo (Início → Metas dos cartões):** abrir o painel do Azulzinho, trocar o valor atual da fatura de R$ 980,00 para R$ 1.350,00 (passa R$ 150,00 da meta de R$ 1.200,00; barra vermelha, 112%), salvar; abrir o Roxinho (R$ 1.240,00, meta R$ 1.800,00) e tocar em "Salvar como paga" (✓, paga pelo valor real, abaixo da meta).
- **Método de captura: app real.** `flutter run` no simulador iPhone 17 Pro (iOS 26.1, status bar fixada em 9:41) com `tool/video/flow_main.dart`, que reaproveita `tool/screenshots/seed_main.dart` (dados fictícios, relatório "Exemplo") e dirige a interface com eventos de ponteiro reais e o formatador `CurrencyInputFormatter` do app. Gravação com `xcrun simctl io recordVideo`. O clipe (`videos/public/pixel-perfect/meta-cartao-captura.mp4`) foi cortado em 2,5 s, desacelerado 1,25x e congelado no último quadro com ffmpeg. Nenhuma tela foi redesenhada.
- **Fidelidade:** tudo na moldura do celular é o app rodando (fonte, cores, tema e textos de `lib/`). Fora da moldura: fundo e legendas do estúdio (`src/theme.ts`, `Backdrop`).
- **Regras do app ilustradas:** `lib/features/home/widgets/card_goals_card.dart`, `lib/features/shared/widgets/entry_sheets.dart` (`showCardSheet`), `AGENTS.md` (fatura paga vale o real).
- **Diferenças conhecidas:** teclado numérico do iOS e status bar do simulador aparecem (como em aparelho); legendas e moldura arredondada são do vídeo, não do app; sem locução (as regras da fábrica pedem áudio AAC, aqui é só rascunho visual); celular ocupa até y≈1630, acima da regra de Reels (y<1380), por não ser publicação; modo debug do Flutter (sem o selo "debug" visível).
- **Reprodução:** `flutter run -d <simulador> -t tool/video/flow_main.dart` (o fluxo espera o arquivo `/tmp/ce_go`), gravar com `simctl io recordVideo`, depois `npx remotion render MetaCartaoPixelPerfect ...`.
