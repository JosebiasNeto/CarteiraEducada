#!/usr/bin/env python3
"""Gera a locução neural (edge-tts) e os timestamps por palavra a partir do roteiro.

Uso dentro de videos/:
    .venv/bin/python scripts/generate_voiceover.py meta-cartao
"""

import asyncio
import json
import re
import sys
from pathlib import Path

import edge_tts

ROOT = Path(__file__).resolve().parent.parent
TICKS_PER_SECOND = 10_000_000
DEFAULT_VOICE = "pt-BR-AntonioNeural"
DEFAULT_RATE = "+4%"
DEFAULT_PITCH = "+0Hz"


def extract_voiceover_text(slug: str) -> str:
    md_path = ROOT / "roteiros" / f"{slug}.md"
    if not md_path.exists():
        raise SystemExit(f"Roteiro não encontrado: {md_path}")

    content = md_path.read_text(encoding="utf-8")
    match = re.search(
        r"^##\s+Locução\s*\n+(.*?)(?=^##\s+|\Z)",
        content,
        flags=re.MULTILINE | re.DOTALL,
    )
    if not match:
        raise SystemExit(f"Seção '## Locução' não encontrada em {md_path}")

    lines = [
        line.strip()
        for line in match.group(1).splitlines()
        if line.strip() and not line.strip().startswith("<!--")
    ]
    text = re.sub(r"\s+", " ", " ".join(lines)).strip()
    if not text:
        raise SystemExit(f"Seção '## Locução' está vazia em {md_path}")
    return text


async def generate(slug: str) -> None:
    text = extract_voiceover_text(slug)
    words: list[dict] = []

    audio_path = ROOT / "public" / "audio" / f"{slug}-vo.mp3"
    audio_path.parent.mkdir(parents=True, exist_ok=True)

    for attempt in range(4):
        try:
            communicate = edge_tts.Communicate(
                text,
                DEFAULT_VOICE,
                rate=DEFAULT_RATE,
                pitch=DEFAULT_PITCH,
                boundary="WordBoundary",
            )
            words = []
            with audio_path.open("wb") as audio:
                async for chunk in communicate.stream():
                    if chunk["type"] == "audio":
                        audio.write(chunk["data"])
                    elif chunk["type"] == "WordBoundary":
                        start_s = chunk["offset"] / TICKS_PER_SECOND
                        dur_s = chunk["duration"] / TICKS_PER_SECOND
                        words.append(
                            {
                                "text": chunk["text"],
                                "startMs": round(start_s * 1000),
                                "endMs": round((start_s + dur_s) * 1000),
                            }
                        )
            break
        except Exception:
            if attempt == 3:
                raise
            await asyncio.sleep(1.5)

    words_path = ROOT / "src" / "voiceover" / f"{slug}-words.json"
    words_path.parent.mkdir(parents=True, exist_ok=True)
    words_path.write_text(json.dumps(words, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    end_ms = words[-1]["endMs"] if words else 0
    print(f"{audio_path.relative_to(ROOT)} · {len(words)} palavras · fim {end_ms} ms")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit("Informe o slug do roteiro. Ex.: .venv/bin/python scripts/generate_voiceover.py meta-cartao")
    asyncio.run(generate(sys.argv[1]))
