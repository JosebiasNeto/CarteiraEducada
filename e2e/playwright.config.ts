import { defineConfig } from '@playwright/test';

const BASE_URL = process.env.BASE_URL || 'http://127.0.0.1:8787';

export default defineConfig({
  testDir: './tests',
  outputDir: './test-results',
  workers: 1,
  retries: 0,
  timeout: process.env.E2E_LENTO ? 300_000 : 120_000,
  expect: { timeout: process.env.E2E_LENTO ? 60_000 : 20_000 },
  reporter: [['list'], ['./evidencias-reporter.ts']],
  use: {
    baseURL: BASE_URL,
    browserName: 'chromium',
    ...(process.env.PW_CHANNEL ? { channel: process.env.PW_CHANNEL } : {}),
    viewport: { width: 1280, height: 720 },
    video:
      process.env.PW_VIDEO === 'off'
        ? 'off'
        : { mode: 'on', size: { width: 1280, height: 720 } },
    trace: 'on',
    locale: 'pt-BR',
    timezoneId: 'America/Sao_Paulo',
    actionTimeout: 20_000,
  },
});
