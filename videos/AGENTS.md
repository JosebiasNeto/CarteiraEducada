# Fábrica de Vídeos — @carteiraeducada

Este diretório contém o estúdio Remotion 4 e os scripts da rotina diária de Reels do **Carteira Educada**.

## Regra #1 — Representação 100% fiel do aplicativo

- **Todo vídeo deve representar a tela real do aplicativo** (`AppPhoneFrame` + `videos/src/components/app/`), nunca gráficos abstratos desligados da interface.
- **Todo número e cálculo mostrado no vídeo vem de `videos/src/lib/appEngine.ts`**, espelho exato das regras em Dart puro (`lib/domain/rules/`), garantindo que o resultado exibido na tela do vídeo seja 100% igual ao que acontece no app.

## Regras técnicas obrigatórias

- **Formato:** vertical `1080×1920` (9:16), `30 fps`, MP4 H.264 com áudio AAC.
- **Identidade visual:** Dark Glass & Ouro no palco (`videos/src/theme.ts`), tela do app com a paleta real de `lib/design_system/tokens/app_colors.dart`, fonte `Plus Jakarta Sans` e logo oficial `videos/public/logo.png`.
- **Animações:** usar **apenas** `spring()`, `interpolate()` e os helpers de `videos/src/lib/motion.ts` guiados por `useCurrentFrame()`. Proibido usar transições/animações CSS ou `Math.random()`.
- **Locução e legendas:** geradas com `edge-tts` (`pt-BR-AntonioNeural`) e timestamps `WordBoundary` em `videos/scripts/generate_voiceover.py`. Nunca editar `src/voiceover/*-words.json` na mão.
- **Zero sobreposição:** o celular (`AppPhoneFrame`) fica acima de `y = 1380` e `KaraokeCaptions` abaixo disso, acima da faixa de controles do Instagram.
- **Capa segura:** toda capa usa `ReelCover` garantindo que arte, título, subtítulo e assinatura fiquem dentro da grade `3:4` e do recorte `1:1`.

## Governança de publicação

- **Nunca publique** no Instagram sem aprovação explícita do Neto.
- O comando `python3 scripts/rotina_diaria.py --publicar <slug>` delega para `../../tools/instagram/publicar_reel.py` sem `--yes`, exigindo confirmação manual digitando `sim`.

## Validação padrão antes de renderizar

```bash
npm run lint
```
