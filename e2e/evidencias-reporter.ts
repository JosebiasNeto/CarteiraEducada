import { execFileSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, renameSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import type { FullResult, Reporter, TestCase, TestResult } from '@playwright/test/reporter';

interface Anexo {
  name: string;
  contentType: string;
  path?: string;
  body?: Buffer;
}

interface TesteColetado {
  titulo: string;
  status: TestResult['status'];
  duracaoMs: number;
  passos: string[];
  anexos: Anexo[];
  erro?: string;
}

interface TesteSaida {
  fluxo: number | null;
  nome: string;
  resultado: 'passou' | 'falhou' | 'pulou';
  duracao_s: number;
  passos: string[];
  imagens: string[];
  video: string | null;
  erro: string | null;
}

function isoLocal(d: Date): string {
  const pad = (n: number) => String(n).padStart(2, '0');
  const off = -d.getTimezoneOffset();
  const sinal = off >= 0 ? '+' : '-';
  const abs = Math.abs(off);
  return (
    `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}` +
    `T${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}` +
    `${sinal}${pad(Math.floor(abs / 60))}:${pad(abs % 60)}`
  );
}

function commitAtual(): string {
  try {
    return execFileSync('git', ['rev-parse', '--short', 'HEAD'], { encoding: 'utf8' }).trim();
  } catch {
    return '';
  }
}

function limparErro(msg?: string): string | null {
  if (!msg) return null;
  const limpa = msg
    .replace(/\u001b\[[0-9;]*[a-zA-Z]/g, '')
    .split(/\r?\n/)[0]
    .trim();
  return limpa ? limpa.slice(0, 300) : null;
}

function separarTitulo(titulo: string): { fluxo: number | null; nome: string } {
  const m = /^(\d+)\.\s+(.+)$/.exec(titulo);
  return m ? { fluxo: Number(m[1]), nome: m[2].trim() } : { fluxo: null, nome: titulo };
}

function copiarAnexo(anexo: Anexo, destino: string): boolean {
  if (anexo.path && existsSync(anexo.path)) {
    copyFileSync(anexo.path, destino);
    return true;
  }
  if (anexo.body) {
    writeFileSync(destino, anexo.body);
    return true;
  }
  return false;
}

/** Grava imagens, vídeos e resultado.json quando QUALIDADE_PASTA está definida. */
export default class EvidenciasReporter implements Reporter {
  private readonly pasta = process.env.QUALIDADE_PASTA || '';
  private inicio = new Date();
  private readonly coletados: TesteColetado[] = [];

  onBegin(): void {
    if (!this.pasta) return;
    this.inicio = new Date();
  }

  onTestEnd(test: TestCase, result: TestResult): void {
    if (!this.pasta) return;
    const passos = result.steps.filter((s) => s.category === 'test.step').map((s) => s.title);
    this.coletados.push({
      titulo: test.title,
      status: result.status,
      duracaoMs: result.duration,
      passos,
      anexos: result.attachments.map((a) => ({
        name: a.name,
        contentType: a.contentType,
        path: a.path,
        body: a.body,
      })),
      erro: result.error?.message,
    });
  }

  onEnd(fullResult: FullResult): void {
    if (!this.pasta) return;
    mkdirSync(this.pasta, { recursive: true });

    const testes: TesteSaida[] = this.coletados.map((item, i) => {
      const { fluxo, nome } = separarTitulo(item.titulo);
      const prefixo = String(fluxo ?? i + 1).padStart(2, '0');

      const imagens: string[] = [];
      let imgIdx = 0;
      for (const anexo of item.anexos) {
        if (anexo.contentType !== 'image/png') continue;
        imgIdx += 1;
        const arquivo = `${prefixo}-${String(imgIdx).padStart(2, '0')}.png`;
        if (copiarAnexo(anexo, join(this.pasta, arquivo))) imagens.push(arquivo);
      }

      let video: string | null = null;
      const anexoVideo = item.anexos.find((a) => a.name === 'video');
      if (anexoVideo) {
        const arquivoVideo = `${fluxo !== null ? fluxo : `teste-${i + 1}`}.webm`;
        if (copiarAnexo(anexoVideo, join(this.pasta, arquivoVideo))) video = arquivoVideo;
      }

      const resultado: TesteSaida['resultado'] =
        item.status === 'passed' ? 'passou' : item.status === 'skipped' ? 'pulou' : 'falhou';

      return {
        fluxo,
        nome,
        resultado,
        duracao_s: Math.round(item.duracaoMs / 1000),
        passos: item.passos,
        imagens,
        video,
        erro: limparErro(item.erro),
      };
    });

    const relatorio = {
      projeto: process.env.QUALIDADE_PROJETO || 'carteiraeducada',
      data: isoLocal(this.inicio),
      commit: commitAtual(),
      resultado: fullResult.status === 'passed' ? 'passou' : 'falhou',
      duracao_s: Math.round(fullResult.duration / 1000),
      testes,
    };

    const tmp = join(this.pasta, 'resultado.json.tmp');
    writeFileSync(tmp, `${JSON.stringify(relatorio, null, 2)}\n`);
    renameSync(tmp, join(this.pasta, 'resultado.json'));
  }
}
