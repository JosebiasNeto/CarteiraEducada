#!/usr/bin/env python3
"""Publica um vídeo como Reels no Instagram da Carteira Educada (Meta Graph API).

Sobe o MP4 direto do computador (upload resumível da Meta), sem precisar de
um link público. Se o vídeo já tem um link público, use --url.

Uso:
  python3 tools/instagram/publicar_reel.py --test
  python3 tools/instagram/publicar_reel.py video.mp4 "Legenda #carteiraeducada" --dry-run
  python3 tools/instagram/publicar_reel.py video.mp4 "Legenda #carteiraeducada"
  python3 tools/instagram/publicar_reel.py --url https://.../video.mp4 "Legenda"

Não publica nada sem a confirmação (digite `sim`), a menos que use --yes.

Requisitos (externos, veja docs/INSTAGRAM.md): conta profissional do Instagram
ligada a uma página do Facebook, app no Meta for Developers com as permissões
instagram_basic e instagram_content_publish, e as duas variáveis no .env.
"""

import argparse
import json
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
GRAPH_VERSION = "v21.0"
GRAPH = f"https://graph.facebook.com/{GRAPH_VERSION}"
RUPLOAD = f"https://rupload.facebook.com/ig-api-upload/{GRAPH_VERSION}"
FORMAT_HINT = "Reels: de 3 s a 15 min, vertical 9:16 (1080x1920), MP4 H.264 com áudio AAC."


def load_env() -> dict:
    env = {}
    path = HERE / ".env"
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip().strip("\"'")
    for k in ("INSTAGRAM_ACCESS_TOKEN", "INSTAGRAM_ACCOUNT_ID"):
        if k in os.environ:
            env[k] = os.environ[k]
    return env


def call(url: str, *, data: dict | None = None, body: bytes | None = None, headers: dict | None = None) -> dict:
    payload = urllib.parse.urlencode(data).encode() if data is not None else body
    req = urllib.request.Request(
        url,
        data=payload,
        headers={"User-Agent": "carteira-educada-publisher/1.0", **(headers or {})},
        method="POST" if payload is not None else "GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=300) as resp:
            return json.loads(resp.read().decode())
    except urllib.error.HTTPError as e:
        raw = e.read().decode()
        try:
            msg = json.loads(raw).get("error", {}).get("message", raw)
        except ValueError:
            msg = raw
        raise SystemExit(f"Erro da Meta (HTTP {e.code}): {msg}")


def test_connection(token: str, account: str) -> None:
    q = urllib.parse.urlencode({"fields": "username,name", "access_token": token})
    info = call(f"{GRAPH}/{account}?{q}")
    print(f"Conectado a @{info.get('username')} ({info.get('name')}).")


def create_container(token: str, account: str, caption: str, video_url: str | None) -> str:
    data = {"media_type": "REELS", "caption": caption, "share_to_feed": "true", "access_token": token}
    if video_url:
        data["video_url"] = video_url
    else:
        data["upload_type"] = "resumable"
    container = call(f"{GRAPH}/{account}/media", data=data).get("id")
    if not container:
        raise SystemExit("A Meta não devolveu o container do Reels.")
    return container


def upload_file(token: str, container: str, video: Path) -> None:
    result = call(
        f"{RUPLOAD}/{container}",
        body=video.read_bytes(),
        headers={
            "Authorization": f"OAuth {token}",
            "offset": "0",
            "file_size": str(video.stat().st_size),
            "Content-Type": "application/octet-stream",
        },
    )
    if not result.get("success"):
        raise SystemExit(f"Falha no upload do vídeo: {result}")


def wait_until_ready(token: str, container: str) -> None:
    for attempt in range(1, 61):
        q = urllib.parse.urlencode({"fields": "status_code,status", "access_token": token})
        status = call(f"{GRAPH}/{container}?{q}")
        code = status.get("status_code")
        print(f"  processamento {attempt}/60: {code}")
        if code == "FINISHED":
            return
        if code in ("ERROR", "EXPIRED"):
            raise SystemExit(f"A Meta recusou o vídeo: {status.get('status')}")
        time.sleep(6)
    raise SystemExit("Tempo esgotado esperando a Meta processar o vídeo.")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("video", nargs="?", help="MP4 local (com --url, é a legenda)")
    ap.add_argument("caption", nargs="?", default="", help="legenda do Reels")
    ap.add_argument("--url", help="link público do vídeo, em vez do arquivo local")
    ap.add_argument("--test", action="store_true", help="só confere o acesso à conta")
    ap.add_argument("--dry-run", action="store_true", help="valida tudo, sem enviar nada")
    ap.add_argument("--yes", action="store_true", help="publica sem perguntar")
    args = ap.parse_args()

    env = load_env()
    token, account = env.get("INSTAGRAM_ACCESS_TOKEN"), env.get("INSTAGRAM_ACCOUNT_ID")
    need_env = "Preencha INSTAGRAM_ACCESS_TOKEN e INSTAGRAM_ACCOUNT_ID em tools/instagram/.env."

    if args.test:
        if not token or not account:
            raise SystemExit(need_env)
        return test_connection(token, account)

    caption, video = args.caption, None
    if args.url:
        caption = args.video or args.caption
    else:
        if not args.video:
            ap.error("informe o MP4 ou use --url")
        video = Path(args.video)
        if not video.is_file() or video.suffix.lower() != ".mp4":
            raise SystemExit(f"Não achei o MP4: {video}")
    if not caption.strip():
        raise SystemExit("Informe a legenda.")
    if len(caption) > 2200:
        raise SystemExit(f"Legenda com {len(caption)} caracteres; o limite do Instagram é 2.200.")

    print(f"Vídeo: {args.url or video}\n{FORMAT_HINT}")
    print(f"Legenda ({len(caption)} caracteres):\n{caption}\n")
    if args.dry_run:
        print("Simulação: nada foi enviado.")
        return
    if not token or not account:
        raise SystemExit(need_env)
    if not args.yes and input("Publicar este Reels agora? (sim/não) ").strip().lower() != "sim":
        raise SystemExit("Cancelado, nada foi publicado.")

    container = create_container(token, account, caption, args.url)
    if video:
        print("Enviando o vídeo...")
        upload_file(token, container, video)
    print("Esperando a Meta processar...")
    wait_until_ready(token, container)
    published = call(f"{GRAPH}/{account}/media_publish", data={"creation_id": container, "access_token": token})
    print(f"Reels publicado. ID: {published.get('id')}")


if __name__ == "__main__":
    main()
