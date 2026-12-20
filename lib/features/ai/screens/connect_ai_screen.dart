import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/setup.dart';
import '../../../data/platform/ai_launcher.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/ai_connect_links.dart';

/// Tela de conexão com Claude e ChatGPT: abre a IA escolhida já com um prompt
/// guiado que orienta a própria IA a acompanhar o usuário na conexão do MCP.
class ConnectAiScreen extends StatelessWidget {
  const ConnectAiScreen({super.key});

  static const mcpEndpoint = mcpServerUrl;

  static const _prompts = <(String title, String body)>[
    (
      'Montar meu Mês base passo a passo',
      'Conecte no meu Carteira Educada via MCP, chame `get_onboarding_status`, leia `carteira://playbook-assistente` e me guie passo a passo (confirmando cada item antes de gravar) para montar meu mês base, cartões com metas e despesas anuais.',
    ),
    (
      'Personalizar visual e 10 modos do app',
      'Chame `get_ui_preferences` no meu Carteira Educada, me faça perguntas curtas sobre como prefiro enxergar meus dados (categorizar gastos vs. número fechado do cartão, foco em investimentos, minimalista, cores de variância/cartões/categorias) e aplique ao vivo com `update_ui_preferences`.',
    ),
    (
      'Processar fatura ou print do cartão',
      'Analise esta fatura/print do cartão em anexo, identifique a competência e o valor, atualize o cartão correspondente no meu Carteira Educada via MCP (pedindo confirmação antes de gravar) e crie um insight curto.',
    ),
    (
      'Processar extratos dos últimos 3 meses',
      'Analise estes extratos bancários dos últimos 3 meses (ou Open Finance/Belvo), sugira receitas fixas, despesas fixas do caixa e faturas de cartão, peça minha confirmação antes de salvar e atualize meu Carteira Educada sem duplicar.',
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'CONECTAR EM 1 TOQUE',
                  style: AppTypography.eyebrow(colors.brandGold),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Escolha sua IA. Ela abre já com um guia pronto para ajudar você a conectar e acompanhar cada passo.',
                  style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  key: const Key('open-claude-mcp'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.brandGold,
                    foregroundColor: AppPalette.ink,
                  ),
                  onPressed: () => unawaited(
                    _launchAi(
                      context,
                      target: AiAppTarget.claude,
                      prompt: buildClaudeOnboardingPrompt(),
                      uri: buildClaudeLaunchUri(buildClaudeOnboardingPrompt()),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Abrir no Claude'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('open-chatgpt-mcp'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.heroOnSurface,
                    side: BorderSide(color: colors.heroBorder),
                  ),
                  onPressed: () => unawaited(
                    _launchAi(
                      context,
                      target: AiAppTarget.chatGpt,
                      prompt: buildChatGptOnboardingPrompt(),
                      uri: buildChatGptLaunchUri(buildChatGptOnboardingPrompt()),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Abrir no ChatGPT'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'O prompt também é copiado automaticamente caso o navegador ou app não preencha a caixa de texto.',
                  style: textTheme.labelSmall?.copyWith(color: colors.heroMuted),
                ),
              ],
            ),
          ),
          const SectionHeader('Endereço do servidor MCP'),
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(
                  mcpEndpoint,
                  key: const Key('mcp-endpoint-url'),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Autenticação OAuth 2.1 vinculada à mesma conta do app (Google ou e-mail e senha).',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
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
                  'Se você usa Open Finance via Belvo conectado na sua própria IA, ela analisa seus 3 últimos extratos e pede sua confirmação antes de gravar.\n\n'
                  'Sem Open Finance, basta enviar os extratos bancários dos últimos 3 meses (PDF ou CSV) e a fatura ou prints do cartão direto na conversa.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('Prompts prontos'),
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
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => unawaited(
                          _launchAi(
                            context,
                            target: AiAppTarget.claude,
                            prompt: body,
                            uri: buildClaudeLaunchUri(body),
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Claude'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => unawaited(
                          _launchAi(
                            context,
                            target: AiAppTarget.chatGpt,
                            prompt: body,
                            uri: buildChatGptLaunchUri(body),
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('ChatGPT'),
                      ),
                      TextButton.icon(
                        onPressed: () => unawaited(
                          _copy(context, body, 'Prompt "$title" copiado.'),
                        ),
                        icon: const Icon(Icons.content_copy_rounded, size: 16),
                        label: const Text('Copiar'),
                      ),
                    ],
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

  Future<void> _launchAi(
    BuildContext context, {
    required AiAppTarget target,
    required String prompt,
    required Uri uri,
  }) async {
    await Clipboard.setData(ClipboardData(text: prompt));
    final opened = await getIt<AiLauncher>().openUrl(uri, target: target);
    if (!context.mounted) return;
    final message = opened
        ? 'Abrindo ${target.displayName} (prompt copiado — se não preencher, basta colar).'
        : 'Prompt copiado. Abra o ${target.displayName} e cole na conversa.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
