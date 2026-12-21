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
      'Analise estes extratos bancários dos últimos 3 meses, sugira receitas fixas, despesas fixas do caixa e faturas de cartão, peça minha confirmação antes de salvar e importe no meu Carteira Educada com `import_transactions` (dryRun primeiro), sem duplicar.',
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
                      uri: buildChatGptLaunchUri(
                        buildChatGptOnboardingPrompt(),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Abrir no ChatGPT'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'O prompt também é copiado automaticamente caso o navegador ou app não preencha a caixa de texto.',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.heroMuted,
                  ),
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
          const SectionHeader('Enviar seus dados'),
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Opção A: conectores gratuitos de Open Finance',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  multiConnectorTip,
                  key: const Key('multi-connector-tip'),
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final connector in openFinanceConnectors) ...[
                  Text(connector.name, style: textTheme.titleSmall),
                  Text(
                    connector.summary,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      OutlinedButton.icon(
                        key: Key('open-site-${connector.name}'),
                        onPressed: () => unawaited(
                          _openLink(context, Uri.parse(connector.siteUrl)),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Abrir site'),
                      ),
                      if (connector.mcpUrl != null)
                        OutlinedButton.icon(
                          key: Key('copy-url-${connector.name}'),
                          onPressed: () => unawaited(
                            _copy(
                              context,
                              connector.mcpUrl!,
                              'URL do conector ${connector.name} copiada.',
                            ),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copiar URL'),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                for (var i = 0; i < connectorSteps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: Text(
                      '${i + 1}. ${connectorSteps[i]}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('connector-help-claude'),
                      onPressed: () => unawaited(
                        _launchAi(
                          context,
                          target: AiAppTarget.claude,
                          prompt: buildConnectorGuidePrompt(),
                          uri: buildClaudeLaunchUri(
                            buildConnectorGuidePrompt(),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.support_agent_rounded, size: 16),
                      label: const Text('Guiar conexão (Claude)'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('connector-help-chatgpt'),
                      onPressed: () => unawaited(
                        _launchAi(
                          context,
                          target: AiAppTarget.chatGpt,
                          prompt: buildConnectorGuidePrompt(),
                          uri: buildChatGptLaunchUri(
                            buildConnectorGuidePrompt(),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.support_agent_rounded, size: 16),
                      label: const Text('Guiar conexão (ChatGPT)'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  key: const Key('connector-import-claude'),
                  onPressed: () => unawaited(
                    _launchAi(
                      context,
                      target: AiAppTarget.claude,
                      prompt: buildOpenFinanceImportPrompt(),
                      uri: buildClaudeLaunchUri(buildOpenFinanceImportPrompt()),
                    ),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Importar meus dados (Claude)'),
                ),
                const SizedBox(height: AppSpacing.xs),
                OutlinedButton.icon(
                  key: const Key('connector-import-chatgpt'),
                  onPressed: () => unawaited(
                    _launchAi(
                      context,
                      target: AiAppTarget.chatGpt,
                      prompt: buildOpenFinanceImportPrompt(),
                      uri: buildChatGptLaunchUri(
                        buildOpenFinanceImportPrompt(),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Importar meus dados (ChatGPT)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Opção B: extratos e faturas',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final tip in manualExportTips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: Text(
                      '• $tip',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('statements-import-claude'),
                      onPressed: () => unawaited(
                        _launchAi(
                          context,
                          target: AiAppTarget.claude,
                          prompt: buildStatementsImportPrompt(),
                          uri: buildClaudeLaunchUri(
                            buildStatementsImportPrompt(),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Enviar no Claude'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('statements-import-chatgpt'),
                      onPressed: () => unawaited(
                        _launchAi(
                          context,
                          target: AiAppTarget.chatGpt,
                          prompt: buildStatementsImportPrompt(),
                          uri: buildChatGptLaunchUri(
                            buildStatementsImportPrompt(),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Enviar no ChatGPT'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Privacidade', style: textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Seus dados passam pela sua própria IA e pelo conector que você escolher. '
                  'Os conectores são serviços independentes do Carteira Educada, que nunca pede senha de banco. '
                  'A IA sempre mostra um resumo e pede sua confirmação antes de gravar.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton.icon(
                  key: const Key('open-connect-guide'),
                  onPressed: () =>
                      unawaited(_openLink(context, Uri.parse(connectGuideUrl))),
                  icon: const Icon(Icons.menu_book_rounded, size: 16),
                  label: const Text('Ver guia completo no navegador'),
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

  Future<void> _openLink(BuildContext context, Uri uri) async {
    final opened = await getIt<AiLauncher>().openUrl(uri);
    if (opened || !context.mounted) return;
    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Link copiado. Cole no navegador.')),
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
