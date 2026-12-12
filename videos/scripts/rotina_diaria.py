#!/usr/bin/env python3
"""Orquestrador da rotina diária de Reels do @carteiraeducada.

Exemplos:
    python3 videos/scripts/rotina_diaria.py --status
    python3 videos/scripts/rotina_diaria.py --proxima
    python3 videos/scripts/rotina_diaria.py --publicar meta-cartao
    python3 videos/scripts/rotina_diaria.py --marcar-publicado meta-cartao
"""

import argparse
import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO_ROOT = ROOT.parent
PAUTAS_PATH = ROOT / "scripts" / "pautas.json"
PUBLICAR_REEL = REPO_ROOT / "tools" / "instagram" / "publicar_reel.py"


def load_pautas() -> dict:
    return json.loads(PAUTAS_PATH.read_text(encoding="utf-8"))


def save_pautas(data: dict) -> None:
    PAUTAS_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def extract_caption(slug: str) -> str:
    md_path = ROOT / "roteiros" / f"{slug}.md"
    if not md_path.exists():
        raise SystemExit(f"Roteiro não encontrado: {md_path}")
    content = md_path.read_text(encoding="utf-8")
    match = re.search(
        r"^##\s+Legenda Instagram\s*\n+(.*?)(?=^##\s+|\Z)",
        content,
        flags=re.MULTILINE | re.DOTALL,
    )
    if not match:
        return f"#carteiraeducada #educacaofinanceira #planejamentofinanceiro"
    return match.group(1).strip()


def cmd_status() -> None:
    data = load_pautas()
    pautas = data["pautas"]
    print(f"Total de pautas: {len(pautas)}")
    for item in pautas:
        slug = item["slug"]
        roteiro_ok = (ROOT / "roteiros" / f"{slug}.md").exists()
        audio_ok = (ROOT / "public" / "audio" / f"{slug}-vo.mp3").exists()
        mp4_ok = (ROOT / "out" / f"{slug}.mp4").exists()
        capa_ok = (ROOT / "out" / f"{slug}-capa.png").exists()
        checks = (
            f"roteiro={'ok' if roteiro_ok else '-'} "
            f"audio={'ok' if audio_ok else '-'} "
            f"capa={'ok' if capa_ok else '-'} "
            f"mp4={'ok' if mp4_ok else '-'}"
        )
        print(f"[{item['ordem']:02d}] {item['status']:9s} | {slug:28s} | {checks}")


def cmd_proxima() -> None:
    data = load_pautas()
    for item in data["pautas"]:
        if item["status"] != "publicado":
            print(json.dumps(item, ensure_ascii=False, indent=2))
            return
    print("Todas as pautas da fila já foram publicadas!")


def cmd_marcar_publicado(slug: str) -> None:
    data = load_pautas()
    for item in data["pautas"]:
        if item["slug"] == slug:
            item["status"] = "publicado"
            item["publicado_em"] = datetime.date.today().isoformat()
            save_pautas(data)
            print(f"Pauta '{slug}' marcada como publicada em {item['publicado_em']}.")
            return
    raise SystemExit(f"Slug '{slug}' não encontrado em pautas.json")


def cmd_publicar(slug: str, dry_run: bool) -> None:
    mp4_path = ROOT / "out" / f"{slug}.mp4"
    if not mp4_path.exists():
        raise SystemExit(
            f"Vídeo não encontrado em {mp4_path}. "
            f"Gere antes com: cd videos && npx remotion render <Composicao> out/{slug}.mp4"
        )
    caption = extract_caption(slug)
    cmd = [sys.executable, str(PUBLICAR_REEL), str(mp4_path), caption]
    if dry_run:
        cmd.append("--dry-run")
    print("Executando:", " ".join(cmd))
    subprocess.run(cmd, check=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="Rotina diária de vídeos @carteiraeducada")
    parser.add_argument("--status", action="store_true", help="Mostra o status de todas as pautas")
    parser.add_argument("--proxima", action="store_true", help="Mostra a próxima pauta pendente")
    parser.add_argument("--marcar-publicado", metavar="SLUG", help="Marca pauta como publicada")
    parser.add_argument("--publicar", metavar="SLUG", help="Prepara envio para o Instagram (pede confirmação)")
    parser.add_argument("--dry-run", action="store_true", help="Simula o envio sem chamar a API da Meta")
    args = parser.parse_args()

    if args.status:
        cmd_status()
    elif args.proxima:
        cmd_proxima()
    elif args.marcar_publicado:
        cmd_marcar_publicado(args.marcar_publicado)
    elif args.publicar:
        cmd_publicar(args.publicar, args.dry_run)
    else:
        parser.print_help()


if __name__ == "__main__":
    main()
