import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';

/// Guia completo para conectar ChatGPT, Claude ou Gemini ao servidor MCP do
/// Carteira Educada e enviar dados via Open Finance (por conta do usuário) ou
/// extratos e faturas.
class ConnectAiScreen extends StatelessWidget {
  const ConnectAiScreen({super.key});

  static const mcpEndpoint = 'https://carteiraeducada.web.app/mcp';

  static const _prompts = <(String title, String body)>[
    (
      'Montar meu Mês base passo a passo',
      'Conecte no meu Carteira Educada via MCP, leia meu estado atual e me faça perguntas objetivas (uma por vez) para montar meu mês base: salários/receitas, despesas fixas, cartões com metas e despesas anuais.',
    ),
    (
      'Processar fatura do cartão',
      'Analise esta fatura do cartão em anexo, identifique a competência e a meta/total, atualize o cartão correspondente no meu Carteira Educada via MCP e crie um insight curto resumindo os principais gastos.',
    ),
    (
      'Processar extrato bancário',
      'Analise este extrato dos últimos meses, compare com o que já está previsto no meu Carteira Educada via MCP, confirme receitas/despesas executadas e lance apenas os avulsos reais sem duplicar.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Conectar IA (MCP)')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          AppCard(
            tone: AppCardTone.hero,
            padding: AppSpacing.heroPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ENDEREÇO DO SERVIDOR MCP',
                  style: AppTypography.eyebrow(colors.brandGold),
                ),
                const SizedBox(height: AppSpacing.sm),
                SelectableText(
                  mcpEndpoint,
                  key: const Key('mcp-endpoint-url'),
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.heroOnSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Conecte com sua própria conta do Carteira Educada (OAuth 2.1). A IA passa a consultar e alimentar seu painel em tempo real.',
                  style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  key: const Key('copy-mcp-url'),
                  onPressed: () => unawaited(
                    _copy(
                      context,
                      mcpEndpoint,
                      'URL do servidor MCP copiada.',
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copiar URL do MCP'),
                ),
              ],
            ),
          ),
          const SectionHeader('Como conectar na sua IA'),
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _stepRow(
                  context,
                  'ChatGPT',
                  'Ative o modo conector / Developer Apps, adicione um MCP remoto com a URL acima e faça login com sua conta do Carteira Educada.',
                ),
                Divider(height: AppSpacing.lg, color: colors.border),
                _stepRow(
                  context,
                  'Claude',
                  'Em Configurações > Conectores (Connectors), adicione um Custom Connector remoto colando a URL acima e autorize o acesso OAuth.',
                ),
                Divider(height: AppSpacing.lg, color: colors.border),
                _stepRow(
                  context,
                  'Gemini / Clientes MCP',
                  'Configure a URL remota Streamable HTTP (`https://carteiraeducada.web.app/mcp`) com autenticação OAuth 2.1.',
                ),
              ],
            ),
          ),
          const SectionHeader('Open Finance, extratos e faturas'),
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nunca pedimos senha de banco dentro do app',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Se você já usa Open Finance via Belvo conectado na sua própria IA, peça para ela puxar seus saldos, contas e cartões e atualizar o Carteira Educada.\n\n'
                  'Se não usar Open Finance, basta enviar na conversa com a IA os extratos bancários e faturas de cartão dos últimos meses (PDF ou CSV) para ela organizar tudo automaticamente.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('Prompts prontos para copiar'),
          for (final (title, body) in _prompts) ...[
            AppCard(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    body,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => unawaited(
                        _copy(context, body, 'Prompt "$title" copiado.'),
                      ),
                      icon: const Icon(Icons.content_copy_rounded, size: 16),
                      label: const Text('Copiar prompt'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }

  Widget _stepRow(BuildContext context, String title, String text) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          text,
          style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }

  Future<void> _copy(
    BuildContext context,
    String text,
    String snackMessage,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(snackMessage)));
  }
}
