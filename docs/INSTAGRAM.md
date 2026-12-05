# Publicador de vídeos do Instagram @carteiraeducada

`tools/instagram/publicar_reel.py` publica um MP4 como **Reels** pela API oficial da Meta (Graph API). Só usa a biblioteca padrão do Python 3. Fica fora do app: o app continua sem rede, fora do botão "Atualizar Selic".

```bash
python3 tools/instagram/publicar_reel.py --test                         # confere a conta
python3 tools/instagram/publicar_reel.py video.mp4 "Legenda" --dry-run  # valida, não envia
python3 tools/instagram/publicar_reel.py video.mp4 "Legenda"            # pergunta antes de publicar
```

Sobe o arquivo direto do computador (upload resumível da Meta), sem hospedar o vídeo. Se o vídeo já tem um link público, use `--url <link> "Legenda"`. Sempre pede confirmação (`sim`); `--yes` pula a pergunta. Formato aceito: vertical 9:16 (1080x1920), MP4 H.264 com áudio AAC, de 3 s a 15 min; legenda de até 2.200 caracteres.

## Pendências externas (não testado: depende da conta)

O script só foi exercitado em `--dry-run`. Nunca falou com a Meta, porque não há conta nem credenciais. Falta:

1. Criar o perfil `@carteiraeducada` e trocá-lo para conta **profissional** (Criador ou Empresa).
2. Criar uma **página do Facebook** e ligá-la ao perfil.
3. Criar um app em developers.facebook.com com as permissões `instagram_basic`, `instagram_content_publish`, `pages_show_list` e `pages_read_engagement`.
4. Gerar um **token de longa duração** (60 dias, renovável) e anotar o **ID da conta do Instagram**.
5. Copiar `tools/instagram/.env.example` para `tools/instagram/.env` e preencher as duas variáveis. O `.env` é ignorado pelo git.
6. Rodar `--test` e, com o OK do Neto, o primeiro Reels.
